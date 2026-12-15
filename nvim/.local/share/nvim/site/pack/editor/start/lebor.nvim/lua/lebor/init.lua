-- lebor.nvim: offline documentation, as markdown, in a tab of its own.
local config = require("lebor.config")

local M = {}

--- Overlays `opts` onto the defaults and binds the keys. Every key may
--- be `false` to leave it unbound.
function M.setup(opts)
  opts = opts or {}
  for k, v in pairs(opts) do
    if type(v) == "table" and type(config[k]) == "table" and not vim.islist(v) then
      config[k] = vim.tbl_deep_extend("force", config[k], v)
    else
      config[k] = v
    end
  end
  require("lebor.store").reset()
  M.bind()
end

local bound = {}
local group = vim.api.nvim_create_augroup("LeborKeys", { clear = true })

local function bind_symbol(buf)
  local lhs = config.keys.symbol
  if lhs and lhs ~= "" then
    vim.keymap.set("n", lhs, function()
      M.symbol()
    end, { buffer = buf, desc = "lebor: docs of the symbol under the cursor" })
  end
end

--- The global keys. Bound again by every `setup`, the old ones first
--- taken away.
function M.bind()
  for _, lhs in ipairs(bound) do
    pcall(vim.keymap.del, "n", lhs)
  end
  bound = {}
  vim.api.nvim_clear_autocmds({ group = group })
  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    pattern = "python",
    callback = function(ev)
      bind_symbol(ev.buf)
    end,
  })
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == "python" then
      bind_symbol(buf)
    end
  end
  for slug, lhs in pairs(config.keys.search or {}) do
    if lhs and lhs ~= "" then
      vim.keymap.set("n", lhs, function()
        M.search(nil, slug)
      end, { desc = ("lebor: search the %s docs"):format(slug) })
      table.insert(bound, lhs)
    end
  end
end

--- The doc set and version to search or look up in: the doc page's own
--- in a doc page, else Python.
function M.scope(buf)
  local ctx = require("lebor.page").context()
  if ctx then
    return ctx.slug, ctx.version
  end
  return "python", require("lebor.version").pick(buf)
end

--- The version of `slug` meant when none is named: the doc page's, the
--- project's for Python, else the newest.
function M.default_version(slug)
  local ctx = require("lebor.page").context()
  if ctx and ctx.slug == slug then
    return ctx.version
  elseif slug == "python" then
    return require("lebor.version").pick()
  end
  return require("lebor.store").latest(slug)
end

--- The search picker, `query` in its prompt. `docset` (`pandas`,
--- `python@3.12`) picks the doc set, else the doc page's or Python.
function M.search(query, docset)
  local store = require("lebor.store")
  local missing = store.missing()
  if missing then
    vim.notify(missing, vim.log.levels.ERROR)
    return
  end
  local slug, version
  if docset then
    slug, version = docset:match("^([^@]+)@?(.*)$")
    if version == "" then
      version = M.default_version(slug)
    end
  else
    slug, version = M.scope()
  end
  if not version then
    vim.notify(("lebor: no %s docs built"):format(slug), vim.log.levels.WARN)
    return
  end
  require("lebor.picker").open(slug, version, { query = query })
end

--- The docs of the symbol under the cursor in Python code: its entry
--- where the LSP's definition names one, a shortlist where it names
--- several, else the picker with the expression under the cursor.
function M.symbol()
  local store = require("lebor.store")
  local missing = store.missing()
  if missing then
    vim.notify(missing, vim.log.levels.ERROR)
    return
  end
  local buf = vim.api.nvim_get_current_buf()
  local version = require("lebor.version").pick(buf)
  local index = version and store.index("python", version)
  if not index then
    vim.notify("lebor: no python docs built", vim.log.levels.WARN)
    return
  end
  local expr = vim.fn.expand("<cexpr>")
  local resolve = require("lebor.resolve")
  local picker = require("lebor.picker")
  resolve.at_cursor(buf, function(def)
    local hits, query
    if def then
      local qual = def.qual
      hits = resolve.lookup(index, resolve.candidates(def.module, qual), qual)
      query = qual and (def.module == "builtins" and qual or def.module .. "." .. qual)
        or def.module
    else
      hits = resolve.lookup(index, { expr })
      query = expr
    end
    if #hits == 1 then
      require("lebor.page").open({
        slug = "python",
        version = version,
        page = hits[1][3],
        anchor = hits[1][4] ~= "" and hits[1][4] or nil,
      })
    elseif #hits > 1 then
      picker.open("python", version, { symbols = hits })
    else
      picker.open("python", version, { query = query })
    end
  end)
end

--- Opens a page: `{ slug, version?, page?, anchor? }`. Without a
--- version: the doc page's, the project's for Python, else the newest;
--- without a page, the doc set's root.
function M.open(target)
  local store = require("lebor.store")
  local missing = store.missing()
  if missing then
    vim.notify(missing, vim.log.levels.ERROR)
    return false
  end
  local slug = target.slug or "python"
  local version = target.version or M.default_version(slug)
  local index = version and store.index(slug, version)
  if not index then
    vim.notify(("lebor: no %s docs built"):format(slug), vim.log.levels.WARN)
    return false
  end
  return require("lebor.page").open({
    slug = slug,
    version = version,
    page = target.page or index.root,
    anchor = target.anchor,
  })
end

function M.link()
  require("lebor.page").link()
end

function M.follow()
  require("lebor.page").follow()
end

function M.version(version)
  require("lebor.page").switch_version(version)
end

return M
