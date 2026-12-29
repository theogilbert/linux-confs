-- The only module that spawns `glab`. Everything else in the plugin
-- talks to GitLab through the functions here, so the day a flag is
-- spelled differently -- or the day this grows a `gh` twin for GitHub --
-- there is one file to change.
--
-- Every call is asynchronous and reports back on the main loop. A review
-- session is a sequence of round trips to a forge on the far side of a
-- network; none of them may hold the editor still.

local config = require("nemeton.config")
local log = require("nemeton.log")

local M = {}

-- The host and the token, resolved once.
--
-- Once, because either may be a function, and a function is where you
-- shell out to a password manager: `pass show gitlab/token` on every
-- keystroke-triggered API call would be a subprocess per comment. Reset
-- with `M.reset_credentials()` after changing the config -- or after
-- rotating a token in the middle of a session, which is the only time it
-- comes up.
local cached_env = nil

-- What the forge turned out to be, resolved once and kept beside the
-- credentials: its version, and whether it refuses the line numbers
-- inside a `line_range`. Both are set where a position is posted, far
-- below -- declared up here because `M.reset_credentials` forgets them
-- and comes first, and a local declared after it would leave that
-- function writing to two globals of the same name.
local forge_version = nil
local trims_ranges = false
-- ...and whether it is the paid edition, which says what its GraphQL
-- will answer: a field the free one does not have fails the whole
-- query, not just the field.
local forge_ee = false
-- ...and what `glab config get host` said, for `M.home_host`: "" for
-- nothing.
local default_host = nil

-- A token typed into the prompt below. It lives here, in this variable,
-- for as long as the editor does: not written to `config`, not written
-- to a file, not passed to `glab auth login`. A token that a plugin
-- persists on your behalf is a token you will find in a backup.
local session_token = nil

-- Bumped whenever the token changes. A call that went out under an old
-- one and comes back unauthorized after somebody else has already
-- typed a new one should retry, not ask again: several calls go out at
-- once, they fail milliseconds apart rather than simultaneously, and
-- the second failure must not put a second prompt on the screen.
local generation = 0

-- root -> the project, as GitLab's own object or as the two fields of
-- it a merge request already said (`learn`), resolved once. GraphQL
-- wants the path spelled out and glab's `:fullpath` placeholder only
-- fills in a REST endpoint; a link to a line wants the project's page
-- when there is no merge request open to read it off. So it is asked
-- for and kept.
--
-- Declared up here with the other caches rather than beside the
-- function that fills it, because `reset_credentials` below clears it
-- and a `local` declared after its use is a different variable: a
-- global, silently, and the cache went on being read.
local projects = {}

-- root -> whose token this is, as GitLab's own `user` object, resolved
-- once. Which reaction on a note is yours is a question with no other
-- answer: the forge names the person who gave each one, and nothing
-- else in a review knows who you are. Kept beside the credentials, and
-- forgotten with them -- another token is another person.
local whoami = {}

-- The generation at which the prompt was last answered with nothing.
-- Several calls go out together and fail together; one refusal answers
-- for all of them, rather than one prompt per call in flight.
local declined = nil

--- Reads a config value that may be a string, a function, or nil.
local function value(v)
  if type(v) == "function" then
    local ok, out = pcall(v)
    if not ok then
      vim.notify(
        "nemeton: could not read a glab credential: " .. tostring(out),
        vim.log.levels.ERROR
      )
      return nil
    end
    v = out
  end
  if type(v) == "string" and v ~= "" then
    return v
  end
  return nil
end

--- The environment every glab call runs in, or nil when the config says
--- nothing and glab should decide for itself -- from the git remote, and
--- then from what `glab auth login` wrote.
---
--- Only the variables that were actually configured are set. Exporting
--- `GITLAB_HOST=""` is not the same as not exporting it: an empty
--- GITLAB_HOST makes glab refuse to match any remote.
local function env()
  if cached_env == nil then
    cached_env = {}
    local host = value(config.glab.host)
    if host then
      cached_env.GITLAB_HOST = host
    end
    -- The prompted token wins over the configured one: you are only
    -- ever asked because what was configured did not work.
    local token = session_token or value(config.glab.token)
    if token then
      cached_env.GITLAB_TOKEN = token
    end
  end
  return next(cached_env) and cached_env or nil
end

--- Forgets the resolved host and token, so the next call reads the
--- config again.
function M.reset_credentials()
  cached_env = nil
  -- Which project a directory belongs to is a question about the host
  -- as much as about the directory.
  projects = {}
  -- ...and so is who the token belongs to.
  whoami = {}
  -- ...and so is what the forge is and what its API will take: a
  -- different host is a different GitLab, of a different age.
  forge_version, trims_ranges, forge_ee = nil, false, false
  -- ...and glab's own idea of its host may have been changed with it.
  default_host = nil
end

--- What is configured, without the token itself -- for `:checkhealth`,
--- which should be able to say where the credentials came from without
--- printing a secret into a buffer the user is about to paste into an
--- issue.
function M.credentials()
  local e = env() or {}
  return {
    host = e.GITLAB_HOST,
    -- Whether a token is set here at all. `false` is not "unauthenticated":
    -- it means glab is using its own keyring, which is the normal case.
    token = e.GITLAB_TOKEN ~= nil,
    -- ...and if so, whether it was typed in this session or configured.
    source = session_token and "prompt" or (e.GITLAB_TOKEN and "config" or nil),
  }
end

--- Runs glab and hands (ok, stdout, stderr) back on the main loop.
---
--- `cwd` matters more than it looks: glab reads the project from the git
--- remote of the directory it runs in, and that is what makes the
--- `:fullpath` placeholder below resolve to the right project. Neovim's
--- own cwd wanders -- `:lcd`, file pickers, autocmds -- so the repo root
--- is passed explicitly rather than assumed.
local function spawn(args, opts, cb)
  opts = opts or {}
  local cmd = { config.glab.bin }
  vim.list_extend(cmd, args)
  local e = env()
  -- A call that spawns git of its own can ask for more than the token,
  -- and says so with an env of its own.
  if opts.env then
    e = vim.tbl_extend("force", e or {}, opts.env)
  end
  -- A call to a host of its own (`M.at`), with the configured token
  -- only where it was configured for that host.
  if opts.host then
    local same = e and e.GITLAB_HOST == opts.host
    e = vim.tbl_extend("force", same and e or {}, { GITLAB_HOST = opts.host })
  end
  -- Logged before the call rather than after it, so a call that hangs is
  -- in the file too. `done` closes the entry with the exit code.
  local done =
    log.exec(cmd, { cwd = opts.cwd, env = e, stdin = opts.stdin, position = opts.position })
  vim.system(cmd, {
    text = true,
    cwd = opts.cwd,
    stdin = opts.stdin,
    -- Merged into the inherited environment rather than replacing it:
    -- glab still needs PATH, HOME (its config), and whatever keyring
    -- socket the desktop session put there.
    env = e,
    timeout = opts.timeout * 1000,
  }, function(res)
    done(res.code, res.stderr)
    vim.schedule(function()
      -- 124 is what `vim.system` makes of a process it killed for
      -- running out of time.
      cb(res.code == 0, res.stdout or "", res.stderr or "", res.code == 124)
    end)
  end)
end

