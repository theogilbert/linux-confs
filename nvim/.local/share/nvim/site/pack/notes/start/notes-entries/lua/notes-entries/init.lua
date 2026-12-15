-- Entries of markdown notes kept one section per date: lists them, newest
-- first, in an fzf-lua picker showing the date of each entry.
--
-- An entry is a line starting with `-` or `>`, indented or not, under a dated
-- heading. Lines below it that are indented further and are not entries
-- themselves continue its text.

local M = {}

local rank_script = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h:h") .. "/scripts/rank.awk"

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

---Returns a shell command printing the lines of the file `path`: all of them
---when the fzf query is empty, otherwise the `limit` lines that best match it,
---the closest matches first (see scripts/rank.awk), in the order of the file
---among equally close ones. Without `limit`, as many lines as the picker shows
---without scrolling. Lines are matched as the picker matches them, on
---their fields from the second on, ANSI codes left out.
---@param path string
---@param limit integer?
---@return string
function M.reload_cmd(path, limit)
    local file = vim.fn.shellescape(path)
    -- fzf exports its height, two lines of which are the prompt and separator.
    local count = limit or "$((${FZF_LINES:-22} - 2))"
    return table.concat({
        "if [ -z {q} ]; then cat " .. file .. "; else",
        "fzf --ansi --delimiter='[\\t]' --with-nth=2.. --filter {q} <" .. file,
        "| QUERY={q} awk -v limit=" .. count .. " -f " .. vim.fn.shellescape(rank_script) .. " -",
        file .. "; fi",
    }, " ")
end

---Returns the parts of `lines`, the lines of an entry, that the fzf query
---`query` matches, as { line index, start, end } with 0-indexed, end-exclusive
---byte columns. A term found nowhere as typed matches letter by letter,
---unless it is in `date`.
---@param lines string[]
---@param query string
---@param date string
---@return integer[][]
function M.matches(lines, query, date)
    local found = {}
    -- As in fzf: `\ ` is a space within a term, `!term` excludes, `|` is "or",
    -- `'`, `^` and `$` anchor, and an upper case letter makes case matter.
    for term in query:gsub("\\ ", "\0"):gmatch("[^ ]+") do
        local exact = term:match("^['^]") or term:match(".%$$")
        local word = term:gsub("%z", " "):gsub("^['^]+", ""):gsub("(.)['$]$", "%1")
        if term:sub(1, 1) ~= "!" and term ~= "|" and word ~= "" then
            local fold = word == word:lower()
            local hit = date:find(word, 1, true) ~= nil
            for i, line in ipairs(lines) do
                local text = fold and line:lower() or line
                local from, to = text:find(word, 1, true)
                while from do
                    hit = true
                    table.insert(found, { i, from - 1, to })
                    from, to = text:find(word, to + 1, true)
                end
            end
            for i, line in ipairs((hit or exact) and {} or lines) do
                local chars = vim.fn.matchfuzzypos({ line }, word)[2][1]
                if chars then
                    for _, c in ipairs(chars) do
                        table.insert(found, { i, vim.fn.byteidx(line, c), vim.fn.byteidx(line, c + 1) })
                    end
                    break
                end
            end
        end
    end
    return found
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
        for _, m in ipairs(M.matches(lines, require("fzf-lua").get_info().query or "", e.date)) do
            vim.api.nvim_buf_set_extmark(buf, ns, e.lnum + m[1] - 2, m[2], {
                end_col = m[3],
                hl_group = self.win.hls.search,
                priority = 200, -- above treesitter
            })
        end
    end

    return Previewer
end

---Opens an fzf-lua picker on the entries of the current buffer, newest
---first. Typing a query narrows the list to the entries matching it best, the
---closest matches first, newest first among equally close ones. Picking an entry jumps to it.
---@param opts table? options passed on to fzf-lua's `fzf_exec`, plus `limit`,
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
    local contents = {}
    for _, e in ipairs(entries) do
        local marker = e.marker == ">" and utils.ansi_codes.grey(">") or "-"
        table.insert(contents, ("[%d]%s%s:%d:%d:\t%s\t%s%s %s"):format(
            bufnr, utils.nbsp, name, e.lnum, #e.indent + 1,
            utils.ansi_codes.magenta(e.date), e.indent, marker, e.text))
    end

    -- fzf ranks matches by score alone, or keeps the input order with
    -- --no-sort: on each query change, reload with the best matches only,
    -- ordered by rank.awk, for fzf to filter (to the same lines) and highlight.
    local path = vim.fn.tempname()
    vim.fn.writefile(contents, path)

    local has_freeze = utils.has({ __FZF_VERSION = utils.fzf_version(opts) }, "fzf", { 0, 67 })

    fzf.fzf_exec(contents, vim.tbl_deep_extend("force", {
        prompt = "Entries> ",
        previewer = previewer(entries),
        winopts = { title = " Notes entries " },
        fzf_opts = {
            ["--delimiter"] = "[\t]",
            ["--with-nth"] = "2..",
            ["--tabstop"] = "1",
            -- Older versions exit at once on this unknown option.
            ["--freeze-left"] = has_freeze and "1" or nil,
            ["--no-sort"] = true,
        },
        keymap = { fzf = { change = "reload:" .. M.reload_cmd(path, limit) } },
        actions = {
            ["enter"] = actions.file_edit_or_qf,
            ["ctrl-s"] = actions.file_split,
            ["ctrl-v"] = actions.file_vsplit,
            ["ctrl-t"] = actions.file_tabedit,
        },
    }, opts))
end

return M
