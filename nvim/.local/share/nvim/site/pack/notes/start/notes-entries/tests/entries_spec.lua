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

    describe("filter", function()
        ---Filters entries given newest first, returns the texts kept.
        ---@param texts string[]
        ---@param query string
        ---@param limit integer?
        local function filter(texts, query, limit)
            local list = {}
            for i, text in ipairs(texts) do
                list[i] = { lnum = i, last = i, date = ("2026-10-%02d"):format(30 - i), indent = "", marker = "-", text = text }
            end
            return vim.tbl_map(function(r) return r.entry.text end, entries.filter(list, query, limit or 10))
        end

        it("should keep every entry when the query is empty", function()
            assert.are.same({ "a", "b", "c" }, filter({ "a", "b", "c" }, " ", 1))
        end)

        it("should list word matches, then partial ones, then typos", function()
            assert.are.same(
                { "Airflow on RKE", "rke for airflow", "airflow worker", "airfow on rke" },
                filter({ "airfow on rke", "airflow worker", "airflow with rakesh", "Airflow on RKE", "rke for airflow" },
                    "airflow rke"))
        end)

        it("should drop the loosest matches first", function()
            assert.are.same({ "airflow b", "airflow c" }, filter({ "airfow a", "airflow b", "airflow c" }, "airflow", 2))
        end)

        it("should find typos in the query and in the entry", function()
            for _, query in ipairs({ "airlfow", "airfow", "airfloww", "aitflow", "iarflow", "airlf" }) do
                assert.are.same({ "airflow" }, filter({ "airflow", "other" }, query), query)
            end
            assert.are.same({ "kuberntes", "kubenretes" }, filter({ "kuberntes", "kubenretes" }, "kubernetes"))
        end)

        it("should allow no typo in short words, numbers and quoted words", function()
            assert.are.same({}, filter({ "rkt" }, "rke"))
            assert.are.same({}, filter({ "srv01" }, "srv02"))
            assert.are.same({}, filter({ "a" }, "2026-11"))
            assert.are.same({}, filter({ "airfow" }, "'airflow"))
        end)

        it("should ignore accents, and case unless the word has an upper case letter", function()
            assert.are.same({ "Réunion", "reunion" }, filter({ "Réunion", "reunion" }, "réunion"))
            assert.are.same({ "Réunion" }, filter({ "Réunion", "reunion" }, "Reunion", 1))
            assert.are.same({ "SR" }, filter({ "SR", "sr" }, "SR"))
        end)

        it("should handle fzf operators", function()
            local texts = { "one two", "two three", "three" }
            assert.are.same({ "two three" }, filter(texts, "two !one"))
            assert.are.same({ "one two", "three" }, filter(texts, "one | three$ !two\\ three"))
            assert.are.same({ "two three" }, filter(texts, "two\\ three"))
            assert.are.same({ "three" }, filter(texts, "^2026-10-27"))
            assert.are.same(texts, filter(texts, "| ! ' ^ 2026"))
        end)
    end)

    describe("match", function()
        local match = require("notes-entries.match")

        ---@param lines string[]
        ---@param query string
        local function matched(lines, query)
            local _, ranges = match.match(match.parse(query), lines, "2026-10-08")
            return vim.tbl_map(function(r)
                return r[1] .. ":" .. (lines[r[1]] or "2026-10-08"):sub(r[2] + 1, r[3])
            end, ranges)
        end

        it("should locate words on every line and in the date", function()
            assert.are.same({ "1:Call", "2:call", "2:marc", "0:10-08" }, matched({ "- Call", "  call marc" }, "call marc 10-08"))
        end)

        it("should locate whole misspelt words", function()
            assert.are.same({ "1:airfow" }, matched({ "- the airfow dag" }, "airflow"))
        end)

        it("should locate words around accents", function()
            assert.are.same({ "1:réunion", "1:été" }, matched({ "- à la réunion d'été là" }, "reunion ete"))
            assert.are.same({ "1:réunoin" }, matched({ "- é réunoin é" }, "reunion"))
        end)
    end)
end)