--- How long `args` is given, try by try: the whole of
--- `glab.timeout` where that is a list and the call only reads, and
--- the last of it otherwise.
---
--- Every so often a call hangs -- the connection, not the forge -- and
--- the same call sent again answers at once. Waiting out thirty
--- seconds for that and then failing is the worst of both; giving up
--- after five and asking again is what the person at the keyboard was
--- going to do anyway. Only for a read: a POST that timed out may
--- still have landed, and sending it again is the comment posted
--- twice; and `mr checkout` killed half way through is git killed
--- holding its index lock. `mr create` is a POST that `method` cannot
--- see: killed once it has landed and sent again, the second is refused
--- as a duplicate and the merge request that exists is reported as one
--- that could not be made.
local function timeouts(args, method)
  local t = config.glab.timeout
  local steps = type(t) == "table" and t or { t }
  local writes = args[1] == "mr" and (args[2] == "checkout" or args[2] == "create")
  local reads = method == "GET" and not writes
  return reads and steps or { steps[#steps] }
end

--- `spawn`, asked again on a timeout while `steps` has a longer one.
local function patiently(args, opts, steps, cb)
  local function attempt(i)
    spawn(args, vim.tbl_extend("force", opts, { timeout = steps[i] }), function(ok, out, err, late)
      if late and steps[i + 1] then
        log.note(("timed out after %ss, asking again"):format(steps[i]))
        attempt(i + 1)
        return
      end
      if late then
        err = ("no answer from glab in %ss"):format(steps[i])
      end
      cb(ok, out, err)
    end)
  end
  attempt(1)
end

--- Whether a failure was glab saying "I do not know who you are".
---
--- Narrow on purpose. A 401 or a missing token is a credential problem
--- and asking for a better one is the fix; a 403 is *not* -- that is a
--- token that works and an account that may not touch this project, and
--- prompting there would teach the user to paste a token at a permission
--- error, which is exactly the reflex a plugin should not train.
local function is_auth_failure(text)
  if text == "" then
    return false
  end
  return text:match("401") ~= nil
    or text:match("[Uu]nauthorized") ~= nil
    or text:match("[Nn]o token") ~= nil
    or text:match("[Aa]uthentication required") ~= nil
end

--- What a failed call said, minus what it said on the way.
---
--- `glab` answers a failure with everything it saw: what git printed
--- while it worked, then what git printed when it stopped, then glab's
--- own conclusion under an ERROR banner, wrapped to the width of a
--- terminal nobody was looking at. Handed to a window whole, that is
--- nine lines with the two that matter in the middle of them.
---
--- What matters is: what git said went wrong, and what glab concluded
--- from it. What does not is the fetch it managed on the way, the
--- banner, the blank lines the banner is padded with, and -- when
--- there is anything above it to say why -- glab's own
--- "exit status 1", which says only that the command it ran came back
--- non-zero.
---
--- A checkout onto a dirty tree is the case this is written for. git
--- says "your local changes to the following files would be
--- overwritten by checkout", names them, and says to commit or stash
--- them; glab says "could not checkout branch: exit status 1". Only
--- one of those is worth reading, and it is not the one at the bottom.
---
--- Lines, not a line: an explanation that fits on one is rare, and the
--- windows this goes into fold what they are given.

-- Git talking about its progress rather than about the failure.
local NOISE = {
  "^From%s%S+$", -- the fetch it managed on the way
  "%->%s%S+$", -- " * [new branch]  fbranch  -> fbranch"
  "^remote:",
  "^Receiving objects",
  "^Resolving deltas",
  "^Counting objects",
  "^Compressing objects",
  "^Unpacking objects",
  "^Aborting$", -- git's full stop, after it has already said why
  -- `mr create --push` narrating itself. The push worked, whatever it
  -- printed, and the first of these is what a refusal used to read as.
  "^Everything up%-to%-date$",
  "^warning: redirecting to ",
  "^Creating .*merge request for ",
  -- ...and a remedy for somebody at glab's own prompt: this window keeps
  -- what was typed, and has no `--recover`.
  "^Failed to create merge request%. Created recovery file",
  "^Run the command again with the '%-%-recover' option",
}

--- What GitLab put inside its refusal, as a sentence.
---
--- A 4xx from the API is a JSON body and glab prints it whole: what
--- reaches a notification is `{"message":{"position":["must be a valid
--- json schema"]}}`, braces, quotes and all. Every word a person needs
--- is in there and none of the punctuation is, and a reviewer told
--- that in the middle of writing a comment has been handed a wire
--- format to read.
---
--- Both shapes, because GitLab uses both: `message` a sentence, and
--- `message` an object of field -> what is wrong with it, which is
--- what a validation failure looks like. `error` is the other spelling
--- -- OAuth's, and what the token endpoints answer with.
---
--- Nil for anything this does not recognise, which is left exactly as
--- it arrived: a message this cannot read is still a message, and
--- swallowing it would be worse than printing braces.
local function unwrap(line)
  if not line:match("^[{%[]") then
    return nil
  end
  local ok, body = pcall(vim.json.decode, line, { luanil = { object = true, array = true } })
  if not (ok and type(body) == "table") then
    return nil
  end

  --- One value, flattened: a string is itself, a list is its items, and
  --- an object is `field: what is wrong with it`.
  local function said(v, field)
    if type(v) == "string" or type(v) == "number" then
      return { field and (field .. ": " .. tostring(v)) or tostring(v) }
    end
    if type(v) ~= "table" then
      return {}
    end
    local out = {}
    if vim.islist(v) then
      for _, item in ipairs(v) do
        vim.list_extend(out, said(item, field))
      end
      return out
    end
    for key, item in pairs(v) do
      vim.list_extend(out, said(item, field and (field .. "." .. key) or key))
    end
    return out
  end

  local parts = said(body.message or body.error or body.error_description)
  if #parts == 0 then
    return nil
  end
  return table.concat(parts, "; ")
end

function M.reason(out)
  local lines = {}
  for line in tostring(out or ""):gmatch("[^\n]+") do
    -- Colours, and the padding glab draws its banner with: it writes
    -- for a terminal, and this is going into a buffer.
    line = vim.trim((line:gsub("\27%[[%d;]*m", "")))
    -- Usage is glab answering a question about how to call it, which
    -- is a question about this plugin rather than about your branch.
    -- Nothing after it is about the failure either.
    if line:match("^Usage:") then
      break
    end
    local noise = line == ""
    for _, pattern in ipairs(NOISE) do
      noise = noise or line:match(pattern) ~= nil
    end
    if not noise then
      table.insert(lines, unwrap(line) or line)
    end
  end

  -- Everything after the banner is one sentence glab wrapped; put it
  -- back together.
  local banner
  for i, line in ipairs(lines) do
    if line:match("^[x!]?%s*ERROR%s*$") then
      banner = i
    end
  end
  local said = lines
  if banner then
    local concluded = table.concat(vim.list_slice(lines, banner + 1), " ")
    said = vim.list_slice(lines, 1, banner - 1)
    -- ...and keep it, unless it is the wrapper that says a command
    -- failed to something that has already said why.
    if concluded ~= "" and not (concluded:match("exit status %d") and #said > 0) then
      table.insert(said, concluded)
    end
  end

  if #said == 0 then
    return "glab said nothing"
  end
  -- Enough for an explanation, not enough for a transcript.
  if #said > 6 then
    said = vim.list_slice(said, 1, 6)
    said[6] = said[6] .. " …"
  end
  local text = table.concat(said, "\n")
  if #text > 500 then
    text = text:sub(1, 500) .. "…"
  end
  return text
end

-- Everyone waiting on the one prompt. Several calls go out at once -- the
-- MR metadata and its discussions, say -- and if the token is bad they
-- all come back unauthorized within milliseconds of each other. One
-- prompt, and everybody retries when it is answered.
local waiting = nil

--- Asks for a token, and hands it to everyone who was waiting.
---
--- `inputsecret` rather than `vim.ui.input`: a token typed into the
--- command line is a token in `:history` and on the screen behind you.
--- The cost is that it is modal and cannot be routed through a fancy
--- input UI, which for a secret is the right trade.
--- The prompt itself, as one replaceable function: the suite has to be
--- able to answer it, and a headless Neovim cannot type.
function M.ask(prompt)
  local ok, entered = pcall(vim.fn.inputsecret, prompt)
  return ok and entered or nil
end

local function prompt_token(cb)
  if waiting then
    table.insert(waiting, cb)
    return
  end
  waiting = { cb }
  vim.schedule(function()
    local host = (env() or {}).GITLAB_HOST or "GitLab"
    local entered = M.ask(("nemeton: token for %s (not stored): "):format(host))
    -- The prompt leaves the cursor on the message line; without this the
    -- next notification lands on top of a half-drawn prompt.
    vim.cmd("redraw")
    local token = vim.trim(entered or "")
    if token ~= "" then
      session_token = token
      generation = generation + 1
      -- Force env() to rebuild with it.
      cached_env = nil
    else
      declined = generation
    end
    local queue = waiting
    waiting = nil
    for _, waiter in ipairs(queue) do
      waiter(token ~= "")
    end
  end)
end

--- Sets, or replaces, the session token by asking for it.
function M.set_token(cb)
  session_token = nil
  cached_env = nil
  prompt_token(function(got)
    if got then
      vim.notify("nemeton: token set for this session", vim.log.levels.INFO)
    end
    if cb then
      cb(got)
    end
  end)
end

--- Forgets it again, back to whatever the config and glab's own keyring
--- say.
function M.forget_token()
  session_token = nil
  generation = generation + 1
  cached_env = nil
end

--- Runs glab, and if glab says the credentials are no good, asks for a
--- token and runs it once more.
---
--- The retry is here, at the bottom, rather than in each of the dozen
--- callers: an expired token shows up as whichever request happened to
--- be in flight, and every one of them should recover the same way.
local function run(args, opts, cb)
  opts = opts or {}
  -- A call that changes something is sent to the project by the path
  -- the forge calls it now, rather than by the one the remote does.
  -- The two differ once a project has been moved or renamed: GitLab
  -- keeps the old path as a redirect, follows it for a GET, and
  -- answers every other method at it with `405 Non GET methods are
  -- not allowed for moved projects`. So `:fullpath` -- which glab
  -- fills in from the remote -- is right for reading and wrong for
  -- writing, and the path the project answered a GET with is what
  -- goes into a POST. Asked once per repository; a forge that will
  -- not say leaves the remote's spelling, and its own refusal.
  local method = args[1] == "api" and args[2] == "--method" and args[3]:upper() or "GET"
  local last = args[#args]
  if
    method ~= "GET"
    and opts.cwd
    and not opts.addressed
    and type(last) == "string"
    and last:find(":fullpath", 1, true)
  then
    M.project_path(opts.cwd, function(path)
      if path then
        args = vim.list_extend({}, args)
        args[#args] = last:gsub(":fullpath", function()
          return vim.uri_encode(path, "rfc2396")
        end, 1)
      end
      run(args, vim.tbl_extend("force", opts, { addressed = true }), cb)
    end)
    return
  end
  local sent_under = generation
  local steps = timeouts(args, method)
  patiently(args, opts, steps, function(ok, out, err)
    -- `no_prompt` is for the calls whose *own* failure mode looks like
    -- an authentication one. GitLab answers a second approval on the
    -- same merge request with a 401, and asking for a token there would
    -- teach the reflex of pasting a secret at a message that has
    -- nothing to do with the token.
    if
      ok
      or opts.retried
      or opts.no_prompt
      or not config.glab.prompt_for_token
      or not is_auth_failure(err .. out)
    then
      cb(ok, out, err)
      return
    end
    local retry = function()
      patiently(args, vim.tbl_extend("force", opts, { retried = true }), steps, cb)
    end
    -- The token has changed since this call went out: somebody has
    -- already been asked and answered, and this one only needs to run
    -- again.
    if generation ~= sent_under then
      retry()
      return
    end
    -- ...and the other way: the prompt has already been put up for
    -- this batch and waved away.
    if declined == generation then
      cb(ok, out, err)
      return
    end
    prompt_token(function(got)
      if not got then
        cb(ok, out, err)
        return
      end
      retry()
    end)
  end)
end

M.run = run

--- The JSON values `text` holds one after another, each as its own
--- text: `[1,2][3]` is `{ "[1,2]", "[3]" }`.
---
--- What `--paginate` prints is each page as the forge sent it, back to
--- back with nothing between -- whatever glab's help says about a
--- single array -- and that is no one JSON document. Split by walking
--- the brackets, strings skipped, since a `][` inside somebody's
--- comment is not the end of a page.
function M.values(text)
  local out, depth, start, i = {}, 0, nil, 1
  while true do
    local at, _, c = text:find('([%[%]{}"])', i)
    if not at then
      break
    end
    if c == '"' then
      -- To the quote that closes it: the next one not escaped, which is
      -- the next one after an even run of backslashes.
      local j = at + 1
      while true do
        local q = text:find('"', j, true)
        if not q then
          return out
        end
        local slashes = #text:sub(j, q - 1):match("\\*$")
        j = q + 1
        if slashes % 2 == 0 then
          break
        end
      end
      i = j
    else
      if c == "[" or c == "{" then
        start = depth == 0 and at or start
        depth = depth + 1
      else
        depth = depth - 1
        if depth == 0 and start then
          table.insert(out, text:sub(start, at))
          start = nil
        end
      end
      i = at + 1
    end
  end
  return out
end

local function decode(text)
  return pcall(vim.json.decode, text, {
    luanil = { object = true, array = true },
  })
end

--- The same, with the stdout decoded. cb(data|nil, err|nil).
---
--- `luanil` on both object and array is not a detail: GitLab returns
--- `null` for every field that does not apply -- `old_line` on a note
--- against an added line, `resolved_by` on an unresolved thread -- and
--- without it those arrive as `vim.NIL`, which is truthy. Every guard
--- downstream would have to know that.
---
--- A read that succeeded and said nothing is asked once more: the API
--- answers even an empty list with `[]`, so what it said was lost on the
--- way, which Neovim 0.10 does to one of many calls ending together. Not
--- a write, which has been done by then.
local function json(args, opts, cb, again)
  run(args, opts, function(ok, out, err)
    local reads = args[1] == "api" and not vim.tbl_contains(args, "--method")
    if ok and reads and not again and vim.trim(out) == "" then
      log.note("glab returned nothing, asking again")
      json(args, opts, cb, true)
      return
    end
    if not ok then
      -- Reduced here rather than at each of the fifteen places that
      -- show one: an error goes into a notification or into a window,
      -- and neither is a terminal glab can draw a box in.
      cb(nil, M.reason(err ~= "" and err or out))
      return
    end
    if vim.trim(out) == "" then
      cb(nil, "glab returned nothing")
      return
    end
    local decoded_ok, decoded = decode(out)
    -- Pages, one after another: one list of everything on them.
    if not decoded_ok and vim.tbl_contains(args, "--paginate") then
      local all = {}
      for _, page in ipairs(M.values(out)) do
        local page_ok, items = decode(page)
        if not (page_ok and vim.islist(items)) then
          decoded_ok, decoded = false, page_ok and "a page that is not a list" or items
          break
        end
        vim.list_extend(all, items)
        decoded_ok, decoded = true, all
      end
    end
    if not decoded_ok then
      cb(nil, "could not read glab's json: " .. tostring(decoded))
      return
    end
    cb(decoded, nil)
  end)
end

M.json = json

--- What a conversation hangs off, as the API names it: a number is a
--- merge request, which is what every caller passed before issues had
--- comments here too, and anything else is the path already --
--- `issues/12`. The notes, threads and reactions of both are the same
--- endpoints under a different noun, and two copies of nine calls to
--- say so would be two copies to keep in step.
local function noteable(iid)
  if type(iid) == "number" then
    return ("merge_requests/%d"):format(iid)
  end
  return iid
end

M.noteable = noteable

--- Where a call that belongs to no project is sent: `{ root = ... }`,
--- the forge of that repository, or `{ host = ... }`, a forge named
--- outright -- as the run options that say so.
---
--- A named host is asked from a directory that is no repository of
--- anybody's, so that no remote has a say in which forge answers --
--- glab reads one wherever it runs, and refuses some calls where the
--- remote and GITLAB_HOST disagree. And without the
--- token prompt where the configured token was not sent: a token typed
--- there would be kept as the one for every call, and sent to the
--- forge the rest of them go to.
local function at(where)
  if where.root then
    return { cwd = where.root }
  end
  local e = env()
  return {
    cwd = vim.fn.fnamemodify("/", ":p"),
    host = where.host,
    no_prompt = not (e and e.GITLAB_HOST == where.host),
  }
end

--- The project of `mr`, whichever it is, to pass as the `root` of a read
--- that takes one: by the id and the path the merge request carries,
--- since a row of a list across the forge is of no repository here.
--- `where` as `at` takes it.
function M.elsewhere(where, mr)
  local full = type(mr.references) == "table" and mr.references.full
  return {
    where = where,
    id = mr.project_id,
    path = full and full:match("^(.+)!%d+$") or nil,
  }
end

--- How a read names its project in the endpoint, and the run options it
--- goes out with: glab's placeholder in a repository, and the id of one
--- `M.elsewhere` names.
local function addressed(root)
  if type(root) == "table" then
    return ("%d"):format(root.id), at(root.where)
  end
  return ":fullpath", { cwd = root }
end

function M.available()
  return vim.fn.executable(config.glab.bin) == 1
end

--- A blocking call, for `:checkhealth` and nothing else -- health checks
--- are read top to bottom and are allowed to take a moment. It goes
--- through here rather than calling vim.system directly so that what
--- health reports is what the plugin actually does: same binary, same
--- host, same token.
function M.sync(args)
  local cmd = { config.glab.bin }
  vim.list_extend(cmd, args)
  local done = log.exec(cmd, { env = env() })
  local res = vim.system(cmd, { text = true, env = env() }):wait()
  done(res.code, res.stderr)
  return res
end

--- Writes down the project a merge request says it is on, so that
--- `projects/:fullpath` is not asked for it (see `project` below).
---
--- A merge request carries its project's path in `references.full`
--- and its page at the front of its own `web_url`, both as the forge
--- spells them now, moved or not -- which is what that call is asked
--- for -- and those two are all that is ever read off the project.
--- That call is the slowest GET in the log, two seconds where the
--- others take a third of one, and it stood in front of the GraphQL
--- that a review and a queue both wait on.
local function learn(root, mr)
  if projects[root] or type(mr) ~= "table" then
    return
  end
  local path = type(mr.references) == "table"
    and tostring(mr.references.full or ""):match("^(.-)!%d+$")
  local url = tostring(mr.web_url or ""):match("^(.-)/%-/merge_requests/")
  if path and path ~= "" and url then
    projects[root] = { path_with_namespace = path, web_url = url }
  end
end

--- Merge requests on the project this repository points at, in `state`
--- -- "opened", "merged", "closed" or "all". Nil for the configured
--- one, which is what a queue opens on.
---
--- `--output json` is the API's own objects, so the fields here are the
--- fields the GitLab docs describe -- iid, source_branch, diff_refs and
--- the rest -- and not a shape glab invented for its table view.
---
--- `page` is 1 unless the window is asking for the next one: a queue of
--- what is merged is a history and the answer to "when did we stop
--- doing it that way" is usually older than thirty merge requests.
function M.mr_list(root, state, cb, page)
  local args = { "mr", "list", "--output", "json", "--per-page", tostring(config.list.per_page) }
  if page and page > 1 then
    vim.list_extend(args, { "--page", tostring(page) })
  end
  if config.list.order then
    vim.list_extend(args, { "--order", config.list.order })
  end
  -- `mr list` has no --state: the states are three separate flags, and
  -- "opened" is what you get by passing none of them.
  state = state or (type(config.list.state) == "string" and config.list.state) or "opened"
  if state == "merged" then
    table.insert(args, "--merged")
  elseif state == "closed" then
    table.insert(args, "--closed")
  elseif state == "all" then
    table.insert(args, "--all")
  end
  json(args, { cwd = root }, function(data, err)
    if type(data) == "table" then
      learn(root, data[1])
    end
    cb(data, err)
  end)
end

--- Everybody who can be mentioned on this project.
---
--- The members of the project and of the groups above it, which is
--- exactly who GitLab turns an `@` into a notification for. A page of a
--- hundred: a project with more members than that has a directory
--- rather than a team, and the ones you mention in a review are the
--- ones already on it.
function M.project_users(root, cb)
  json({ "api", "projects/:fullpath/users?per_page=100" }, { cwd = root }, cb)
end

--- What is open on the project under a number, for the composer to
--- complete: `kind` is "issues" or "merge_requests", and the answer is
--- one page of a hundred, most recently touched first.
function M.numbered(root, kind, cb)
  json({
    "api",
    ("projects/:fullpath/%s?state=opened&order_by=updated_at&per_page=100"):format(kind),
  }, { cwd = root }, cb)
end

--- The branches on the project, for the one a merge request goes to.
---
--- The forge's list rather than `git branch -r`: what a merge request
--- can be aimed at is what is on the forge, and a remote-tracking ref
--- here is a copy of that from whenever it was last fetched. The
--- `default` flag each one carries is the other half of the answer --
--- which of them a merge request goes to unless you say otherwise --
--- and it saves asking the project endpoint the same question.
---
--- One page of a hundred: past that a project has a branch list nobody
--- picks from, and the target of a merge request is one of the few at
--- the top of it.
function M.branches(root, cb)
  json({ "api", "projects/:fullpath/repository/branches?per_page=100" }, { cwd = root }, cb)
end

--- Every branch on the project, every page of them, for which are
--- protected (`protected.lua`): the `protected` and `default` flags
--- each carries. Paginated, unlike `M.branches`, because the protected
--- ones are wherever the alphabet puts them -- `release/2.1` is past
--- the first hundred in a project with a branch per ticket.
function M.protected_branches(root, cb)
  json(
    { "api", "--paginate", "projects/:fullpath/repository/branches?per_page=100" },
    { cwd = root },
    cb
  )
end

--- Every label the project has, for the ones a new merge request goes
--- out wearing.
---
--- The project's own, which is what GitLab will accept: a label typed
--- into `--label` that no project has is created by the create call
--- itself, silently, and a review queue full of one-off labels spelled
--- four ways is how that ends.
function M.labels(root, cb)
  json({ "api", "projects/:fullpath/labels?per_page=100" }, { cwd = root }, cb)
end

--- What CI last made of a branch.
---
--- For a merge request that does not exist yet, and so has no pipeline
--- of its own: the branch has run one already, against the same
--- commits, and "the build is red" is the answer that decides whether
--- this should go out at all. The newest, which is the one about the
--- commit you are looking at.
function M.branch_pipelines(root, ref, cb)
  json({
    "api",
    ("projects/:fullpath/pipelines?ref=%s&per_page=1"):format(vim.uri_encode(ref, "rfc2396")),
  }, { cwd = root }, cb)
end

--- Opens a merge request for the branch the repository is on.
---
--- `mr` is what the window collected: `title`, `body`, `target`,
--- `labels`, `reviewers` (usernames) and `draft`. Only the title is required -- everything else
--- left out is a question glab answers for itself, which for the target
--- branch is the project's default and for the rest is "none".
---
--- `glab mr create` rather than the API, which is the exception to what
--- every other call here does: the branch this should come from, the
--- branch it should go to, which remote either belongs to and whether
--- the source has been pushed at all are four things glab works out and
--- this plugin would have to ask for one call at a time. `--push` is
--- the fourth of them and `--yes` is what keeps the other three from
--- being asked at a prompt: every field it would otherwise ask about is
--- given, and a subprocess with no terminal is not a place to be asked
--- anything.
---
--- Answers with the new merge request's URL, which is what `mr create`
--- prints and the only thing it prints that is of any use.
function M.mr_create(root, mr, cb)
  local args = {
    "mr",
    "create",
    "--title",
    mr.title,
    "--description",
    mr.body or "",
    "--push",
    "--yes",
  }
  if mr.target and mr.target ~= "" then
    vim.list_extend(args, { "--target-branch", mr.target })
  end
  if mr.labels and #mr.labels > 0 then
    -- One flag, comma-separated: glab takes the flag repeated as well,
    -- and a single argument is one thing to read in the log.
    vim.list_extend(args, { "--label", table.concat(mr.labels, ",") })
  end
  if mr.reviewers and #mr.reviewers > 0 then
    vim.list_extend(args, { "--reviewer", table.concat(mr.reviewers, ",") })
  end
  if mr.draft then
    -- The flag rather than a `Draft:` in front of the title. The two
    -- make the same merge request -- GitLab reads the prefix off the
    -- title itself -- but only one of them leaves the title as the
    -- thing that was typed.
    table.insert(args, "--draft")
  end
  run(args, {
    cwd = root,
    -- This one spawns a git that talks to the remote, and a git that
    -- asks for a password at a terminal here is a git asking nobody:
    -- there is no terminal, and the call would sit there until the
    -- timeout ended it. Credential helpers still work; only the prompt
    -- that could not be answered is refused.
    env = { GIT_TERMINAL_PROMPT = "0" },
  }, function(ok, out, err)
    if not ok then
      cb(nil, M.reason(err ~= "" and err or out))
      return
    end
    cb((out .. "\n" .. err):match("https?://%S+/merge_requests/%d+") or vim.trim(out), nil)
  end)
end

--- One merge request, in full -- which is how the diff refs are got.
---
--- Through `api` rather than `mr view` because a comment's position has
--- to carry base_sha/start_sha/head_sha, and those three are the whole
--- reason for this call.
function M.mr_get(root, iid, cb)
  json(
    { "api", ("projects/:fullpath/merge_requests/%d"):format(iid) },
    { cwd = root },
    function(data, err)
      learn(root, data)
      if type(data) ~= "table" or type(data.labels) ~= "table" or #data.labels == 0 then
        cb(data, err)
        return
      end
      -- The merge request names its labels and says nothing of their
      -- colours; the project does. Asked only when there is a label to
      -- colour, and a forge that will not say leaves the names plain.
      M.labels(root, function(all)
        local details = {}
        for _, l in ipairs(type(all) == "table" and all or {}) do
          if l.name then
            details[l.name] = { color = l.color, text_color = l.text_color }
          end
        end
        data.label_details = details
        cb(data, err)
      end)
    end
  )
end

--- The commits a merge request carries -- its changelog.
---
--- Not `--paginate`: a hundred commits on one branch is already a
--- merge request nobody is going to review commit by commit, and a
--- picker that pauses to walk five pages to say so has answered the
--- wrong question.
function M.mr_commits(root, iid, cb)
  json(
    { "api", ("projects/:fullpath/merge_requests/%d/commits?per_page=100"):format(iid) },
    { cwd = root },
    cb
  )
end

--- Every discussion on the merge request, inline and overall.
---
--- Paginated because a long review is hundreds of notes and the default
--- page is twenty; a thread silently missing from the gutter is worse
--- than a slow fetch.
---
--- `root` is the repository's, or `M.elsewhere`'s answer for a merge
--- request of another project.
function M.discussions(root, iid, cb)
  local project_, opts = addressed(root)
  json({
    "api",
    "--paginate",
    ("projects/%s/%s/discussions?per_page=100"):format(project_, noteable(iid)),
  }, opts, cb)
end

--- Every push the merge request has had, oldest first: GitLab's
--- "versions", each the head the branch was at and when it got there.
---
--- What says which commit a comment was written against, because the
--- note's own `position` does not: GitLab moves a note's position
--- forward on every push it can trace the line through, head sha and
--- all, so what a note carries is the last push its line survived and
--- not the one its author was reading. The version current when the
--- note was written is; the API keeps no other record of it.
function M.versions(root, iid, cb)
  json({
    "api",
    "--paginate",
    ("projects/:fullpath/merge_requests/%d/versions?per_page=100"):format(iid),
  }, { cwd = root }, cb)
end

--- What the activity window needs besides the discussions: the label
--- and state events -- which GitLab keeps out of the notes -- and which
--- comments were rewritten, by whom and when.
---
--- Edits through GraphQL because REST cannot say: a note there has no
--- `last_edited_at`, and its `updated_at` also moves when the thread is
--- resolved and when a push carries its line forward. `lastEditedAt`
--- is no better -- it is `updatedAt` under another name, set on every
--- note -- but `lastEditedBy` is only there on one somebody rewrote.
---
--- And the description as each change left it, which is the half of
--- "changed the description" a system note does not say: GraphQL's
--- `descriptionVersion`, asked for on its own because a GitLab that
--- does not know the field refuses the whole query, and the edits
--- should not go with it. The last hundred changes of anything; a
--- description changed before those is said without what it became.
---
--- Four calls at once, answered as one table once all four are in;
--- a call that fails is that list empty, not the window refused.
--- `root` as `M.discussions` takes it.
function M.mr_activity(root, iid, cb)
  local project_, opts = addressed(root)
  local out, left = { labels = {}, states = {}, edits = {}, descriptions = {} }, 4
  local function done()
    left = left - 1
    if left == 0 then
      cb(out)
    end
  end
  for _, kind in ipairs({ "labels", "states" }) do
    json(
      {
        "api",
        "--paginate",
        ("projects/%s/merge_requests/%d/resource_%s_events?per_page=100"):format(
          project_,
          iid,
          kind == "labels" and "label" or "state"
        ),
      },
      opts,
      function(data)
        out[kind] = type(data) == "table" and data or {}
        done()
      end
    )
  end
  local function with_path(path)
    if not path then
      done()
      done()
      return
    end
    local versions = (
      '{ project(fullPath: "%s") { mergeRequest(iid: "%d") { notes(filter: ONLY_ACTIVITY, last: 100) '
      .. "{ nodes { id systemNoteMetadata { descriptionVersion { description } } } } } } }"
    ):format(path, iid)
    json({ "api", "graphql", "--raw-field", "query=" .. versions }, opts, function(data)
      local notes = vim.tbl_get(data or {}, "data", "project", "mergeRequest", "notes", "nodes")
      for _, note in ipairs(notes or {}) do
        local text = vim.tbl_get(note, "systemNoteMetadata", "descriptionVersion", "description")
        local id = tonumber(tostring(note.id or ""):match("(%d+)$"))
        if id and type(text) == "string" then
          out.descriptions[id] = text
        end
      end
      done()
    end)
    local query = (
      '{ project(fullPath: "%s") { mergeRequest(iid: "%d") { discussions { nodes { notes { nodes '
      .. "{ id lastEditedAt lastEditedBy { username } } } } } } } }"
    ):format(path, iid)
    json({ "api", "graphql", "--raw-field", "query=" .. query }, opts, function(data)
      local mr = vim.tbl_get(data or {}, "data", "project", "mergeRequest")
      for _, d in ipairs(vim.tbl_get(mr or {}, "discussions", "nodes") or {}) do
        for _, note in ipairs(vim.tbl_get(d, "notes", "nodes") or {}) do
          local by = vim.tbl_get(note, "lastEditedBy", "username")
          local id = tonumber(tostring(note.id or ""):match("(%d+)$"))
          if id and by then
            out.edits[id] = { at = note.lastEditedAt, by = by }
          end
        end
      end
      done()
    end)
  end
  if type(root) == "table" then
    with_path(root.path)
  else
    M.project_path(root, with_path)
  end
end

--- Who has approved the merge request, and how many more it needs.
---
--- Its own endpoint because approvals are their own resource: the
--- merge request payload says nothing about them on any GitLab
--- edition, and on the editions without approval rules this answers
--- with zero required and whoever has clicked the button.
function M.approvals(root, iid, cb)
  json(
    { "api", ("projects/:fullpath/merge_requests/%d/approvals"):format(iid) },
    { cwd = root },
    cb
  )
end

--- One commit of the project as GitLab's object, by any sha it will
--- take -- a short one too, which `git fetch` will not: a push note and
--- most comments name a commit by eight characters of it, and the
--- forge is what knows the other thirty-two.
function M.commit(root, sha, cb)
  json({ "api", ("projects/:fullpath/repository/commits/%s"):format(sha) }, { cwd = root }, cb)
end

--- The project this repository points at, as GitLab's own object.
local function project(root, cb)
  local known = projects[root]
  if known ~= nil then
    cb(known or nil)
    return
  end
  json({ "api", "projects/:fullpath" }, { cwd = root }, function(data, err)
    -- `false` rather than nil for "asked and got nowhere", so a forge
    -- that will not answer is not asked once per list.
    projects[root] = type(data) == "table" and data or false
    cb(projects[root] or nil, err)
  end)
end

function M.project_path(root, cb)
  project(root, function(data, err)
    cb(data and data.path_with_namespace or nil, err)
  end)
end

--- ...and its page, for a link to a line of it written with no merge
--- request open to read the page off.
function M.project_url(root, cb)
  project(root, function(data, err)
    cb(data and data.web_url or nil, err)
  end)
end

--- Whose token this is, as GitLab's `user` object.
---
--- Asked once per repository and kept. The one thing it is for is
--- telling your own reaction on a note from somebody else's, which is
--- the difference between a key that adds one and a key that toggles
--- it -- and a call per keypress to answer a question whose answer
--- cannot change is a call too many.
function M.me(root, cb)
  local known = whoami[root]
  if known ~= nil then
    cb(known or nil)
    return
  end
  json({ "api", "user" }, { cwd = root }, function(data, err)
    -- `false` for "asked and got nowhere", so a forge that will not say
    -- is not asked again on the next keypress.
    whoami[root] = (type(data) == "table" and data.username) and data or false
    cb(whoami[root] or nil, err)
  end)
end

--- Reacts to a note, and takes it back.
---
--- Two calls because GitLab has two: the name goes in as a query
--- parameter on the way in, and what comes back out is named by the id
--- of the reaction rather than by the emoji -- so taking one back means
--- reading that note's reactions first, which `M.review_facts` does for
--- the whole review but without the ids REST needs.
function M.award(root, iid, note_id, name, cb)
  json({
    "api",
    "--method",
    "POST",
    ("projects/:fullpath/%s/notes/%s/award_emoji?name=%s"):format(
      noteable(iid),
      note_id,
      vim.uri_encode(name)
    ),
  }, { cwd = root }, cb)
end

--- The reactions on one note, as REST tells them -- with the ids that
--- `M.unaward` needs and `M.review_facts` does not have.
function M.note_awards(root, iid, note_id, cb)
  json(
    { "api", ("projects/:fullpath/%s/notes/%s/award_emoji"):format(noteable(iid), note_id) },
    { cwd = root },
    cb
  )
end

function M.unaward(root, iid, note_id, award_id, cb)
  run({
    "api",
    "--method",
    "DELETE",
    ("projects/:fullpath/%s/notes/%s/award_emoji/%s"):format(noteable(iid), note_id, award_id),
  }, { cwd = root }, function(ok, out, err)
    cb(ok, vim.trim(err ~= "" and err or out))
  end)
end

--- Every job of a pipeline, in the order GitLab returns them -- which
--- is the order they were created, and so the order of the stages.
function M.pipeline_jobs(root, pipeline_id, cb)
  json(
    { "api", ("projects/:fullpath/pipelines/%s/jobs?per_page=100"):format(pipeline_id) },
    { cwd = root },
    cb
  )
end

--- One job as it stands now: what a log still being written asks to
--- learn whether it has stopped.
function M.job(root, job_id, cb)
  json({ "api", ("projects/:fullpath/jobs/%s"):format(job_id) }, { cwd = root }, cb)
end

--- What one job printed while it ran.
---
--- Not `json`: `/trace` answers with the log itself, as text, and the
--- decoder would refuse the first line of it. So this is the one call
--- here whose body is handed back as it arrived -- ANSI escapes,
--- section markers and all. `jobs.log_lines` is what makes it readable.
---
--- Whole rather than paginated, because a trace is not a list: GitLab
--- sends the last of a running job's output and all of a finished one's,
--- and there is no page after it.
function M.job_trace(root, job_id, cb)
  run(
    { "api", ("projects/:fullpath/jobs/%s/trace"):format(job_id) },
    { cwd = root },
    function(ok, out, err)
      if not ok then
        cb(nil, M.reason(err ~= "" and err or out))
        return
      end
      cb(out or "", nil)
    end
  )
end

--- The files a merge request touches, with their diffs.
---
--- Only ever asked for to count lines: GitLab sends no add/remove
--- totals anywhere in the merge request payload, and the diff is the
--- only place the numbers exist. Not paginated -- this is one call for
--- one merge request, made once when it opens.
---
--- `raw` asks for the diffs GitLab would otherwise leave out. A patch
--- past `diff_max_patch_bytes` -- 100KB unless an administrator moved
--- it, which a generated file or a fixture reaches easily -- arrives
--- with its `diff` empty, and nothing else in the entry says so on an
--- older forge. `access_raw_diffs` reads them out of Gitaly instead of
--- the stored, capped copy, whole. Asked for second and only when the
--- first answer had a hole in it: it is the largest thing this plugin
--- ever fetches, made larger.
function M.mr_changes(root, iid, cb, opts)
  local path = ("projects/:fullpath/merge_requests/%d/changes"):format(iid)
  if opts and opts.raw then
    path = path .. "?access_raw_diffs=true"
  end
  json({ "api", path }, { cwd = root }, cb)
end

--- Checks the merge request's source branch out locally.
---
--- glab does the work: it knows whether the branch is from a fork, and
--- fetches the right ref either way. Failure here is usually a dirty
--- working tree, so the stderr is worth showing verbatim.
function M.checkout(root, iid, cb)
  run({ "mr", "checkout", tostring(iid) }, { cwd = root }, function(ok, out, err)
    cb(ok, M.reason(err ~= "" and err or out))
  end)
end

--- POSTs a JSON body, given as a Lua table, to an API path.
---
--- Through `--input -` rather than a fistful of `--field` flags: a
--- comment's position is a nested object, and flattening it into
--- `position[new_line]=12` pairs is a second encoding to get wrong for
--- no gain when glab will take the body whole on stdin.
---
--- The Content-Type has to be said out loud. glab sets one when it
--- builds the body itself out of `--field`, and sets none when the body
--- arrives on stdin -- so the request goes out with an empty
--- content-type and GitLab answers `415 The provided content-type '' is
--- not supported.` rather than anything that names the real problem.
local function send(method, root, path, body, cb, opts)
  local args = { "api", "--method", method }
  local run_opts = vim.tbl_extend("force", { cwd = root }, opts or {})
  if body then
    vim.list_extend(args, { "--header", "Content-Type: application/json", "--input", "-" })
    run_opts.stdin = vim.json.encode(body)
    -- ...and the position on its own, for the log: the one part of the
    -- body the forge can refuse without naming what it refused.
    run_opts.position = body.position
  end
  table.insert(args, path)
  json(args, run_opts, cb)
end

local function post(root, path, body, cb, opts)
  send("POST", root, path, body, cb, opts)
end

-- The first GitLab whose API takes the line numbers inside a
-- `line_range`.
--
-- Up to 18.5 it declares the `old_line` and `new_line` of a range as
-- strings, coerces the integers a client sends into them, and then
-- validates the position it built against its own schema, which says
-- those two are integers. So every multi-line comment is refused, with
-- `position: ["must be a valid json schema"]` and nothing about which
-- field. 18.6 declares them integers and takes them.
local RANGE_NUMBERS = { 18, 6 }

-- `forge_version` is what it said it is, `{major, minor}` or false for
-- one that would not say; `trims_ranges` is whether it has turned out
-- to refuse the numbers anyway, which is what is believed over the
-- version -- a self-managed instance can be a patched one, and the
-- string it reports says nothing about what its administrator
-- backported. Both are declared at the top of the file, with the
-- credentials they are reset alongside.

--- `position` with the line numbers taken out of the two ends of its
--- `line_range`, or nil where there is no range to trim or nothing left
--- to name the lines with.
---
--- The workaround for a bug in GitLab's own API. It declares the
--- `old_line` and `new_line` of a `line_range` as strings, coerces the
--- integers a client sends into them, and then validates the position
--- it built against a schema that says those two are integers -- so
--- every multi-line comment is refused, with `position: ["must be a
--- valid json schema"]` and nothing about which field. Fixed upstream
--- after 18.4; every release before that has it.
---
--- Left out, the same comment is accepted: the `line_code` on each end
--- names the line, and it is the anchor. What is lost is the "lines 19
--- to 21" label on the page, which GitLab reads out of the two numbers
--- and does not derive from the codes -- so this is the second thing
--- tried and never the first.
local function trimmed(position)
  local range = type(position) == "table" and position.line_range
  if type(range) ~= "table" then
    return nil
  end
  local out = vim.deepcopy(position)
  for _, edge in ipairs({ "start", "end" }) do
    local side = out.line_range[edge]
    if type(side) ~= "table" or not side.line_code then
      -- A range end with no line code names no line once its numbers
      -- are gone, and a comment anchored to nothing is worse than one
      -- the forge refused.
      return nil
    end
    side.old_line, side.new_line = nil, nil
  end
  return out
end

--- Whether a failure was the forge refusing a position it built itself.
--- The message names the field and nothing else in GitLab says it.
local function is_schema_failure(text)
  return text ~= nil and text:match("must be a valid json schema") ~= nil
end

--- Whether a failure was the forge falling over rather than saying no:
--- a 5xx, which is the one answer that says nothing about whether the
--- request was carried out.
function M.is_server_error(text)
  text = tostring(text or "")
  return text:match("%f[%d]5%d%d%f[%D]") ~= nil
    or text:match("[Ii]nternal [Ss]erver [Ee]rror") ~= nil
end

--- What the forge says it is, as `{major, minor}` -- or false, for one
--- that would not say.
---
--- Asked once and kept, like the host and the token: it is a fact about
--- the instance rather than about the call, and every comment written
--- after the first would otherwise ask again. Asked at all only where
--- the answer changes what is sent, so a session that writes no
--- multi-line comment never makes the call.
local function version(root, cb)
  if forge_version ~= nil then
    cb(forge_version)
    return
  end
  json({ "api", "version" }, { cwd = root }, function(data)
    local said = type(data) == "table" and data.version or nil
    local major, minor = tostring(said or ""):match("^(%d+)%.(%d+)")
    -- False and not nil for a forge that would not answer: nil is "not
    -- asked yet", and asking again on every comment is a round trip for
    -- a question already answered with a shrug.
    forge_version = major and { tonumber(major), tonumber(minor) } or false
    forge_ee = type(data) == "table" and data.enterprise == true
    cb(forge_version)
  end)
end

--- A GraphQL pipeline as the REST one it stands in for: the number
--- rather than the global id, and the status in the lower case every
--- REST payload spells it in. `path` is the page's, without the host,
--- which is the caller's to put in front.
local function rest_pipeline(p)
  if type(p) ~= "table" then
    return nil
  end
  return {
    id = tonumber(tostring(p.id or ""):match("(%d+)$")),
    iid = tonumber(p.iid),
    status = type(p.status) == "string" and p.status:lower() or nil,
    path = p.path,
  }
end

--- GraphQL's approvals as the REST approvals endpoint's payload, which
--- is the shape everything that draws one reads. `me` is whose token
--- this is: REST says outright whether you have approved, GraphQL only
--- who has.
local function rest_approvals(node, me)
  local by, mine = {}, false
  for _, user in ipairs(vim.tbl_get(node, "approvedBy", "nodes") or {}) do
    table.insert(by, { user = { username = user.username, name = user.name } })
    mine = mine or (me ~= nil and user.username == me)
  end
  return {
    approved = node.approved,
    approved_by = by,
    user_has_approved = mine,
    user_can_approve = vim.tbl_get(node, "userPermissions", "canApprove"),
    approvals_required = node.approvalsRequired,
    approvals_left = node.approvalsLeft,
  }
end

--- The GraphQL fields `rest_approvals` reads. A function, because
--- which they are depends on the edition, which is not known until
--- `version` has been asked: the counts are the paid edition's alone,
--- the free one has no `approvalsRequired` in its schema, and a query
--- that names a field the schema lacks is refused whole.
local function approval_fields()
  return "approved approvedBy { nodes { username name } } userPermissions { canApprove }"
    .. (forge_ee and " approvalsRequired approvalsLeft" or "")
end

--- What a row of the queue says that `mr list` does not send, for a
--- page of rows in one call: how much each changes, what CI made of
--- it, and how far its approvals have got.
---
--- One GraphQL request where REST wants three per row -- no line
--- totals anywhere, a pipeline per merge request, approvals per merge
--- request -- so a queue of thirty was ninety processes, each starting,
--- authenticating and opening a connection of its own. `want` says
--- which of the three: `{ stats, ci, approvals }`.
---
--- The approval counts are the paid edition's alone. The free one has
--- no `approvalsRequired` in its schema, and a query that asks for a
--- field that is not there is refused whole; so the forge is asked what
--- it is first -- once per session, and kept -- and they are asked for
--- only where they exist, as they are only sent over REST there too.
---
--- `cb({ [iid] = { stats, pipeline, approvals } })`, a key missing
--- where it was not asked for and `pipeline = false` for a merge
--- request never built; or `cb(nil, err)` for a forge whose GraphQL
--- would not answer, whose rows keep their columns empty.
function M.row_facts(root, iids, want, cb)
  if #iids == 0 then
    cb({})
    return
  end
  M.project_path(root, function(path)
    if not path then
      cb(nil, "could not read the project's path")
      return
    end
    local function ask()
      local quoted, fields = {}, { "iid" }
      for _, iid in ipairs(iids) do
        table.insert(quoted, ('"%d"'):format(iid))
      end
      if want.stats then
        table.insert(fields, "diffStatsSummary { additions deletions fileCount }")
      end
      if want.ci then
        table.insert(fields, "headPipeline { id iid status path }")
      end
      if want.approvals then
        table.insert(fields, approval_fields())
      end
      local query = ('{ %sproject(fullPath: "%s") { mergeRequests(iids: [%s]) { nodes { %s } } } }'):format(
        want.approvals and "currentUser { username } " or "",
        path,
        table.concat(quoted, ", "),
        table.concat(fields, " ")
      )
      -- `--raw-field`, not `--field`: the query starts with a brace, and
      -- --field parses anything starting with one as JSON.
      json(
        { "api", "graphql", "--raw-field", "query=" .. query },
        { cwd = root },
        function(data, err)
          local nodes = vim.tbl_get(data or {}, "data", "project", "mergeRequests", "nodes")
          if type(nodes) ~= "table" then
            cb(nil, err or "the forge answered without any merge requests in it")
            return
          end
          local me = vim.tbl_get(data, "data", "currentUser", "username")
          local out = {}
          for _, node in ipairs(nodes) do
            local row = {}
            local summary = node.diffStatsSummary
            if want.stats and summary then
              row.stats = {
                added = summary.additions or 0,
                removed = summary.deletions or 0,
                files = summary.fileCount or 0,
              }
            end
            if want.ci then
              row.pipeline = rest_pipeline(node.headPipeline) or false
            end
            if want.approvals then
              row.approvals = rest_approvals(node, me)
            end
            out[tonumber(node.iid)] = row
          end
          cb(out)
        end
      )
    end
    if want.approvals then
      version(root, ask)
    else
      ask()
    end
  end)
end

--- What a review needs besides its discussions, in one GraphQL call:
--- every reaction on every note, how far the approvals have got, and
--- whose token this is. `want` is `{ reactions, approvals }`.
---
--- Reactions because REST publishes them one note at a time --
--- `/notes/:id/award_emoji` -- so the REST answer to "what has been
--- reacted to in this review" is one request per comment, forty
--- subprocesses to draw a row of thumbs. The approvals and the user,
--- because they were two more processes on every open for what this
--- request carries for nothing.
---
--- A hundred discussions and a hundred notes in each, which is the page
--- GraphQL gives without being asked and more than a merge request
--- anybody is reviewing in an editor has. Past that the reactions on
--- the tail of the thread are missing, which is a row of pictures
--- missing and not a comment missing.
---
--- `cb({ me, reactions, approvals })` -- `reactions` as
--- `{ [note_id] = { { name, user }, ... } }`, `approvals` in the REST
--- endpoint's shape -- or `cb(nil)` for a forge whose GraphQL would not
--- answer: too old for a field, a token without `read_api`, GraphQL
--- turned off. Quietly, because none of those is a reason to put an
--- error on the screen after every refresh; the caller asks REST for
--- what it cannot do without.
function M.review_facts(root, iid, want, cb)
  M.project_path(root, function(path)
    if not path then
      cb(nil)
      return
    end
    local function ask()
      local fields = {}
      if want.approvals then
        table.insert(fields, approval_fields())
      end
      if want.reactions then
        table.insert(
          fields,
          "discussions { nodes { notes { nodes { id awardEmoji { nodes { name user { username } } } } } } }"
        )
      end
      local query = ('{ currentUser { username } project(fullPath: "%s") { mergeRequest(iid: "%d") { %s } } }'):format(
        path,
        iid,
        #fields > 0 and table.concat(fields, " ") or "iid"
      )
      json({ "api", "graphql", "--raw-field", "query=" .. query }, { cwd = root }, function(data)
        local mr = vim.tbl_get(data or {}, "data", "project", "mergeRequest")
        if type(mr) ~= "table" then
          cb(nil)
          return
        end
        local me = vim.tbl_get(data, "data", "currentUser", "username")
        local out = { me = me }
        if want.approvals then
          out.approvals = rest_approvals(mr, me)
        end
        if want.reactions then
          out.reactions = {}
          for _, discussion in ipairs(vim.tbl_get(mr, "discussions", "nodes") or {}) do
            for _, note in ipairs(vim.tbl_get(discussion, "notes", "nodes") or {}) do
              -- GraphQL names a note `gid://gitlab/DiscussionNote/1234`;
              -- everything else in this plugin knows it as 1234.
              local id = tonumber(tostring(note.id or ""):match("(%d+)$"))
              local given = vim.tbl_get(note, "awardEmoji", "nodes") or {}
              if id and #given > 0 then
                local list = {}
                for _, award in ipairs(given) do
                  table.insert(list, {
                    name = award.name,
                    user = vim.tbl_get(award, "user", "username"),
                  })
                end
                out.reactions[id] = list
              end
            end
          end
        end
        cb(out)
      end)
    end
    if want.approvals then
      version(root, ask)
    else
      ask()
    end
  end)
end

--- Whether `v` is older than `want`, and false for a version nobody
--- could read -- an unknown forge is treated as a current one, because
--- the payload that is right everywhere else is the one to try.
local function older(v, want)
  if type(v) ~= "table" then
    return false
  end
  return v[1] < want[1] or (v[1] == want[1] and v[2] < want[2])
end

--- `position` with no `line_range` at all: a comment on the line it
--- is anchored to, and nothing about the ones above it. Nil where
--- there was no range to lose.
---
--- The last resort, for a range whose ends carry no line code -- a
--- file whose diff never arrived -- on a forge that will not take
--- the numbers. Nothing anchors that range once the numbers are gone,
--- and what is left to choose between is a comment on one line and
--- no comment: GitLab shows the reviewer's paragraph on line 35
--- rather than on "lines 34 to 35", which is the lesser loss by a
--- long way.
local function unranged(position)
  if type(position) ~= "table" or position.line_range == nil then
    return nil
  end
  local out = vim.deepcopy(position)
  out.line_range = nil
  return out
end

--- POSTs (or PUTs) a note carrying a `position`.
---
--- Two ways of not being refused by a GitLab older than 18.6, and they
--- are not the same thing. The version is asked first, so an instance
--- known to be too old is never sent a payload it is known to refuse --
--- which is also what lets `:checkhealth` say so in advance. The retry
--- is for the rest: a forge that would not say what it is, and one that
--- says 18.6 and refuses anyway, which a patched self-managed instance
--- can.
---
--- The retry is safe. What failed was a validation, so there is no
--- half-written comment on the other side for a second attempt to
--- duplicate.
local function with_position(method, root, path, body, cb)
  version(root, function(v)
    if trims_ranges or older(v, RANGE_NUMBERS) then
      body.position = trimmed(body.position) or body.position
    end
    send(method, root, path, body, function(data, err)
      if data or not is_schema_failure(err) then
        cb(data, err)
        return
      end
      local without = trimmed(body.position)
      if without then
        log.note("position refused: sending it again without the line numbers in its range")
        trims_ranges = true
      else
        without = unranged(body.position)
        if not without then
          cb(data, err)
          return
        end
        log.note(
          "position refused and its range has no line codes: sending it on its last line alone"
        )
      end
      body.position = without
      send(method, root, path, body, cb)
    end)
  end)
end

--- A new thread anchored to a line of a file in the diff.
---
--- `position` is GitLab's, verbatim: the three shas that identify the
--- diff, the path on each side, and a line on one side. See
--- `nemeton.position`, which is where one gets built out of a buffer and
--- a cursor.
---
--- `commit` is for a comment on one commit of the merge request: its sha,
--- `position` then being in that commit's own diff. Without it GitLab
--- takes the position all the same and files the thread under an old
--- version of the merge request, saying nothing of the commit.
function M.create_discussion(root, iid, body, position, cb, commit)
  with_position(
    "POST",
    root,
    ("projects/:fullpath/%s/discussions"):format(noteable(iid)),
    { body = body, position = position, commit_id = commit },
    cb
  )
end

--- A note added to an existing thread. The position is the thread's
--- already, so a reply carries nothing but its text.
function M.reply(root, iid, discussion_id, body, cb)
  post(
    root,
    ("projects/:fullpath/%s/discussions/%s/notes"):format(noteable(iid), discussion_id),
    { body = body },
    cb
  )
end

--- An overall comment -- one with no position, which is what the MR page
--- shows at the bottom rather than against a line.
function M.create_note(root, iid, body, cb)
  post(root, ("projects/:fullpath/%s/notes"):format(noteable(iid)), { body = body }, cb)
end

--- Rewrites a note that is already posted.
---
--- The plain notes endpoint rather than the discussion one: a note in a
--- thread is a note on the merge request, and this way a line comment
--- and an overall comment are edited by the same call. GitLab refuses a
--- note that is not yours with a 403, which is passed through -- there
--- is no way to ask it beforehand whether you may.
function M.update_note(root, iid, note_id, body, cb)
  send(
    "PUT",
    root,
    ("projects/:fullpath/%s/notes/%s"):format(noteable(iid), note_id),
    { body = body },
    cb
  )
end

--- The comments you have written and not sent.
---
--- Only ever your own: GitLab shows a draft note to nobody but its
--- author, which is what makes the whole feature safe to use in the
--- middle of a review. `root` may be a project of `M.elsewhere`.
function M.draft_notes(root, iid, cb)
  local project_, opts = addressed(root)
  json({
    "api",
    "--paginate",
    ("projects/%s/merge_requests/%d/draft_notes?per_page=100"):format(project_, iid),
  }, opts, cb)
end

--- Writes one: against a line, against a thread already there, or
--- against the merge request as a whole. `commit` as it is for
--- `M.create_discussion`; GitLab keeps it through a rewrite and a publish.
function M.create_draft(root, iid, body, position, discussion_id, cb, commit)
  with_position("POST", root, ("projects/:fullpath/merge_requests/%d/draft_notes"):format(iid), {
    note = body,
    position = position,
    in_reply_to_discussion_id = discussion_id,
    commit_id = commit,
  }, cb)
end

--- Rewrites one that has not been sent.
---
--- The position goes back with the text. GitLab writes the update's
--- position over the one the draft has, and an absent one is a null: a
--- body-only PUT leaves the comment anchored to nothing, which is a
--- comment on the merge request as a whole. An unsent reply has no
--- position to send -- it hangs off the discussion it answers.
function M.update_draft(root, iid, draft_id, body, position, cb)
  with_position(
    "PUT",
    root,
    ("projects/:fullpath/merge_requests/%d/draft_notes/%s"):format(iid, draft_id),
    { note = body, position = position },
    cb
  )
end

--- Throws one away.
function M.delete_draft(root, iid, draft_id, cb)
  run({
    "api",
    "--method",
    "DELETE",
    ("projects/:fullpath/merge_requests/%d/draft_notes/%s"):format(iid, draft_id),
  }, { cwd = root }, function(ok, out, err)
    cb(ok, vim.trim(err ~= "" and err or out))
  end)
end

--- Sends all of them at once -- which is what submitting a review is.
---
--- Answers 204 and an empty body, like a delete, so it goes through
--- `run` rather than through the JSON helper.
function M.publish_drafts(root, iid, cb)
  run({
    "api",
    "--method",
    "POST",
    ("projects/:fullpath/merge_requests/%d/draft_notes/bulk_publish"):format(iid),
  }, { cwd = root }, function(ok, out, err)
    cb(ok, vim.trim(err ~= "" and err or out))
  end)
end

--- Deletes a note.
---
--- Through `run` rather than the JSON helper: GitLab answers a delete
--- with 204 and an empty body, and "glab returned nothing" is this
--- plugin's phrase for a call that failed.
function M.delete_note(root, iid, note_id, cb)
  run({
    "api",
    "--method",
    "DELETE",
    ("projects/:fullpath/%s/notes/%s"):format(noteable(iid), note_id),
  }, { cwd = root }, function(ok, out, err)
    cb(ok, vim.trim(err ~= "" and err or out))
  end)
end

--- Approves the merge request, or takes an approval back.
---
--- No body: both are bare POSTs, and GitLab answers with the approvals
--- payload, which is the same shape `M.approvals` returns and is used
--- to redraw without a second call.
---
--- `no_prompt`, because approving one you have already approved comes
--- back as a 401 -- which is what this plugin otherwise reads as an
--- expired token.
function M.approve(root, iid, approved, cb)
  post(
    root,
    ("projects/:fullpath/merge_requests/%d/%s"):format(iid, approved and "approve" or "unapprove"),
    nil,
    cb,
    { no_prompt = true }
  )
end

--- Closes the merge request, or opens it again: `event` is GitLab's
--- `state_event`, "close" or "reopen". Answers with the merge request
--- as it now stands.
function M.set_state(root, iid, event, cb)
  send(
    "PUT",
    root,
    ("projects/:fullpath/merge_requests/%d"):format(iid),
    { state_event = event },
    cb
  )
end

--- Changes what the merge request says about itself: `fields` is the
--- PUT body, any of title, description, target_branch, labels and
--- reviewer_ids, and only what was changed. Answers with the merge
--- request as it now stands.
function M.mr_update(root, iid, fields, cb)
  send("PUT", root, ("projects/:fullpath/merge_requests/%d"):format(iid), fields, cb)
end

--- Merges it once its pipeline succeeds -- at once, where it already
--- has, or has none to wait for.
---
--- `sha` is the head that was reviewed: a branch pushed to since is
--- refused by the forge rather than merged with commits nobody read.
--- Both spellings of the flag, because GitLab has both: `auto_merge`
--- since 17.11, and `merge_when_pipeline_succeeds` before it and still
--- honoured after; an older forge drops the one it does not know.
function M.merge(root, iid, sha, cb)
  send("PUT", root, ("projects/:fullpath/merge_requests/%d/merge"):format(iid), {
    sha = sha,
    auto_merge = true,
    merge_when_pipeline_succeeds = true,
  }, cb)
end

--- Takes back a merge waiting on its pipeline.
function M.cancel_merge(root, iid, cb)
  post(
    root,
    ("projects/:fullpath/merge_requests/%d/cancel_merge_when_pipeline_succeeds"):format(iid),
    nil,
    cb
  )
end

--- Runs a job again. Answers with the new job, which is a job of the
--- same pipeline.
function M.retry_job(root, job_id, cb)
  post(root, ("projects/:fullpath/jobs/%s/retry"):format(job_id), nil, cb)
end

--- Marks a thread resolved, or puts it back.
function M.resolve(root, iid, discussion_id, resolved, cb)
  json({
    "api",
    "--method",
    "PUT",
    "--field",
    "resolved=" .. tostring(resolved),
    ("projects/:fullpath/merge_requests/%d/discussions/%s"):format(iid, discussion_id),
  }, { cwd = root }, cb)
end

------------------------------------------------------------------ issues

-- What an issue is kept as, asked of GraphQL because REST cannot say it
-- in one call: the fields, and the comments under them, for a page of
-- issues at once. Comments only (`ONLY_COMMENTS`): a system note --
-- "added ~bug", "mentioned in !7" -- is the forge's diary rather than
-- anything anybody said, and a search that matched on one would be a
-- search of the diary.
--
-- A hundred comments an issue, which with the fields the forge scores
-- at about half its complexity ceiling (148 of 300, on 19.3): an issue
-- with more than that says so (`hasNextPage`) and the rest are asked
-- for on their own (`M.issue_notes`).
local NOTE_FIELDS = "pageInfo { hasNextPage endCursor }"
  .. " nodes { id body createdAt updatedAt author { username name } }"
local ISSUE_NOTES = "notes(first: 100, filter: ONLY_COMMENTS) { " .. NOTE_FIELDS .. " }"
local ISSUE_FIELDS = "iid title description state webUrl createdAt updatedAt closedAt confidential"
  .. " userNotesCount upvotes downvotes author { username name }"
  .. " assignees { nodes { username name } } labels { nodes { title color textColor } } "
  .. ISSUE_NOTES

--- A GraphQL string literal. JSON's is the same grammar.
local function literal(text)
  return vim.json.encode(tostring(text))
end

--- Asks GraphQL `query` about the project of `root`, and hands `cb` the
--- project's half of the answer -- or nil and why.
local function about_project(root, query, cb)
  M.project_path(root, function(path, err)
    if not path then
      cb(nil, err or "no project")
      return
    end
    json(
      { "api", "graphql", "--raw-field", "query=" .. query:format(literal(path)) },
      { cwd = root },
      function(data, why)
        local got = vim.tbl_get(data or {}, "data", "project")
        if type(got) ~= "table" then
          local said = vim.tbl_get(data or {}, "errors", 1, "message")
          cb(nil, said or why or "the forge did not say")
          return
        end
        cb(got, nil)
      end
    )
  end)
end

--- One page of the project's issues, every state, oldest change first:
--- `opts.updated_after` for the ones changed since the last time
--- (`updatedAfter`, which is the issue's own fields and nothing said
--- under it -- see `nemeton.issues`), `opts.iids` for the ones asked for
--- by number, `opts.after` for the page past the last one.
---
--- Oldest change first, so that a sync broken off halfway has kept a
--- prefix of the answer and can go on from the last issue it kept.
---
--- `cb(connection)` -- `{ count, pageInfo, nodes }` as the forge wrote
--- them -- or `cb(nil, why)`.
function M.issue_page(root, opts, cb)
  local args = { "first: " .. tostring(opts.first or 50), "sort: UPDATED_ASC" }
  if opts.after then
    table.insert(args, "after: " .. literal(opts.after))
  end
  if opts.updated_after then
    table.insert(args, "updatedAfter: " .. literal(opts.updated_after))
  end
  if opts.iids then
    local quoted = vim.tbl_map(literal, opts.iids)
    table.insert(args, ("iids: [%s]"):format(table.concat(quoted, ", ")))
  end
  local query = "{ project(fullPath: %s) { issues("
    .. table.concat(args, ", ")
    .. ") { count pageInfo { endCursor hasNextPage } nodes { "
    .. ISSUE_FIELDS
    .. " } } } }"
  about_project(root, query, function(got, err)
    cb(got and got.issues or nil, err)
  end)
end

--- The comments of one issue past the first hundred, a page at a time.
--- `cb(connection)` or `cb(nil, why)`.
function M.issue_notes(root, iid, after, cb)
  local query = ("{ project(fullPath: %%s) { issue(iid: %s) {"):format(literal(iid))
    .. (" notes(first: 100, after: %s, filter: ONLY_COMMENTS) { "):format(literal(after))
    .. NOTE_FIELDS
    .. " } } } }"
  about_project(root, query, function(got, err)
    cb(vim.tbl_get(got or {}, "issue", "notes"), err)
  end)
end

--- What the weekly sweep compares the cache against: every issue's
--- number, and the id and last change of every comment on it -- no
--- bodies, which is what makes it cheap enough to ask of all of them.
--- See `nemeton.issues`.
function M.issue_sweep(root, after, cb)
  local query = "{ project(fullPath: %s) { issues(first: 100"
    .. (after and (", after: " .. literal(after)) or "")
    .. ") { pageInfo { endCursor hasNextPage } nodes { iid userNotesCount"
    .. " notes(first: 100, filter: ONLY_COMMENTS) { nodes { id updatedAt } } } } } }"
  about_project(root, query, function(got, err)
    cb(got and got.issues or nil, err)
  end)
end

--- The comments written on the project since `since` (a date, which is
--- the finest the endpoint takes), a page at a time.
---
--- The one way to hear that an issue has been commented on: a comment
--- does not touch the issue's `updated_at`, and neither does anything
--- else that is not the issue's own fields. Each event names the issue
--- it was on. An edit of a comment is not an event; the sweep is what
--- finds those.
function M.note_events(root, since, page, cb)
  json({
    "api",
    ("projects/:fullpath/events?target_type=note&after=%s&per_page=100&page=%d"):format(
      since,
      page or 1
    ),
  }, { cwd = root }, cb)
end

--- One issue, as REST has it: what the issue window is drawn from, asked
--- again every time it opens, since the cache is a copy for searching.
---
--- With the labels' details, which is their colours: the window draws a
--- label the way the forge does, and a name alone is a label in
--- whatever colour this plugin guessed.
function M.issue_get(root, iid, cb)
  json({
    "api",
    ("projects/:fullpath/issues/%d?with_labels_details=true"):format(iid),
  }, { cwd = root }, cb)
end

--- Issue or merge request `iid` (`kind` "issue" or "mr"), for what a
--- `#12` or `!7` in a comment is called: of the project in `root`'s
--- checkout, or of `path`, a project's, where the reference named one.
function M.titled(root, path, kind, iid, cb)
  local where = path and vim.uri_encode(path, "rfc2396") or ":fullpath"
  local page = kind == "issue" and "issues" or "merge_requests"
  json({ "api", ("projects/%s/%s/%d"):format(where, page, iid) }, { cwd = root }, cb)
end

--- The merge requests that say they close the issue or mention it, for
--- the line of the window that says what is being done about it.
function M.issue_related(root, iid, cb)
  json(
    { "api", ("projects/:fullpath/issues/%d/related_merge_requests"):format(iid) },
    { cwd = root },
    cb
  )
end

--- The reactions on each comment of an issue, and whose token this is
--- -- what `M.review_facts` is for a merge request, and as quiet:
--- `cb(nil)` for a forge whose GraphQL would not answer, and the issue
--- is drawn without pictures.
---
--- `{ me, reactions = { [note_id] = { { name, user }, ... } } }`. The
--- ones on the issue itself are not here: GraphQL's `Issue` has none
--- (they moved to a widget of work items), so they are REST's
--- (`M.issue_awards`).
function M.issue_facts(root, iid, cb)
  local awarded = "awardEmoji { nodes { name user { username } } }"
  local query = ("{ currentUser { username } project(fullPath: %%s) { issue(iid: %s) { "):format(
    literal(iid)
  ) .. "notes(filter: ONLY_COMMENTS) { nodes { id " .. awarded .. " } } } } }"
  M.project_path(root, function(path)
    if not path then
      cb(nil)
      return
    end
    json(
      { "api", "graphql", "--raw-field", "query=" .. query:format(literal(path)) },
      { cwd = root },
      function(data)
        local issue = vim.tbl_get(data or {}, "data", "project", "issue")
        if type(issue) ~= "table" then
          cb(nil)
          return
        end
        local function awards(of)
          local list = {}
          for _, award in ipairs(vim.tbl_get(of, "awardEmoji", "nodes") or {}) do
            table.insert(list, { name = award.name, user = vim.tbl_get(award, "user", "username") })
          end
          return list
        end
        local out = {
          me = vim.tbl_get(data, "data", "currentUser", "username"),
          reactions = {},
        }
        for _, note in ipairs(vim.tbl_get(issue, "notes", "nodes") or {}) do
          local id = tonumber(tostring(note.id or ""):match("(%d+)$"))
          local given = awards(note)
          if id and #given > 0 then
            out.reactions[id] = given
          end
        end
        cb(out)
      end
    )
  end)
end

--- The reactions on the issue itself, with the ids taking one back
--- needs.
function M.issue_awards(root, iid, cb)
  json({ "api", ("projects/:fullpath/issues/%d/award_emoji"):format(iid) }, { cwd = root }, cb)
end

--- Files one. `fields` is the API's own: `title`, `description`,
--- `labels` (a list, sent as the comma-separated string the API takes)
--- and `assignee_ids`. Answers with the issue that was made.
function M.issue_create(root, fields, cb)
  local body = vim.deepcopy(fields)
  if type(body.labels) == "table" then
    body.labels = table.concat(body.labels, ",")
  end
  post(root, "projects/:fullpath/issues", body, cb)
end

--- Changes one: the same fields, and `state_event` -- "close" or
--- "reopen". Answers with the issue as it now stands.
function M.issue_update(root, iid, fields, cb)
  local body = vim.deepcopy(fields)
  if type(body.labels) == "table" then
    body.labels = table.concat(body.labels, ",")
  end
  send("PUT", root, ("projects/:fullpath/issues/%d"):format(iid), body, cb)
end

--- The project itself, as GitLab's own object: its page, and the
--- default branch a link written on an issue is measured against.
function M.project(root, cb)
  project(root, cb)
end

--- `glab.backup_host`, or nil.
function M.backup_host()
  return value(config.glab.backup_host)
end

--- The forge to ask where there is no repository to say which:
--- `glab.backup_host`, else `glab.host`, else the host glab itself
--- would ask there -- its own `host` setting (`glab config set host`),
--- which is the one an `api` call outside a repository goes to anyway.
--- Asked by name rather than left to glab so that the window can say
--- which forge it is listing, and so that the token configured for
--- another is not sent to it. `cb(host)`, or `cb(nil)`.
function M.home_host(cb)
  local host = M.backup_host() or value(config.glab.host)
  if host then
    cb(host)
    return
  end
  if default_host then
    cb(default_host ~= "" and default_host or nil)
    return
  end
  local t = config.glab.timeout
  spawn({ "config", "get", "host" }, {
    cwd = vim.fn.fnamemodify("/", ":p"),
    timeout = type(t) == "table" and t[#t] or t,
  }, function(ok, out)
    -- glab prints its update nag and telemetry complaints on stderr;
    -- the value is the first line of stdout and nothing else.
    local first = ok and vim.trim(vim.split(out, "\n")[1] or "") or ""
    default_host = first:match("^%S+$") or ""
    cb(default_host ~= "" and default_host or nil)
  end)
end

--- Your to-do list on the forge: what is pending, newest first.
---
--- The user's and not the project's, so there is no `:fullpath` in it:
--- `where` (`at` above) only says which forge to ask. One page of a
--- hundred: a list longer than that is a backlog, and the window says
--- so rather than walking it.
function M.todos(where, cb)
  json({ "api", "todos?state=pending&per_page=100" }, at(where), cb)
end

--- Marks to-do `id` done. The forge answers with the to-do as it now
--- stands.
function M.todo_done(where, id, cb)
  json({ "api", "--method", "POST", ("todos/%d/mark_as_done"):format(id) }, at(where), cb)
end

--- The merge requests of the whole forge assigned to you, in `state`.
--- Like the to-do list, the user's rather than a project's.
function M.assigned_mrs(where, state, cb)
  json(
    { "api", ("merge_requests?scope=assigned_to_me&state=%s&per_page=100"):format(state) },
    at(where),
    cb
  )
end

--- ...and the ones you are asked to review.
---
--- By your name rather than by `scope=reviews_for_me`, which is the
--- same question in one call but only from GitLab 17: a 16 answers it
--- with `400 scope does not have a valid value`. `reviewer_username`
--- has been there since 13.8, and needs `scope=all` beside it, since
--- the default scope is what you created.
function M.review_mrs(where, state, cb)
  local function asked(who, err)
    if not who then
      cb(nil, err or "could not tell whose token this is")
      return
    end
    json({
      "api",
      ("merge_requests?scope=all&reviewer_username=%s&state=%s&per_page=100"):format(
        vim.uri_encode(who.username, "rfc3986"),
        state
      ),
    }, at(where), cb)
  end
  if where.root then
    M.me(where.root, asked)
    return
  end
  -- A named host is not a repository `M.me` can key on; asked here,
  -- and kept under the host's name.
  local key = "host:" .. where.host
  if whoami[key] ~= nil then
    asked(whoami[key] or nil)
    return
  end
  json({ "api", "user" }, at(where), function(data, err)
    whoami[key] = (type(data) == "table" and data.username) and data or false
    asked(whoami[key] or nil, err)
  end)
end

--- The to-dos about merge requests, pending or done. Done ones too,
--- because what this is asked for is who has said your name, and
--- marking that to-do done did not unsay it.
function M.mr_todos(where, state, cb)
  json({ "api", ("todos?type=MergeRequest&state=%s&per_page=100"):format(state) }, at(where), cb)
end

--- One page of the comments you have written, newest first, as events:
--- the only record the API keeps of where you have commented, since no
--- list of merge requests can be narrowed to the ones you spoke on.
--- Not narrowed by `target_type` either: that matches the class name,
--- and a comment on a line of a diff is a `DiffNote`, not a `Note`.
function M.comment_events(where, page, cb)
  json({ "api", ("events?action=commented&per_page=100&page=%d"):format(page) }, at(where), cb)
end

--- What your part in each of the merge requests `ids` (forge-wide ids,
--- any project) has come to: who approved it, and its conversations
--- with who said what in what order. One GraphQL request for the lot,
--- each merge request asked for by its global id under an alias, where
--- REST wants two calls a merge request.
---
--- Twelve at most: a merge request with its discussions and their
--- notes scores about sixteen of the forge's 300 complexity, and a
--- query over the ceiling is refused whole. The caller splits.
---
--- `cb({ [id] = { approved_by = { username, ... }, discussions = { {
--- resolvable, resolved, notes = { { author, created_at } } } } } },
--- me)`, system notes left out; or `cb(nil, err)`.
function M.involved_facts(where, ids, cb)
  if #ids == 0 then
    cb({})
    return
  end
  local parts = { "currentUser { username }" }
  for _, id in ipairs(ids) do
    table.insert(
      parts,
      ('m%d: mergeRequest(id: "gid://gitlab/MergeRequest/%d") { '):format(id, id)
        .. "approvedBy { nodes { username } } "
        .. "discussions(first: 100) { nodes { resolvable resolved "
        .. "notes(first: 100) { nodes { system createdAt author { username } } } } } }"
    )
  end
  json(
    { "api", "graphql", "--raw-field", "query={ " .. table.concat(parts, " ") .. " }" },
    at(where),
    function(data, err)
      local got = type(data) == "table" and data.data
      if type(got) ~= "table" then
        cb(nil, err or "the forge answered without any merge requests in it")
        return
      end
      local out = {}
      for _, id in ipairs(ids) do
        local node = got["m" .. id]
        if type(node) == "table" then
          local one = { approved_by = {}, discussions = {} }
          for _, user in ipairs(vim.tbl_get(node, "approvedBy", "nodes") or {}) do
            table.insert(one.approved_by, user.username)
          end
          for _, d in ipairs(vim.tbl_get(node, "discussions", "nodes") or {}) do
            local notes = {}
            for _, n in ipairs(vim.tbl_get(d, "notes", "nodes") or {}) do
              if not n.system then
                table.insert(notes, {
                  author = vim.tbl_get(n, "author", "username"),
                  created_at = n.createdAt,
                })
              end
            end
            if #notes > 0 then
              table.insert(one.discussions, {
                resolvable = d.resolvable == true,
                resolved = d.resolved == true,
                notes = notes,
              })
            end
          end
          out[id] = one
        end
      end
      cb(out, vim.tbl_get(got, "currentUser", "username"))
    end
  )
end

--- The ones of `iids` in project `id` in `state`: "opened", or "all".
function M.project_mrs(where, id, iids, state, cb)
  local q = table.concat(
    vim.tbl_map(function(i)
      return "iids[]=" .. i
    end, iids),
    "&"
  )
  json(
    { "api", ("projects/%d/merge_requests?state=%s&per_page=100&%s"):format(id, state, q) },
    at(where),
    cb
  )
end

return M
