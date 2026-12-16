-- The doc tab and its pages: `lebor://<slug>/<version>/<page>` buffers,
-- read through render.nvim's reader where it is installed. Following a
-- link, the breadcrumb included, opens its page in the same tab.
local config = require("lebor.config")
local store = require("lebor.store")

local M = {}

local SCHEME = "lebor://"

function M.name(slug, version, page)
  return SCHEME .. slug .. "/" .. version .. "/" .. page
end

--- `slug, version, page` from a buffer name, or nil.
function M.parse_name(name)
  local slug, version, page = name:match("^lebor://([^/]+)/([^/]+)/(.+)$")
  if slug and store.valid_page(page) then
    return slug, version, page
  end
end

local function notify(msg, level)
  vim.notify("lebor: " .. msg, level or vim.log.levels.INFO)
end

--- render.nvim's reader module, when it is installed and wanted.
local function reader()
  if not config.reader then
    return nil
  end
  local ok, view = pcall(require, "render.view")
  return ok and view or nil
end
M.reader = reader

--- Puts the page's lines into `buf` and marks it a doc page. False
--- where the page is not there.
function M.fill(buf, slug, version, page)
  local lines = store.read_page(slug, version, page)
  if not lines then
    return false
  end
  local bo = vim.bo[buf]
  bo.buftype = "nofile"
  bo.bufhidden = "hide"
  bo.swapfile = false
  bo.buflisted = false
  bo.modifiable = true
  -- Lines set, never `:edit`ed: modelines in a page are not applied.
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  bo.modifiable = false
  bo.readonly = true
  bo.modified = false
  vim.b[buf].lebor = { slug = slug, version = version, page = page }
  bo.filetype = "markdown"
  M.bind(buf)
  return true
end

--- The buffer of a page, filled on first use. nil where the page is
--- not there.
function M.buffer(slug, version, page)
  local name = M.name(slug, version, page)
  local buf = vim.fn.bufnr(name)
  if buf ~= -1 and vim.b[buf].lebor then
    return buf
  end
  if buf == -1 then
    buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_name(buf, name)
  end
  if not M.fill(buf, slug, version, page) then
    vim.api.nvim_buf_delete(buf, { force = true })
    return nil
  end
  return buf
end

--- The doc tab's window, the tab made on first use.
local function tab_window()
  for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
    if vim.t[tab].lebor then
      vim.api.nvim_set_current_tabpage(tab)
      return vim.api.nvim_tabpage_get_win(tab), false
    end
  end
  vim.cmd("tabnew")
  local tab = vim.api.nvim_get_current_tabpage()
  vim.t[tab].lebor = true
  local scratch = vim.api.nvim_get_current_buf()
  vim.bo[scratch].bufhidden = "wipe"
  return vim.api.nvim_get_current_win(), true
end

local function window_options(win, plain)
  local function set(name, value)
    vim.api.nvim_set_option_value(name, value, { scope = "local", win = win })
  end
  set("wrap", true)
  set("linebreak", true)
  if plain then
    set("conceallevel", 2)
  end
end

