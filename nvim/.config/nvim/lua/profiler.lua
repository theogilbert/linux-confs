-- Toggled profiling, for when the editor feels slow: started, then stopped
-- once the slowdown has been reproduced, which writes a plain-text report to
-- ~/nvim-profile-<timestamp>.txt.
--
-- Lua is sampled with LuaJIT's profiler, every millisecond of CPU time.
-- It only reports at points where Lua runs, so CPU time nvim spends in its own
-- C code or in vimscript is handed to whichever Lua function runs next. Those
-- samples are told apart by their state: in C, yet with a Lua function on top
-- of the stack (a C function called from Lua shows as a frame of its own).
-- They are reported as "nvim core", under the Lua that was running around them.
--
-- Vimscript functions are timed by `:profile`, and listed after the Lua.

local M = {}

local TOP = 15

local state = nil

local function now_ms()
    return vim.uv.hrtime() / 1e6
end

-- Paths as short as they can be while still found again: a plugin by its
-- name, the config and the runtime by theirs.
local prefixes = nil
local function shorten(path)
    if not prefixes then
        local config = vim.fn.stdpath("config")
        prefixes = {
            { vim.uv.fs_realpath(config) or config, "config" },
            { config, "config" },
            { vim.env.VIMRUNTIME, "runtime" },
        }
    end
    path = path:gsub("^@", "")
    local plugin, rest = path:match("/pack/[^/]+/opt/([^/]+)/(.*)$")
    if not plugin then
        plugin, rest = path:match("/pack/[^/]+/start/([^/]+)/(.*)$")
    end
    if plugin then
        return plugin .. "/" .. rest
    end
    for _, p in ipairs(prefixes) do
        if p[1] and path:sub(1, #p[1] + 1) == p[1] .. "/" then
            return p[2] .. path:sub(#p[1] + 1)
        end
    end
    return (path:gsub("^" .. vim.pesc(vim.env.HOME or "~"), "~"))
end

-- C functions show as their address ("@0x55..."): named after where they are
-- found, among the loaded modules and the `vim` tables.
local function c_function_names()
    local names = {}
    local function add(tbl, prefix)
        for k, v in pairs(tbl) do
            if type(v) == "function" and type(k) == "string" then
                local addr = tostring(v):match("0x%x+")
                if addr and not names[addr] then
                    names[addr] = prefix .. k
                end
            end
        end
    end
    add(vim.api, "vim.api.")
    add(vim, "vim.")
    if vim.uv then
        add(vim.uv, "vim.uv.")
    end
    for name, mod in pairs(package.loaded) do
        if type(mod) == "table" then
            add(mod, name .. ".")
        end
    end
    return names
end

local function frame_name(frame, c_names)
    local addr = frame:match("^@(0x%x+)$")
    if addr then
        return (c_names[addr] or ("C function " .. addr)) .. " [C]"
    end
    return shorten(frame)
end

local VMSTATES = {
    N = "Lua, JIT compiled",
    I = "Lua, interpreted",
    C = "C functions called from Lua",
    G = "Lua garbage collector",
    J = "LuaJIT compiler",
    core = "nvim core: its C code or vimscript, outside Lua",
}

local CORE = "(nvim core: C code / vimscript)"

function M.start()
    local prof = require("jit.profile")
    local samples = {}
    state = { samples = samples, started = os.time(), started_ms = now_ms() }
    prof.start("i1", function(thread, n, vmstate)
        -- Whole stacks, top first, as `file:line` and as `file:function`.
        local lines = prof.dumpstack(thread, "pl\n", 40)
        local funcs = prof.dumpstack(thread, "pF\n", 40)
        table.insert(samples, { n = n, vmstate = vmstate, lines = lines, funcs = funcs })
    end)
    -- An earlier run left behind would hold its own file open.
    pcall(vim.cmd, "profile stop")
    state.vim_file = vim.fn.tempname()
    vim.cmd("profile start " .. vim.fn.fnameescape(state.vim_file))
    vim.cmd("profile func *")
    vim.notify("Profiling started; toggle it again to stop and write the report")
end

local function sorted(counts)
    local list = {}
    for name, n in pairs(counts) do
        table.insert(list, { name = name, n = n })
    end
    table.sort(list, function(a, b)
        return a.n > b.n
    end)
    return list
end

local function pct(n, total)
    return total > 0 and math.floor(n * 100 / total + 0.5) or 0
end

-- The list of `counts`, its top entries, as percent and milliseconds.
local function table_lines(counts, total, label)
    local out = { ("   %%     ms  %s"):format(label) }
    local list = sorted(counts)
    for i = 1, math.min(TOP, #list) do
        local e = list[i]
        table.insert(out, ("%4d %6d  %s"):format(pct(e.n, total), e.n, e.name))
    end
    if #list == 0 then
        table.insert(out, "   (nothing)")
    end
    return out
end

-- The section of `:profile`'s output that sorts functions on total time.
local function vimscript_lines(file)
    local ok, lines = pcall(vim.fn.readfile, file)
    if not ok then
        return { "   (no :profile output)" }
    end
    local out, inside = {}, false
    for _, l in ipairs(lines) do
        if l:match("^FUNCTIONS SORTED ON TOTAL TIME") then
            inside = true
        elseif inside then
            if l == "" then
                if #out > 0 then
                    break
                end
            else
                table.insert(out, "  " .. l)
                if #out > TOP then
                    break
                end
            end
        end
    end
    if #out <= 1 then
        return { "   (no vimscript function was called)" }
    end
    return out
end

local function report()
    local s = state
    local c_names = c_function_names()
    local total, by_state = 0, {}
    local self_funcs, total_funcs, self_lines = {}, {}, {}

    for _, sample in ipairs(s.samples) do
        local n = sample.n
        local funcs = vim.split(sample.funcs, "\n", { trimempty = true })
        local lines = vim.split(sample.lines, "\n", { trimempty = true })
        local vmstate = sample.vmstate
        local outside = vmstate == "C" and lines[1] ~= nil and not lines[1]:match("^@0x")
        if outside then
            vmstate = "core"
            table.insert(funcs, 1, CORE)
            table.insert(lines, 1, CORE)
        end
        total = total + n
        by_state[vmstate] = (by_state[vmstate] or 0) + n

        local function name(frame)
            return frame == CORE and CORE or frame_name(frame, c_names)
        end
        if funcs[1] then
            local top = name(funcs[1])
            self_funcs[top] = (self_funcs[top] or 0) + n
            self_lines[name(lines[1])] = (self_lines[name(lines[1])] or 0) + n
        end
        -- Each function once per sample, however deep it recurses.
        local seen = {}
        for _, f in ipairs(funcs) do
            local fname = name(f)
            if not seen[fname] then
                seen[fname] = true
                total_funcs[fname] = (total_funcs[fname] or 0) + n
            end
        end
    end

    local elapsed = (now_ms() - s.started_ms) / 1000
    local out = {
        ("Neovim profile, %s, %.1f s recorded"):format(os.date("%Y-%m-%d %H:%M:%S", s.started), elapsed),
        ("Sampled CPU time: %d ms (1 sample = 1 ms of CPU; idle time is not counted)"):format(total),
        "",
        "Where the CPU time went",
    }
    for _, e in ipairs(sorted(by_state)) do
        table.insert(out, ("%4d%% %6d ms  %s"):format(pct(e.n, total), e.n, VMSTATES[e.name] or e.name))
    end
    vim.list_extend(out, {
        "",
        "Functions by total time (what they call included)",
        "  file:function as LuaJIT names it; [C] marks a C function",
    })
    vim.list_extend(out, table_lines(total_funcs, total, "function"))
    vim.list_extend(out, { "", "Functions by own time (what they call excluded)" })
    vim.list_extend(out, table_lines(self_funcs, total, "function"))
    vim.list_extend(out, { "", "Hottest lines (own time)" })
    vim.list_extend(out, table_lines(self_lines, total, "file:line"))
    vim.list_extend(out, { "", "Vimscript functions by total time (from :profile)" })
    vim.list_extend(out, vimscript_lines(s.vim_file))
    vim.list_extend(out, {
        "",
        "Notes",
        "  " .. CORE,
        "    is time nvim spent outside Lua: redrawing, regex, syntax,",
        "    vimscript, ... The Lua functions it is listed under in the",
        "    total time list are the ones that were running around it.",
        "  :profile slows vimscript down several times over, so its times",
        "    are inflated: compare them with each other, not with the Lua.",
    })
    return out
end

function M.stop()
    require("jit.profile").stop()
    pcall(vim.cmd, "profile stop")
    local lines = report()
    pcall(os.remove, state.vim_file)
    state = nil
    local base = vim.fn.expand("~/nvim-profile-" .. os.date("%Y%m%d-%H%M%S"))
    local file, n = base .. ".txt", 1
    while vim.uv.fs_stat(file) do
        n = n + 1
        file = ("%s-%d.txt"):format(base, n)
    end
    vim.fn.writefile(lines, file)
    vim.notify("Profile written to " .. file)
    return file
end

function M.toggle()
    if state then
        return M.stop()
    end
    M.start()
end

function M.running()
    return state ~= nil
end

return M
