# Changelog

What changed each week for users of this Neovim configuration and its plugins.

## Week of 2026-12-28

### New plugins

- **Agent list** (relay): follow and message several conversations at once, from the answers pane.
  - `<leader>rA` or `gl` in the answers shows it, in place of the conversation. `gl` used to open the conversation picker, which stays on `<leader>rl`.
  - Each agent shows whether it is working or waiting on you, when it last answered, and how much it runs in the background (`· 3 in background`).
  - `j` and `k`, or `1`-`9`, choose the current agent. Its first and last prompts are shown at the bottom.
  - `i` types a message to it while the list stays up, `<CR>` opens its conversation, `gn` starts a new one and `Q` ends it.

### Features

- **relay**:
  - `/btw <question>` asks Claude something on the side, even while it is working:
    - The answer comes in a small window above the prompt, and stays out of the conversation.
    - `/btw` alone enters that window, to scroll or copy; `<Esc>` in the answers closes it.
  - Subagents:
    - A subagent's tool calls and report are folded under its own line in the answers.
    - Permission questions say which subagent is asking.
    - With no answer being written, `<C-c>` stops what runs in the background.
  - When Claude asks you questions:
    - `]q` and `[q` go between them, to look ahead or change an answer. They are sent once all are answered.
    - "Type something else…" opens a box at the bottom, with the question still in sight. `<Esc>` goes back to the options.
  - Conversation names are shortened in the header, so more of them fit.
- **nemeton**:
  - `]r` and `[r` now go to the next and previous thread. `]m` and `[m` are back to moving between methods during a review.
  - In the thread pane, `f` has a new "Only the ones I started" box, to go through your own threads only.
  - `<leader>ma` can comment on a single commit of the merge request, from a file shown at that commit by uatis (e.g. `:UatisShow`).
  - The involved list:
    - Each merge request takes several lines, so its title is no longer cut. `j` and `k` go from one to the next.
    - It shows how many comments you have not sent yet, e.g. `2 unsent`.
    - Reopening it is immediate: it keeps its content for the session.
    - `r` now refreshes only the merge request under the cursor, and `R` all of them.
  - The key help (`g?`) is worded more plainly in every window.

### Bug fixes

- **relay**: when a subagent left in the background finishes, what Claude says next is shown as its own section, instead of being lost or taken for the answer to your next message. Permissions it asks for meanwhile are put to you instead of refused.
- **nemeton**:
  - Threads are placed on the right line when the merge request removes lines starting with `--`, such as Lua or SQL comments.
  - A request to GitLab that comes back empty is tried again, instead of leaving its data missing.
- **Focus mode** (utilities): it no longer applies to relay's answers pane, where it could freeze the cursor, and it is lighter in other markdown files.

## Week of 2026-12-21

### Features

- **grannos**:
  - Query results:
    - Results are loaded a page at a time, so large queries show up quickly.
    - `[` and `]` go to the previous and next page.
    - `}` fetches every remaining page, after asking.
  - List parameters (`{{name[]}}`) in the query form:
    - `<CR>` or `<Space>` on the field opens its items in a pane at the bottom of the editor, one per line, editable like any buffer.
      `<C-s>` or `:w` keeps your edits, `q` discards them.
    - The field shows how many items it holds, e.g. `<3 parameters specified>`, instead of their raw text.
  - The connection picker matches search words in any order.
  - `r` in the results' column picker brings back every column, in the table's order.
  - The explorer's winbar shows whether a symbol index is built.
  - `<M-BS>` deletes the word before the cursor in form fields.
  - Driver help renders with render.nvim and can be browsed with outline plugins.
- **relay**:
  - `:RelaySandbox` or `/sandbox` sandboxes Claude's commands in the project, from a menu:
    - `auto` runs sandboxed commands without asking.
    - `on` sandboxes them but still asks.
    - `off` turns the sandbox off.
  - In the answers, `K` shows more in a float (`K` again to enter it, `q` to leave):
    - on a tool's line, the full command it ran, coloured and split where it chains commands;
    - on a file in a turn's summary, that file's diff; on the summary's title, the diff of every file.
  - `Q` in the answers asks a plain yes or no before ending the conversation.
  - Switching mode with `<S-Tab>` while a tool question or an edit review is up no longer answers it: it stays up for you to answer, showing the new mode.
  - When Claude asks you a question, it comes up as a form with numbered options and "Type something else…" last:
    - `1`-`9` or `<CR>` picks an option; where several can be picked, `1`-`9` or `<Space>` ticks and `<CR>` sends.
    - `q` dismisses it, and Claude is told.
  - `<C-v>` in the prompt pastes the image in the clipboard, shown as `[Image #1]` and sent with the message. With no image in the clipboard, `<C-v>` works as before.
  - The first time you send something in a project, relay asks whether you trust it, as Claude does in a terminal. Answering no sends nothing.
  - When a call needs more than read-only, the question that offers to switch mode now also offers accept edits and auto.
  - In a render.nvim reader or in a uatis copy of a file at a commit (`:UatisShow`, `:UatisAt`, the old side of a diff), relay works on the real file and its own line numbers:
    - `<leader>ra`, `<leader>rs` and `<leader>rL` refer to the file, e.g. `lua/x.lua at abc1234` for a file at a commit.
    - `<leader>re` in a reader edits the file. In a copy at a commit, it asks whether to edit the working copy (**Edit HEAD**) or also fold the change into that commit (**Amend abc1234**).

### Bug fixes

