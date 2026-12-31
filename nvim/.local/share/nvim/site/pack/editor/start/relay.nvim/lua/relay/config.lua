-- Everything a user might want to change, in one table. `setup{}`
-- overlays theirs onto it. No requires and no side effects, so
-- `plugin/relay.lua` can read the keys out of it at startup without
-- loading anything else.

-- Claude Code's, for the backends that run it (claude, vllm).

-- `ask.tools` and the starting mode as flags: every tool of `builtin`
-- and `ask.tools` offered, so the mode can be switched later, the reads
-- allowed beforehand and the rest asked of relay over stdio, which
-- refuses them in read-only mode. AskUserQuestion comes over stdio
-- too, and is put to the user as a form (`relay.question`).
local function claude_tools(list, mode, builtin)
  -- Accepting edits is relay's, so that it sees each one.
  local claude_mode = ({ plan = "plan", auto = "auto" })[mode]
  local flags = {
    "--permission-mode",
    claude_mode or "manual",
    "--permission-prompt-tool",
    "stdio",
  }
  -- Its plan: `TodoWrite` allowed is what gives `-p` its task
  -- tools, which write nothing but the plan.
  local names = table.concat(vim.list_extend({ "TodoWrite" }, list), ",")
  vim.list_extend(flags, { "--allowedTools", names })
  if builtin then
    -- An MCP tool is not one of claude's own: `--tools` would
    -- not know it.
    local offered = vim.deepcopy(builtin)
    for _, name in ipairs(list) do
      if not name:find("^mcp__") and not vim.tbl_contains(offered, name) then
        table.insert(offered, name)
      end
    end
    vim.list_extend(flags, { "--tools", table.concat(offered, ",") })
  end
  return flags
end

-- `--output-format json` is one object whose `result` is the reply, or
-- the error when `is_error` is set.
local function claude_parse(stdout)
  local last = stdout:match("([^\n]+)%s*$") or ""
  local ok, out = pcall(vim.json.decode, last)
  if not ok or type(out) ~= "table" then
    return nil, "unreadable reply: " .. stdout:sub(1, 200)
  end
  if out.is_error then
    return nil, tostring(out.result or out.subtype or "error")
  end
  return out.result or ""
end

