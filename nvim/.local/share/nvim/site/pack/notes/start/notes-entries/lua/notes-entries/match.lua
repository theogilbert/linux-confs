-- Matches notes entries against a query written in fzf's syntax, typos
-- allowed: spaces separate words that must all match, `|` is "or", `!word`
-- excludes, `'word` allows no typo, `^` and `$` anchor, `\ ` is a space within
-- a word. Accents are ignored, and case too unless the word has an upper case
-- letter.

local M = {}

---How closely an entry matches, the lower the closer.
M.WORD_START = 1 -- starts a word
M.PARTIAL = 2    -- within a word
M.TYPO = 3       -- misspelt

---@class notes-entries.Term
---@field text    string
---@field negate  boolean
---@field exact   boolean  -- no typo allowed
---@field first   boolean  -- anchored to the start
---@field last    boolean  -- anchored to the end
---@field case    boolean  -- case matters

local accents = {}
for base, chars in pairs({
    A = "ÀÁÂÃÄÅ", C = "Ç", E = "ÈÉÊË", I = "ÌÍÎÏ", N = "Ñ", O = "ÒÓÔÕÖ", U = "ÙÚÛÜ", Y = "Ý",
    a = "àáâãäå", c = "ç", e = "èéêë", i = "ìíîï", n = "ñ", o = "òóôõö", u = "ùúûü", y = "ýÿ",
}) do
    for char in chars:gmatch("\195.") do accents[char] = base end
end

---Returns `s` without accents, and a function giving the byte of `s` that a
---byte of the result comes from.
---@param s string
---@return string, fun(i: integer): integer
local function strip_accents(s)
    if not s:find("\195", 1, true) then return s, function(i) return i end end
    local removed = {} -- positions in the result of the letters that lost a byte
    local shift = 0
    local out = s:gsub("()(\195.)", function(at, char)
        if not accents[char] then return end
        table.insert(removed, at - shift)
        shift = shift + 1
        return accents[char]
    end)
    return out, function(i)
        local n = 0
        for _, at in ipairs(removed) do
            if at >= i then break end
            n = n + 1
        end
        return i + n
    end
end

---Returns the terms of `query`: all the lists must match, each by any of its
---terms.
---@param query string
---@return notes-entries.Term[][]
function M.parse(query)
    local groups, joined = {}, false
    for word in query:gsub("\\ ", "\1"):gmatch("%S+") do
        if word == "|" then
            joined = #groups > 0
        else
            local term = {}
            word, term.negate = word:gsub("^!", "")
            word, term.exact = word:gsub("^'", "")
            word, term.first = word:gsub("^%^", "")
            word, term.last = word:gsub("(.)%$$", "%1")
            for k, n in pairs(term) do term[k] = n > 0 end
            if term.exact then word = word:gsub("(.)'$", "%1") end
            term.text = strip_accents((word:gsub("\1", " ")))
            term.case = term.text:find("%u") ~= nil
            if term.text ~= "" then
                if not joined then table.insert(groups, {}) end
                table.insert(groups[#groups], term)
                joined = false
            end
        end
    end
    return groups
end

---Returns the number of edits (letter added, removed, replaced, or swapped
---with the next) between `a` and the start of `b` closest to it.
---@param a string
---@param b string
---@return integer
function M.distance(a, b)
    local before, prev, best = nil, {}, #a
    for j = 0, #b do prev[j] = j end
    for i = 1, #a do
        local row = { [0] = i }
        for j = 1, #b do
            local same = a:byte(i) == b:byte(j)
            local d = math.min(prev[j] + 1, row[j - 1] + 1, prev[j - 1] + (same and 0 or 1))
            if i > 1 and j > 1 and a:byte(i) == b:byte(j - 1) and a:byte(i - 1) == b:byte(j) then
                d = math.min(d, before[j - 2] + 1)
            end
            row[j] = d
        end
        before, prev = prev, row
    end
    for j = 0, #b do best = math.min(best, prev[j]) end
    return best
end

---Number of typos allowed in a term. None in short ones, which would match
---about anything, nor in those that are not plain words, such as dates.
---@param term notes-entries.Term
---@return integer
local function tolerance(term)
    if term.exact or term.negate or term.first or term.last or term.text:find("[^%a\128-\255]") then return 0 end
    return #term.text >= 8 and 2 or #term.text >= 4 and 1 or 0
end

---@param lines string[]
---@param term notes-entries.Term
---@return integer? closeness, integer[][] ranges
local function match_term(lines, term)
    local best, ranges = nil, {}
    local stripped = {}
    for i = 0, #lines do
        local text, origin = strip_accents(lines[i])
        if not term.case then text = text:lower() end
        stripped[i] = { text, origin }
        local from, to = text:find(term.text, 1, true)
        while from do
            if (not term.first or text:sub(1, from - 1):match("^%s*$")) and (not term.last or to == #text) then
                local inside = text:sub(from - 1, from):match("^[%w\128-\255][%w\128-\255]$")
                best = math.min(best or M.PARTIAL, inside and from > 1 and M.PARTIAL or M.WORD_START)
                table.insert(ranges, { i, origin(from) - 1, origin(to + 1) - 1 })
            end
            from, to = text:find(term.text, to + 1, true)
        end
    end
    local allowed = tolerance(term)
    if best or allowed == 0 then return best, ranges end

    local wanted = term.text:lower()
    for i = 1, #lines do
        local text, origin = stripped[i][1]:lower(), stripped[i][2]
        for from, word in text:gmatch("()([%w\128-\255]+)") do
            -- Typos seldom change the first letter, other than by a swap.
            local plausible = #word >= #wanted - allowed
                and (word:byte() == wanted:byte() or word:sub(1, 2) == wanted:sub(1, 2):reverse())
            if plausible and M.distance(wanted, word) <= allowed then
                best = M.TYPO
                table.insert(ranges, { i, origin(from) - 1, origin(from + #word) - 1 })
            end
        end
    end
    return best, ranges
end

---Matches the lines of an entry dated `date`. Returns nil when they do not
---match, otherwise how closely the worst word of the query does, and the
---parts matched as { line index, start, end }, with 0-indexed, end-exclusive
---byte columns. Line 0 is the date.
---@param groups notes-entries.Term[][]
---@param lines string[]
---@param date string
---@return integer? closeness, integer[][] ranges
function M.match(groups, lines, date)
    local searched = { [0] = date, unpack(lines) }
    local worst, all = M.WORD_START, {}
    for _, terms in ipairs(groups) do
        local best
        for _, term in ipairs(terms) do
            local closeness, ranges = match_term(searched, term)
            if term.negate then
                closeness, ranges = not closeness and M.WORD_START or nil, {}
            end
            if closeness then
                best = math.min(best or closeness, closeness)
                vim.list_extend(all, ranges)
            end
        end
        if not best then return nil, {} end
        worst = math.max(worst, best)
    end
    return worst, all
end

return M