- On Neovim 0.13, yanking no longer shows a `vim.hl.on_yank is deprecated` warning.
- **relay**:
  - `<C-o>g?` in the prompt lists its keys without closing the prompt.
  - A collapsed paste (`[Pasted text #1 +8 lines]`) stays whole:
    - Typing never lands inside it: the cursor jumps over it, also after `<C-o>K`.
    - `<M-BS>` just after it deletes it in one go, like `<BS>`.
  - The pasted text shown by `<C-o>K` closes once you type, instead of staying stuck on screen.
  - `K` on a collapsed paste in the answers works when its placeholder wraps over two lines.
  - A question in the answers is shown as typed: a `~` in it (as in `cd ~/x`) no longer strikes out the text after it.
  - A tool question waits while you are in a floating terminal such as an fzf-lua picker, instead of interrupting it.
- **render**:
  - `:e` on a rendered page no longer shows an error when git signs update.
  - A rendered page now updates when its file changes outside the reader, e.g. edited by relay or reloaded from disk.

## Week of 2026-12-14

### New plugins

- **lebor**: offline Python and pandas docs, read in a tab without leaving Neovim or needing a network.
  - `gK` on a Python symbol opens its docs.
  - `<leader>sdp` searches the Python docs and `<leader>sda` the pandas ones.
  - In a doc page, links can be followed, `gL` copies the upstream link, and `q` or `<Esc>` closes the tab.
  - The docs version follows the project's Python version.
- **Terminal codes** (utilities): make colored log files readable. In text files:
  - `<leader>tts` strips the codes.
  - `<leader>ttd` toggles showing them as the colours they stand for.
- **notes-entries**: search a dated notes file entry by entry, with the date of each in sight.
  - `<leader>se` in a markdown buffer lists its entries in a picker, newest first.
  - Matching tolerates typos and ranks entries by how well they match, newest first among equals.
  - Matches are highlighted in the preview, and long entries keep their date in view.
- **Profiler**: find out what makes the editor slow.
  - `<leader>Op` starts profiling, and stops it once the slowdown is reproduced.
  - The report, written to `~/nvim-profile-*.txt`, lists the slowest Lua and Vimscript functions, and the time spent in Neovim itself.

### Features

- **Keymaps**:
  - DAP breakpoints search moved from `<leader>sdb` to `<leader>sDb`, freeing `<leader>sd` for docs.
  - The DAP UI toggle `<leader>dU` is gone.
- **Tabs**: `<leader><Tab>` opens a tab picker that lists tabs by name; type a tab's digit to jump to it.
- **Debugger**: `<leader>dw` adds the selection or the symbol under the cursor to the watches.
- **relay**:
  - Messages:
    - You can message Claude while it is working: queued messages are sent with `<M-s>`, which steers the current turn.
    - `<M-n>` in the prompt starts a new conversation.
    - `:RelayRename` or `/rename` names a conversation.
  - Conversation list:
    - Shows when each conversation was last used, with a coloured preview.
    - Conversations can be closed from it.
  - Answers:
    - Answers wrap to the pane's width, except code.
    - The status stays pinned at the bottom, above the prompt.
    - The waiting line shows a spinner and what the agent is doing.
    - Collapsed pastes can be read with `K` or `<C-]>`, and deleted whole with backspace.
  - Prompt:
    - `g?` lists the prompt's keys.
    - `<M-d>` inserts the debugger's paused frame.
    - `<leader>rL` yanks a reference to the current line or selection.
  - Permissions:
    - Questions wait for a pause in your typing before showing, so keystrokes can't answer them by accident.
    - Each chained command gets its own line, marked as destructive or read-only.
    - Read-only commands can be allowed for the whole turn.
    - A tool can be denied with a typed reply.
    - `<S-Tab>` switches the permission mode.
  - Reviews:
    - `r` comments on an edit, or accepts it with a comment.
    - `R` asks for another version.
    - The proposed file gets its language servers.
- **nemeton**:
  - `m` merges the merge request under the cursor, after asking.
  - The list shows a merge request's activity in a pane below it.
  - Comments posted on their own can be replied to.
  - A running job's log refreshes while its tab is shown.
  - `g?` lists the composer's keys.
- **uatis**: in the base picker:
  - Only local branches are offered.
  - A function row can offer several branches.
- **render**: code blocks are drawn as boxes with their language in the top border.

### Bug fixes

- The TypeScript language server no longer starts in projects without TypeScript.
- Evaluating expressions in the debugger is limited to Python buffers.
- **relay**:
  - Your draft is kept in each conversation, and when the prompt is dismissed or `<C-c>` has nothing to stop.
  - `:RelayClose` and `/close` ask before ending a conversation.
  - Neovim no longer asks about files the agent changed.
  - Edit reviews:
    - An edit is reviewed against the file as it is on disk.
    - It is refused if the file changed during the review.
    - The review goes back to the tab it was opened from.
  - The bell rings for a tool only when you are asked about it.
  - Copying code blocks drawn as boxes works.
- **nemeton**:
  - Resolving a thread keeps you on the next open thread of the same line.
  - `]m` and `[m` start from the cursor.
- **render**:
  - Emoji draw consistently across terminals.
  - Widths are right with `breakindent` on.

### Performance

- Large files open and edit faster:
  - Folds and treesitter-context are turned off in them.
  - The substitution preview is skipped.
- Undo no longer freezes in files with many diagnostics.
- `=` on a large Python range formats it with ruff instead of indenting line by line.
- Typing is smoother:
  - The statusline gives up on slow search counts and icon lookups.
  - Very long lines around the cursor are no longer measured.
  - Focus mode updates after a pause in typing.
- Treesitter text objects look only near the cursor.
- Git signs:
  - Refresh only in visible buffers.
  - Refresh once after lazygit closes.
