-- Code coloured as its language: a command in a tool's line or in the
-- question whether it may run. By treesitter where this nvim
-- has a parser and highlights for the language, in one group otherwise.
local M = {}

--- `{ from, to, group }` byte spans over `text`, line breaks counted,
--- the whole of it in `fallback` first so that what treesitter leaves
--- out is coloured too.
function M.spans(text, lang, fallback)
  local out = { { 0, #text, fallback } }
  local ok, parser = pcall(vim.treesitter.get_string_parser, text, lang)
  if not ok or not parser then
    return out
  end
  local okq, query = pcall(vim.treesitter.query.get, lang, "highlights")
  if not okq or not query then
    return out
  end
  local okp, trees = pcall(parser.parse, parser)
  if not okp or not trees or not trees[1] then
    return out
  end
  for id, node in query:iter_captures(trees[1]:root(), text) do
    local name = query.captures[id]
    local _, _, from, _, _, to = node:range(true)
    if to > from and not name:find("^_") and name ~= "spell" then
      table.insert(out, { from, to, "@" .. name .. "." .. lang })
    end
  end
  return out
end

--- The same as segments `{ { text, group } }`, for a float or virtual
--- text: each byte coloured by the last span over it.
function M.segments(text, lang, fallback)
  local spans = M.spans(text, lang, fallback)
  local group = {}
  for _, s in ipairs(spans) do
    for i = s[1] + 1, s[2] do
      group[i] = s[3]
    end
  end
  local segs, from = {}, 1
  for i = 2, #text + 1 do
    if i > #text or group[i] ~= group[from] then
      table.insert(segs, { text:sub(from, i - 1), group[from] })
      from = i
    end
  end
  return segs
end

return M
