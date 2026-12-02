local M = {}

--- A prompt as a window title: "Driver:" and "title: " are written for
--- a line that the answer follows, and a border title has nothing after
--- it.
function M.title(prompt, fallback)
  local t = vim.trim(tostring(prompt or ""))
  t = t:gsub("%s*:+$", "")
  return t ~= "" and t or fallback
end

return M