- Restored tabs reload their files only when you enter them.
- The file tree finds a directory's repository faster.
- **relay**: streamed answers redraw less often, and long turns redraw only their end.
- **uatis**:
  - Looking for moved definitions no longer freezes the editor.
  - Diffs, syntax highlighting and conflicts render faster.
- **render**: pages with many code blocks or slow redraws stay responsive.
- **nemeton**: merge request threads and files render faster.

## Week of 2026-12-07

### New plugins

- **Focus mode** (utilities): `<leader>Of` dims everything outside the current function.

### Features

- **Python**: `<leader>cp` opens a Python REPL in a docked window.
- **Hover**: the LSP hover float can be focused.
- **Search**: references and incoming calls from test files come last.
- **nemeton and uatis together**:
  - A merge request's comments show in uatis' old-revision window.
  - The last commit you reviewed in nemeton can be the base of a uatis review, to see only what changed since.
- **relay**:
  - Conversations:
    - Each one has its own buffer, named in a header over the pane.
    - `]a` and `[a` in the prompt switch between them.
    - `:RelayFork`, `/fork` or `gb` forks the conversation shown, and `<M-f>` toggles fork mode in any prompt.
    - `:RelayClose` or `/close` ends it.
  - Each turn lists the files it changed under its answer, to diff or revert them.
  - Context:
    - Only the code around the cursor or selection is sent, along with what changed since the last commit.
    - A file's code is sent once per conversation, and only its changes after that.
  - Permissions:
    - Questions wait until you leave insert mode or the command line.
    - Questions stay in the tab of their conversation.
  - `:RelayBackend` switches backend, including a vLLM backend running Claude against a served model.
  - The terminal bell rings when an answer is done or a tool waits out of sight.
  - A proposed edit can be answered with what to change.
  - Code blocks are drawn on their own background.
- **grannos**:
  - `f` in the explorer finds a node by name, suggesting matches as you type.
  - Writes are confirmed with a single key.
  - The query log lists every retained day, keeps one page of rows per query, and is pruned by age and size.
- **nemeton**:
  - `]m` walks to what is waiting on you first, including your threads resolved by someone else.
  - Threads:
    - They say when a push changed their code, and when an issue was filed from them.
    - An issue can be filed from a thread anywhere it is shown.
    - Threads are placed where their line is now.
  - Job logs:
    - They are drawn in the colours they printed, which can be muted.
    - A job can be retried from its log.
  - The involved list:
    - It says where your part in each merge request has got to.
    - `d` shows the description of the merge request under the cursor.
    - The list shows last time's results while it refreshes.
  - The merge request list shows the activity of the one under the cursor in a pane below.
  - An issue opens in a tab, a split or a vertical split.
- **Pickers**: `<M-r>` toggles a regex filter.

### Bug fixes

- Ruff code actions run without a shell.
- Only the global yamlls and ts_ls binaries are used.
- **grannos**: the describe float opens in the explorer's tab, and `r` drops the symbol index too.
- **nemeton**: merging warns when the merge request's head is not the one checked out.
- **uatis**:
  - Signed commits, quoted paths and renames are read correctly.
  - difftastic ignores your own `DFT_` settings.
  - Blame and history line up in the old-revision window.

### Performance

- **nemeton**: the involved list fetches all your comments at once.

## Week of 2026-11-30

### New plugins

- **relay**: work with an LLM agent (Claude Code by default, or Copilot) from the code you are reading, through its own CLI and login.
  - `<leader>re` rewrites the selection or current line as instructed, then opens a diff review: `ga` accepts, `q` rejects.
  - `<leader>ra` asks about the selection or the file, and `<leader>rc` starts or continues a chat.
  - `<leader>rs` adds the selection to the conversation, or types a reference to it into an agent running in a terminal.
  - `<leader>rp` toggles the answers pane, and `<leader>ri` goes back into its prompt.
  - Conversations:
    - They are kept across restarts, and `:RelayResume` or `/resume` picks one up.
    - Slash commands are completed and sent to the agent.
    - `<S-Tab>` switches between permission modes.
  - Answers:
    - Tool calls are folded under one line saying what they did, and failures are shown in red.
    - The agent's plan is shown as a checklist kept up to date.
    - `gy` copies a code block or command.
  - Prompt:
    - Messages sent while the agent is answering are queued, and `<Up>` brings back earlier ones.
    - Long pastes are collapsed.
  - The agent asks before running tools or editing files, and edits are reviewed as a diff, drawn with uatis.
- **ambactos**: prompts and pickers (`vim.ui.input` and `vim.ui.select`) in floats with filtering and completion, replacing suit.nvim.

### Features

- **Python**: running the current file moved from `<leader>r` to `<leader>R`, as `<leader>r` now holds relay.
- **Search**: the search highlight is cleared after a substitution.
- **Python**: ty's code actions are highlighted.
- **Sessions**: clearing the session asks with a one-key confirmation.
- **nemeton**:
  - The CI status of a merge request lists the pipeline's jobs, opened with `<C-]>`.
  - A thread can be turned into an issue to resolve it.
  - Hovering an issue or merge request number shows its title.
  - The review is sent with `gs` instead of `s`.
  - The list shows last time's results while it refreshes.

### Bug fixes

- flash.nvim no longer leaves a highlight behind.
- **nemeton**: deleting a comment closes its edit window.

## Week of 2026-11-23

### New plugins

- **render**: read markdown and CSV files as a page rather than as source.
  - `<leader>rv` (or `:Render`) toggles the reader in place, keeping your position.
  - Markdown:
    - Headings each get their own colour, and bold, links, lists and emoji are drawn as such.
    - Tables are ruled, and `H` and `L` move between their cells.
    - Code blocks are shown in their language's colours.
  - CSV and TSV files are read as tables scrolled by column.
  - Links can be followed or copied, headings of the page jumped to, and `q` leaves the reader.
  - `g?` lists the reader's keys.

