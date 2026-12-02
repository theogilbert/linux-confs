-- `vim.ui.input` as common.prompt: a one-line float with the prompt in
-- its border, and `completion` kept -- the half of the contract the
-- usual replacements drop, which is the reason this one exists.

local prompt = require("common.prompt")
local util = require("ambactos.util")

local M = {}

local ns = vim.api.nvim_create_namespace("ambactos_secret")

--- The candidates for `line` from a `completion` spec, as `:command
--- -complete` takes it ("file", "customlist,MyFunc", ...). Each
--- replaces the whole line: `getcompletion()` answers with what the
--- line becomes, a path with its directory.
function M.completer(spec)
  return function(line)
    local ok, found = pcall(vim.fn.getcompletion, line, spec)
    if not ok then
      return {}, 1
    end
    return found, 1
  end
end

--- The line drawn as dots over what is typed. The text is in the buffer
--- (a scratch one, wiped on close, with no undo kept) but never on
--- screen.
local function mask(buf)
  local function draw()
    if not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    local line = vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] or ""
    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    local n = vim.fn.strchars(line)
    if n > 0 then
      vim.api.nvim_buf_set_extmark(buf, ns, 0, 0, {
        virt_text = { { ("•"):rep(n), "AmbactosSecret" } },
        virt_text_pos = "overlay",
      })
    end
  end
  vim.bo[buf].undolevels = -1
  vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "TextChangedP" }, {
    buffer = buf,
    callback = draw,
  })
  draw()
end

--- `vim.ui.input(opts, on_confirm)`.
---
--- `opts.prompt`     -- the title
--- `opts.default`    -- the line to start with
--- `opts.completion` -- a `-complete` spec, offered as it is typed
--- `opts.highlight`  -- `f(text)` -> `{ { from, to, group } }`
--- `opts.secret`     -- not in the contract, asked for by some plugins:
---                      drawn as dots, no completion
---
--- `on_confirm(text)` with the line as typed, untrimmed -- a password
--- may end in a space -- or `on_confirm(nil)` where dismissed.
function M.input(opts, on_confirm)
  opts = opts or {}
  local done = false
  local function answer(text)
    if not done then
      done = true
      on_confirm(text)
    end
  end

  local secret = opts.secret == true
  local completion = not secret and opts.completion or nil
  local raw = nil
  local _, buf = prompt.open({
    title = util.title(opts.prompt, "Input"),
    text = opts.default,
    items = completion and M.completer(completion) or nil,
    live = completion ~= nil,
    menu = false,
    paint = (not secret and type(opts.highlight) == "function") and opts.highlight or nil,
    on_cancel = function()
      answer(nil)
    end,
  }, function()
    answer(raw)
  end)

  -- common.prompt answers trimmed; the contract is the line as typed. So
  -- `<CR>` takes the line first and then lets the prompt close.
  local function accept()
    raw = vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] or ""
    prompt.accept()
  end
  vim.keymap.set({ "i", "n" }, "<CR>", accept, { buffer = buf, nowait = true, silent = true })

  if secret then
    mask(buf)
  end
end

return M
