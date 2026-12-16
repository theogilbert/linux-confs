-- What a shell command may do, told at a glance in the question whether
-- it may run: each program it runs, wherever in it, as
--
--   "danger"  deletes, overwrites or sends away (`rm`, `git push`)
--   "other"   may change something, or is not known
--   "read"    known to change nothing, with the options it is given
--
-- A hint for the user, who decides. But for a turn they may allow all
-- that only reads (`relay.permission`), which then runs unasked: what
-- cannot be told is "other", never "read".
local M = {}

local function set(words)
  local out = {}
  for w in words:gmatch("%S+") do
    out[w] = true
  end
  return out
end

local READ = set([[
  ls cat head tail grep egrep fgrep rg wc sort uniq cut tr diff cmp comm stat du df pwd echo
  printf true false test [ : which type whereis realpath readlink basename dirname date whoami
  id uname ps tree jq column nl tac rev md5sum sha1sum sha256sum cksum od hexdump strings cd
  sleep seq printenv exit return break continue wait file find sed git pgrep lsof free uptime awk
]])

local DANGER = set([[
  rm rmdir unlink shred mv dd truncate chmod chown chgrp rsync kill pkill killall reboot
  shutdown poweroff halt sudo doas su passwd useradd userdel usermod umount fdisk parted wipefs
  crontab srm
]])

-- Programs that run the one named after their own options, and the
-- options that take no word of their own; given others, what is run is
-- not sure to be found.
local WRAPPERS = {
  sudo = "^%-[nEHS]+$",
  doas = "^%-n$",
  env = "^%-i$",
  command = "^%-p$",
  builtin = "^$",
  exec = "^$",
  nohup = "^$",
  setsid = "^$",
  nice = "^%-n?%d+$",
  stdbuf = "^%-[ioe][L%d]+$",
  timeout = "^%-%-foreground$",
  xargs = "^%-[0rtx]+$",
}

-- Words of the shell's own before a command, and those that are one
-- with nothing to run.
local BEFORE = set("if then else elif while until do ! { time")
local ALONE = set("done fi esac }")

-- Variables that change only how a command's output reads.
local HARMLESS = set("LC_ALL LANG LC_CTYPE TZ NO_COLOR COLUMNS CLICOLOR TERM")

-- Whether a variable set by the command may change what the programs
-- after it do: those of the environment (`PATH`), upper case by custom,
-- and zsh's own name for it.
local function steers(name)
  return not HARMLESS[name] and (name == name:upper() or name == "path")
end

-- By program, the first word after it that is not an option: what
-- deletes or sends away, and what only reads.
local SUBCOMMANDS = {
  docker = {
    danger = set("rm rmi kill stop prune push down"),
    read = set("ps images logs inspect version info top port"),
  },
  kubectl = {
    danger = set("delete apply replace drain scale patch edit rollout"),
    read = set("get describe logs version explain top"),
  },
  npm = { danger = set("publish unpublish deprecate"), read = set("ls list view outdated") },
  cargo = { danger = set("publish yank"), read = set("tree metadata") },
  systemctl = {
    danger = set("stop disable mask restart kill poweroff reboot"),
    read = set("status show cat list-units list-timers is-active is-enabled"),
  },
}
SUBCOMMANDS.podman = SUBCOMMANDS.docker
SUBCOMMANDS.yarn, SUBCOMMANDS.pnpm = SUBCOMMANDS.npm, SUBCOMMANDS.npm

local GIT_READ = set([[
  status log show diff blame rev-parse ls-files ls-tree cat-file describe shortlog merge-base
  rev-list name-rev for-each-ref show-ref count-objects check-ignore whatchanged
]])
local GIT_DANGER = set([[
  push reset clean checkout restore rebase rm mv merge pull cherry-pick revert am apply
  filter-branch filter-repo gc prune update-ref
]])

-- Whether one of `words` from the `n`th on matches one of `patterns`.
local function any(words, n, ...)
  for i = n, #words do
    for _, p in ipairs({ ... }) do
      if words[i].text:find(p) then
        return true
      end
    end
  end
  return false
end

-- `git`'s level, and the word its subcommand is.
local function git(words)
  local n, sure = 2, true
  while words[n] and words[n].text:find("^%-") do
    local o = words[n].text
    if o == "-C" then
      n = n + 1
    elseif o == "-c" then
      -- Configuration can name a program to run.
      n, sure = n + 1, false
    elseif o ~= "--no-pager" and o ~= "-P" then
      sure = false
    end
    n = n + 1
  end
  local sub = words[n] and words[n].text
  if not sub then
    return "other"
  end
  local first = words[n + 1] and words[n + 1].text
  local level = "other"
  if GIT_DANGER[sub] then
    level = "danger"
  elseif GIT_READ[sub] then
    level = any(words, n + 1, "^%-%-output", "^%-%-ext") and "other" or "read"
  elseif sub == "branch" or sub == "tag" then
    if any(words, n + 1, "^%-[dDfM]$", "^%-%-delete$", "^%-%-force$") then
      level = "danger"
    else
      level = "read"
      for i = n + 1, #words do
        if
          not words[i].text:find("^%-[arvl]+$") and not words[i].text:find("^%-%-show%-current$")
        then
          level = "other"
        end
      end
    end
  elseif sub == "stash" then
    level = (first == "list" or first == "show") and "read"
      or set("drop clear pop")[first or ""] and "danger"
      or "other"
  elseif sub == "remote" then
    level = (not first or first == "-v" or first == "get-url") and "read"
      or (first == "remove" or first == "rm") and "danger"
      or "other"
  elseif sub == "config" then
    level = set("--get --get-all --list -l get list")[first or ""] and "read" or "other"
  elseif sub == "reflog" then
    level = (not first or first == "show") and "read"
      or (first == "expire" or first == "delete") and "danger"
      or "other"
  elseif sub == "worktree" then
    level = first == "list" and "read" or first == "remove" and "danger" or "other"
  end
  return level == "read" and not sure and "other" or level, words[n]
end

-- `sed` that only prints: its scripts line numbers with `p`, `q` or
-- `d`, or one substitution without the flags that write or run.
local function sed(words)
  if any(words, 2, "^%-%-in%-place", "^%-[nErsz]*i") then
    return "danger"
  end
  local scripts, named = {}, false
  local i = 2
  while words[i] do
    local w = words[i].text
    if w == "-e" then
      i, named = i + 1, true
      table.insert(scripts, words[i] and words[i].text or "?")
    elseif w:find("^%-") then
      if not w:find("^%-[nErsuz]+$") then
        return "other"
      end
    elseif not named and #scripts == 0 then
      table.insert(scripts, w)
    end
    i = i + 1
  end
  for _, s in ipairs(scripts) do
    local plain = s:gsub("\\.", "")
    local ok = s:find("^[%d,$;%spqd]+$")
      or plain:find("^/[^/]*/[pqd]$")
      or plain:find("^/[^/]*/,/[^/]*/[pqd]$")
    if not ok and s:find("^s[/|#,@]") then
      local by = vim.pesc(s:sub(2, 2))
      local _, count = plain:gsub(by, "")
      ok = count == 3 and plain:find(by .. "[gIip%d]*$")
    end
    if not ok then
      return "other"
    end
  end
  return "read"
end

local level_of

-- The words from `from` to `to`, a command of their own.
local function sub(words, from, to)
  return vim.list_slice(words, from, to)
end

-- Options with which a program that reads writes, or runs another.
local WRITES = {
  -- A long option may be cut short.
  sort = { "^%-%a*o", "^%-%-o", "^%-%-co" },
  tree = { "^%-%a*o" },
  date = { "^%-%a*s", "^%-%-s", "^%d%d%d%d%d%d%d%d" },
  file = { "^%-%a*C", "^%-%-c" },
  printf = { "^%-v" },
  rg = { "^%-%-pre", "^%-%-hostname%-bin" },
  -- Its program can write and run others, a `>` or `|` among the signs;
  -- one with a variable in it is not known.
  awk = { "^%-[filE]", "^%-%-", "system", "getline", "[>|@\1]" },
}

-- Whether `name` has options with which it does more than read.
local function optioned(name)
  return WRITES[name] ~= nil or name == "git" or name == "find" or name == "sed" or name == "uniq"
end

-- Whether one of `words` after the first may stand for an option that
-- is not seen: a variable or a brace expansion (`{-o,f}`).
local function veiled(words)
  for i = 2, #words do
    local w = words[i]
    if
      w.loose
      or w.text:find("^[$\1]")
      or (w.brace and (w.text:find("{.*,") or w.text:find("{.*%.%.")))
    then
      return true
    end
  end
  return false
end

local function find(words)
  local level = "read"
  for i = 2, #words do
    local w = words[i].text
    if w == "-delete" then
      return "danger"
    elseif w:find("^%-fprint") or w == "-fls" then
      level = "other"
    elseif w:find("^%-exec") or w:find("^%-ok") then
      local to = i + 1
      while words[to] and words[to].text ~= ";" and words[to].text ~= "+" do
        to = to + 1
      end
      local inner = level_of(sub(words, i + 1, to - 1))
      if inner == "danger" then
        return "danger"
      elseif inner ~= "read" then
        level = "other"
      end
    end
  end
  return level
end

-- The level of the command `words` (`{ text, from, to }` each, the
-- program first), the word it is told by besides the program, and the
-- commands in a script it is given.
level_of = function(words)
  local first = words[1]
  if not first then
    return "other"
  end
  local name = first.text
  local dir, base = name:match("^(.*/)([^/]+)$")
  local known = not dir or dir == "/bin/" or dir == "/usr/bin/"
  name = base or name

  if WRAPPERS[name] then
    local n, sure = 2, known
    while words[n] do
      local w = words[n].text
      if w:find("^%-") then
        sure = sure and w:find(WRAPPERS[name]) ~= nil
      elseif w:find("^[%a_][%w_]*=") then
        sure = false
      elseif not w:find("^%d+[smhd]?$") then
        break
      end
      n = n + 1
    end
    if not words[n] then
      return DANGER[name] and "danger" or "other"
    end
    local level, word, inner = level_of(sub(words, n))
    for i = n + 1, not sure and #words or 0 do
      if DANGER[words[i].text] then
        return "danger", words[i]
      end
    end
    -- What xargs adds may be an option.
    sure = sure and not (name == "xargs" and optioned(vim.fs.basename(words[n].text)))
    if DANGER[name] then
      level = "danger"
    elseif level == "read" and not sure then
      level = "other"
    end
    return level, word or words[n], inner
  end
  if set("bash sh zsh dash eval")[name] then
    local script
    if name == "eval" then
      script = table.concat(
        vim.tbl_map(function(w)
          return w.text
        end, sub(words, 2)),
        " "
      )
    elseif words[2] and words[2].text:find("^%-%a*c$") then
      script = words[3] and words[3].text
    end
    local inner = script and M.commands(script) or {}
    local level = #inner > 0 and "read" or "other"
    for _, c in ipairs(inner) do
      if c.level == "danger" or (c.level == "other" and level == "read") then
        level = c.level
      end
    end
    return level, nil, inner
  end
  if name == "git" then
    local level, word = git(words)
    return level == "read" and veiled(words) and "other" or level, word
  end
  if DANGER[name] or name:find("^mkfs") then
    return "danger"
  end
  local subs = SUBCOMMANDS[name]
  if subs then
    local word
    for i = 2, #words do
      if not words[i].text:find("^%-") then
        word = words[i]
        break
      end
    end
    local said = word and word.text or ""
    return subs.danger[said] and "danger" or subs.read[said] and "read" or "other", word
  end
  if not READ[name] or not known then
    return "other"
  end
  if name == "find" or name == "sed" then
    local level = (name == "find" and find or sed)(words)
    return level == "read" and veiled(words) and "other" or level
  elseif optioned(name) and name ~= "printf" and veiled(words) then
    return "other"
  elseif WRITES[name] and any(words, 2, unpack(WRITES[name])) then
    return "other"
  elseif name == "uniq" then
    local files = 0
    for i = 2, #words do
      files = files + (words[i].text:find("^%-") and 0 or 1)
    end
    return files > 1 and "other" or "read"
  end
  return "read"
end

-- `text`, a word of a command, as it is named to the user.
local function named(text)
  text = text:gsub("\1", "$"):gsub("%s+", " ")
  return vim.fn.strcharlen(text) > 40 and vim.fn.strcharpart(text, 0, 39) .. "…" or text
end

local NOWHERE = set("/dev/null /dev/stdout /dev/stderr /dev/tty")

--- The commands `text` runs, in order, nested ones too: `{ level, from,
--- to, label }` each, `from`-`to` the bytes that name it (from 1), a
--- redirection into a file among them. One without a place is in a
--- script given to another, or what could not be read.
function M.commands(text)
  local out = {}
  local i = 1
  local unsure = false
  local docs = {}

  local function add(words, assigned)
    local level, word, inner = level_of(words)
    if level == "read" and assigned then
      level = "other"
    end
    local first = words[1]
    local label = named(vim.fs.basename(first.text))
    if word then
      label = label .. " " .. named(vim.fs.basename(word.text))
    end
    table.insert(out, { level = level, from = first.from, to = first.to, label = label })
    if word then
      table.insert(out, { level = level, from = word.from, to = word.to })
    end
    for _, c in ipairs(inner or {}) do
      if c.label then
        table.insert(out, { level = c.level, label = c.label })
      end
    end
  end

  local parse

  -- What `$`, a backtick or a process substitution at `i` stands for:
  -- gone past, the commands in it taken.
  local function expansion()
    if text:sub(i, i + 2) == "$((" then
      local stop = text:find("))", i, true)
      local body = text:sub(i + 3, stop or #text)
      unsure = unsure or not stop or body:find("[`$]%(?") ~= nil
      i = (stop or #text) + 2
    elseif text:sub(i, i + 1) == "${" then
      local stop = text:find("}", i, true)
      local body = text:sub(i + 2, stop or #text)
      unsure = unsure or not stop or body:find("[`$]") ~= nil
      i = (stop or #text) + 1
    elseif text:find("^[$<>]%(", i) then
      i = i + 2
      parse(")")
    elseif text:sub(i, i) == "`" then
      i = i + 1
      parse("`")
    else
      i = i + 1
    end
  end

  -- Commands up to `closer`, gone past; to the end without one.
  parse = function(closer)
    local words, word, assigned = {}, nil, false
    -- A variable set that may change what comes after (`steers`).
    local steered
    -- What the next word is for, when not for the command: "write",
    -- "read" or "doc", and where its redirection starts.
    local target
    local function grow(s, quoted)
      word = word or { text = "", from = i }
      word.text = word.text .. s
      word.quoted = word.quoted or quoted
    end
    local function end_word()
      if not word then
        return
      end
      word.to = i - 1
      local w = word
      word = nil
      if target then
        if target.kind == "write" and not NOWHERE[w.text] then
          table.insert(
            out,
            { level = "other", from = target.from, to = w.to, label = "> " .. named(w.text) }
          )
        elseif target.kind == "doc" then
          table.insert(docs, { ends = w.text, tabs = target.tabs, quoted = w.quoted })
        end
        target = nil
      elseif #words == 0 and not w.quoted and (BEFORE[w.text] or ALONE[w.text]) then
        return
      elseif #words == 0 and w.text:find("^[%a_][%w_]*%+?=") then
        local name = w.text:match("^[%w_]+")
        assigned = assigned or not HARMLESS[name]
        steered = steered or steers(name) and name
      else
        table.insert(words, w)
      end
    end
    local function end_command()
      end_word()
      local name = words[1] and words[1].text
      -- `for x in a b`, `case x in`: words, run by nothing.
      if name == "for" or name == "select" then
        local var = words[2] and words[2].text or ""
        steered = steers(var) and var
      elseif name and name ~= "case" then
        add(words, assigned)
        steered = nil
      end
      if steered then
        table.insert(out, { level = "other", label = named(steered) .. "=" })
      end
      words, assigned, steered = {}, false, nil
    end

    while i <= #text do
      local c = text:sub(i, i)
      if c == closer then
        end_command()
        i = i + 1
        return
      elseif c == "\\" then
        -- A line gone on with, in the middle of a word too.
        if text:sub(i + 1, i + 1) ~= "\n" then
          grow(text:sub(i + 1, i + 1), true)
        end
        i = i + 2
      elseif c == "'" or text:sub(i, i + 1) == "$'" then
        local ansi = c == "$"
        grow("", true)
        i = i + (ansi and 2 or 1)
        while i <= #text and text:sub(i, i) ~= "'" do
          if ansi and text:sub(i, i) == "\\" then
            -- Which character it is, not worked out.
            unsure = true
            i = i + 1
          end
          grow(text:sub(i, i))
          i = i + 1
        end
        unsure = unsure or i > #text
        i = i + 1
      elseif c == '"' then
        grow("", true)
        i = i + 1
        while i <= #text and text:sub(i, i) ~= '"' do
          local q = text:sub(i, i)
          if q == "\\" then
            grow(text:sub(i + 1, i + 1))
            i = i + 2
          elseif q == "$" or q == "`" then
            grow("\1")
            expansion()
          else
            grow(q)
            i = i + 1
          end
        end
        unsure = unsure or i > #text
        i = i + 1
      elseif c == "$" or c == "`" or text:find("^[<>]%(", i) then
        grow("$")
        word.loose = true
        expansion()
      elseif c == "#" and not word then
        i = text:find("\n", i, true) or #text + 1
      elseif not word and #words == 0 and text:find("^%[%[%s", i) then
        local _, stop = text:find("%s%]%]", i)
        unsure = unsure or not stop or text:sub(i, stop):find("[`$]%(") ~= nil
        i = (stop or #text) + 1
      elseif c == "<" or c == ">" or text:find("^&>", i) then
        -- The descriptor before it is no word.
        local from = i
        if word and not word.quoted and word.text:find("^%d+$") then
          from, word = word.from, nil
        end
        end_word()
        local op = text:match("^&>>?", i)
          or text:match("^<<<", i)
          or text:match("^<<%-?", i)
          or text:match("^>>", i)
          or text:match("^>|", i)
          or text:match("^<>", i)
          or text:match("^[<>]&[%d%-]+", i)
          or text:match("^[<>]&?", i)
        i = i + #op
        if op == "<<" or op == "<<-" then
          target = { kind = "doc", tabs = op == "<<-" }
        elseif not op:find("&[%d%-]") then
          local writes = op:find(">", 1, true) ~= nil
          target = { kind = writes and "write" or "read", from = from }
        end
      elseif c == "(" then
        end_command()
        i = i + 1
        parse(")")
      elseif c == "\n" then
        end_command()
        i = i + 1
        for _, d in ipairs(docs) do
          local closed = false
          while i <= #text and not closed do
            local stop = text:find("\n", i, true) or #text + 1
            local line = text:sub(i, stop - 1)
            if d.tabs then
              line = line:gsub("^\t+", "")
            end
            closed = line == d.ends
            -- Commands in the text run, unless its end is quoted.
            if not closed and not d.quoted and (line:find("`", 1, true) or line:find("%$%(")) then
              unsure = true
            end
            i = stop + 1
          end
        end
        docs = {}
      elseif c:find("[;&|)]") then
        end_command()
        i = i + 1
      elseif c:find("%s") then
        end_word()
        i = i + 1
      else
        grow(c)
        word.brace = word.brace or c == "{"
        i = i + 1
      end
    end
    end_command()
    unsure = unsure or closer ~= nil
  end
  parse(nil)
  if unsure then
    table.insert(out, { level = "other", label = "part of it not understood" })
  end
  return out
end

local GROUPS = { danger = "RelayRiskDanger", other = "RelayRiskOther", read = "RelayRiskRead" }

require("common.hl").define({
  RelayRiskDanger = { link = "DiagnosticError" },
  RelayRiskOther = { link = "DiagnosticWarn" },
  RelayRiskRead = { link = "DiagnosticOk" },
})

--- What `commands` come to, as a segment `{ text, group }`: the
--- dangerous named, else those not known to only read.
function M.verdict(commands)
  local labels = { danger = {}, other = {} }
  for _, c in ipairs(commands) do
    local list = labels[c.level]
    if list and c.label and not vim.tbl_contains(list, c.label) then
      table.insert(list, c.label)
    end
  end
  if #labels.danger > 0 then
    return { "▲ Destructive: " .. table.concat(labels.danger, ", "), GROUPS.danger }
  elseif #labels.other > 0 or #commands == 0 then
    local what = #labels.other > 0 and ": " .. table.concat(labels.other, ", ") or ""
    return { "● May change things" .. what, GROUPS.other }
  end
  return { "✓ Only reads", GROUPS.read }
end

--- Whether the command `text` is known to only read, all of it.
function M.reads(text)
  local commands = M.commands(text)
  for _, c in ipairs(commands) do
    if c.level ~= "read" then
      return false
    end
  end
  return #commands > 0
end

--- `segs`, the segments of the text `commands` came from, with what
--- names each command in the colour of its level.
function M.paint(commands, segs)
  local group = {}
  for _, c in ipairs(commands) do
    for at = c.from or 1, c.from and c.to or 0 do
      group[at] = GROUPS[c.level]
    end
  end
  local out, at = {}, 0
  for _, s in ipairs(segs) do
    local from = 1
    for k = 1, #s[1] do
      if k == #s[1] or group[at + k] ~= group[at + k + 1] then
        table.insert(out, { s[1]:sub(from, k), group[at + k] or s[2] })
        from = k + 1
      end
    end
    at = at + #s[1]
  end
  return out
end

return M