### Features

- **grannos**:
  - Elasticsearch Dev Tools buffers are supported: symbols can be revealed and described, and the explorer follows aliases and index groups.
  - `zo` and `zc` open and close explorer nodes.
- **nemeton**:
  - `/` in the involved list narrows the rows by number, project, title or state, and `i` searches.
  - Comments and descriptions render like on GitLab: code spans, labels as coloured chips, wide tables scrolled sideways.
  - `K` on an activity event shows what a title or description was before, and when exactly it happened.
  - A merge request mentioned in a comment can be read in a float.
  - Taking back an approval asks first.
- **uatis**:
  - Keys moved: `gf` picks a file, `gp` opens the scope panel, `ge` the file list, and `<leader>gP` the base and subtree panel.
  - The base picker offers HEAD, main and develop.

### Bug fixes

- Which-key shows the right descriptions.
- **nemeton**:
  - Emoji names are spelled as GitLab spells them.
  - Comments made after a pull are anchored to the latest version.

## Week of 2026-11-16

### Features

- **Sections**: `g/` searches across every section with fzf-lua.
- **File tree** (nvim-tree): folders fold like code, with `zo`, `zc`, `zO`, `zC`, `zR` and `zM`.
- **grannos**:
  - Query parameters (`{{name}}`) are highlighted, and can be declared in a comment with a description and choices, shown by the hover key.
  - The query log shows the parameter values each query ran with.
  - A running query shows how long it has been running.
  - A connection closed after a timeout says so.
- **nemeton**:
  - `a` on a merge request's window shows everything that happened to it, with `K` for details and `o` to open it on GitLab.
  - On a merge request's window, `x` approves (after asking), `t` shows the threads and `c` closes.
  - The list filters by open, merged and closed state from a float of ticks, and marks merge requests that moved since you opened them.
  - The involved list can be sorted by last activity, by when it was assigned to you, or by creation.
  - An open merge request can be edited in the window it was created with.
  - Issue search highlights and completes its filters, and `g?` explains the syntax.
  - Labels and people are picked from a list searched as you type.
  - Editing someone else's comment asks first.
- **salmon**:
  - `self.x` is followed to the assignments of that member.
  - In the pane, `r` toggles read steps, `R` refreshes, and `t` traces the symbol under the cursor.
  - Jumps between steps scroll smoothly.
  - A parameter's chain ends at its default when a caller omits it.
- **uatis**: the old-revision window drives the review too: walking changes, toggling the file list.

### Bug fixes

- Signature help no longer errors when no language server supports it.
- Clearing the session from a quick terminal no longer fails with E444.

## Week of 2026-11-09

### Features

- **nemeton**:
  - `<leader>mM` lists the open merge requests you are involved in, across every project.
  - `]m` walks every thread in the order of where its marker is now.
  - A refused merge request says why.
- **grannos**:
  - The statement that would run is highlighted.
  - The connection label moved to the winbar.
- **salmon**:
  - Read steps can be toggled.
  - The pane's header shows whether derive mode is on.
  - The pane's help opens in a floating window.
  - Stepping shows the steps around the current one.

### Bug fixes

- **grannos**: `:DbAttach` works again.
- **uatis**: coming back to Neovim leaves you in the window you were in.

## Week of 2026-11-02

### New plugins

- **salmon**: find where a variable's value comes from.
  - `<leader>ls` on a variable opens a side pane showing the chain of places its value went through: assignments, parameters and the arguments callers pass, imports, mutations.
  - `]s` and `[s` step along the chain in the code, and `]r` and `[r` switch between paths leading to a step.
  - The chain is also drawn in the sign column, and `K` on a step explains it.

### Features

- **Markdown**: `=` aligns tables.
- **File tree** (nvim-tree):
  - Prefix glyphs are gone.
  - Folders have a colour distinct from new files.
- **Colours**: terminals and fzf pickers use the colour scheme's palette.
- **Hover**: markdown escapes are hidden in hover floats, and reference links keep their brackets.
- **Sections**:
  - The pane refreshes when the buffer changes.
  - Each buffer of a tab can have its own sections pane.
- **fastapi**:
  - Path parameters are coloured in the explorer.
  - The jump picker names the tests.
- **grannos**: a result pane can refresh automatically.
- **uatis**: a file of the review can be picked by name.

### Bug fixes

- A colour scheme regression is fixed.
- **Sections**: closing the pane from a hover float no longer throws an error.
- **fastapi**: apps built by factories, re-exported or mounted as sub-apps are found, with their routes.

## Week of 2026-10-26

### New plugins

- **fastapi**: see a workspace's FastAPI apps, their routes and the tests that call them, without running any Python.
  - `<leader>Fe` opens the route explorer, which can be folded with the `z` keys.
  - `<leader>Fs` searches routes, and `<leader>Fj` jumps between a route and its tests.
  - `<leader>Fr` refreshes, though files are also analysed on open and save.
  - Lenses next to routes and tests link them to each other.
- **Blame** (uatis): `<leader>gi` shows who last wrote each line, and when, in the gutter of the buffer you are editing.
  - Lines you typed but didn't save show as `new`.
  - A pane above describes the commit of the lines under the cursor, with its patch in the file's colours.
- **To-do list** (nemeton): `<leader>mt` shows your GitLab to-do list, one kind at a time.

### Features

- **Debugger**:
  - A "Launch file with arguments" entry runs the current file with arguments.
  - FastAPI apps found in the workspace can be run in debug mode, on a free port.
  - `<leader>dpc` shows a real console pane, with colours.