--- What `win` shows, as a doc page: `{ buf, slug, version, page, row,
--- view }` (`view` the reader buffer where it is one, `row` a line of
--- the page's source either way), or nil.
function M.context(win)
  win = win or vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_win_get_buf(win)
  local row = vim.api.nvim_win_get_cursor(win)[1]
  local view
  if not vim.b[buf].lebor then
    local render = reader() or package.loaded["render.view"]
    local src = render and render.source_of(buf)
    if not (src and vim.b[src].lebor) then
      return nil
    end
    view, buf = buf, src
    row = render.to_source(view, row) or row
  end
  local b = vim.b[buf].lebor
  return {
    buf = buf,
    slug = b.slug,
    version = b.version,
    page = b.page,
    row = row,
    view = view,
  }
end

--- The line an anchor of a page starts on, or nil.
function M.anchor_line(slug, version, page, anchor)
  if not anchor or anchor == "" then
    return nil
  end
  local a = store.anchors(slug, version, page)[anchor]
  return a and a[1] or nil
end

local function place(win, row)
  local last = vim.api.nvim_buf_line_count(vim.api.nvim_win_get_buf(win))
  vim.api.nvim_win_set_cursor(win, { math.max(1, math.min(row, last)), 0 })
  vim.api.nvim_win_call(win, function()
    vim.cmd("normal! zt")
  end)
end

--- Opens a page in the doc tab: `{ slug, version, page, anchor?, line? }`.
--- True where it was opened.
function M.open(target)
  local missing = store.missing()
  if missing then
    notify(missing, vim.log.levels.ERROR)
    return false
  end
  local slug, version, page = target.slug, target.version, target.page
  local buf = M.buffer(slug, version, page)
  if not buf then
    notify(("no page %s in %s %s"):format(page, slug, version), vim.log.levels.WARN)
    return false
  end
  local row = target.line or M.anchor_line(slug, version, page, target.anchor)
  if target.anchor and target.anchor ~= "" and not row then
    notify(("no #%s in %s"):format(target.anchor, page), vim.log.levels.WARN)
  end
  row = row or 1

  local win, fresh = tab_window()
  if not fresh then
    -- Where we were, for <C-o>.
    vim.api.nvim_win_call(win, function()
      vim.cmd("normal! m'")
    end)
  end
  local render = reader()
  if render then
    local view = render.view_of(buf)
    if view and vim.api.nvim_win_get_buf(win) == view then
      -- This page is in the reader already: only the cursor moves.
      place(win, render.to_view(buf, row) or row)
      return true
    end
    -- The reader straight into the window, never the page's source
    -- first: every buffer put in a window is a jump, and <C-o> would
    -- land on the source.
    local ok
    ok, view = pcall(render.open, win, buf)
    if ok and view then
      M.bind(view)
      window_options(win, false)
      place(win, render.to_view(buf, row) or row)
      return true
    end
  end
  vim.api.nvim_win_set_buf(win, buf)
  window_options(win, true)
  place(win, row)
  return true
end

--- `[text](href)` spans of a markdown line: `{ s, e, href }`, 1-based
--- byte columns, inclusive.
function M.links_in(line)
  local out = {}
  local i = 1
  while true do
    local s = line:find("[", i, true)
    if not s then
      break
    end
    if s > 1 and line:sub(s - 1, s - 1) == "\\" then
      i = s + 1
    else
      local depth, j, close = 0, s, nil
      while j <= #line do
        local c = line:sub(j, j)
        if c == "\\" then
          j = j + 1
        elseif c == "[" then
          depth = depth + 1
        elseif c == "]" then
          depth = depth - 1
          if depth == 0 then
            close = j
            break
          end
        end
        j = j + 1
      end
      local href_end = close
        and line:sub(close + 1, close + 1) == "("
        and line:find(")", close + 2, true)
      if href_end then
        table.insert(out, { s = s, e = href_end, href = line:sub(close + 2, href_end - 1) })
        i = href_end + 1
      else
        i = s + 1
      end
    end
  end
  return out
end

--- The href under the cursor of `win`, or nil.
local function href_at(win, ctx)
  if ctx.view then
    local ref = (reader() or package.loaded["render.view"]).link_at(win)
    return ref and ref.href
  end
  local cursor = vim.api.nvim_win_get_cursor(win)
  local line = vim.api.nvim_buf_get_lines(ctx.buf, cursor[1] - 1, cursor[1], false)[1] or ""
  local col = cursor[2] + 1
  for _, l in ipairs(M.links_in(line)) do
    if col >= l.s and col <= l.e then
      return l.href
    end
  end
end

--- `a/b/../c.md` as `a/c.md`; nil where it climbs out.
local function normalize(path)
  local parts = {}
  for part in path:gmatch("[^/]+") do
    if part == ".." then
      if #parts == 0 then
        return nil
      end
      table.remove(parts)
    elseif part ~= "." then
      table.insert(parts, part)
    end
  end
  return table.concat(parts, "/")
end

function M.copy(text)
  if config.clipboard then
    config.clipboard(text)
  else
    vim.fn.setreg('"', text)
  end
  notify("copied " .. text)
end

--- Where `href`, written in `ctx`'s page, leads: a page of the same doc
--- set (`{ slug, version, page, anchor }`), or nil and the URL.
function M.resolve(ctx, href)
  if href:match("^%a[%w+.-]*:") then
    return nil, href
  end
  local path, anchor = href:match("^([^#]*)#?(.*)$")
  path, anchor = vim.uri_decode(path), vim.uri_decode(anchor)
  local page = ctx.page
  if path ~= "" then
    local dir = ctx.page:match("^(.*)/[^/]*$")
    local joined = normalize((dir and dir .. "/" or "") .. path)
    page = joined and joined:gsub("%.md$", "")
  end
  if not store.valid_page(page) then
    return nil
  end
  return { slug = ctx.slug, version = ctx.version, page = page, anchor = anchor }
end

--- Follows the link under the cursor.
function M.follow(win)
  win = win or vim.api.nvim_get_current_win()
  local ctx = M.context(win)
  if not ctx then
    return
  end
  local href = href_at(win, ctx)
  if not href then
    notify("no link under the cursor")
    return
  end
  local target, url = M.resolve(ctx, href)
  if url then
    -- Never opened: that would run a browser.
    M.copy(url)
  elseif target then
    M.open(target)
  end
end

--- The upstream URL of what the cursor is on: the innermost section or
--- described object around it, else the page.
function M.url(ctx)
  local index = store.index(ctx.slug, ctx.version)
  if not index then
    return nil
  end
  local best, size
  for id, a in pairs(store.anchors(ctx.slug, ctx.version, ctx.page)) do
    if a[3] ~= "t" and a[1] <= ctx.row and ctx.row <= a[2] then
      local span = a[2] - a[1]
      if not size or span < size or (span == size and a[1] > best[2][1]) then
        best, size = { id, a }, span
      end
    end
  end
  local url = index.url .. ctx.page .. (index.suffix or "")
  if best then
    local first = vim.api.nvim_buf_get_lines(ctx.buf, best[2][1] - 1, best[2][1], false)[1] or ""
    -- The page's own title section is the page.
    if not first:match("^# ") then
      url = url .. "#" .. best[1]
    end
  end
  return url
end

--- Copies the upstream link of the section under the cursor.
function M.link(win)
  local ctx = M.context(win)
  if not ctx then
    notify("not a doc page")
    return
  end
  local url = M.url(ctx)
  if url then
    M.copy(url)
  end
end

--- The current page in another version of its doc set, or that
--- version's root where the page is not in it.
function M.switch_version(version, win)
  local ctx = M.context(win)
  if not ctx then
    notify("not a doc page")
    return
  end
  local index = store.index(ctx.slug, version)
  if not index then
    notify(("no %s %s docs built"):format(ctx.slug, version), vim.log.levels.WARN)
    return
  end
  local page = index.pages[ctx.page] and ctx.page or index.root
  M.open({ slug = ctx.slug, version = version, page = page })
end

--- Closes the doc page in the current window, and the doc tab where that
--- was its only window, going back to the tab used before it.
function M.close()
  local tab = vim.api.nvim_get_current_tabpage()
  local wins = vim.tbl_filter(function(w)
    return vim.api.nvim_win_get_config(w).relative == ""
  end, vim.api.nvim_tabpage_list_wins(tab))
  if #wins > 1 then
    vim.cmd("close")
  elseif #vim.api.nvim_list_tabpages() > 1 then
    local before = vim.api.nvim_list_tabpages()[vim.fn.tabpagenr("#")]
    vim.cmd("tabclose")
    if before and vim.api.nvim_tabpage_is_valid(before) then
      vim.api.nvim_set_current_tabpage(before)
    end
  else
    -- The last window there is: an empty buffer in place of the page.
    vim.cmd("enew")
    vim.t[tab].lebor = nil
  end
end

--- The page keys, on a page buffer or its reader.
function M.bind(buf)
  local keys = config.keys
  local function map(lhs, fn, desc)
    if lhs and lhs ~= "" then
      vim.keymap.set("n", lhs, fn, { buffer = buf, nowait = true, desc = "lebor: " .. desc })
    end
  end
  local function map_all(lhs, fn, desc)
    for _, l in ipairs(type(lhs) == "table" and lhs or { lhs }) do
      map(l, fn, desc)
    end
  end
  map_all(keys.follow, function()
    M.follow()
  end, "follow the link under the cursor")
  -- Over the reader's own `q`, which goes back to the page's source.
  map_all(keys.close, M.close, "close the doc page")
  map(keys.link, function()
    M.link()
  end, "copy the upstream link of this section")
end

--- `:edit lebor://...` and sessions: the buffer filled from its name.
function M.read_cmd(buf)
  local slug, version, page = M.parse_name(vim.api.nvim_buf_get_name(buf))
  if not (slug and M.fill(buf, slug, version, page)) then
    notify("no such page: " .. vim.api.nvim_buf_get_name(buf), vim.log.levels.WARN)
  end
end

return M
