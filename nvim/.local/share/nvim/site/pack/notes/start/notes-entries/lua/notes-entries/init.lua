-- Entries of markdown notes kept one section per date: lists them, newest
-- first, in an fzf-lua picker showing the date of each entry.
--
-- An entry is a line starting with `-` or `>`, indented or not, under a dated
-- heading. Lines below it that are indented further and are not entries
-- themselves continue its text.

local M = {}

local match = require("notes-entries.match")

---@class notes-entries.Entry
---@field lnum   integer  -- 1-indexed
---@field last   integer  -- line its text ends on
---@field date   string   -- YYYY-MM-DD
---@field indent string   -- leading whitespace, tabs expanded
---@field marker string   -- "-" or ">"
---@field text   string   -- entry text, continuation lines included

---@param line string
---@return string? indent, string? marker, string? text
local function parse_entry(line)
    local indent, text = line:match("^(%s*)%-%s+(.-)%s*$")
    if indent then return indent, "-", text end
    indent, text = line:match("^(%s*)>%s*(.-)%s*$")
    if indent then return indent, ">", text end
end

---@param s string
---@return integer
local function width(s)
    return vim.fn.strdisplaywidth(s)
end

---Returns the entries of `lines`, in the order they appear. A dated heading
---(one containing a YYYY-MM-DD date) dates the entries below it, including
---those under its subheadings, up to the next heading of the same level or
---above. Entries outside dated sections and in code fences are left out.
---@param lines string[]
---@return notes-entries.Entry[]
function M.collect(lines)
    local entries, in_fence = {}, false
    local date, date_level
    local last ---@type notes-entries.Entry?
    for lnum, line in ipairs(lines) do
        if line:match("^%s*```") then
            in_fence, last = not in_fence, nil
        elseif not in_fence then
            local hashes, title = line:match("^(#+)%s+(.*)$")
            if hashes then
                local level = #hashes
                local d = title:match("%d%d%d%d%-%d%d%-%d%d")
                if d then
                    date, date_level = d, level
                elseif date_level and level <= date_level then
                    date, date_level = nil, nil
                end
                last = nil
            elseif line:match("^%s*$") then
                last = nil
            else
                local indent, marker, text = parse_entry(line)
                if indent and date and text ~= "" then
                    indent = indent:gsub("\t", "    ")
                    last = { lnum = lnum, last = lnum, date = date, indent = indent, marker = marker, text = text }
                    table.insert(entries, last)
                elseif indent then
                    last = nil
                elseif last and width(line:match("^%s*")) > width(last.indent) then
                    last.text = last.text .. " " .. vim.trim(line)
                    last.last = lnum
                else
                    last = nil
                end
            end
        end
    end
    return entries
end

---Returns `entries` sorted by date, newest first, keeping the buffer order
---of entries of the same date.
---@param entries notes-entries.Entry[]
---@return notes-entries.Entry[]
function M.sort(entries)
    local sorted = vim.list_slice(entries)
    table.sort(sorted, function(a, b)
        if a.date ~= b.date then return a.date > b.date end
        return a.lnum < b.lnum
    end)
    return sorted
end