- **diffview** is removed: uatis covers reviewing changes.
- **Sections**:
  - The pane is tied to the window it was opened from, and focuses the current section when opened.
  - `z` keys fold and unfold sections.
- **notes-todo**: the TODO list has a better layout.
- **grannos**:
  - Queries can take parameters.
  - The explorer and result panes are docked next to the query buffer and close with it.
  - DuckDB's load-from-CSV syntax is supported.
- **nemeton**:
  - Reviewers can be requested when opening a merge request, or after.
  - Labels show as chips in the project's colours.
  - `n` in the list shows every comment of the merge request under the cursor.
  - Open threads are listed newest first, with resolved ones last and summarised.

### Bug fixes

- `:qa` no longer closes buffers before warning about unsaved ones.
- Jumping to a breakpoint from the terminal works.
- Prompts no longer submit twice.
- **Sections**: Python classes with several parents are detected, and classes without one show no parentheses.
- **grannos**: large values (LOBs) open in a buffer again.

## Week of 2026-10-19

### Features

- **Debugger dataframe pane**: tables are drawn like grannos results.
- **Sections**:
  - Nested sections of help pages are shown.
  - The sidebar has a new look.

## Week of 2026-10-12

### New plugins

- **Issues** (nemeton): work with the project's GitLab issues from Neovim.
  - `<leader>mi` searches the project's issues as you type, and `<leader>moi` opens one by number.
  - An issue opens in a tab of its own, with its comments beside it.
  - Labels and assignees can be ticked on and off, and new issues filed.
  - Links to an issue of the project open it in its tab.

### Features

- **Scratch files**: `<leader>sS` greps inside scratch files.
- **Sections**: man pages and `:help` pages are supported.
- **Kubernetes**: `ExternalSecret` manifests are validated.
- **notes-todo**: TODO keywords have a new colour.
- **grannos**:
  - A result row can be opened in a window showing all its columns, which can be toggled.
  - A buffer can connect automatically on open, from a comment at its top.
  - Results can be exported as structured JSON.
  - Several DSL queries can be run as a batch.
  - `p` changes the session parameters.
  - An empty password no longer has to be confirmed.
- **nemeton**:
  - Opening a merge request by number moved to `<leader>mom`.
  - Refreshing a merge request also refreshes its pipeline.

### Bug fixes

- Cleaning up the session no longer deletes terminal buffers in the background.
- **grannos**:
  - Long lines keep their highlighting.
  - The result pane shows the right source query.

### Performance

- **grannos**: the backend starts faster.

## Week of 2026-10-05

### New plugins

- **notes-todo**: keep track of the TODO items scattered across markdown notes.
  - TODO and DONE are highlighted.
  - `]t` and `[t` jump to the next and previous TODO.
  - `<leader>T` lists the buffer's TODOs in a floating window.

### Features

- **Search**: `<leader>sfg` greps the current file.
- **Clipboard**: `<leader>y` works with motions too, e.g. `<leader>yip`.
- **Sessions**: clearing the session asks for confirmation first, and works even with unsaved buffers.
- **Sections**:
  - Database query files show nested sections and their descriptions.
  - In the sections pane, `<CR>` jumps to a section and `zc`, `zo` and `za` collapse and expand it.
- **YAML**: more kinds of files are validated against their schema.
- **Bash**: syntax highlighting through tree-sitter.
- **grannos**:
  - MongoDB operators come with their description.
  - PromQL files are detected automatically.
- **nemeton**:
  - Merge requests can be merged, closed, reopened, or switched between draft and ready from their window, after asking.
  - A CI job can be run again from the job list.
  - A merge request's title and description can be edited after creation.
  - In the comments window, each thread is a fold (`z` keys), and resolved ones start folded.
  - `K` on a link says where it goes.
  - Markdown in comments renders lists, `>>>` citations, tables of contents and formulas.
- **uatis**:
  - A definition moved to another file is shown as a move, in yellow, and `<C-]>` jumps to its other end.
  - Reviewing commit by commit starts at the branch's first commit.

### Bug fixes

- Neovim no longer becomes unstable at startup because of a corrupted history (shada) file.
- The debugger UI is more stable.
- **Debugger dataframe pane**:
  - Quotes in values and filters are escaped properly.
  - Sorting and filtering work on series.
  - No more crash when the cursor is not on a column.
- **grannos**: the query log is highlighted correctly.
- **nemeton**: a file the checkout removed has its buffer closed.

## Week of 2026-09-28

### New plugins

- **Revision history** (uatis): browse the history of a file, a directory or a selection of lines.
  - `<leader>gL` opens it, with each commit dated.
  - A commit opens on the first change it made, and `K` in the list says what it did to each file.
  - Files shown at a commit carry a card with the commit under the winbar.
  - The project can be opened as it was at a revision, with language servers working on it.

### Features

- **Sections**: SQL, MongoDB, Neo4j (Cypher), Lucene and PromQL files are supported.
- **Tabs**:
  - Closing a tab that has several windows asks first.
  - The last tab can no longer be closed.
- **Debugger**:
  - Your own code is highlighted in stack traces.
  - No more notification when the program raises an exception.
- **Completion**: directories are completed with a trailing slash.
- **grannos**:
  - The connection label shows the session parameters, which can be opened from the result pane.
  - Large columns are left-aligned.
- **nemeton**:
  - Approving a merge request is a toggle.
  - `K` on a note's head shows who reacted and exactly when it was written.
  - The comments window shows every thread whole, with resolved ones in green.
  - Where there is no browser, the open keys copy the link instead.
