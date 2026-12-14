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
end)