---Returns the `limit` entries that best match `query`: the closest matches
---first, in the order of `entries` among equally close ones. An empty query
---returns them all.
---@param entries notes-entries.Entry[]
---@param query string
---@param limit integer
---@return { entry: notes-entries.Entry, ranges: integer[][] }[]
function M.filter(entries, query, limit)
    local groups = match.parse(query)
    if #groups == 0 then
        return vim.tbl_map(function(e) return { entry = e, ranges = {} } end, entries)
    end
    local by_closeness = { {}, {}, {} }
    for _, e in ipairs(entries) do
        local closeness, ranges = match.match(groups, { e.marker .. " " .. e.text }, e.date)
        if closeness then table.insert(by_closeness[closeness], { entry = e, ranges = ranges }) end
    end
    local results = {}
    for _, matches in ipairs(by_closeness) do
        vim.list_extend(results, matches, 1, math.min(#matches, limit - #results))
    end
    return results
end

---Returns `s` with the `ranges` of line `index` coloured by `on`.
---@param s string
---@param index integer
---@param ranges integer[][]
---@param on fun(s: string): string
---@param off (fun(s: string): string)? colours the rest
---@return string
local function paint(s, index, ranges, on, off)
    off = off or function(x) return x end
    ranges = vim.tbl_filter(function(r) return r[1] == index end, ranges)
    table.sort(ranges, function(a, b) return a[2] < b[2] end)
    local out, at = {}, 0
    for _, r in ipairs(ranges) do
        local from = math.max(r[2], at)
        if r[3] > from then
            if from > at then table.insert(out, off(s:sub(at + 1, from))) end
            table.insert(out, on(s:sub(from + 1, r[3])))
            at = r[3]
        end
    end
    if at < #s then table.insert(out, off(s:sub(at + 1))) end
    return table.concat(out)
end

---Returns fzf-lua's buffer previewer, made to highlight in the previewed
---entry what the query matches.
---@param entries notes-entries.Entry[]
---@return table
local function previewer(entries)
    local by_lnum = {}
    for _, e in ipairs(entries) do by_lnum[e.lnum] = e end
    local ns = vim.api.nvim_create_namespace("notes-entries.matches")
    local Previewer = require("fzf-lua.previewer.builtin").buffer_or_file:extend()

    function Previewer:new(o, opts)
        Previewer.super.new(self, o, opts)
        setmetatable(self, Previewer)
        return self
    end

    -- Called on each change of entry or query.
    function Previewer:set_cursor_hl(entry)
        Previewer.super.set_cursor_hl(self, entry)
        local buf, e = self.preview_bufnr, by_lnum[entry.line]
        vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
        if not e then return end
        local lines = vim.api.nvim_buf_get_lines(buf, e.lnum - 1, e.last, false)
        -- Word by word: a word may be in the date, or on another line.
        for _, terms in ipairs(match.parse(require("fzf-lua").get_info().query or "")) do
            local _, ranges = match.match({ terms }, lines, e.date)
            for _, m in ipairs(ranges) do
                if m[1] > 0 then
                    vim.api.nvim_buf_set_extmark(buf, ns, e.lnum + m[1] - 2, m[2], {
                        end_col = m[3],
                        hl_group = self.win.hls.search,
                        priority = 200, -- above treesitter
                    })
                end
            end
        end
    end

    return Previewer
end

---Opens an fzf-lua picker on the entries of the current buffer, newest
---first. Typing a query narrows the list to the entries matching it best, the
---closest matches first, newest first among equally close ones. Picking an
---entry jumps to it.
---@param opts table? options passed on to fzf-lua's `fzf_live`, plus `limit`,
---the number of best matches listed (default: as many as fit in the list)
function M.search(opts)
    opts = vim.deepcopy(opts or {})
    local limit = opts.limit
    opts.limit = nil
    local fzf = require("fzf-lua")
    local actions = require("fzf-lua.actions")
    local utils = require("fzf-lua.utils")

    local bufnr = vim.api.nvim_get_current_buf()
    local entries = M.sort(M.collect(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)))
    if #entries == 0 then
        vim.notify("No dated entry in buffer", vim.log.levels.INFO)
        return
    end

    -- Each line starts with a `[bufnr] name:lnum:col:` field, hidden by
    -- --with-nth, that fzf-lua's previewer and actions locate the entry with.
    local name = vim.api.nvim_buf_get_name(bufnr)
    local function grey_quote(x) return (x:gsub("^>", utils.ansi_codes.grey(">"))) end
    local function line(result)
        local e = result.entry
        local text = paint(e.marker .. " " .. e.text, 1, result.ranges, utils.ansi_codes.green)
        return ("[%d]%s%s:%d:%d:\t%s\t%s%s"):format(
            bufnr, utils.nbsp, name, e.lnum, #e.indent + 1,
            paint(e.date, 0, result.ranges, utils.ansi_codes.green, utils.ansi_codes.magenta), e.indent, grey_quote(text))
    end

    -- fzf only displays the list: its own matching knows no typos, and ranks
    -- by score alone.
    local function contents(args)
        local win = utils.fzf_winobj()
        -- Two lines of the window are the prompt and the separator.
        local height = win and win.fzf_winid and vim.api.nvim_win_is_valid(win.fzf_winid)
            and vim.api.nvim_win_get_height(win.fzf_winid) - 2
        return vim.tbl_map(line, M.filter(entries, args[1] or "", limit or height or 20))
    end

    local has_freeze = utils.has({ __FZF_VERSION = utils.fzf_version(opts) }, "fzf", { 0, 67 })

    fzf.fzf_live(contents, vim.tbl_deep_extend("force", {
        prompt = "Entries> ",
        exec_empty_query = true,
        previewer = previewer(entries),
        winopts = { title = " Notes entries " },
        fzf_opts = {
            ["--delimiter"] = "[\t]",
            ["--with-nth"] = "2..",
            ["--tabstop"] = "1",
            -- Older versions exit at once on this unknown option.
            ["--freeze-left"] = has_freeze and "1" or nil,
        },
        actions = {
            ["enter"] = actions.file_edit_or_qf,
            ["ctrl-s"] = actions.file_split,
            ["ctrl-v"] = actions.file_vsplit,
            ["ctrl-t"] = actions.file_tabedit,
        },
    }, opts))
end

return M