- **uatis**: a moved function is shown as removed from where it was.

### Bug fixes

- Confirming a completion works again, including in prompts.
- **grannos**: long error messages wrap in the connection dialog.

### Performance

- **nemeton**: the merge request list loads with one request per page.

## Week of 2026-09-21

### Features

- **nemeton**:
  - The comment composer completes issue (`#12`) and merge request (`!7`) numbers.
  - The new merge request form closes only with `q`.

## Week of 2026-09-14

### New plugins

- **Conflict review** (uatis): resolve a merge's conflicts where they are, with each conflict block compared word by word against its base.
  - The list shows the files the merge stopped on.
  - `]x` and `[x` move between conflict blocks, and `<leader>x` holds the resolution keys.
  - `K` on a marker shows the commit it names.
- **File history** (nemeton): `:Nemeton history` lists every commit that touched the current file, or the selected lines, and what each did to it.
  - `<CR>` on a commit opens its patch.
  - Works without a review open.

### Features

- **Tabs**: `<C-w>U` reopens the last closed tab.
- **Clipboard**: `<leader>y` in visual mode copies through the terminal (OSC 52); links copied from nemeton go the same way.
- **Debugger**:
  - The exception is shown when the debugger stops on one.
  - Values shown at the end of lines are cleared when the session ends.
  - `<leader>dC` asks for the breakpoint condition in a better prompt.
- **Python**: completion works from the middle of a string.
- **Scratch files**: the project's own scratch files are listed before global ones.
- **grannos**:
  - `p` pins a result pane, so the next query's result opens beside it.
  - `R` re-runs the query of a result pane.
  - Completion for MongoDB, Lucene and PromQL queries.
  - Histograms of results over time.
  - The column picker is smoother, and picked columns are remembered per connection.
- **nemeton**:
  - Resolving a thread moves the review on to the next one.
  - Resting the cursor on a reaction shows who gave it.
  - Links to files of the repository, issues and merge requests can be followed.
  - Merge requests whose branch was deleted can still be checked out.
- **uatis**:
  - `K` shows the commit that last touched the block under the cursor.
  - A review names its tab after the revision it is about.

### Bug fixes

- Diagnostics no longer hide git signs.
- **grannos**:
  - Creating a connection from the picker asks for the password again.
  - Completion no longer crashes in some cases.

## Week of 2026-09-07

### Features

- **Clipboard**:
  - `<leader>Oc` toggles copying through the terminal (OSC 52), which works over SSH.
  - The clipboard can also be set to pick its backend automatically.
- **Tabs**: `<C-w>N` opens a new tab and asks for its name.
- **Sections**: `gs` jumps to a section of the current file from a picker.
- **Diagnostics**:
  - The diagnostics float shows only the diagnostics under the cursor, in a rounded border.
  - Underlines are drawn as undercurls inside tmux.
- **Scratch files** are stored in the standard data directory.
- **Search**: scoped searches include git-ignored files.
- `:help utilities` documents the conf's own utilities.
- **grannos**:
  - `<leader>bd` disconnects the current buffer.
  - Attaching a buffer to a connection opens a picker.
  - Session parameters and the columns picked for a result are remembered across restarts.
  - `S` saves a large value (LOB) to disk.
  - Running several queries shows their progress.
  - Neo4j queries get completion.
- **nemeton**:
  - `<leader>mo` opens a merge request by its number.
  - `<leader>mL` copies a permalink to the current line.
  - Links to another comment can be followed to its thread.
  - Comments closed unsent are restored next time.
  - Emoji reactions are shown on comments.
  - The code a thread is about is shown with its syntax colours, saying what became of each line.
  - Comments can be made on lines the change deleted.
- **uatis**:
  - Chunks and files can be marked as read with `x`, and the list shows how far through the review you are.
  - Removed lines are no longer struck through.
  - Files too large for difftastic are compared in pieces.
  - `q` ends a review of a single commit.

### Bug fixes

- The debugger no longer breaks when the program crashes.
- **grannos**: closing a pane puts the cursor back where it was, and results with line breaks display correctly.
- **nemeton**:
  - Comments on renamed files point at the right file.
  - A server error while publishing no longer loses the comment.

## Week of 2026-08-31

### New plugins

- **nemeton**: review GitLab merge requests where you read the code, through the `glab` CLI.
  - `<leader>ml` lists the project's open merge requests with their CI status, approvals, size and comment counts.
    Opening one checks out its branch and fetches every discussion.
  - Lines with a thread are marked in the gutter, and `]m` walks to the next thread that awaits an answer.
  - Reviewing:
    - `<leader>mx` shows the conversations in a pane beside the code, and `<leader>mp` peeks at the thread on the current line.
    - `<leader>ma` comments on the line or selection, and `<leader>ms` suggests a change to the selected lines.
    - Threads can be replied to, resolved and reopened.
  - `<leader>md` shows the merge request itself, and `<leader>mq` ends the review.
  - Commits mentioned in comments open in uatis.

### Features

- **grannos**:
  - Completion of tables, columns and keywords in query buffers.
  - The query log picker shows each query's date.
  - Exported results open in the same tab, and an already open result window is reused.
- **uatis**:
  - A review can start from a revision you pick, not only the fork point, and cover part of the tree.
  - `]c` stops at each change, and continues into the next file.
  - The header names the commit, with its message a keypress away.
  - `:help uatis` documents the plugin.
- **Buffers**: `<leader>vsd` drops background buffers.
- **Search**: `<leader>sg` in visual mode greps the selection.
- **Sections**: Lua functions defined as `M.name()` are listed.
- Updated plugins: fzf-lua, nvim-dap-ui, neotest and neotest-python.

