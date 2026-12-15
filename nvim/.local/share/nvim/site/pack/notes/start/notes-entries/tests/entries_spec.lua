describe("notes-entries", function()
    local entries = require("notes-entries")

    ---@param e notes-entries.Entry[]
    local function summary(e)
        return vim.tbl_map(function(x) return { x.lnum, x.date, x.indent .. x.marker .. " " .. x.text } end, e)
    end

    it("should collect dash and quote entries under a dated heading", function()
        local result = entries.collect({
            "## 2026-10-08",
            "- first",
            "> quoted",
        })
        assert.are.same({
            { 2, "2026-10-08", "- first" },
            { 3, "2026-10-08", "> quoted" },
        }, summary(result))
    end)

    it("should keep the indentation of subentries", function()
        local result = entries.collect({
            "## 2026-10-08",
            "- parent",
            "  - child",
            "\t> tabbed",
        })
        assert.are.same({
            { 2, "2026-10-08", "- parent" },
            { 3, "2026-10-08", "  - child" },
            { 4, "2026-10-08", "    > tabbed" },
        }, summary(result))
    end)

    it("should append indented continuation lines to the entry text", function()
        local result = entries.collect({
            "## 2026-10-08",
            "- long entry",
            "  continued here",
            "  - child",
            "    child continued",
            "",
            "  not a continuation",
        })
        assert.are.same({
            { 2, "2026-10-08", "- long entry continued here" },
            { 4, "2026-10-08", "  - child child continued" },
        }, summary(result))
    end)

    it("should skip entries outside dated sections", function()
        local result = entries.collect({
            "# TODO",
            "- undated",
            "## 2026-10-08",
            "- dated",
            "## Misc",
            "- undated again",
        })
        assert.are.same({ { 4, "2026-10-08", "- dated" } }, summary(result))
    end)

    it("should date entries under subheadings of a dated heading", function()
        local result = entries.collect({
            "## Meeting 2026-10-08",
            "### Topic",
            "- in subsection",
            "## 2026-10-09",
            "- next day",
        })
        assert.are.same({
            { 3, "2026-10-08", "- in subsection" },
            { 5, "2026-10-09", "- next day" },
        }, summary(result))
    end)

    it("should skip lines in code fences and horizontal rules", function()
        local result = entries.collect({
            "## 2026-10-08",
            "```",
            "- in fence",
            "```",
            "---",
            "- after",
        })
        assert.are.same({ { 6, "2026-10-08", "- after" } }, summary(result))
    end)

    it("should sort by date descending and keep buffer order within a date", function()
        local result = entries.sort(entries.collect({
            "## 2026-10-08",
            "- a",
            "- b",
            "## 2026-10-10",
            "- c",
            "## 2026-10-09",
            "- d",
            "- e",
        }))
        assert.are.same({ "c", "d", "e", "a", "b" }, vim.tbl_map(function(x) return x.text end, result))
    end)

    describe("matches", function()
        ---@param lines string[]
        ---@param query string
        local function matched(lines, query)
            return vim.tbl_map(function(m) return m[1] .. ":" .. lines[m[1]]:sub(m[2] + 1, m[3]) end,
                entries.matches(lines, query, "2026-10-08"))
        end

        it("should find each word of the query on every line of the entry", function()
            assert.are.same({ "1:Call", "2:call", "2:marc" }, matched({ "- Call", "  call marc" }, "call marc"))
        end)

        it("should respect case when the word has an upper case letter", function()
            assert.are.same({ "1:SR" }, matched({ "- sr SR" }, "SR"))
        end)

        it("should match letter by letter when the word is not there", function()
            assert.are.same({ "1:c", "1:m", "1:p" }, matched({ "- é camp" }, "cmp"))
        end)

        it("should handle fzf operators", function()
            assert.are.same({ "1:one", "1:two", "1:a b" }, matched({ "- one two a b" }, "'one | two$ !a a\\ b"))
            assert.are.same({}, matched({ "- camp" }, "'cmp"))
        end)

        it("should find nothing for an empty query or a date", function()
            assert.are.same({}, matched({ "- 2 0 2 6 - 1 0" }, "2026-10"))
            assert.are.same({}, matched({ "- a" }, ""))
        end)
    end)

    describe("reload command", function()
        local path = vim.fn.tempname()
        vim.fn.writefile({
            "f:1:1:\t\27[35m2026-10-10\27[0m\t- sync with the SR team",
            "f:2:1:\t\27[35m2026-10-09\27[0m\t- SR company review",
            "f:3:1:\t\27[35m2026-10-08\27[0m\t- Some Random notes about a company",
            "f:4:1:\t\27[35m2026-10-07\27[0m\t- SR company kickoff",
        }, path)

        ---@param query string
        ---@param limit integer?
        ---@param env table<string, string>?
        ---@param file string?
        local function run(query, limit, env, file)
            local cmd = entries.reload_cmd(file or path, limit):gsub("{q}", (vim.fn.shellescape(query):gsub("%%", "%%%%")))
            local out = vim.system({ "sh", "-c", cmd }, { env = env }):wait().stdout
            return vim.tbl_map(function(l) return l:match("^f:(%d+)") end, vim.split(out, "\n", { trimempty = true }))
        end

        it("should list every line when the query is empty", function()
            assert.are.same({ "1", "2", "3", "4" }, run("", 2))
        end)

        it("should keep only the best matches, in file order", function()
            assert.are.same({ "2", "4" }, run("SR company", 2))
        end)

        it("should keep as many matches as the list shows when there is no limit", function()
            assert.are.same({ "2", "4" }, run("SR company", nil, { FZF_LINES = "4" }))
        end)

        describe("with looser matches", function()
            local loose = vim.fn.tempname()
            vim.fn.writefile({
                "f:1:1:\t2026-10-10\t- airflow talk with rakesh",
                "f:2:1:\t2026-10-09\t- airflow worker down",
                "f:3:1:\t2026-10-08\t- \27[90m>\27[0m Airflow on RKE",
                "f:4:1:\t2026-10-07\t- rke upgrade for airflow",
            }, loose)

            it("should list word matches, then partial ones, then letter by letter ones", function()
                assert.are.same({ "3", "4", "2", "1" }, run("airflow rke", 10, nil, loose))
            end)

            it("should drop the loosest matches first", function()
                assert.are.same({ "3", "4" }, run("airflow rke", 2, nil, loose))
            end)

            it("should respect case when the word has an upper case letter", function()
                assert.are.same({ "3" }, run("RKE", 10, nil, loose))
            end)

            it("should handle fzf operators", function()
                assert.are.same({ "3", "4", "2" }, run("^2026 'rke | nothing !rakesh", 10, nil, loose))
                assert.are.same({ "2" }, run("airflow\\ worker", 10, nil, loose))
            end)
        end)

        it("should not match on the hidden location field", function()
            assert.are.same({}, run("f:1", 2))
        end)
    end)
end)
