-- Loaded at startup: the command and the `lebor://` buffers. Nothing
-- is read until one of them is used.
if vim.g.loaded_lebor then
  return
end
vim.g.loaded_lebor = true

vim.api.nvim_create_autocmd("BufReadCmd", {
  group = vim.api.nvim_create_augroup("Lebor", { clear = true }),
  pattern = "lebor://*",
  callback = function(ev)
    require("lebor.page").read_cmd(ev.buf)
  end,
})

--- `slug[@version]` and `page[#anchor]` of `:Lebor open`.
local function open_args(args)
  local target = {}
  if args[1] then
    target.slug, target.version = args[1]:match("^([^@]+)@?(.*)$")
    if target.version == "" then
      target.version = nil
    end
  end
  if args[2] then
    target.page, target.anchor = args[2]:match("^([^#]*)#?(.*)$")
    if target.page == "" then
      target.page = nil
    end
  end
  return target
end

--- Whether `word` names a built doc set: `pandas`, `python@3.12`.
local function is_docset(word)
  local slug = word and word:match("^([^@]+)")
  return slug ~= nil and require("lebor.store").docsets()[slug] ~= nil
end

local commands = {
  search = function(args)
    local docset = is_docset(args[1]) and table.remove(args, 1) or nil
    require("lebor").search(#args > 0 and table.concat(args, " ") or nil, docset)
  end,
  open = function(args)
    require("lebor").open(open_args(args))
  end,
  symbol = function()
    require("lebor").symbol()
  end,
  link = function()
    require("lebor").link()
  end,
  version = function(args)
    require("lebor").version(args[1])
  end,
}

vim.api.nvim_create_user_command("Lebor", function(opts)
  local args = opts.fargs
  local name = table.remove(args, 1) or "search"
  local fn = commands[name]
  if not fn then
    vim.notify("lebor: no subcommand " .. name, vim.log.levels.ERROR)
    return
  end
  fn(args)
end, {
  nargs = "*",
  desc = "lebor: offline docs",
  complete = function(lead, line)
    local words = vim.split(line, "%s+", { trimempty = true })
    local n = #words + (lead == "" and 1 or 0)
    local out = {}
    if n == 2 then
      out = vim.tbl_keys(commands)
    elseif n == 3 and words[2] == "version" then
      local ok, store = pcall(require, "lebor.store")
      local ctx = require("lebor.page").context()
      local versions = ok and ctx and store.docsets()[ctx.slug] or {}
      out = vim.deepcopy(versions)
    elseif n == 3 and (words[2] == "open" or words[2] == "search") then
      for slug, versions in pairs(require("lebor.store").docsets()) do
        table.insert(out, slug)
        for _, v in ipairs(versions) do
          table.insert(out, slug .. "@" .. v)
        end
      end
    end
    table.sort(out)
    return vim.tbl_filter(function(s)
      return s:sub(1, #lead) == lead
    end, out)
  end,
})