### Bug fixes

- File and buffer previews in pickers work again.
- **grannos**:
  - The "remember password" checkbox keeps its state.
  - A multi-line database error no longer crashes the connections panel.

## Week of 2026-08-24

### New plugins

- **uatis**: review a git branch while reading the code, rather than a patch.
  - Each file is shown as it is now, with what it replaced drawn around it, and stays editable.
  - Diffs come from difftastic, which compares syntax rather than lines, so reindented or moved code doesn't read as rewritten.
  - `<leader>gu` starts a review against the fork point of the base branch, with the list of changed files beside the code.
    Every file you open is annotated until `<leader>gu` ends the review.
  - `<leader>gB` picks the base branch, and `:Uatis <gitref>` compares against any other revision.

### Features

- **grannos**:
  - S3 buckets and MongoDB GridFS files can be browsed, and their files opened in a buffer with `o`.
  - Prometheus metrics can be previewed.
  - The explorer can search for a table or column by name.
  - Messages from the database are shown with the results.
  - Hovering a result and hovering a symbol use separate keys.
  - `:checkhealth grannos` checks the install.

### Bug fixes

- **grannos**:
  - S3 connections work.
  - The connection state is cleared when the backend crashes.

## Week of 2026-07-27

### New plugins

- **grannos**: a database client in Neovim, to write queries in a buffer and browse their results and the database's schema.
  - Supports SQL databases (PostgreSQL, SQL Server, Oracle, ...), Neo4j, Prometheus, MongoDB and S3, through the separately installed grannos backend.
  - Connections:
    - `<leader>bC` opens the connections panel, to create, edit, test and group connections.
    - `<leader>ba` attaches the current buffer to a connection.
    - `<leader>bp` sets session parameters.
  - Queries:
    - `<leader>be` runs the query under the cursor or the selection.
    - `<leader>bA` aborts the running query.
    - `<leader>bs` saves a query and `<leader>bl` loads a saved one.
    - `<leader>bL` browses the log of executed queries.
  - Results:
    - Shown in a pane with paging and the query's duration.
    - Columns can be picked and reordered, and results exported.
  - Schema:
    - `<leader>bx` opens the explorer, to browse and preview tables.
    - `K` describes a table, column or index, and tables can be shown as a diagram of their relationships.
  - `<leader>bh` shows the help of the connection's driver.

## Week of 2026-07-20

### New plugins

- **Tab names** (utilities): give tabs a name to tell them apart.
  - `:TabName <name>` names the current tab.

### Features

- **Sections**:
  - PromQL files are supported.
  - Sections are collapsed by default.

## Week of 2026-07-13

### Features

- **Windows**: `<leader>f` lets you pick any window to focus, not only a floating one.

### Bug fixes

- The Lua language server is found again.

### Performance

- Typing is smoother:
  - Completion waits less between keystrokes.
  - `mini.ai` text objects search a smaller area around the cursor.
  - Updates that wait for a pause in typing (`updatetime`) wait 400ms.
- Saving a Python file waits less for ruff.

## Week of 2026-06-29

### Features

- **Tabs**: `<C-w>Q` closes the current tab.
- **lazygit**: when its terminal is not focused, it scrolls with new output.

## Week of 2026-06-22

### Features

- **Prompts** (suit.nvim): secrets can be pasted.

## Week of 2026-06-08

### Features

- **Prompts** (suit.nvim): secret values can be typed without being shown.

### Bug fixes

- The LSP restart keymap works again on Neovim 0.12.
- Picking from a list in a prompt is more resilient to invalid choices.

## Week of 2026-06-01

### Features

- **Windows**: `<C-Up>`, `<C-Down>`, `<C-Left>` and `<C-Right>` resize the current window.
- **Search**: `<leader>sli` searches the incoming calls of the symbol under the cursor.
- **Git**: `<leader>gl` opens lazygit in a floating window.
- **Python**: completing a function adds its parentheses.
- **Markdown**: YAML code blocks are highlighted.
- **vim-maximizer** is removed, and with it the `<leader>m` toggle to maximize a window.
- Updated plugins: fzf-lua, nvim-tree, nvim-lspconfig, mini, neotest, nvim-treesitter-context, plenary and the sonokai colour scheme, along with the Python syntax parser.

### Bug fixes

- `h` works well with flash.nvim again.
- **class-peek**: folds and symbol locations are right.
- **Debugger dataframe pane**: closing its window no longer causes errors.
- No more deprecation warnings on Neovim 0.12.
- Python syntax highlighting is fixed.

## Week of 2026-05-18

### Features

- **class-peek**:
  - Moved from `<leader>P` to `<C-k>`.
  - Public methods are listed before attributes.
- **Debugger**:
  - `<leader>dE` shows the value of a multiline string expression in a floating window, closed with `q`.
  - `<leader>dB` erases every breakpoint.
- **Debugger dataframe pane**: `c` jumps to a column.

### Bug fixes

- **class-peek**: the public methods section is no longer folded on opening.

## Week of 2026-05-11

### New plugins

- **class-peek**: see the structure of a class (attributes and methods, inherited ones included) in a floating window.
  - `<leader>P` on a class opens it.
  - Sections can be collapsed, items are sorted alphabetically, and overloaded and async methods are shown as such.
  - `q` closes it.

### Features

- **Python**:
  - `<leader>r` runs the current file.
  - In visual mode, `<leader>r` sends the selection to the REPL.
- **Debugger**: the line the debugger is stopped on is highlighted.
- **Markdown**: XML code blocks are highlighted.

### Bug fixes

- **Sections**: Lua methods are listed.
- **Terminals**: `<leader>p` sends the selection to the terminals again.

