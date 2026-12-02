# ambactos.nvim

`vim.ui.input` and `vim.ui.select` drawn with
[common.nvim](../common.nvim)'s prompt and menu, so the questions every
plugin asks look like the rest of the editor.

```
╭──────────── Save to ─────────────╮      ╭─────── Driver ─────────╮
│queries/al                        │      │ › / to filter          │
╰─queries/alpha.sql ───────────────╯      │ 1 PostgreSQL           │
  queries/alpine.sql                      │ 2 SQLite               │
                                          ╰────────────────────────╯
```

Needs Neovim 0.10 or newer and common.nvim.

## Setup

```lua
require("ambactos").setup()            -- both
require("ambactos").setup({ select = false })  -- input only
require("ambactos").restore()          -- put back what was there
```

Nothing happens until `setup()`.

## `vim.ui.input`

A one-line float with the prompt as its title.

- `default` is on the line to start with.
- `completion` is kept: any `:command -complete` spec (`"file"`,
  `"customlist,MyFunc"`, ...) is offered in a menu as you type. This is
  the reason the plugin exists: most replacements drop it.
- `highlight` colours the line as it is typed.
- `secret = true`, which some plugins pass for a password, draws the line
  as dots and turns completion off.
- `<CR>` confirms the line as typed (untrimmed); `<Esc>`, `<C-c>`, `q`
  in normal mode or leaving the window cancels with `nil`.

## `vim.ui.select`

common.menu: numbered rows under a filter line.

- `j`/`k` move, `1`-`9` choose a row, `<CR>` chooses the selected one.
- `/` filters by every word typed; `<C-n>`/`<C-p>` move while filtering
  and `<Esc>` goes back to the rows. A list of more than ten opens in the
  filter.
- `format_item` draws each item; `kind = "codeaction"` adds the name of
  the language server each action comes from.
- An empty list answers `nil` at once, with a message.

## Highlights

`AmbactosSecret` (the dots), `AmbactosHint` (the server name), plus
common.nvim's `CommonMenu*` groups and the floats' `NormalFloat` and
`FloatBorder`.

## Tests

```sh
./tests/run.sh      # headless nvim, plenary; finds ../common.nvim
./tests/check.sh    # luacheck, stylua and the suite
```
