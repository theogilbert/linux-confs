# Changelog

What changed each week for users of this Neovim configuration and its plugins.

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
  - The explorer's winbar shows whether a symbol index is built.
  - `<M-BS>` deletes the word before the cursor in form fields.
  - Driver help renders with render.nvim and can be browsed with outline plugins.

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
- **Profiler**: find out what makes the editor slow.
  - `<leader>Op` starts profiling, and stops it once the slowdown is reproduced.
  - The report, written to `~/nvim-profile-*.txt`, lists the slowest Lua and Vimscript functions, and the time spent in Neovim itself.

### Features

- **Keymaps**:
  - DAP breakpoints search moved from `<leader>sdb` to `<leader>sDb`, freeing `<leader>sd` for docs.
  - The DAP UI toggle `<leader>dU` is gone.
- **Tabs**: `<leader><Tab>` opens a tab picker that lists tabs by name; type a tab's digit to jump to it.
- **Debugger**: `<leader>dw` adds the selection or the symbol under the cursor to the watches.
- **Notes entries search**:
  - Tolerates typos.
  - Ranks entries by how well they match, showing the best matches newest first.
  - Highlights matches in the preview.
  - Lists as many entries as fit in the picker.
  - Keeps the date in view on long entries.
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
- The notes entries picker stays open on fzf versions before 0.67.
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