## Week of 2026-05-04

### Features

- **Debugger dataframe pane**: `<leader>dI` reuses an open pane rather than opening a new one.

## Week of 2026-04-27

### Features

- **Debugger dataframe pane**:
  - Splitting the pane moved from `v` to `|`, and `_` splits it horizontally.
  - Expressions can span several lines.
- **Search**: `<leader>k` also lists methods.

### Bug fixes

- **Debugger dataframe pane**: refreshing reloads the data instead of showing a cached table.
- CSV tables with line breaks inside quoted values display correctly.
- Copying to the clipboard no longer freezes in tmux over SSH.

## Week of 2026-04-20

### Features

- **Peek definition**:
  - Moved from `<leader>lp` to `<leader>p` in normal mode.
  - Shows up to 80 lines.
- **Debugger dataframe pane**:
  - Tables can be sorted by several columns.
  - Truncated tables show truncation marks at the pane's edges.
  - `+` and `-` resize the pane.
- **Colours**: vertical splits and inactive status lines stand out better.

## Week of 2026-04-13

### Features

- **Peek definition**: `<leader>lp` shows the definition of the symbol under the cursor in a floating window, without leaving the current file.
- **Debugger dataframe pane**:
  - `H` and `L` scroll the table sideways, keeping cell borders visible.
  - Filters accept double-quoted strings, e.g. `= "foo"`.
  - A failing expression shows the expression with its error, and the previous table is kept.
- **Python**: ruff's file watcher goes through the ruff language server.

### Bug fixes

- **Debugger dataframe pane**:
  - Long values are no longer cut by the debugger.
  - Empty series and dataframes no longer crash the pane.
  - The help no longer lists keys twice.
- CSV tables are parsed correctly in more cases.
- The first ruff command no longer warns about offset encoding.

### Performance

- **Debugger dataframe pane**: sorted and filtered tables are cached.

## Week of 2026-04-06

### Features

- **Python** (ruff):
  - Code is formatted and auto-fixed before saving.
  - Importing a symbol from completion sorts the imports.
  - `<leader>lw` toggles ruff's file watcher.
- **Search**:
  - `<leader>o` and `<leader>swf` list test files after the others.
  - Symbol results starting with what you typed come first.
  - References from test modules come last.
- **Diagnostics** are no longer shown as text at the end of lines.
- **Completion**:
  - Local symbols are marked as such.
  - The buffer-words source (cmp-buffer) is removed.
- **Debugger dataframe pane**:
  - `<leader>dI` opens the dataframe under the cursor, or the selected expression.
  - In the pane:
    - `s` sorts by the column under the cursor.
    - `f` filters that column, `F` clears its filter.
    - `v` splits the pane to view another dataframe, `q` closes it.
    - `d` clears the expression.
    - `g?` lists the pane's keys.
- **Sections**: the sidebar's width adapts to its content.
- Updated plugins: fzf-lua, nvim-cmp, nvim-lspconfig, nvim-dap-ui, neotest and neotest-python.

### Bug fixes

- Completing an import keeps its context.
- Ruff's auto-fix no longer appends its message at the end of the file.

## Week of 2026-03-30

### Features

- **Search**: `<leader>slr` searches the references of the symbol under the cursor, replacing the incoming calls search.
- **Terminals**: `<leader>p` in visual mode sends the selection to every terminal of the tab, not just one.
- **Sections** sidebar:
  - XML, JSON and YAML files are supported.
  - Parameters of functions are highlighted.
  - The current section follows the cursor.
  - Sections on the same line can be navigated.
  - Jumping to a section no longer sends you back to the source buffer automatically.
- **Debugger dataframe pane**: up to 1000 rows are shown.
- **Options**: `<leader>Os` toggles the limit on how far into long lines syntax is highlighted (`synmaxcol`).

### Bug fixes

- **Sections**:
  - Python sections are listed correctly again, including `except*` blocks.
  - Closing the window a sections pane follows no longer throws an error.
- CSV tables with empty lines are parsed correctly.

### Performance

- **Sections**: navigating between sections is faster.

## Week of 2026-03-23

### Bug fixes

- **Debugger**: completion in the debugger prompts offers only what the debug session knows, without file paths.

## Week of 2026-03-16

### Features

- **Search**: `<leader>k` searches the workspace for classes, interfaces, enums, functions and constants, instead of every symbol. `<leader>slc` is gone.
- **Debugger**:
  - Leaving the "Command:" prompt empty, or cancelling it, aborts the run.
  - Dataframe expressions are typed in a floating Python prompt with completion from the debug session.
  - Errors in the dataframe pane show the error message only.
- **LSP**: attaching a language server no longer changes the `scroll` setting.

## Week of 2026-03-09

### Bug fixes

- **Debugger dataframe pane**:
  - Missing values show as `pd.NA` instead of an empty cell.
  - An empty last cell of a row is displayed.

## Week of 2026-02-02

### Bug fixes

- The bytes view toggle in the statusline works again.

## Week of 2026-01-26

### Features

- **Search**: `<leader>slc` searches the classes of the workspace.

## Week of 2026-01-19

### Features

- **Python**: the ty language server replaces basedpyright.
- **Code actions**: the "Ignore ... for this line" quick fixes are no longer offered.
- **Completion**:
  - Fewer suggestions: at most 20 from the language server, 10 from paths and 10 from the buffer.
  - The detail next to a suggestion is shown only when it is an import path.
- **Debugger**:
  - Conditional breakpoints show as a yellow circle.
  - Toggling a conditional breakpoint moved from `<leader>do` to `<leader>dC`.

### Bug fixes

- The selected completion suggestion is highlighted again.
