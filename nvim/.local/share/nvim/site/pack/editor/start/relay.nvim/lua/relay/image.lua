-- An image pasted into the prompt, as claude's own prompt takes one
-- (`<C-v>`): read from the system clipboard, which a terminal's paste
-- never carries, written to a file, and shown as `[Image #1]`. What is
-- sent is `[Image #1: <file>]`, and to an agent that takes images, the
-- image itself with the message.
local config = require("relay.config")

local M = {}

local function dir()
  return vim.fn.stdpath("cache") .. "/relay/images"
end

-- The extension and the media type of each image type a clipboard may
-- hold, in the order one is preferred.
local TYPES = {
  { "image/png", "png" },
  { "image/jpeg", "jpg" },
  { "image/gif", "gif" },
  { "image/webp", "webp" },
}

local MEDIA = { png = "image/png", jpg = "image/jpeg", jpeg = "image/jpeg", gif = "image/gif" }
MEDIA.webp = "image/webp"

local function run(cmd)
  if vim.fn.executable(cmd[1]) == 0 then
    return nil
  end
  local ok, out = pcall(function()
    return vim.system(cmd, { text = false }):wait(3000)
  end)
  if not ok or out.code ~= 0 or not out.stdout or out.stdout == "" then
    return nil
  end
  return out.stdout
end

-- The best image type of those `listed` (one per line).
local function pick(listed)
  local have = {}
  for t in (listed or ""):gmatch("[^\r\n]+") do
    have[vim.trim(t)] = true
  end
  for _, t in ipairs(TYPES) do
    if have[t[1]] then
      return t
    end
  end
end

--- The clipboard's image, as `bytes, extension`; nil where it holds
--- none, or there is no tool to read it with: `wl-paste` on Wayland,
--- `xclip` on X11, `pngpaste` on macOS.
function M.clipboard()
  if vim.env.WAYLAND_DISPLAY and vim.env.WAYLAND_DISPLAY ~= "" then
    local t = pick(run({ "wl-paste", "--list-types" }))
    if t then
      return run({ "wl-paste", "--no-newline", "--type", t[1] }), t[2]
    end
  end
  if vim.env.DISPLAY and vim.env.DISPLAY ~= "" then
    local t = pick(run({ "xclip", "-selection", "clipboard", "-t", "TARGETS", "-o" }))
    if t then
      return run({ "xclip", "-selection", "clipboard", "-t", t[1], "-o" }), t[2]
    end
  end
  if vim.fn.has("mac") == 1 then
    local bytes = run({ "pngpaste", "-" })
    if bytes then
      return bytes, "png"
    end
  end
  return nil
end

-- Images older than `prompt.paste.keep` days, gone.
local function tidy()
  local keep = config.prompt.paste and config.prompt.paste.keep
  if not keep then
    return
  end
  local cutoff = os.time() - keep * 86400
  for name, kind in vim.fs.dir(dir()) do
    local path = dir() .. "/" .. name
    local stat = kind == "file" and vim.uv.fs_stat(path)
    if stat and stat.mtime.sec < cutoff then
      os.remove(path)
    end
  end
end

-- `bytes` written to a file of its own; its path, or nil.
local function save(bytes, ext)
  vim.fn.mkdir(dir(), "p")
  pcall(tidy)
  local path = ("%s/image-%s-%d.%s"):format(
    dir(),
    os.date("%Y%m%d-%H%M%S"),
    vim.uv.hrtime() % 1e6,
    ext
  )
  local f = io.open(path, "wb")
  if not f then
    return nil
  end
  f:write(bytes)
  f:close()
  return path
end

--- Pastes the clipboard's image at the cursor of prompt buffer `buf`
--- (0: the current one) as `[Image #n]`. False where the buffer takes
--- no paste or the clipboard has no image.
function M.paste(buf)
  local handle = require("common.paste").handle(buf)
  if not handle then
    return false
  end
  local bytes, ext = M.clipboard()
  local path = bytes and save(bytes, ext)
  if not path then
    return false
  end
  local n = 1
  for _, p in ipairs(handle.pasted) do
    if p.image then
      n = n + 1
    end
  end
  handle.place(
    ("[Image #%d]"):format(n),
    ("[Image #%d: %s]"):format(n, path),
    { file = path, binary = true, image = true }
  )
  return true
end

--- Binds `keys.image` in insert mode in prompt buffer `buf`: an image
--- in the clipboard pasted, else the key as it is (`<C-v>`, a character
--- typed as it is).
function M.bind(buf)
  local key = config.keys.image
  if not key or key == "" then
    return
  end
  vim.keymap.set("i", key, function()
    if not M.paste(buf) then
      vim.api.nvim_feedkeys(vim.keycode(key), "n", false)
    end
  end, { buffer = buf, nowait = true, silent = true, desc = "relay: paste an image" })
end

--- The images in `text`, as `[Image #n: <file>]` puts them: `{ path,
--- media }` each, of the files still there.
function M.of(text)
  local out = {}
  for path in (text or ""):gmatch("%[Image #%d+: (.-)%]") do
    local ext = path:match("%.(%w+)$")
    local media = ext and MEDIA[ext:lower()]
    if media and vim.fn.filereadable(path) == 1 then
      table.insert(out, { path = path, media = media })
    end
  end
  return out
end

-- `path`'s bytes in base64.
local function encoded(path)
  local f = io.open(path, "rb")
  if not f then
    return nil
  end
  local bytes = f:read("*a")
  f:close()
  return vim.base64.encode(bytes)
end

--- A message as claude's stream-json takes it: `text` as it is where it
--- has no image, else a text block and an image block for each.
function M.claude_content(text)
  local images = M.of(text)
  if #images == 0 then
    return text
  end
  local blocks = { { type = "text", text = text } }
  for _, img in ipairs(images) do
    local data = encoded(img.path)
    if data then
      table.insert(blocks, {
        type = "image",
        source = { type = "base64", media_type = img.media, data = data },
      })
    end
  end
  return blocks
end

--- A prompt as ACP takes it: a text block, and where the agent takes
--- images (`images`), an image block for each.
function M.acp_prompt(text, images)
  local blocks = { { type = "text", text = text } }
  if not images then
    return blocks
  end
  for _, img in ipairs(M.of(text)) do
    local data = encoded(img.path)
    if data then
      table.insert(blocks, { type = "image", mimeType = img.media, data = data })
    end
  end
  return blocks
end

--- The text of a message claude replays, whether a string or blocks.
function M.text_of(content)
  if type(content) == "string" then
    return content
  end
  if type(content) == "table" then
    for _, b in ipairs(content) do
      if type(b) == "table" and b.type == "text" then
        return b.text
      end
    end
  end
  return nil
end

return M