return {
  -- Which entry of `backends` answers requests, until `:RelayBackend`
  -- switches to another.
  default_backend = "claude",

  -- How to reach each LLM CLI. A backend is:
  --   cmd          the command, as a list
  --   model        appended as `model_flag <model>` when set
  --   prompt_flag  the prompt is passed as `prompt_flag <prompt>`; when
  --                nil it is written to the command's stdin, which has
  --                no length limit
  --   parse        function(stdout) -> text | nil, error; nil keeps
  --                stdout as it is
  --   env          optional, set in the command's environment and its
  --                session's (a session's own `env` over it), e.g. to
  --                point the CLI at another server; or
  --                function(backend) -> table, erroring with what is
  --                missing
  --   session      optional, `{ kind, cmd }`: a command kept running
  --                for `:RelayAsk`, see `relay.session`
  -- Every backend is run with no tools, or as close as its CLI allows:
  -- relay asks for text and applies it itself, after you have seen it.
  backends = {
    claude = {
      cmd = { "claude", "-p", "--output-format", "json", "--tools", "", "--no-session-persistence" },
      model = nil,
      model_flag = "--model",
      -- For `:RelayAsk`: the same CLI kept running, so an answer can be
      -- replied to and streams in as it is written. `kind` is how relay
      -- speaks to it ("stream-json"); `false` asks one-shot instead.
      session = {
        kind = "stream-json",
        cmd = {
          "claude",
          "-p",
          "--input-format",
          "stream-json",
          "--output-format",
          "stream-json",
          "--verbose",
          "--include-partial-messages",
          -- What it thinks, summed up: claude leaves it out unless
          -- asked. A setting rather than its `--thinking-display`,
          -- which a claude too old to have it would not start with.
          "--settings",
          '{"showThinkingSummaries":true}',
        },
        -- Its conversations are saved by claude, as any of its own, so
        -- they can be resumed, here (`:RelayResume`) or with `claude
        -- --resume <id>`: the flags that pick one up by its id.
        resume = function(id)
          return { "--resume", id }
        end,
        -- The flags that pick one up as a fork of it: a conversation
        -- of its own from there, the first left as it was.
        fork = function(id)
          return { "--resume", id, "--fork-session" }
        end,
        -- Set in its environment: claude.ai's connectors (Gmail,
        -- Calendar, Drive...) left out -- MCP servers of the user's
        -- own configuration are still there.
        env = { ENABLE_CLAUDEAI_MCP_SERVERS = "false" },
        -- Claude Code's own tools offered (`--tools`), as a list; nil
        -- for all of them. Each tool's description is sent with every
        -- conversation: all of them come to about 20k tokens, against
        -- 9k for what reading, editing, commands and a plan need --
        -- { "Read", "Grep", "Glob", "Edit", "Write", "NotebookEdit",
        -- "Bash", "WebSearch", "TaskCreate", "TaskGet", "TaskList",
        -- "TaskUpdate", "ToolSearch" }, without Skill (the user's
        -- skills listed, 6k), Task (subagents) and the rest.
        builtin = nil,
        tools = claude_tools,
      },
      parse = claude_parse,
    },
    -- GitHub Copilot CLI. Without `--allow-tool` flags it is denied
    -- every tool in prompt mode.
    copilot = {
      cmd = { "copilot", "--silent", "--no-color" },
      model = nil,
      model_flag = "--model",
      prompt_flag = "-p",
      -- Over the Agent Client Protocol, kept running: it asks before a
      -- tool runs, and relay allows reads and searches only. Its model
      -- is the one copilot is set to.
      session = {
        kind = "acp",
        cmd = { "copilot", "--acp", "--stdio" },
        model_flag = false,
      },
    },
    -- A model served by vLLM (or any server speaking Anthropic's
    -- Messages API, `/v1/messages`), run by Claude Code: set `url` and
    -- `model`, the name the server serves it under (`/v1/models`). Its
    -- own claude directory, `config_dir`, keeps its conversations,
    -- settings and MCP servers apart from your claude's.
    vllm = {
      url = nil, -- e.g. "http://gpu-box:8000"
      model = nil, -- e.g. "Qwen/Qwen3.6-35B-A3B"
      key = nil, -- the server's `--api-key`, where it has one
      config_dir = "~/.claude-vllm",
      cmd = { "claude", "-p", "--output-format", "json", "--tools", "", "--no-session-persistence" },
      model_flag = "--model",
      parse = claude_parse,
      env = function(b)
        if not b.url then
          error("backends.vllm.url is not set: the server, e.g. http://gpu-box:8000", 0)
        end
        if not b.model then
          error("backends.vllm.model is not set: the name the server serves it under", 0)
        end
        return {
          ANTHROPIC_BASE_URL = b.url,
          ANTHROPIC_AUTH_TOKEN = b.key or "none",
          -- What claude asks of its smaller models (titles, summaries,
          -- subagents) goes to the same one.
          ANTHROPIC_DEFAULT_OPUS_MODEL = b.model,
          ANTHROPIC_DEFAULT_SONNET_MODEL = b.model,
          ANTHROPIC_DEFAULT_HAIKU_MODEL = b.model,
          CLAUDE_CODE_SUBAGENT_MODEL = b.model,
          CLAUDE_CONFIG_DIR = b.config_dir and vim.fn.expand(b.config_dir) or nil,
          -- Nothing sent to Anthropic: no telemetry, error reports or
          -- update checks.
          CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC = "1",
          ENABLE_CLAUDEAI_MCP_SERVERS = "false",
        }
      end,
      session = {
        kind = "stream-json",
        cmd = {
          "claude",
          "-p",
          "--input-format",
          "stream-json",
          "--output-format",
          "stream-json",
          "--verbose",
          "--include-partial-messages",
        },
        resume = function(id)
          return { "--resume", id }
        end,
        fork = function(id)
          return { "--resume", id, "--fork-session" }
        end,
        builtin = nil,
        tools = claude_tools,
      },
    },
  },

  -- Milliseconds before a request is given up on; an agent's turn,
  -- once it has said nothing for that long.
  timeout = 120000,

  -- Whether to ask, the first time in each project, if you trust it
  -- before an agent is started there, as claude does in a terminal
  -- (with `-p` it does not ask, and loads the folder's settings, hooks
  -- and MCP servers). A folder trusted in claude's own dialog is not
  -- asked about again.
  trust = true,

  context = {
    -- A file up to this many lines is sent whole to a backend without
    -- a session; a longer one, and any file to an agent with a session
    -- (it reads the rest itself), as the code around the selection or
    -- the cursor: below.
    max_file_lines = 500,
    around = 60,
    -- In a longer file, the function, method or class around the
    -- selection (treesitter), when there is one no longer than
    -- `max_file_lines`; `around` lines either side otherwise.
    scope = true,
    -- What changed since the last commit (unsaved changes too) on the
    -- selection or the cursor's line and this many lines either side,
    -- sent as a short diff; false for none.
    diff = 2,
    -- In a conversation, a file's code is sent once: a later question
    -- about code it already has is sent the lines it is about and
    -- what changed since, as a diff. false sends the code every time.
    once = true,
  },

  -- Where `:RelaySend` sends a reference to the selection: a running
  -- agent in one of this nvim's terminals (anywhere under its shell).
  terminal = {
    -- Process names that count as an agent.
    match = { "claude" },
    -- Move to the agent once the reference is in its prompt.
    focus = true,
    -- function(ref) -> string, ref = { path, first, last } (lines nil
    -- when there is no selection). nil is `@path#L10-20 `, which
    -- Claude Code and Copilot CLI both read as a file reference.
    format = nil,
  },

  ask = {
    -- What an agent answering a question may use to look further than
    -- the code it is sent: read-only by default, so nothing is changed
    -- behind your back. Backends with a `session` only; `false` for
    -- none. An edit never has any.
    tools = { "Read", "Grep", "Glob" },
    -- The mode a conversation starts in, switched with `:RelayMode` or
    -- `<S-Tab>` in the answers: "read" nothing but reads and searches;
    -- "ask" anything, put to you first (an edit as a diff in the
    -- review tab, the rest as a question); claude's own
    -- "acceptEdits", "plan" and "auto", which ask you what they do not
    -- settle (an agent without them asks as "ask").
    permissions = "read",
    -- A question that comes up while you are in insert mode waits until
    -- you leave it, or until nothing was typed for this many
    -- milliseconds: you are then taken out of insert mode and asked.
    -- false to wait however long.
    typing_idle = 5000,
  },

  -- How an instruction, a question or a reply is asked for: "dock",
  -- across the bottom of the code window like a terminal agent's input
  -- box; "answers", typed into the answers buffer where the question
  -- will stay (an edit still asks docked); or "float", a box in the
  -- middle of the editor.
  prompt = {
    style = "dock",
    -- A long paste shown collapsed in the prompt, `[Pasted text #1 +42
    -- lines]`, past `lines` lines or `bytes` bytes, the text itself
    -- sent; past `file` bytes written to a file under
    -- stdpath("cache")/relay/paste and the agent told where, with a
    -- session backend (one-shot ones cannot read it), deleted `keep`
    -- days later (false: kept). Any paste: the terminal's, over ssh
    -- too, `p`, `<C-r>`, the mouse. false for none.
    paste = { lines = 5, bytes = 800, file = 20000, keep = 7 },
  },

  -- Where `:RelayAsk` puts its answers: "vertical", "horizontal" or
  -- "tab".
  answer = {
    split = "vertical",
    -- Columns (vertical) or rows (horizontal) of the split; nil for 80
    -- or 15, never more than half the editor.
    size = nil,
    -- Milliseconds a thread's agent is kept running with nothing asked
    -- of it. A reply after that starts a new one and resends the thread.
    idle = 600000,
    -- Draw a finished answer as it reads with render.nvim, when it is
    -- installed: headings, code in colour, tables ruled. The markdown
    -- as written otherwise, and while it streams.
    render = true,
    -- Keep the conversations of a project between sessions, and put
    -- them back in the answers the first time they are opened; wiping
    -- the answers buffer forgets them.
    persist = true,
    -- Ask the backend's CLI for a few words naming each conversation
    -- once its first question is answered, which `/resume` lists it by.
    titles = true,
    -- Put before a prompt in the answers, by the action that sent it.
    icons = { ask = "?", edit = "✎" },
    -- Under an answer whose tools changed files of the project (a git
    -- work tree), the files it changed: compared with the working
    -- tree as it was when the turn started, whatever wrote them.
    changes = true,
    -- Ring the terminal's bell when an answer is done and the answers
    -- are not in sight (nvim without focus, or another tab), or when
    -- the agent asks whether a tool may run and nvim has no focus.
    -- tmux flags the window `!`; it needs `focus-events on` to tell
    -- nvim of focus.
    bell = true,
    -- A question about a tool (or an edit to review) from a
    -- conversation asked in another tab waits there rather than taking
    -- the cursor, the tab marked `!`: with nvim's own tab line, relay
    -- draws one like it with the mark while one waits. false to leave
    -- the tab line alone (`t:relay_pending` still says how many).
    tabline = true,
  },

  review = {
    -- Draw a proposed edit with uatis (`uatis.compare`) when it is
    -- installed: its keys work there (`<leader>go` side by side,
    -- `<leader>gm` the diff backend). nvim's diff mode otherwise.
    uatis = true,
    -- Attach to the proposal a copy of each language server the file
    -- has, for its errors, hover and definitions before it is written.
    -- A list of their names for only those; false for none.
    lsp = true,
  },

  keys = {
    -- In normal mode on the current line, in visual mode on the
    -- selection. `false` unbinds any of them.
    edit = "<leader>re",
    ask = "<leader>ra",
    send = "<leader>rs",
    chat = "<leader>rc",
    -- A reference to the line or the selection, `@path#L10-20 ` (or
    -- `terminal.format`'s), yanked to paste into a prompt.
    yank = "<leader>rL",
    -- Normal mode: toggle the answers pane, shown or closed.
    answers = "<leader>rp",
    -- Normal mode: back into the prompt over the answers, typing; a
    -- new one, as `chat`, where none is open.
    prompt = "<leader>ri",
    -- Normal mode: a new conversation, typed in over the answers; the
    -- conversations listed, to show one.
    new = "<leader>rn",
    conversations = "<leader>rl",
    -- Normal mode: the agents listed in the answers pane, what is typed
    -- in the prompt going to the one under the cursor.
    agents = "<leader>rA",
    -- In the answers buffer: the next and previous conversation, the
    -- list of agents (as `agents`), a new one, and a fork of the one
    -- shown.
    next_conversation = "]a",
    prev_conversation = "[a",
    list_conversations = "gl",
    new_conversation = "gn",
    fork_conversation = "gb",
    -- In the form of an agent's questions: the next and previous one.
    next_question = "]q",
    prev_question = "[q",
    -- In the list of conversations (fzf-lua only, in its notation): end
    -- the one under the cursor, after asking.
    close_listed = "ctrl-x",
    -- In the answers, and the prompt over them: the conversation's
    -- next mode.
    mode = "<S-Tab>",
    -- In the review of an edit: apply it, or drop it. One key each:
    -- `<CR>` moves nothing worth keeping in the proposal.
    accept = "<CR>",
    reject = "q",
    -- In the prompt for an instruction or a question, in insert mode:
    -- what sends it, and what starts a new line. `<C-j>` stands in for
    -- `<S-CR>` where the terminal cannot tell it from `<CR>`. Either
    -- may be a list; `<CR>` in normal mode always sends. For Enter as
    -- a new line: `submit = "<C-s>", newline = "<CR>"`.
    submit = "<CR>",
    -- In the prompt, in insert mode: out of typing; over the answers,
    -- back to them as `<Esc>` goes, what was typed kept.
    normal = "<C-S-n>",
    -- In the prompt, typing or not: fork mode on and off, in which
    -- what is sent goes to a fork of the conversation shown
    -- (`:RelayFork`) rather than to it.
    fork = "<M-f>",
    -- In the prompt, typing or not: new mode on and off, in which what
    -- is sent starts a new conversation (`:RelayNew`).
    new_mode = "<M-n>",
    -- In the prompt, typing or not: what the debugger (nvim-dap) is
    -- paused at put in at the cursor, the frame and its variables.
    debug = "<M-d>",
    -- In the prompt over the answers, typing or not: send what is typed
    -- now, while the conversation is answering, rather than queue it
    -- for the answer's end. claude takes it in at its next step (after
    -- a tool) or answers it next; an ACP agent has its answer stopped
    -- and is sent it then. In the answers, or with nothing typed, the
    -- messages queued sent now instead.
    steer = "<M-s>",
    -- In the prompt, in insert mode: the clipboard's image pasted, as
    -- `[Image #1]`, as in claude's own prompt; with no image there, the
    -- key does what it always does. Needs `wl-paste` (Wayland), `xclip`
    -- (X11) or `pngpaste` (macOS).
    image = "<C-v>",
    -- In the answers buffer: reply to the answer under the cursor, in
    -- its thread (backends with a `session` only). In the review of an
    -- agent's edit: send a comment on it, which the agent acts on next;
    -- it is still to be accepted or not.
    reply = "r",
    -- In the review of an edit: drop it and say what to do instead.
    redo = "R",
    -- In the answers buffer: the code block under the cursor (else the
    -- answer's nearest) or a tool's command, into the unnamed
    -- register; shown at the end of each block's opening fence. And the
    -- line of code under the cursor alone. As in render.nvim's reader.
    copy = "gY",
    copy_line = "gy",
    -- In the answers buffer: close its window, the conversations kept;
    -- end them all, their agents stopped and nothing kept for the next
    -- session, after asking.
    hide = "q",
    close = "Q",
    -- In the answers buffer, with copilot: what it approves by itself
    -- in this project (its "don't ask again" answers), which the
    -- status line counts.
    approvals = "ga",
    -- In the answers buffer, on the files a turn changed: put them
    -- back as they were before it (one file on its line), after
    -- asking.
    revert = "gR",
    newline = { "<S-CR>", "<C-j>" },
  },
}
