-- Draws a diff onto a code buffer as extmarks.
--
-- The buffer holds the NEW side of the diff -- the file as it exists at
-- whichever revision is being reviewed. Content that exists in the new
-- side is highlighted on the real line it occupies; content that only
-- exists in the old side has no line to sit on, so it is drawn as virtual
-- lines above the position it used to occupy.
--
-- That asymmetry is the whole design. It means the reviewer is reading
-- real, navigable, syntax-highlighted code with the removals annotated
-- around it, rather than reading a patch.

local config = require("uatis.config")
local diff = require("uatis.diff")
local syntax = require("uatis.syntax")

local M = {}

M.ns = vim.api.nvim_create_namespace("uatis_overlay")

--- Highlight groups, derived from the built-in diff groups so they follow
--- whatever colourscheme is in use.
---
--- Line highlights over real code take the BACKGROUND ONLY. Most
--- colourschemes give DiffAdd and DiffChange a foreground as well --
--- `#ffffff` in slate, industry, desert and evening -- and a foreground
--- applied over a code buffer replaces the syntax colouring underneath.
--- Every changed line would go flat white, which is the opposite of what
--- this plugin is for: the whole point is reading the branch as code.
--- Taking the background alone tints the line and leaves syntax intact.
---
--- UatisAddDim is the pair the other way up, for a changed prose atom
--- whose words are not all the edit: there the new words keep the plain
--- tint and the sentence around them steps back towards the background,
--- so the loudest colour on the screen goes on meaning one thing.
---
--- It cannot simply be drawn over a banded line: a character range cannot
--- override the background of a line carrying `line_hl_group` at all
--- (verified empirically, at every priority, in 0.12 as before). The way
--- round it is to band with a multiline range and `hl_eol`, which reaches
--- the window edge the same way and does compose -- see `paint_row`.
---
--- There is no third colour for "changed". Added text is green, removed
--- text is red in the before-image above it, and a replacement is both --
--- which is what a patch has always looked like.
---
--- Groups drawn on VIRTUAL lines are the other way round: there is no
--- syntax highlighting under virtual text, so those need a real
--- foreground and keep the full definition.
function M.setup_highlights()
  local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false }).bg

  local function channels(c)
    return math.floor(c / 65536) % 256, math.floor(c / 256) % 256, c % 256
  end

  local function pack(r, g, b)
    local function clamp(v)
      return math.min(math.max(math.floor(v + 0.5), 0), 255)
    end
    return clamp(r) * 65536 + clamp(g) * 256 + clamp(b)
  end

  --- RGB <-> HSL, so a tint can be deepened rather than lightened.
  ---
  --- Scaling the distance from the background in RGB was the obvious way
  --- and it makes a colour PALER as it makes it stronger: every channel
  --- moves, so a quiet green becomes a bright grey-green rather than a
  --- deep one. Saturation and lightness are separate axes here, which is
  --- what "more colour, not more light" needs.
  local function to_hsl(c)
    local r, g, b = channels(c)
    r, g, b = r / 255, g / 255, b / 255
    local hi, lo = math.max(r, g, b), math.min(r, g, b)
    local l = (hi + lo) / 2
    if hi == lo then
      return 0, 0, l -- grey: no hue to keep
    end
    local d = hi - lo
    local sat = l > 0.5 and d / (2 - hi - lo) or d / (hi + lo)
    local h
    if hi == r then
      h = (g - b) / d + (g < b and 6 or 0)
    elseif hi == g then
      h = (b - r) / d + 2
    else
      h = (r - g) / d + 4
    end
    return h / 6, sat, l
  end

  local function to_rgb(h, sat, l)
    if sat == 0 then
      return pack(l * 255, l * 255, l * 255)
    end
    local function hue(p, q, t)
      t = t % 1
      if t < 1 / 6 then
        return p + (q - p) * 6 * t
      elseif t < 1 / 2 then
        return q
      elseif t < 2 / 3 then
        return p + (q - p) * (2 / 3 - t) * 6
      end
      return p
    end
    local q = l < 0.5 and l * (1 + sat) or l + sat - l * sat
    local p = 2 * l - q
    return pack(hue(p, q, h + 1 / 3) * 255, hue(p, q, h) * 255, hue(p, q, h - 1 / 3) * 255)
  end

  --- Deepens a tint: the colourscheme's own hue, saturated to at least
  --- `saturation`, sitting `lightness` away from the editor's background
  --- -- in whichever direction the scheme already put it, so a light
  --- theme's tints stay light and a dark theme's stay dark.
  ---
  --- The hue is never touched. What comes back is the scheme's colour,
  --- more of it. See `config.highlight`.
  --- `cap` is for the other direction, and only a foreground needs it: a
  --- scheme's diff BACKGROUND is a muted tint already, so the floor is
  --- what makes it visible, while a foreground is chosen to stand out
  --- against the background and reads as fully saturated in HSL --
  --- `#ffc0b9`, a pale pink, comes back as saturation 1.0 because every
  --- pale tint does. Put at background lightness with that kept, it
  --- lands on a pillar-box red no scheme would have chosen. Capped, it
  --- lands where the scheme's own diff background would have been.
  local function deepen(bg, saturation, lightness, cap)
    if not bg or not normal then
      return bg
    end
    local h, sat, l = to_hsl(bg)
    local _, _, base = to_hsl(normal)
    if sat == 0 then
      return bg -- a grey has no colour to deepen
    end
    local dir = l >= base and 1 or -1
    return to_rgb(h, math.min(math.max(sat, saturation), cap or 1),
      math.min(math.max(base + dir * lightness, 0), 1))
  end

  M.deepen = deepen

  --- A colour part of the way from `from` to `to`. Where `deepen` makes
  --- a tint more of itself, this puts one BETWEEN two colours -- which is
  --- what a quieter tint has to be: still the tint, still visibly not the
  --- background it is stepping back towards.
  local function mix(from, to, amount)
    if not (from and to) then
      return to or from
    end
    local fr, fg, fb = channels(from)
    local tr, tg, tb = channels(to)
    return pack(fr + (tr - fr) * amount, fg + (tg - fg) * amount, fb + (tb - fb) * amount)
  end


  -- Falls back to a plain link when the target has no background to take
  -- (some colourschemes express these groups with `reverse` or a
  -- foreground alone), since a highlight with nothing set is invisible.
  local function tint(name, target, lightness)
    local base = vim.api.nvim_get_hl(0, { name = target, link = false })
    if base.bg then
      vim.api.nvim_set_hl(0, name, {
        bg = deepen(base.bg, config.highlight.saturation, lightness),
      })
    else
      vim.api.nvim_set_hl(0, name, { link = target })
    end
  end

  local function derive(name, target, extra)
    local base = vim.api.nvim_get_hl(0, { name = target, link = false })
    vim.api.nvim_set_hl(0, name, vim.tbl_extend("force", base, extra))
  end

  -- Over real code.
  local add_l = config.highlight.add_lightness
  local del_l = config.highlight.delete_lightness

  tint("UatisAdd", "DiffAdd", add_l)
  -- ...including the old revision opened in a window of its own, where
  -- the band marks which lines this branch removed. Background only:
  -- everything in that buffer is the old side, and reading it is what
  -- that window is for.
  -- ...whose colour is worked out below, since some schemes leave
  -- `DiffDelete` without a background for it to come from.

  -- ...and the same relationship read the other way, for a changed prose
  -- atom. difftastic calls a reworded docstring changed word by word,
  -- and only some of those words are the edit; the rest are the sentence
  -- they were dropped into. Marking the new words louder would make a
  -- comment the brightest thing on a screen full of changed code, so the
  -- new words keep the ordinary tint and the sentence around them steps
  -- back instead. Two levels either way -- this way round the top one
  -- always means the same thing.
  --
  -- The step back is in COLOUR, not in brightness -- the same shape the
  -- removed side has, where the dim is the scheme's own `DiffDelete`
  -- background (a muted grey-red) and the band is that colour deepened.
  -- So the hue is kept, the saturation is capped rather than floored,
  -- and the row sits a fixed distance from the editor's background like
  -- every other tint here.
  --
  -- It was a mix towards the background, which is a different statement
  -- and the wrong one: every channel moves together, so what comes out
  -- is the tint at lower contrast -- a darker green under a green -- and
  -- the pair reads as one shade with a seam in it however far the mix is
  -- taken. Greyed, the two differ in the thing the eye is being asked
  -- about: the words that are new have colour, the sentence around them
  -- has almost none.
  --
  -- Capped and not floored, because this is the one group here that is
  -- meant to be quiet. A scheme whose `DiffAdd` is already grey-green
  -- keeps its own answer; one whose green is vivid is brought down to
  -- it.
  local add = vim.api.nvim_get_hl(0, { name = "DiffAdd", link = false })
  local add_dim = config.highlight.add_dim_bg
    or (add.bg and deepen(add.bg, 0, config.highlight.dim_lightness,
      config.highlight.dim_saturation))
  vim.api.nvim_set_hl(0, "UatisAddDim", add_dim
    and { bg = add_dim }
    or { link = "DiffAdd" })

  -- Over virtual text. The `-` in the gutter and the red band are what
  -- make a virtual line read as "this is gone" rather than "here is
  -- another line of code". It was struck through as well, and the line
  -- through every removed character made the old code -- which the
  -- reader is being asked to compare against -- the hardest text on the
  -- screen to read, for a statement the band was already making.
  -- Defined below, once the band colour is known: it is DiffDelete's
  -- foreground over THAT, not DiffDelete as written.
  local del = vim.api.nvim_get_hl(0, { name = "DiffDelete", link = false })

  -- Which colour the removed side is, at all.
  --
  -- `DiffAdd` is a background in every scheme worth the name, because a
  -- diff view paints added lines. `DiffDelete` often is not: Neovim's own
  -- default and sonokai among others give it a foreground and leave the
  -- background alone, since the deleted side of `:diffthis` is filler
  -- rows with no text on them to sit behind. Read as "this scheme has no
  -- red", the whole old side fell back to foregrounds -- a flat red line
  -- inline, a dim group that could only be grey, and no tint anywhere.
  --
  -- The scheme does have a red; it is just written in the other field.
  -- `deepen` keeps a hue and puts it at the editor's own lightness, which
  -- is exactly the conversion from a foreground to the background of the
  -- same colour, so either field answers the question.
  local del_band = config.highlight.delete_bg
    or (del.bg and deepen(del.bg, config.highlight.saturation, del_l))
    or (del.fg and deepen(del.fg, config.highlight.saturation, del_l,
      config.highlight.foreground_saturation))

  -- The old side's ground: what a removed row is drawn on before
  -- anything on it is picked out. A removed docstring reports every word
  -- of it removed and the words that actually went are a handful, so
  -- there has to be a quieter level for the rest of them to sit at.
  --
  -- It is the scheme's `DiffDelete` background, exactly as written. That
  -- is not a step back invented here -- it is the colour the scheme
  -- chose for a removed line, and `deepen` above is what pushes it
  -- FURTHER for the part that is the actual removal. The pair is the
  -- same shape as `UatisAdd` and the dim above it: one hue, the tint and
  -- then more of it, rather than the tint and a retreat from it.
  --
  -- And it is already on the row. `UatisSign` links `DiffDelete`, so the
  -- `-` and the padding beside it are drawn in this very colour: a
  -- before-image whose body is anything else is a row that changes
  -- colour a few columns in for no reason the reader can see. Mixing one
  -- towards the editor's background made exactly that -- a red gutter
  -- and then a body a shade off the buffer.
  --
  -- Only where the scheme gave a background to use. Read out of a
  -- foreground there is no such colour to take, so that case keeps a
  -- mix, at `delete_dim_contrast`.
  local del_dim = config.highlight.delete_dim_bg
    or del.bg
    or ((del_band and normal)
      and mix(normal, del_band, config.highlight.delete_dim_contrast))

  vim.api.nvim_set_hl(0, "UatisDeleteBand", del_band
    and { bg = del_band }
    or { link = "DiffDelete" })
  vim.api.nvim_set_hl(0, "UatisDeleteBandDim", del_dim
    and { bg = del_dim }
    or { link = "DiffDelete" })
  -- A removed row with no syntax colours of its own: DiffDelete's
  -- foreground for the text, over the band. Not DiffDelete's own
  -- background -- that is what the dim below IS, the scheme's colour
  -- for a removed line with the band being that colour pushed further.
  -- Copied as written, a row that went and a row that survived had the
  -- same ground under them and only the text told them apart, and a
  -- removed blank line, having no text, read as one that survived.
  derive("UatisDelete", "DiffDelete", del_band and { bg = del_band } or {})
  -- The same, minus the foreground, for a before-image whose own syntax
  -- colours are known (see `syntax.lua`). DiffDelete's foreground would
  -- flatten every removed line to one colour -- which is what the new
  -- side deliberately avoids -- so where there are real groups to put
  -- underneath, only the background comes from here.
  vim.api.nvim_set_hl(0, "UatisDeleteBg", del_band
    and { bg = del_band }
    or { link = "UatisDelete" })
  vim.api.nvim_set_hl(0, "UatisSign", { link = "DiffDelete" })
  -- A moved definition's bar and the two lines naming its ends. Neither
  -- added nor removed, so neither of those colours: the scheme's own
  -- colour for a warning, which schemes make yellow.
  vim.api.nvim_set_hl(0, "UatisMove", { link = "DiagnosticWarn", default = true })

  -- The part of a before-image that did NOT go away. Present for
  -- context, so it steps back towards the editor's background the same
  -- way `UatisDeleteBandDim` does.
  --
  -- A BACKGROUND, like every other statement this plugin makes over
  -- code. It was a grey `Comment` foreground, which is the one thing the
  -- rule at the top of this file forbids: a foreground replaces the
  -- syntax colouring rather than tinting it, so picking two words out of
  -- a removed line turned the rest of the line into flat grey text and
  -- the old code stopped reading as code. There is no syntax under
  -- virtual text to be replaced, but there is syntax to be PUT there --
  -- `syntax.chunks` computes it and hands each chunk its own foreground
  -- -- and a group that carries only a background composes with that,
  -- while one carrying a foreground cannot.
  --
  -- The grey remains the fallback for a scheme whose `DiffDelete` has no
  -- background to step back from.
  local comment = vim.api.nvim_get_hl(0, { name = "Comment", link = false })
  vim.api.nvim_set_hl(0, "UatisDeleteDim", del_dim
    and { bg = del_dim }
    or { fg = comment.fg })

  -- The blank rows that keep a side-by-side layout lined up. Nothing is
  -- there, and the group says so: this is the same colour Neovim uses for
  -- the parts of the screen that are not the buffer.
  vim.api.nvim_set_hl(0, "UatisFiller", { link = "NonText" })

  vim.api.nvim_set_hl(0, "UatisHeader", { link = "Title" })
  vim.api.nvim_set_hl(0, "UatisMeta", { link = "Comment" })

  -- Hints in a winbar, which is not the buffer: `NonText` is meant for
  -- the parts of the screen that are not text at all, and against a
  -- winbar's own background it can be near-invisible. Mixed from the
  -- bar's background towards the editor's foreground instead, so it is
  -- quieter than the text beside it and still legible.
  local function bar_bg()
    -- `Normal` before `StatusLine`: a winbar with no background of its
    -- own draws on the window's, and mixing from a status line that is
    -- lighter than the window would put the hints brighter than the text
    -- they sit beside.
    for _, name in ipairs({ "WinBar", "Normal", "StatusLine" }) do
      local h = vim.api.nvim_get_hl(0, { name = name, link = false })
      if h.bg then
        return h.bg
      end
    end
  end

  local bar = bar_bg()
  local fg = vim.api.nvim_get_hl(0, { name = "Normal", link = false }).fg

  -- The commit card pinned under the winbar is the winbar's second row,
  -- and takes its background: a float's own is a near miss beside it,
  -- and it is the band -- not a hue -- that tells the message from the
  -- code under it. Its text in the bar's own colour, since any accent
  -- the scheme has is one its syntax is already using: `Title` under
  -- sonokai is the keyword pink, and the subject read as code.
  local winbar = vim.api.nvim_get_hl(0, { name = "WinBar", link = false })
  vim.api.nvim_set_hl(0, "UatisCard", winbar.bg
    and { bg = winbar.bg, fg = winbar.fg }
    or { link = "NormalFloat" })
  vim.api.nvim_set_hl(0, "UatisCardText", winbar.fg and { fg = winbar.fg } or { link = "Normal" })
  vim.api.nvim_set_hl(0, "UatisHint", (bar and fg)
    and { fg = mix(bar, fg, config.highlight.hint_contrast) }
    or { link = "NonText" })

  --- A churn count: the diff colour as a FOREGROUND, since a background
  --- the width of `+12` reads as a smudge rather than as a number.
  --- Light enough to be read against the surface it is on rather than
  --- deep enough to sit under code, which is the opposite of what the
  --- tints want.
  ---
  --- `on` is the background it will be read against -- the winbar's for
  --- a winbar, the editor's for the list -- which decides whether the
  --- colour goes light or dark. `bold` belongs to the bar, where one
  --- count has to hold its own beside a filename; the list draws a
  --- column of them down every row and reads better without.
  local function signal(name, target, fallback, on, bold)
    local base = vim.api.nvim_get_hl(0, { name = target, link = false })
    local src = base.bg or base.fg
    if not src then
      vim.api.nvim_set_hl(0, name, { link = fallback })
      return
    end
    local h, sat = to_hsl(src)
    local _, _, bl = to_hsl(on or 0)
    vim.api.nvim_set_hl(0, name, {
      fg = to_rgb(h, math.max(sat, config.highlight.signal_saturation),
        bl > 0.5 and config.highlight.signal_lightness_dark
          or config.highlight.signal_lightness),
      bold = bold or nil,
    })
  end

  signal("UatisPlus", "DiffAdd", "UatisMeta", bar, true)
  signal("UatisMinus", "DiffDelete", "UatisMeta", bar, true)

  -- The same counts in the file list, which had them as the diff
  -- BACKGROUNDS: two green cells and two red ones per row, down a column
  -- the eye reads as a chart of blocks rather than as numbers -- and a
  -- tint tuned to sit under a whole line of code is far too much colour
  -- for three characters of it. They are the same statement the winbar
  -- makes, so they are made the same way, against the editor's
  -- background since the list is an ordinary window.
  local list_bg = vim.api.nvim_get_hl(0, { name = "Normal", link = false }).bg
  signal("UatisStatAdd", "DiffAdd", "UatisMeta", list_bg)
  signal("UatisStatDel", "DiffDelete", "UatisMeta", list_bg)
  -- A file the reader has read, and the part of the progress bar those
  -- chunks fill. The `+7` green, stepped back towards the background:
  -- the same colour would have a finished row shouting as loud as a
  -- count that is still asking to be read, and a row that is done is
  -- the one thing on the list the eye should be able to pass over.
  -- Mixed rather than dialled to a lightness, so it recedes on a light
  -- scheme as well as on a dark one.
  local add_fg = vim.api.nvim_get_hl(0, { name = "UatisStatAdd", link = false }).fg
  vim.api.nvim_set_hl(0, "UatisRead", (add_fg and list_bg)
    and { fg = mix(add_fg, list_bg, config.highlight.read_recede) }
    or { link = "UatisStatAdd" })
  vim.api.nvim_set_hl(0, "UatisProgress", { link = "UatisRead" })
  vim.api.nvim_set_hl(0, "UatisFileCur", { link = "CursorLineNr" })
  vim.api.nvim_set_hl(0, "UatisDir", { link = "Directory" })
  vim.api.nvim_set_hl(0, "UatisStatusA", { link = "DiffAdd" })
  vim.api.nvim_set_hl(0, "UatisStatusD", { link = "DiffDelete" })
  vim.api.nvim_set_hl(0, "UatisStatusM", { link = "DiffChange" })
  vim.api.nvim_set_hl(0, "UatisStatusR", { link = "Special" })
  -- The name a file had, in its winbar. Gold, and not a group of the
  -- scheme's: `Special` and its kin are colours the syntax is already
  -- using, and beside a filename in the bar they read as one more
  -- token. A rename is often the whole of what a commit did to a file
  -- -- the commit a `--follow` history lists where the name changed --
  -- so it is drawn to be seen. Lit to the bar it sits on, as the counts
  -- are, so it holds on light and dark alike.
  local _, _, bar_l = to_hsl(bar or 0)
  vim.api.nvim_set_hl(0, "UatisRenamed", {
    fg = to_rgb(45 / 360, 0.9, bar_l > 0.5 and 0.38 or 0.6),
    bold = true,
    default = true,
  })

  -- A conflict block. Ours takes the addition's green, theirs the
  -- change's blue -- the two colours a diff already taught the reader,
  -- and the two the scheme is surest to have -- at a lightness below a
  -- changed line's, since here whole blocks are banded and a band the
  -- weight of an edit would be a wall of it. The words each side
  -- changed are the same colour deeper. The base, and the markers, are
  -- a grey: not a side, and not code.
  local function side(band, mark, source, named)
    local src = vim.api.nvim_get_hl(0, { name = source, link = false })
    if not src.bg and source == "DiffChange" then
      src = vim.api.nvim_get_hl(0, { name = "DiffText", link = false })
    end
    if named then
      vim.api.nvim_set_hl(0, band, { bg = named })
    elseif src.bg then
      vim.api.nvim_set_hl(0, band, {
        bg = deepen(src.bg, config.highlight.saturation, config.highlight.conflict_lightness),
      })
    else
      vim.api.nvim_set_hl(0, band, { link = source })
    end
    if src.bg then
      vim.api.nvim_set_hl(0, mark, {
        bg = deepen(src.bg, config.highlight.saturation, config.highlight.conflict_mark_lightness),
      })
    else
      vim.api.nvim_set_hl(0, mark, { link = source, bold = true })
    end
  end
  side("UatisOurs", "UatisOursMark", "DiffAdd", config.highlight.ours_bg)
  side("UatisTheirs", "UatisTheirsMark", "DiffChange", config.highlight.theirs_bg)
  local normal_fg = vim.api.nvim_get_hl(0, { name = "Normal", link = false }).fg
  local base_bg = (list_bg and normal_fg)
    and mix(list_bg, normal_fg, config.highlight.conflict_base_contrast) or nil
  vim.api.nvim_set_hl(0, "UatisBase", base_bg and { bg = base_bg } or { link = "CursorLine" })
  local comment_fg = vim.api.nvim_get_hl(0, { name = "Comment", link = false }).fg
  vim.api.nvim_set_hl(0, "UatisMarker", { fg = comment_fg, bg = base_bg })
  vim.api.nvim_set_hl(0, "UatisStatusU", { link = "DiffText" })
  -- A region held as A while B is chosen, and A once it is being
  -- compared: the selection's own colour while it waits, since it is
  -- still a selection, and the conflict base's grey after, beside a B
  -- that carries the marks. Background only, over real code.
  local visual_bg = vim.api.nvim_get_hl(0, { name = "Visual", link = false }).bg
  vim.api.nvim_set_hl(0, "UatisRegionPending", visual_bg and { bg = visual_bg } or { link = "UatisBase" })
  vim.api.nvim_set_hl(0, "UatisRegionA", { link = "UatisBase" })
end

function M.clear(bufnr)
  if vim.api.nvim_buf_is_valid(bufnr) then
    vim.api.nvim_buf_clear_namespace(bufnr, M.ns, 0, -1)
  end
end

--- Column where real buffer text starts, so the deleted-line marker can
--- sit in the gutter (left of the number column) and the deleted code
--- itself can start at exactly the column real code starts at.
local function text_offset(win)
  local info = win and vim.api.nvim_win_is_valid(win) and vim.fn.getwininfo(win)[1]
  return (info and info.textoff) or 0
end

--- Screen columns available to a before-image. Virtual lines here are
--- anchored with `virt_lines_leftcol`, so one starts at the very left of
--- the window and has the whole width to fill.
local function window_width(win)
  if win and vim.api.nvim_win_is_valid(win) then
    return vim.api.nvim_win_get_width(win)
  end
end

--- The two numbers a render bakes into its before-images, which nothing
--- else in an extmark tracks: the padding is spaces as wide as the
--- gutter WAS, and the band is filled to the width the window WAS. A
--- gutter that changes afterwards -- a sign column opening, the number
--- column toggled, a split resized -- leaves the old code drawn at the
--- old indent, out of line with the code under it. `view.lua` keeps
--- what a render measured and draws again when the window says
--- otherwise.
function M.measure(win)
  return { off = text_offset(win), width = window_width(win) }
end

--- True when `ranges` account for every non-whitespace character of
--- `text`: nothing on the line came through.
---
--- The strict form of the test below, and the honest one. Where it holds,
--- painting the whole row adds only the spaces BETWEEN the marks, which
--- no backend classifies either way, and says "this line is new" in one
--- stroke instead of leaving the reader to notice that every token
--- happens to be tinted.
local function covers_all(ranges, text)
  if #ranges == 0 then
    return false
  end
  local covered = {}
  for _, r in ipairs(ranges) do
    for col = r.col_start, math.min(r.col_end, #text) - 1 do
      covered[col] = true
    end
  end
  for col = 0, #text - 1 do
    if text:sub(col + 1, col + 1):match("%S") and not covered[col] then
      return false
    end
  end
  -- A row with nothing on it to leave uncovered answers yes, not no.
  --
  -- That reads like a technicality and is the blank line inside a
  -- rewritten docstring. difftastic reports a multi-line atom as one
  -- span per row it covers, and on a row with no words the span comes
  -- back empty -- `col 0-0`, which is a report about the row and not
  -- silence about it. Counting characters instead, and requiring one,
  -- called such a row unchanged: the range drawing then had zero width
  -- to draw, the blank-row pass in `render` left it alone precisely
  -- because the backend HAD named it, and the paragraph break came out
  -- as the only unmarked row in the middle of the change -- on both
  -- sides, since the old window asks the same question. There is
  -- nothing to mark on a row with no characters, so a band is the whole
  -- of what there is to say about it.
  --
  -- The empty-`ranges` case above is the real "no", and it is the one
  -- that means it: nothing was reported here at all.
  return true
end

M.covers_all = covers_all

--- Neighbouring ranges merged into one, across whitespace and across
--- whitespace only -- so two marks with real code between them stay two.
---
--- Wanted in two places for what turns out to be one reason. A changed
--- string arrives from difftastic as one range per word and is a single
--- atom (see `atoms`); and on a line of code, the space between two
--- tokens it BOTH called changed is a hole in the middle of one
--- insertion. `edges` gaining `, spacing.channel_padding` comes back as
--- a range on the comma and a range on the argument, with the space
--- between them belonging to neither.
---
--- That hole is a difference between difftastic's display and this one
--- rather than a disagreement with it. difftastic colours FOREGROUNDS,
--- where an uncoloured space is indistinguishable from a coloured one
--- and leaving it out costs nothing -- its own inline display draws that
--- line as green comma, plain space, green argument, and it reads as one
--- addition. Marks here are BACKGROUNDS, and an untinted space between
--- two tinted tokens is the most deliberate-looking thing on the row.
--- Joining them is what says the same thing in this medium; drawing the
--- gap is what would add something difftastic never said.
---
--- Whitespace, and one character of punctuation with it. A lone `.` or
--- `(` left between two marks is difftastic matching it against a `.`
--- or `(` of whatever old row it happened to align with: true of the
--- character and meaningless for the line. `uatis.showing(bufnr)` in
--- place of `vim.fn.setreg(...)` came back green with its dot stepped
--- back, a correspondence the reader goes looking for and does not
--- find. Anything more -- a word, or two marks of punctuation -- is
--- code that came through unchanged, and covering it would claim an
--- edit that did not happen.
---
--- `strict` keeps to whitespace: `atoms` joins string literals into the
--- sentences they make up, and a comma between two literals is where
--- one ends and the next begins.
local function bridges(gap, strict)
  if strict then
    return gap:match("^%s*$") ~= nil
  end
  return gap:match("^%s*[^%w_%s]?%s*$") ~= nil
end

local function joined(ranges, text, strict)
  table.sort(ranges, function(a, b)
    return a.col_start < b.col_start
  end)
  local out = {}
  for _, r in ipairs(ranges) do
    local last = out[#out]
    if last and bridges(text:sub(last.col_end + 1, r.col_start), strict) then
      last.col_end = math.max(last.col_end, r.col_end)
    else
      table.insert(out, { col_start = r.col_start, col_end = r.col_end })
    end
  end
  return out
end

M.joined = joined

--- Where on `row` difftastic's own display would go further than its
--- tint: the PROSE atoms -- a docstring, a comment, a long literal --
--- as whole ranges.
---
--- Whole, because the JSON does not report them that way. A changed
--- string arrives as one `change` per word, each carrying the same
--- `string` highlight, with the spaces between the words unmarked; what
--- the reader sees, and what the emphasis is a statement about, is the
--- sentence they make up. So neighbouring ranges are joined back
--- together across whitespace -- and across whitespace only, so two
--- literals with code between them stay two atoms.
---
--- On a line of code there is nothing to return, and there should not
--- be: every atom there is a token, and a changed token is novel in its
--- entirety, so picking out part of one would be inventing a
--- distinction difftastic did not draw.
---
--- `all` is a file difftastic never parsed -- no parser for the
--- extension, or a source file mid-edit that would not go through the one
--- there is. Then there are no tokens anywhere in it: what it compared
--- were words, every atom is prose, and a changed line comes back with
--- every word on it marked. Reading those as tokens is what made a text
--- file band line by line -- a line diff drawn by the structural engine,
--- and worse than the real one, which at least marks the word.
local function atoms(spans, text, all)
  local ranges = {}
  for _, sp in ipairs(spans or {}) do
    if all or sp.atom == "string" or sp.atom == "comment" then
      table.insert(ranges, { col_start = sp.col_start, col_end = sp.col_end })
    end
  end
  return joined(ranges, text, true)
end

--- The emphasis, kept to where difftastic's own display would draw it:
--- the ranges of `fine` that fall inside one of those atoms.
---
--- Its JSON reports the tint and not the emphasis, so the words are
--- worked out here -- and `atom`, which is what it called the thing each
--- range belongs to, is what says where that is this plugin's job.
local function prose(fine, regions)
  local out = {}
  for _, r in ipairs(fine or {}) do
    for _, sp in ipairs(regions or {}) do
      if r.col_start < sp.col_end and r.col_end > sp.col_start then
        table.insert(out, r)
        break
      end
    end
  end
  return out
end

--- ...and its complement: the parts of each atom in `regions` that the
--- emphasis did NOT pick out, which is what actually gets drawn.
---
--- The emphasis is expressed by stepping this back rather than by
--- pushing the new words forward, so the strongest colour on screen goes
--- on meaning the same thing everywhere.
---
--- That only works as a comparison, so somewhere there has to be a "the
--- emphasis found nothing here, leave it alone". That question is not
--- asked here and not asked of a row: it is asked of the whole node, in
--- `render`, because a row of a changed docstring that gained no new
--- words is exactly the row that most needs stepping back.
local function unstressed(fine, regions)
  local out = {}
  for _, sp in ipairs(regions or {}) do
    local cuts = {}
    for _, r in ipairs(fine or {}) do
      if r.col_start < sp.col_end and r.col_end > sp.col_start then
        table.insert(cuts, {
          col_start = math.max(r.col_start, sp.col_start),
          col_end = math.min(r.col_end, sp.col_end),
        })
      end
    end
    table.sort(cuts, function(a, b)
      return a.col_start < b.col_start
    end)
    local col = sp.col_start
    for _, c in ipairs(cuts) do
      if c.col_start > col then
        table.insert(out, { col_start = col, col_end = c.col_start })
      end
      col = math.max(col, c.col_end)
    end
    if col < sp.col_end then
      table.insert(out, { col_start = col, col_end = sp.col_end })
    end
  end
  return out
end

--- The ranges of `fine` that sit strictly INSIDE one of `spans`.
---
--- What separates the emphasis from a second opinion. difftastic marks an
--- atom as changed, and where that atom is a whole string -- a docstring,
--- a comment, a long literal -- its own display goes further and picks
--- out the words inside it that are actually new. Its JSON reports only
--- the atom, so the words are worked out here; keeping just the ranges
--- that refine an atom keeps this to the same job. A range that IS the
--- atom restates it, and a range covering several says something
--- difftastic did not.
local function refines(fine, spans)
  local out = {}
  for _, r in ipairs(fine or {}) do
    for _, sp in ipairs(spans or {}) do
      if r.col_start >= sp.col_start and r.col_end <= sp.col_end
        and (sp.col_end - sp.col_start) > (r.col_end - r.col_start) then
        table.insert(out, r)
        break
      end
    end
  end
  return out
end

--- The spans narrowed to what was genuinely inserted inside them.
---
--- `fine` is the character-level comparison of the row against the row
--- it replaced: what it calls an addition is text that is on the new
--- side and was not on the old one. difftastic reports ATOMS, so a
--- number whose middle digit changed comes back as the whole number
--- added -- `50_000` -> `20_000` is one add span over `20_000`, with the
--- removed `5` drawn in red inside it, and the row then reads as though
--- `5` had been replaced by `20_000`. Five of those six characters were
--- already there.
---
--- So a span keeps only the parts of itself the comparison calls new,
--- and a span with none of them is dropped: green means inserted, and
--- text that came through the change untouched is not.
---
--- Prose atoms are kept whole whatever the answer. A changed string or
--- comment has its own way of saying which words are the edit -- the
--- rest of the sentence steps back rather than disappearing -- and
--- narrowing here would take the sentence with it. `narrow` says the
--- same thing about a whole file: in text mode, which is what
--- difftastic answers with when it has no parser, every atom is prose
--- and only the dropping half of this applies.
local function inserted_within(spans, fine, narrow)
  local out = {}
  for _, sp in ipairs(spans or {}) do
    if sp.atom == "string" or sp.atom == "comment" then
      table.insert(out, sp)
    else
      for _, r in ipairs(fine or {}) do
        if r.col_start < sp.col_end and r.col_end > sp.col_start then
          if narrow then
            table.insert(out, {
              col_start = math.max(r.col_start, sp.col_start),
              col_end = math.min(r.col_end, sp.col_end),
              atom = sp.atom,
            })
          else
            table.insert(out, sp)
            break
          end
        end
      end
    end
  end
  return out
end

--- Whether a run of atoms holds more than one word.
---
--- Half of what decides whether the emphasis is drawn at all -- see the
--- node loop below -- and whitespace is the test because the emphasis IS
--- words picked out of other words. A region with no space in it has no
--- others for the new ones to stand out from.
local function reads_as_words(regions, text)
  for _, r in ipairs(regions) do
    if text:sub(r.col_start + 1, r.col_end):find("%s") then
      return true
    end
  end
  return false
end

--- Whether `ranges` take anything nameable out of `text` -- an
--- identifier, a number, a word.
---
--- The mirror of `kept_word` in `rewritten` below, and asked for the
--- same reason.
--- Picking removals out of a line means dimming the rest of it, and that
--- is worth doing only when what is picked out is something the reader
--- can name. difftastic reports a call reflowed across three lines as
--- having lost a bracket and two commas: honest, and true of the
--- characters, but a four-line block dimmed to point at four punctuation
--- marks is quieter and harder to read than the same block shown as
--- removed, and says less. A word going is the case worth the dimming.
local function names(ranges, text)
  for _, r in ipairs(ranges or {}) do
    for col = r.col_start, math.min(r.col_end, #text) - 1 do
      if text:sub(col + 1, col + 1):match("[%w_]") then
        return true
      end
    end
  end
  return false
end

--- Whether the hunk did nothing but lose what the backend marked: its
--- old rows, with every removal cut out, read exactly as its new rows,
--- whitespace aside, and nothing on the new side was added.
---
--- The exception to `names`. A reflow loses its brackets across rows,
--- and what is left of each line is nothing the reader can hold up
--- against anything. A last parameter dropped with the comma before it
--- is the same punctuation, but there the marks account for the whole
--- edit -- `port,` / `timeout):` became `port):`, and the two removals
--- are all that separates them -- so they are the comparison, not
--- debris. Refused, `port,` was drawn solid red, as though `port` had
--- gone too. The whole hunk and not the row: the `):` that survived
--- moved up from the row below.
---
--- `old_from`..`old_to` and `new_from`..`new_to` are the rows compared,
--- 1-based: the hunk's own, or for a fold (`collapsed_span`) every old
--- row folded and the one row they were folded into. ruff joining the
--- two parameters left -- `df,` / `fields_columns,` / `config_adv,`
--- becoming `df, fields_columns` -- is a hunk with no new rows at all;
--- what survived of it is on the row above, and measured against
--- nothing, `fields_columns,` was drawn solid red.
local function only_lost(old_from, old_to, new_from, new_to, del_marked, old_lines, text_of, by_row)
  local was, now = {}, {}
  for old_row = old_from, old_to do
    local text = old_lines[old_row] or ""
    local cut = vim.list_extend({}, del_marked[old_row] or {})
    table.sort(cut, function(x, y) return x.col_start > y.col_start end)
    for _, r in ipairs(cut) do
      text = text:sub(1, r.col_start) .. text:sub(r.col_end + 1)
    end
    table.insert(was, text)
  end
  for row = new_from - 1, new_to - 1 do
    if by_row[row] and #by_row[row] > 0 then
      return false
    end
    table.insert(now, text_of(row))
  end
  local function squeeze(rows)
    return (table.concat(rows):gsub("%s+", ""))
  end
  return squeeze(was) == squeeze(now)
end

--- Whether the emphasis `fine` leaves enough of the span `sp` for the
--- step-back to be a comparison: past `emphasis_ratio` of the span's
--- non-whitespace, what stays pale is a remainder rather than the half
--- the reader already knows.
---
--- Non-whitespace only, on both sides of the sum: a sentence is mostly
--- spaces, and they belong to no atom's reckoning.
---
--- `nil` where the emphasis found nothing in the span at all. That is
--- not an answer to this question -- there is no half for the rest to
--- be the other of -- and what a caller does about it differs.
---
--- Its own function because two layouts ask it of the same data.
--- `narrowed_atoms` asks it per atom for the step-back, and the inline
--- before-image asks it of a whole row before taking `del_fine` for it;
--- with the question spelled twice they answered differently, and one
--- edit read two ways in two windows.
local function narrows_span(fine, sp, text)
  local covered = {}
  for _, r in ipairs(fine or {}) do
    for col = math.max(r.col_start, sp.col_start), math.min(r.col_end, sp.col_end) - 1 do
      covered[col] = true
    end
  end
  local total, hit = 0, 0
  for col = sp.col_start, math.min(sp.col_end, #text) - 1 do
    if text:sub(col + 1, col + 1):match("%S") then
      total = total + 1
      if covered[col] then
        hit = hit + 1
      end
    end
  end
  if hit == 0 or total == 0 then
    return nil
  end
  return (hit / total) < config.diff.line.emphasis_ratio
end

--- The step-back, minus the atoms the emphasis did not really narrow.
---
--- The emphasis is a comparison between the words that are new and the
--- words the sentence already had, and it is worth drawing only while
--- the second half is a half. Past `emphasis_ratio` of an atom it is
--- not: what is left is a remainder, which is the judgement `rewritten`
--- makes about a line of code, at a ratio of its own.
---
--- What lands in that remainder is whatever the old block happened to
--- contain. A backtick, a hyphen, a quote matches the same character
--- wherever it came from; so does a common word. A README paragraph
--- rewritten from `pip install grannos-py` to `` `grannos` is a
--- command-line server ... so install it as a tool `` came back with
--- both backticks stepped back, the hyphen of `command-line` pale
--- between two new halves, and `install` -- which is in the old text
--- only because the old text was a pip command -- greyed in the middle
--- of a new sentence. Each of those is true of the characters and false
--- of the line, and each sends the reader looking for a correspondence
--- that is not there. That hunt is the cost a patch already charges,
--- and not paying it is what this plugin is for.
---
--- Only past the ratio, because the other way up the remainder is the
--- sentence itself. `'alpha'` gaining a `2` is a literal almost all of
--- which is old: the reader is being shown one character, and stepping
--- the rest forward would say the whole literal arrived. So is a
--- docstring that gained a clause -- there the pale half is the
--- sentence the reader already knows, and it is doing the work.
---
--- And only where the emphasis found something in the atom at all. With
--- nothing new in it there is nothing for the rest to be part of -- the
--- closing `"""` of a re-worded docstring is a row of its own, and a
--- rule without that clause lights up the one row of the node that
--- gained nothing.
---
--- `lost` is what makes the ratio unnecessary in the case it gets
--- wrong. The ratio measures the wrong thing -- how much of the NEW
--- atom is new -- and what the step-back actually claims is about the
--- OLD one: that what is being dimmed is the line the reader already
--- knows. Where NOTHING was removed, that claim cannot be false. The
--- whole old atom is on the row, in one piece, and every character
--- being dimmed is genuinely it -- there is no coincidental remainder
--- to be misled by, because nothing went missing for the matcher to
--- find debris in place of.
---
--- `"diagram"` becoming `"structural diagram"` is the case: a pure
--- insertion, eleven of twenty characters new, so the ratio called it a
--- rewrite and lit `diagram` -- a word that did not change -- while the
--- old atom was sitting there whole and unmissable. `false` means
--- nothing was removed; `nil` means the caller does not know, and the
--- ratio decides as before.
---
--- `about.collapsed` is the other way out, and it overrules the ratio
--- rather than skipping it. The step-back is a comparison between a row
--- and the row it USED to be, and a hunk that folds several old rows
--- into fewer new ones has no such pairing to offer: the new row is not
--- a version of any one of them, it is what replaced all of them.
---
--- The emphasis there is computed over the whole block, so the pale
--- text can be scavenged from a line that is not the one being drawn.
--- Six lines of `parts.append("title: " + plan.title)` becoming one
--- f-string came back with `plan.title` and `plan.author` stepped back
--- inside it -- lifted out of two different old rows, neither of them
--- the row this one answers to. The structure changed completely;
--- there is no old half of this line, and the whole of it is new.
local function narrowed_atoms(quiet, fine, regions, text, about)
  local function narrows(sp)
    local under = narrows_span(fine, sp, text)
    -- Nothing new in this atom at all, so there is no half for the rest
    -- to be the other of, whatever shape the hunk has.
    if under == nil then
      return true
    end
    -- What would stay pale is punctuation and nothing else: the quotes
    -- of `"old"` against the quotes of whatever string it was aligned
    -- with. A delimiter matches a delimiter wherever it came from, so
    -- there is no old half here, only the character they share.
    local covered = {}
    for _, r in ipairs(fine or {}) do
      for col = math.max(r.col_start, sp.col_start), math.min(r.col_end, sp.col_end) - 1 do
        covered[col] = true
      end
    end
    local worded = false
    for col = sp.col_start, math.min(sp.col_end, #text) - 1 do
      worded = worded or (not covered[col] and text:sub(col + 1, col + 1):match("[%w_]") ~= nil)
    end
    if not worded then
      return false
    end
    -- Several old rows became fewer new ones: a replacement, not a
    -- rewording, and no row here is a version of one row there.
    if about and about.collapsed then
      return false
    end
    -- Nothing was removed from a row that HAS an old half: the old atom
    -- is on this row whole, so everything about to be dimmed is
    -- genuinely it and the ratio has nothing to protect against.
    if about and about.lost == false then
      return true
    end
    return under
  end

  local wholly = {}
  for _, sp in ipairs(regions or {}) do
    if not narrows(sp) then
      table.insert(wholly, sp)
    end
  end
  if #wholly == 0 then
    return quiet
  end

  local out = {}
  for _, q in ipairs(quiet) do
    local inside = false
    for _, sp in ipairs(wholly) do
      if q.col_start >= sp.col_start and q.col_end <= sp.col_end then
        inside = true
        break
      end
    end
    if not inside then
      table.insert(out, q)
    end
  end
  return out
end

--- The prose atoms of a change, grouped into NODES and asked -- once for
--- each node -- whether the emphasis narrowed it.
---
--- A node is what the emphasis is a statement about. difftastic reports a
--- changed docstring as changed word by word on every row of it, and the
--- words that are actually new are usually on one; deciding row by row
--- said the opposite of what was meant, because the rows that gained
--- nothing had nothing to compare against and so kept the full tint. The
--- only quiet row was the one that had changed.
---
--- Rows belong to the same node while they are consecutive, and a blank
--- row is passed through rather than ending one: a docstring with a
--- paragraph break in it is one docstring, difftastic reports nothing at
--- all for a row with no words on it, and side by side the old revision
--- is laid out with blank rows between its lines.
---
--- `spans_by_row` is what the backend called changed, per row; `text_of`
--- and `fine_of` read the row's text and the emphasis found in it; `all`
--- is a file difftastic never parsed, where every atom is prose. What
--- comes back, per row that carries prose:
---
---   regions   the atoms, whole, joined across whitespace
---   fine      the emphasis inside them
---   quiet     the complement: what to step back
---   full      the atoms ARE the row, indentation aside
---   narrowed  the node this row belongs to had an emphasis somewhere
function M.prose_marks(spans_by_row, text_of, fine_of, all, about_of)
  local function has_string(spans)
    for _, sp in ipairs(spans or {}) do
      if sp.atom == "string" then
        return true
      end
    end
    return false
  end
  local rows, marks = {}, {}
  for row in pairs(spans_by_row) do
    table.insert(rows, row)
  end
  table.sort(rows)

  local order, narrowed, node, prev = {}, {}, 0, nil
  -- Whether there is anything here for the stepping back to be a
  -- comparison WITH, which is the one thing it cannot do without: the
  -- grey means "changed, but not the part that is new", and that is a
  -- sentence with two halves.
  --
  -- One half or the other will do. Either the atom holds other words for
  -- the new ones to stand out from, or the emphasis found something new
  -- inside it to stand out. `'alpha'` -> `'alpha2'` has no sentence in it
  -- and is still worth drawing that way, because the `2` is there to
  -- point at.
  --
  -- With neither, the grey has nothing to say and says something false.
  -- difftastic labels `"|"` a `string`, the same as it labels a
  -- docstring one, so a separator hoisted onto a new line -- reported
  -- changed with the rest of that line, and holding not one new
  -- character, being the same three bytes as before -- came out greyed
  -- in the middle of a green row: "not the part that is new", about a
  -- thing with no parts and nothing new anywhere near it.
  --
  -- Asked of the NODE rather than of the row. difftastic reports a
  -- multi-line string one word per atom, so a docstring row holding a
  -- single word is still part of a sentence, and answering per row would
  -- step half a paragraph back and leave the other half at full tint.
  --
  -- Not asked at all where difftastic had no parser: there every atom is
  -- prose, because there is nothing else it could be.
  local sentence = {}
  for _, row in ipairs(rows) do
    local text = text_of(row)
    local regions = atoms(spans_by_row[row], text, all)
    if #regions > 0 then
      local joined = false
      if prev then
        joined = true
        for gap = prev + 1, row - 1 do
          if not text_of(gap):match("^%s*$") then
            joined = false
            break
          end
        end
        -- Across a blank row only inside a string. A docstring's
        -- paragraph break is a row of the one atom; a blank line after
        -- a run of comments ENDS it, and joined through one a comment
        -- added whole above an edited one took the edited one's
        -- comparison and was drawn dim -- five new lines reading as the
        -- part that had not changed.
        if joined and row - prev > 1 and not all
          and not (has_string(spans_by_row[prev]) and has_string(spans_by_row[row])) then
          joined = false
        end
      end
      if not joined then
        node = node + 1
      end
      local fine = fine_of(row)
      local went = nil
      if about_of ~= nil then
        went = about_of(row)
      end
      marks[row] = {
        regions = regions,
        fine = prose(fine, regions),
        -- What the hunk this row is in says about it: whether
        -- anything was taken OUT of the row, and whether the hunk
        -- folded several old rows into fewer new ones. See
        -- `narrowed_atoms`.
        about = went,
        -- Whether the atom IS the row, quotes and indentation aside.
        -- Where it is, the row is what steps back; where it shares the
        -- line with code, only its own columns do.
        full = covers_all(regions, text),
        node = node,
      }
      table.insert(order, row)
      -- What makes the rest of a node the part that did not change is
      -- that the node was COMPARED against something -- not that the
      -- comparison found anything. A docstring that only gained a word
      -- lost none, so the old side's answer is empty, and the whole of
      -- the old sentence is what did not change: all of it steps back.
      -- Read the other way, `#fine > 0` said "nothing was removed here,
      -- so this is a removal", and painted the old window solid red.
      --
      -- `nil` is the real absence: no comparison was made, because there
      -- was nothing on the other side to make one against. A docstring
      -- with no counterpart is new, or gone, in its entirety.
      if fine ~= nil then
        narrowed[node] = true
      end
      sentence[node] = sentence[node] or all or reads_as_words(regions, text)
        or #marks[row].fine > 0
      prev = row
    end
  end

  local kept = {}
  for _, row in ipairs(order) do
    local m = marks[row]
    if sentence[m.node] then
      m.narrowed = narrowed[m.node] or false
      m.quiet = m.narrowed and unstressed(m.fine, m.regions) or {}
      if m.narrowed then
        -- ...and the emphasis is what is left once the atoms it did not
        -- really narrow have gone back to the tint whole. Read off the
        -- step-back rather than added to directly, so the two go on
        -- being one partition of the atom: what is not the part to skim
        -- IS the edit, and a row drawn either way round -- the dim with
        -- the new words on it, or the tint with the quiet over that --
        -- says the same thing.
        m.quiet = narrowed_atoms(m.quiet, m.fine, m.regions, text_of(row), m.about)
        m.fine = unstressed(m.quiet, m.regions)
        -- Nothing left to skim on this row: every atom on it is the
        -- edit, which is a new line, and a new line is a band. Drawn
        -- the other way -- a dim row with the whole of it lit again on
        -- top -- it looks the same and says it twice, and the two rows
        -- of a docstring that are wholly new would not even say it the
        -- same way as each other.
        --
        -- `#fine > 0` is what keeps the blank line in the middle of a
        -- docstring out of this. difftastic reports one empty span for
        -- such a row -- a statement about the row rather than silence
        -- about it -- and nothing can be emphasised inside it, so it
        -- steps back with the paragraph it is inside instead of
        -- punching a hole through the pale block.
        if #m.quiet == 0 and #m.fine > 0 then
          m.narrowed, m.fine = false, {}
        end
      end
      table.insert(kept, row)
    else
      -- Nothing to compare, so nothing to say. Left out of the answer
      -- entirely, and the row is drawn by the token rules that drew
      -- every other atom on it.
      marks[row] = nil
    end
  end
  return marks, kept
end

-- There is deliberately no "and nothing but punctuation survived" case
-- here. It is tempting -- `widget = Widget(name="a")` rewritten to a
-- different call keeps its brackets and its `=`, and the row comes out
-- green wrapped round islands of punctuation -- but a token difftastic
-- called unchanged IS unchanged, and painting over it is this plugin
-- disagreeing with the thing it exists to show. The band is for a row
-- where nothing at all came through.

--- True when marking `ranges` one by one inside `text` says nothing a
--- single full-width band would not say better -- at which point the line
--- is a rewritten line and should read as one.
---
--- Two ways to be that. The obvious one is coverage: past
--- `config.diff.line.major_ratio` of the line's non-whitespace, what is left
--- unmarked is a remainder, not a part the reader is meant to recognise.
---
--- The other is what actually survived. `var = func(foo, bar)` rewritten
--- to a different call with different arguments keeps its brackets, its
--- comma and its `=`, and marking around them draws green round islands
--- of punctuation -- the punctuation reads as "unchanged", which is true
--- of the character and false of the line. Nothing a reader can name came
--- through, so the line is new. A single surviving identifier or number
--- is enough to make the marks mean something again, and that is exactly
--- the test.
local function rewritten(ranges, text)
  if #ranges == 0 then
    return false
  end
  local covered = {}
  for _, r in ipairs(ranges) do
    for col = r.col_start, math.min(r.col_end, #text) - 1 do
      covered[col] = true
    end
  end
  local total, hit, kept_word = 0, 0, false
  for col = 0, #text - 1 do
    local c = text:sub(col + 1, col + 1)
    if c:match("%S") then
      total = total + 1
      if covered[col] then
        hit = hit + 1
      elseif c:match("[%w_]") then
        kept_word = true
      end
    end
  end
  if total == 0 then
    return false
  end
  return not kept_word or (hit / total) >= config.diff.line.major_ratio
end

--- Paints the whole of `row`, with `over` ranges drawn on top of it in
--- `over_hl` -- the emphasis by default, or the dim where what is being
--- said is that the rest of an atom is the part to skip.
---
--- A range's background cannot override a line carrying `line_hl_group`
--- -- at any priority, still true -- so a row with anything over the
--- band is banded with a multiline range and `hl_eol` instead, which
--- reaches the window edge the same way and does compose with a range on
--- top. A plain row keeps the simpler mark.
---
--- Takes its namespace, because the old revision's window draws the same
--- shape in its own (see `oldside.refresh`) and this is not a trick to
--- have written down twice.
---
--- `over` is joined across whitespace first, the same way the tokens
--- drawn straight onto a row are. It is the same statement in the same
--- medium: these marks are backgrounds, and a bare space between two of
--- them is a hole the reader can see. It matters most exactly here --
--- what is drawn over a row is drawn over a row that already carries a
--- colour, so the gap is not the buffer showing through but the OTHER
--- half of the comparison. A markdown paragraph rewritten word by word
--- came back with every word tinted and every space between them left
--- at the dim, which reads as though the spaces were the part that did
--- not change.
local function paint_row(bufnr, ns, row, hl, over, text, count, over_hl)
  if #over == 0 or row + 1 >= count then
    vim.api.nvim_buf_set_extmark(bufnr, ns, row, 0, {
      line_hl_group = hl,
      priority = 100,
    })
  else
    vim.api.nvim_buf_set_extmark(bufnr, ns, row, 0, {
      end_row = row + 1,
      end_col = 0,
      hl_group = hl,
      hl_eol = true,
      priority = 100,
    })
  end
  for _, r in ipairs(joined(over, text)) do
    local s = math.min(r.col_start, #text)
    local e = math.min(r.col_end, #text)
    if e > s then
      vim.api.nvim_buf_set_extmark(bufnr, ns, row, s, {
        end_col = e,
        hl_group = over_hl,
        priority = 110,
      })
    end
  end
end

M.paint_row = paint_row

--- Where a hunk's removed lines belong, as a (row0, above) pair.
---
--- vim.diff's deletion anchor reads backwards at first glance: for a pure
--- deletion, `start_b` is the line AFTER WHICH content was removed, and 0
--- means "before everything". For a replacement, `start_b` is the first
--- changed line, and the removed text belongs directly above it.
--- The last old row of the multi-row atom that opens at `from`, or nil
--- where `from` opens no such thing.
---
--- difftastic reports a docstring, a comment block or any other
--- multi-line atom row by row, and the rows have a shape: every row but
--- the last runs to the end of its line, and every row but the first
--- starts at column 0 -- indentation included, since inside a string the
--- indentation is content. A row that starts after its indentation is a
--- new atom. Blank rows carry nothing and are read through, so a
--- paragraph break does not end the docstring it is inside.
---
--- Only `string` and `comment`: the atoms difftastic reports as prose,
--- and the only ones that span rows.
local function atom_tail(del_marked, old_lines, from, upto)
  local function edges(row)
    local lo, hi, kind = nil, nil, nil
    for _, sp in ipairs(del_marked[row] or {}) do
      lo = math.min(lo or sp.col_start, sp.col_start)
      hi = math.max(hi or sp.col_end, sp.col_end)
      kind = kind or sp.atom
    end
    return lo, hi, kind
  end
  local _, hi, kind = edges(from)
  if not hi or (kind ~= "string" and kind ~= "comment") then
    return nil
  end
  local tail, prev_hi, prev = from, hi, from
  for row = from + 1, upto do
    local text = old_lines[row]
    if text == nil then
      break
    end
    if text ~= "" then
      local lo, this_hi, this_kind = edges(row)
      if lo ~= 0 or this_kind ~= kind or prev_hi ~= #(old_lines[prev] or "") then
        break
      end
      tail, prev, prev_hi = row, row, this_hi
    end
  end
  return tail > from and tail or nil
end

local function delete_anchor(hunk, line_count)
  if hunk.count_b > 0 then
    return math.max(hunk.start_b - 1, 0), true
  end
  if hunk.start_b == 0 then
    return 0, true
  end
  return math.min(hunk.start_b - 1, math.max(line_count - 1, 0)), false
end

--- The old rows one new row absorbed, when a deletion happened INSIDE it.
---
--- Lines pulled back onto one -- a signature taken off its continuation
--- rows -- reach here as a pure deletion. difftastic pairs the new line
--- with the first of the old ones, calls the rest of them unchanged
--- content with no row of its own, and reports as removed only the rows
--- that did not survive; the hunk that comes out of that has nothing on
--- the new side, so it is anchored the way every rowless deletion is,
--- AFTER the last new row there was. Read inline that says the
--- parameters were taken out from between the signature and its body,
--- and says nothing at all about the signature -- which is the one line
--- that changed.
---
--- The pairing knows better. New row R answers to old row `pairs[R]`,
--- the next new row answers to a later one, and every old row between
--- the two has no row of its own: R is what they were folded into. A
--- deletion inside that span came out of the line R is, so it belongs
--- above R.
---
--- The whole span goes with it, not just the removed rows. A before-image
--- is one statement -- these lines became that one -- and three parameter
--- rows without the `def place(` that opened them are not the code that
--- was there. The rows that survived are drawn as what they are: stepped
--- back, the same way the surviving half of a line is.
---
--- Nothing here fires on an ordinary deletion. There the row before the
--- gap is its own row on both sides, byte for byte, so the span starts at
--- the first removed line and ends at the last, and a span that is just
--- the hunk again has nothing to say.
local function collapsed_span(result, hunk, old_lines, line_text)
  if hunk.count_b > 0 or hunk.count_a == 0 or not result.pairs then
    return nil
  end
  local first = result.pairs[hunk.start_b]
  -- Where the construct ends: the old row the NEXT new row answers to.
  -- Only the next one. A new row with no partner of its own is code that
  -- was added here, and nothing in the alignment then says how far the
  -- old construct ran -- which is a question this had better not guess
  -- at, since every row of the answer is drawn.
  local after = result.pairs[hunk.start_b + 1]
  if not first or not after then
    return nil
  end
  -- ...but only where something was folded INTO that row. A fold
  -- rewrites the row it collapses onto, so the row differs from the old
  -- one it pairs with. Byte for byte the same, and nothing was
  -- collapsed anywhere: the rows simply went, they went AFTER this one,
  -- and the before-image belongs below it like any other deletion.
  --
  -- Read as a fold, a file whose whole body was deleted put every row
  -- of that body above the one line it had left -- above the FIRST line
  -- of the buffer, where there is nothing for the reader to scroll to
  -- and the removal may as well not have been drawn.
  --
  -- The same past its indentation, too. A row moved sideways had nothing
  -- folded into it either: two nested `finally:` blocks merged into one
  -- dedented the access-log call under the inner one, and as a fold the
  -- outer `finally:` that went came back drawn above it with the call's
  -- old self -- the line shown removed directly above itself.
  local function body(text)
    return ((text or ""):gsub("^%s+", ""))
  end
  if body(line_text(hunk.start_b - 1)) == body(old_lines[first]) then
    return nil
  end
  local last = math.min(after - 1, #old_lines)
  local from, to = hunk.start_a, hunk.start_a + hunk.count_a - 1
  if first > from or last < to or (first == from and last == to) then
    return nil
  end
  -- ...and only where the row is not another hunk's. A fold leaves the
  -- row it collapsed onto with nothing the backend calls changed -- the
  -- tokens on it all came from the old rows -- so no hunk claims it. A
  -- row inside a hunk of its own was rewritten by THAT hunk, which draws
  -- its old version already: a line-for-line rewrite followed by two
  -- blank lines and a class header taken out came back with the
  -- rewrite's last old row and the blanks drawn a second time, above
  -- it, as though they had all been folded into it.
  for _, h in ipairs(result.hunks or {}) do
    if h ~= hunk and h.count_b > 0 and hunk.start_b >= h.start_b
      and hunk.start_b < h.start_b + h.count_b then
      return nil
    end
  end
  return first, last
end

--- Renders `result` (from diff.compute) onto `bufnr`, which must already
--- hold the new-side text. `old_lines` is the old side, split into lines.
---
--- Returns the sorted list of buffer lines a chunk jump should visit,
--- and -- since it is here that the two blocks are compared -- which
--- words each removed line actually lost, for the old revision's own
--- window to draw.
--- Takes the backend's marks off the rows of a changed node that did not
--- themselves change.
---
--- difftastic reports ATOMS, and a docstring, a regex literal or any
--- other multi-line string is ONE atom however many rows it spans. Fix a
--- typo in the middle of one and every row of it comes back tinted, on
--- both sides -- so a seven-line docstring is drawn as seven pale rows
--- with three words lit in the middle, and the six rows that did not
--- move are stepped back for no reason the reader can act on. The node
--- is what changed; the line is what the reader has to find.
---
--- A row whose two sides are byte-identical refutes the claim on its
--- own, and needs to know nothing about what the atom was. Only the
--- MARKS go: the alignment stands, so hunks, before-images and `]c` all
--- go on reading the node as the one thing it is, and the row simply
--- draws as what it is -- unchanged code, in its own colours.
---
--- The new side only. The old side's spans are not just paint: they are
--- what says a row was removed AT ALL -- `del_marked` picks the rows a
--- before-image draws out of them, and a file with none anywhere is a
--- file nothing went out of. Taking them off an unchanged row would say
--- the row is still there, which is true, by claiming the deletion below
--- it never happened, which is not.
--- Whether the row `now`, paired with `was`, is `was` with some of its
--- whitespace taken out and nothing else: a trailing space gone, a
--- doubled one closed up. At the same indentation, because a row that
--- lost columns at its FRONT moved sideways, which is a reindent and not
--- a removal. And with something left on it: a blank line that lost its
--- spaces has nothing to draw them against.
local function lost_space(was, now)
  return was ~= nil and now ~= nil and was ~= now and #now < #was
    and now:match("%S") ~= nil
    and was:match("^%s*") == now:match("^%s*")
    and was:gsub("%s", "") == now:gsub("%s", "")
end

local function quiet_unchanged(result, old_lines, text_of)
  if not result.pairs or not result.spans then
    return result
  end
  local dead = {}
  for new_row, old_row in pairs(result.pairs) do
    if old_lines[old_row] ~= nil and old_lines[old_row] == text_of(new_row) then
      dead[new_row] = true
    end
  end
  if not next(dead) then
    return result
  end
  local kept = {}
  for _, span in ipairs(result.spans) do
    if span.kind == "delete" or not dead[span.line] then
      table.insert(kept, span)
    end
  end
  return vim.tbl_extend("force", {}, result, { spans = kept })
end

function M.render(bufnr, win, result, old_lines, opts)
  opts = opts or {}
  -- Side-by-side puts the old revision in a window of its own, so drawing
  -- it here as well would say everything twice -- once as code you can
  -- search and once as a decoration you cannot. The new side keeps its
  -- own marks: what was added is a property of THIS buffer either way.
  local show_old = opts.before ~= false
  M.clear(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return {}
  end

  -- A region of the buffer rather than the whole of it, where a caller
  -- compares two selections (`region.lua`): every row below counts from
  -- the region's first line, as the texts handed to the backend did, and
  -- is moved onto the buffer only where a mark is placed or a line read.
  local base = opts.first_row or 0
  local line_count = opts.rows or (vim.api.nvim_buf_line_count(bufnr) - base)
  local function mark(row, col, o)
    return vim.api.nvim_buf_set_extmark(bufnr, M.ns, base + row, col, o)
  end
  local function line_at(row)
    return vim.api.nvim_buf_get_lines(bufnr, base + row, base + row + 1, false)[1] or ""
  end
  local function paint(row, hl, over, text, count, over_hl)
    paint_row(bufnr, M.ns, base + row, hl, over, text, base + count, over_hl)
  end
  -- A definition that moved is drawn from the answer `moves.lua` made of
  -- it: the old copy taken out, the new one an edit of its old self.
  result = result.drawn or result
  -- Its bar goes in before the gutter is measured: the first sign in a
  -- buffer opens an 'signcolumn=auto' column, and the before-images are
  -- padded to the width the gutter has.
  for _, mv in ipairs(result.moves or {}) do
    for row = mv.new and mv.new.first or 1, mv.new and math.min(mv.new.last, line_count) or 0 do
      mark(row - 1, 0, {
        sign_text = config.marker.move,
        sign_hl_group = "UatisMove",
        priority = 100,
      })
    end
  end
  result = quiet_unchanged(result, old_lines, function(row)
    return line_at(row - 1)
  end)
  local offset = text_offset(win)
  local marker = config.marker.delete
  local pad = string.rep(" ", math.max(offset - vim.fn.strdisplaywidth(marker), 0))
  local anchors = {}
  -- anchor row -> the last row of the hunk it stands for. See the pass
  -- at the end of this function.
  local spanned = {}

  -- Removed lines are drawn as virtual text, and nothing highlights
  -- virtual text: both of Neovim's highlighters run over real buffer
  -- lines. Parsed here instead, so the old side is read in the same
  -- colours as the new one -- see `syntax.lua`. Every removal row is
  -- offered up front, because which of them end up drawn is decided
  -- further down and a second parse would cost more than the few extra
  -- rows do.
  -- Hunks whose removal happened inside a line the old rows were folded
  -- into. Worked out once, up here, because the rows a hunk draws decide
  -- which of the old side needs parsing for its colours.
  local collapsed = {}
  for idx, hunk in ipairs(result.hunks or {}) do
    local first, last = collapsed_span(result, hunk, old_lines, function(row)
      return line_at(row)
    end)
    if first then
      collapsed[idx] = { first = first, last = last }
    end
  end

  local del_rows = {}
  for idx, hunk in ipairs(result.hunks or {}) do
    local span = collapsed[idx]
    for row = span and span.first or hunk.start_a,
      span and span.last or (hunk.start_a + hunk.count_a - 1) do
      table.insert(del_rows, row)
    end
  end

  -- Which old rows a token-precise backend said something went from.
  -- difftastic reports the old side as well as the new one -- it is what
  -- the side-by-side window draws its red from -- and where it reports
  -- nothing for a row, nothing on that row went away. See
  -- `nothing_removed` below.
  --
  -- An empty map is an answer and not an absence: difftastic reports its
  -- old side in every mode, parsed or prose, so no delete anywhere means
  -- nothing was taken out of this file anywhere. Whitespace is not an
  -- atom to it, which is the one case that could have gone wrong here --
  -- a removed blank line carries no span to find. It produces no hunk
  -- for one either, so there is nothing to draw a before-image for.
  local del_marked = {}
  if result.precise then
    for _, span in ipairs(result.spans or {}) do
      if span.kind == "delete" then
        del_marked[span.line] = del_marked[span.line] or {}
        table.insert(del_marked[span.line], span)
      end
    end
    -- In column order, because the before-image walks a row left to
    -- right and fills the gaps between them.
    for _, spans in pairs(del_marked) do
      table.sort(spans, function(a, b)
        return a.col_start < b.col_start
      end)
    end
  end
  local syn = #del_rows > 0
    and syntax.spans(table.concat(old_lines, "\n"), vim.bo[bufnr].filetype, del_rows)
    or nil

  -- A removed line is a removed LINE, and a band that stops at its last
  -- character says something weaker: the red ends in a ragged edge that
  -- tracks the length of the old code rather than marking the row. Real
  -- lines get this for free -- `line_hl_group` paints to the window edge
  -- -- and virtual ones have to be padded out by hand.
  --
  -- Filled in whichever colour the END of the row is already in. That
  -- used to mean whole-line removals only, because the alternative was
  -- running the removal colour past a line that mostly survived, which
  -- claims the rest of it went too. A row that picks its removals out is
  -- no longer drawn in one colour, though: what surrounds them is the
  -- dim band, which says "this row is the old line" and not "this went",
  -- so carrying THAT to the edge marks the row without claiming
  -- anything. It is the same statement the old window makes, where the
  -- band is a real line highlight and reaches the edge on its own.
  local width = window_width(win)
  local function fill(chunks, hl)
    if not width then
      return
    end
    local used = 0
    for _, c in ipairs(chunks) do
      -- Measured from the column it starts at, because a tab's width
      -- depends on where it lands.
      used = used + vim.fn.strdisplaywidth(c[1], used)
    end
    if used < width then
      table.insert(chunks, { string.rep(" ", width - used), hl })
    end
  end

  -- Before-images are collected here and emitted once per anchor rather
  -- than one extmark per hunk. Two hunks whose removed lines land on the
  -- same row -- consecutive deletions with nothing between them on the new
  -- side -- would otherwise be two extmarks at one position, and the order
  -- Neovim stacks those in is not the order they were created: a row that
  -- also carries a virt_lines_above mark renders its below marks in
  -- reverse. Deleted blocks then appear in the wrong order relative to the
  -- old file, which reads as though the code moved. One extmark per anchor
  -- puts the ordering back where it belongs, in the loop below.
  local before, before_order = {}, {}
  local function add_before(row, above, virt)
    local key = row .. (above and "a" or "b")
    if not before[key] then
      before[key] = { row = row, above = above, virt = {} }
      table.insert(before_order, key)
    end
    vim.list_extend(before[key].virt, virt)
  end

  -- Spans on the new side, grouped by the line they land on.
  local by_row = {}
  for _, span in ipairs(result.spans or {}) do
    if span.kind == "add" then
      local row = span.line - 1
      if row >= 0 and row < line_count then
        by_row[row] = by_row[row] or {}
        table.insert(by_row[row], span)
      end
    end
  end

  -- Highlight at the granularity the backend actually knows.
  --
  -- `vim.diff` only knows lines, so a changed line gets a full-width
  -- band; that is an honest statement of what it can tell you. The
  -- structural backend knows individual tokens, and painting the whole
  -- line there overstates the change -- a line where one argument gained
  -- a default reads as though all of it were rewritten, and a run of new
  -- lines reads as a solid block of "added" even where most of each line
  -- is unchanged text that merely moved. So when the backend's spans are
  -- token-precise, only the changed tokens get the tint and the rest of
  -- the line is left alone.
  --
  -- A line whose spans cover all of its non-whitespace is the exception:
  -- there the band and the tokens say the same thing, so the band wins
  -- as the cheaper, calmer drawing. So is a line with no line of its own
  -- to be compared against -- see `paired` below.
  local line_marked, token_marked = {}, {}

  -- Rows the new-side pass drew nothing on, and rows a before-image was
  -- drawn above. Where a row is in both, it is the line that replaced
  -- the one in red above it and carries no sign of it -- see the pass
  -- below the hunks.
  local bare, answered = {}, {}

  -- Rows carrying a changed PROSE atom, held back until every hunk has
  -- had its say: what to draw on one of them is a question about the
  -- node, and a node can run past a hunk (the blank row in the middle of
  -- a docstring is a row difftastic calls unchanged). See the pass below
  -- `hunks`, and `prose_marks`.
  local prose_spans, prose_fine, prose_band = {}, {}, {}
  -- row -> what the hunk it belongs to says about it, as
  -- { lost, collapsed }. nil where no comparison was made.
  local prose_about = {}

  -- ...and the same for the OLD side, which is a window of its own in
  -- side-by-side and needs the same statement made about it: which words
  -- of a changed atom actually went away. Worked out here, where the two
  -- blocks are already sliced and compared, and handed back for
  -- `oldside.refresh` to draw -- so the two windows cannot end up
  -- disagreeing about what changed.
  local del_fine = {}

  -- ...and the rows whose old-side answer was MEASURED here rather than
  -- taken from the backend, because the backend had paired them with the
  -- wrong line. Handed back so the old revision's window can draw the
  -- same answer instead of the report it would otherwise read: one edit,
  -- two layouts, and they had better agree.
  local refit = {}

  -- ...and the rows the before-image answers line against line, out of
  -- a hunk whose two sides correspond row for row: the first source it
  -- asks, ahead of the backend's spans. The old window read those spans
  -- instead and the two layouts split over one edit: a call renamed from
  -- `sync_csafe_relations(x, y)` to `sync_relations()` is atoms to
  -- difftastic -- the old name gone whole, a new one added -- and the
  -- new side, narrowed by this same comparison, lights nothing on
  -- `sync_relations`, every character of it being in the old name. Red
  -- over the whole old name beside a new row with nothing new on it
  -- says a name was replaced by nothing. What went was `csafe_`.
  local rowwise = {}

  local function line_text(row)
    return line_at(row)
  end

  -- Which hunk each new-side row belongs to. A row inside a hunk is a row
  -- that hunk is making a claim about -- it will be banded, or marked --
  -- and that matters when deciding whether code MOVED rather than went
  -- away: see the survival window below.
  local claimed_by = {}
  for idx, hunk in ipairs(result.hunks or {}) do
    for i = 0, hunk.count_b - 1 do
      claimed_by[hunk.start_b - 1 + i] = idx
    end
  end

  -- The text of every new row this render is making a claim about that
  -- the backend paired with nothing at all. Where a removed line reads
  -- exactly like one of them, it is that line: it is on screen, drawn as
  -- new, and it did not go anywhere. See `intact` below.
  --
  -- Both halves are the point. A row the render CLAIMS is a row it is
  -- already saying something about, so saying the opposite about the
  -- same text is a contradiction the reader is left to settle;
  -- unchanged code elsewhere in the file is not an answer to "was this
  -- taken away", since every file has an `end` and a `)` on rows it
  -- never touched. And a row difftastic paired with nothing is a row it
  -- could not place: finding the old line's exact text sitting on one is
  -- as strong as the pairing it did not make.
  --
  -- Per hunk, and only the removed row's own. The slip this answers is
  -- inside one changed node, so the twin is a few rows away in the same
  -- hunk. A twin in ANOTHER hunk is a different statement: a function
  -- moved to the top of the file and rewritten keeps half its body, and
  -- those lines in the new copy excused the same lines out of the old
  -- one -- the before-image lost its signature and what was left of it
  -- hung under the function above, reading as that function's.
  local moved_to = {}
  if result.pairs then
    for row, idx in pairs(claimed_by) do
      if not result.pairs[row + 1] then
        local text = line_text(row)
        if text:match("%S") then
          moved_to[idx] = moved_to[idx] or {}
          moved_to[idx][text] = true
        end
      end
    end
  end

  -- Hunks that drew no before-image, by index. See the removal hung
  -- below a row another hunk changed, in the loop.
  local silent = {}
  for hidx, hunk in ipairs(result.hunks or {}) do
    silent[hidx] = true
    -- A hunk that replaces N lines with N lines pairs them up, and a
    -- paired line can be compared against the exact line it replaced.
    -- That is worth doing regardless of backend: it is the only way to
    -- say which CHARACTERS were inserted and which were taken away, which
    -- neither `vim.diff` (lines only) nor difftastic (whole tokens, and a
    -- docstring is one token) reports on its own.
    -- Only where the hunk's two sides correspond line for line. A hunk
    -- that replaces one line with three has no pairing to compare, and
    -- guessing one across the break turns a substitution into a scatter
    -- of whitespace marks -- it stops reading as "this was replaced by
    -- that", which is the one thing a line diff is for. Equal counts are
    -- not enough either: wrapping an expression in parentheses keeps the
    -- count while shifting the content down a line, and pairing by
    -- position then reports the tail of each line as removed, leaving a
    -- before-image of red fragments that cannot be read back as the old
    -- code.
    local olds, news = {}, {}
    for i = 1, hunk.count_a do
      olds[i] = old_lines[hunk.start_a + i - 1] or ""
    end
    for i = 1, hunk.count_b do
      news[i] = line_text(hunk.start_b + i - 2)
    end

    -- Whether the edit took any code away, as opposed to moving it.
    -- Decides whether a before-image is worth drawing at all.
    --
    -- Asked against a WINDOW of the new buffer, not just the hunk's own
    -- new lines. A structural backend is free to report a wrap as a
    -- deletion here and an insertion three rows down -- two hunks, so the
    -- deletion's own new side is empty and the code it supposedly removed
    -- is sitting just outside it. Looking only within the hunk answers
    -- "did this text move out of these exact rows", which is not the
    -- question; looking at the neighbourhood answers "is this code still
    -- on screen", which is.
    local ctx = config.diff.line.survives_context
    local first = math.max(0, hunk.start_b - 1 - ctx)
    local last = math.min(line_count - 1,
      hunk.start_b - 1 + math.max(hunk.count_b, 1) - 1 + ctx)
    --
    -- Rows another hunk speaks for are left OUT of the window, though.
    -- "This code did not go away, it is still on screen" is only true if
    -- the reader can SEE it still there, and a row inside another hunk is
    -- one that hunk is painting as added. Moving a test into a class
    -- makes difftastic report the old body as removed here and the
    -- reindented copy as added three rows down: counting those rows as
    -- survival suppressed the before-image while the copy was painted
    -- green, so the old code appeared nowhere at all and its replacement
    -- claimed to be new. Rows no hunk claims are the ones that read as
    -- unchanged code, and those are what moving into looks like.
    --
    -- Not every unchanged row, though. Where the backend paired the
    -- rows, a row it matched with an old row OUTSIDE this hunk was
    -- there before the edit -- it answers to its own old self, and the
    -- hunk's content cannot have moved onto it. Two tests four rows
    -- apart both opened on `Widget(name="a", width=2.0, height=3.0)`;
    -- the first changed its `3.0` and lost its before-image, because
    -- every token of the row it used to be was found on the second,
    -- which nobody touched. What moving into looks like is a row the
    -- backend could not pair, or paired with one of the hunk's own.
    local a_first, a_last = hunk.start_a, hunk.start_a + hunk.count_a - 1
    local function stood_before(row)
      local old_row = result.pairs and result.pairs[row + 1]
      return old_row ~= nil and (old_row < a_first or old_row > a_last)
    end
    local window = {}
    for row = first, last do
      local owner = claimed_by[row]
      if (owner == nil or owner == hidx) and not stood_before(row) then
        table.insert(window, line_text(row))
      end
    end
    -- Asked of the block and not of each line in it. A hunk is one
    -- statement -- these lines became those -- and a before-image that
    -- kept some of the old rows and dropped others is not readable as the
    -- code that was there. Where one row of the block really did only move
    -- down, showing it costs a red copy of a line the reader can see is
    -- still below; dropping it costs the shape of what was replaced.
    local content_survives = hunk.count_a > 0 and diff.content_survives(olds, window)

    -- Whether a new row has one old row answering to it. Marks inside a
    -- line say "these characters changed and the rest did not", and that
    -- sentence needs a line for "the rest" to have come from -- one the
    -- reader can see, directly above.
    --
    -- Asked of the backend where the backend knows. difftastic aligns the
    -- two files row by row and says which old row each new row answers
    -- to, and `result.anchor` puts that row directly above its partner,
    -- so the comparison a mark describes is the one on screen. Only where
    -- there is no pairing does the question fall back to the shape of the
    -- hunk: with the two sides the same length the rows line up, and
    -- where they do not there is no such line at all -- drawing marks
    -- then says `def`, the brackets and the colon came through unchanged
    -- from a line that is nowhere on screen, and the row reads as having
    -- replaced `def ():`, which never existed.
    local function paired_row(row)
      if result.pairs then
        return result.pairs[row + 1] ~= nil
      end
      return hunk.count_a == hunk.count_b
    end

    local inline, any_del = nil, false
    if hunk.count_a > 0 and diff.lines_correspond(olds, news) then
      local r = diff.block_diff(olds, news)
      if r then
        -- The sides correspond row for row, so each row's indentation
        -- has a row to be measured against -- which `block_diff` does
        -- not do on its own (see `clip_indent` there).
        for i = 1, #news do
          diff.add_indent(r, olds[i], news[i], i, i)
        end
        inline = { adds = {}, dels = {} }
        for _, a in ipairs(r.adds) do
          inline.adds[a.line] = inline.adds[a.line] or {}
          table.insert(inline.adds[a.line], a)
        end
        for _, d in ipairs(r.dels) do
          inline.dels[d.line] = inline.dels[d.line] or {}
          table.insert(inline.dels[d.line], d)
        end
        any_del = #r.dels > 0
      end
    end

    -- Which words inside what the backend called changed are the actual
    -- edit -- difftastic's emphasis, which its JSON does not report and
    -- which is worked out here the same way it works it out there.
    --
    -- Compared BLOCK against block, without asking the two sides to pair
    -- up line for line. That gate belongs to the before-image, where
    -- pairing a line against the wrong one draws red fragments over
    -- unreadable context; here the answer can only ever narrow a mark
    -- that is already there, so a hunk of fifteen lines against sixteen
    -- -- a docstring gaining a line, which is exactly when a reader wants
    -- to know which words are new -- has an answer too.
    local emphasis
    local pair = inline
    if not pair and result.precise and hunk.count_a > 0 and hunk.count_b > 0 then
      local r = diff.block_diff(olds, news)
      if r then
        -- ...and here the pairing is the backend's, where it gave one
        -- inside the hunk.
        if result.pairs then
          for i = 1, hunk.count_b do
            local old_row = result.pairs[hunk.start_b + i - 1]
            local j = old_row and (old_row - hunk.start_a + 1)
            if j and j >= 1 and j <= hunk.count_a then
              diff.add_indent(r, olds[j], news[i], j, i)
            end
          end
        end
        local adds, dels = {}, {}
        for _, a in ipairs(r.adds) do
          adds[a.line] = adds[a.line] or {}
          table.insert(adds[a.line], a)
        end
        -- Both sides of the same comparison. What a docstring gained is
        -- the emphasis on the new side; what it lost is the emphasis on
        -- the old one, and dropping it here left the old window with a
        -- solid red block where this window has a sentence with two
        -- words picked out of it.
        for _, d in ipairs(r.dels) do
          dels[d.line] = dels[d.line] or {}
          table.insert(dels[d.line], d)
        end
        pair = { adds = adds, dels = dels }
      end
    end
    -- ...except for a row the backend paired with one old row of this
    -- hunk that is still on it, whole. The block comparison can match a
    -- character against any old row, and a docstring folded from five
    -- rows to one -- `"""A test about scale widget.` gaining its closing
    -- `"""` -- found those three characters on the old closing row and
    -- reported nothing new on the line: drawn, a pale row with nothing
    -- lit, which reads as a change the reader cannot find. difftastic
    -- said which old row the new one is a version of, and where that
    -- row is on the new one in one piece the comparison to make is the
    -- one between the two of them: everything new on the row is then
    -- new against the line it used to be, and everything stepped back
    -- is that line, not text lifted from a row above or below it.
    --
    -- Only where nothing was lost. A partner the per-row comparison
    -- finds removals on may be a positional pairing across a reflowed
    -- paragraph, where the block's answer -- which sees the words that
    -- survived the reflow -- is the better one. `refit_new` says which
    -- rows were re-measured, since the objection `collapsed` raises to
    -- the step-back -- pale text scavenged from another row -- cannot
    -- apply to a row measured against one line.
    local refit_new = {}
    if pair and not inline and result.pairs and hunk.count_a > 1 then
      for i = 1, hunk.count_b do
        local old_row = result.pairs[hunk.start_b + i - 1]
        local j = old_row and (old_row - hunk.start_a + 1)
        if j and j >= 1 and j <= hunk.count_a then
          local r = diff.inline_diff(olds[j], news[i])
          if #r.dels == 0 and #r.adds > 0 then
            pair.adds[i] = {}
            for _, a in ipairs(r.adds) do
              table.insert(pair.adds[i], vim.tbl_extend("force", a, { line = i }))
            end
            pair.dels[j] = {}
            refit_new[i] = true
          end
        end
      end
    end
    emphasis = pair and pair.adds or nil
    -- An empty answer where there WAS a comparison, and nil where there
    -- was none: a line that lost nothing is not the same as a line
    -- nothing was asked about. See `prose_marks`.
    if pair and pair.dels then
      for i = 1, hunk.count_a do
        del_fine[hunk.start_a + i - 1] = pair.dels[i] or {}
      end
    end
    -- Through the gate the before-image puts this answer through: a row
    -- whose marks leave nothing nameable standing went whole, and the
    -- backend's spans say so better. Code only: a row of a string or a
    -- comment is prose to the old window, which narrows the backend's
    -- whole-atom spans itself (`prose_marks`) and needs them whole to
    -- know the row is to be stepped back around the words that went.
    if inline then
      for i = 1, hunk.count_a do
        local dels = inline.dels[i]
        local old_row = hunk.start_a + i - 1
        local prose = false
        for _, sp in ipairs(del_marked[old_row] or {}) do
          if sp.atom == "string" or sp.atom == "comment" then
            prose = true
            break
          end
        end
        if dels and #dels > 0 and not prose
          and not rewritten(dels, old_lines[old_row] or "") then
          rowwise[old_row] = dels
        end
      end
    end

    -- Old rows that are already on screen in the line below them, and so
    -- need no row of their own. Keyed by the removed line's index in the
    -- hunk, which is what the before-image loop asks it.
    local carried = {}
    if inline and hunk.count_b > 0 then
      for i = 1, hunk.count_a do
        local dels = inline.dels[i] or {}
        local old_text = old_lines[hunk.start_a + i - 1] or ""
        local new_text = line_text(hunk.start_b + i - 2)
        if #dels == 0 and diff.content_survives({ old_text }, { new_text }) then
          -- Nothing was taken out of this line: every character of it is
          -- still there in the line below, and a row repeating it says
          -- only that the line moved down one.
          --
          -- Asked of the text rather than read off the token diff, which
          -- can come back with no removals for a line that did lose
          -- something: alignment inside a block is a guess, and a row is
          -- the only place the old text would have been shown.
          carried[i] = true
        end
      end
    end
    -- Present in the new side: highlight the real lines.
    if hunk.count_b > 0 then
      -- Green, whether or not the hunk also removes something. Removal
      -- is what the red before-image directly above says; colouring the
      -- new side a third colour for "changed" only asks the reader to
      -- decode which of two greens-that-are-not-green they are looking
      -- at. Added is added.
      local hl = "UatisAdd"
      for i = 0, hunk.count_b - 1 do
        local row = hunk.start_b - 1 + i
        if row < line_count then
          local text = line_text(row)

          -- Which marks to draw, in order of how much the source knows.
          --
          -- A token-precise backend's spans are drawn AS THEY ARE. It
          -- aligned the two files itself, row by row and token by token,
          -- and every rule of ours layered over that -- band the line if
          -- the marks cover most of it, band it if the counts do not pair
          -- up, compare the pair again for finer detail -- is this plugin
          -- disagreeing with the thing it exists to show. Structural mode
          -- is a window onto difftastic, so what difftastic said is what
          -- appears: the tokens it called changed, tinted; everything
          -- else, including the brackets and the spaces between them,
          -- left alone. That is what its own display does.
          --
          -- The exception is a backend that claims precision without an
          -- alignment. Nothing produces that today -- difftastic always
          -- reports `aligned_lines` -- but marks whose counterpart cannot
          -- be put on screen are marks nobody can check, so those still
          -- fall back to the counts.
          local spans, span_hl, ranged, whole = nil, hl, false, false
          if result.precise and by_row[row] and #by_row[row] > 0
            and (result.pairs ~= nil or paired_row(row)) then
            spans, ranged = by_row[row], true
            -- ...with one thing taken out of them: a token that gained
            -- no characters at all.
            --
            -- difftastic reports atoms, so a word that merely LOST a
            -- letter comes back as the whole new word changed --
            -- `foobar` -> `fobar` is one add span over `fobar`. Drawn as
            -- it stands, with the removed `o` in red inside it, the row
            -- reads as though `o` had been replaced by the five letters
            -- around it. They are not new: they are the old word's own,
            -- and green over them says the one thing that is not true.
            --
            -- So a span is kept only where the character comparison
            -- found something inserted inside it. Asked of a row that
            -- comparison found a removal on -- elsewhere there is no
            -- second opinion to weigh difftastic's atom against, and the
            -- atom stands.
            --
            -- Asked of the removal, not of where it ended up. Whether the
            -- old text is drawn inside this line or on a row above it is
            -- a decision about layout, and it must not change what the
            -- new side SAYS: `f(50_000, 60_000)` -> `f(20_000, 30_000)`
            -- takes its old line back to a row of its own, and reading
            -- the merge as the licence to narrow left that row marking
            -- the `5` and the `6` while the line under it marked the
            -- whole of `20_000` and `30_000` -- the two halves of one
            -- comparison disagreeing about which characters are the edit.
            --
            -- Not at all where difftastic never parsed the file. In
            -- text mode a changed sentence is meant to be tinted whole
            -- with its new words picked out of it -- and difftastic
            -- reports that sentence as one span PER WORD, so narrowing
            -- to the spans something was inserted into keeps the new
            -- word and throws the sentence away. What arrived at the
            -- step-back was then a one-word atom with nothing around it
            -- to step back from, and a reworded line of a README came
            -- out as one lit word on a bare row while the same edit in a
            -- docstring -- one span, because that file was parsed --
            -- came out as the pale sentence it should be. The whole row
            -- goes through, and `prose_marks` narrows it as a sentence.
            local lost = inline and inline.dels[i + 1]
            if lost and #lost > 0 and not result.prose then
              spans = inserted_within(spans, inline.adds[i + 1] or {}, true)
            end
            -- A line every token of which the backend called changed is
            -- a line that is new, whether or not it was aligned with
            -- something. Painting it whole adds only the spaces between
            -- the marks -- which no backend classifies either way -- and
            -- says in one stroke what the reader would otherwise have to
            -- notice token by token.
            --
            -- Nothing is lost by it: there is no unchanged token left on
            -- the row for the paint to bury. Where the emphasis knows
            -- which words inside it are the actual edit -- a docstring
            -- with one word added reports every word as changed -- that
            -- is still said, by drawing the rest of the sentence a shade
            -- quieter, which composes over a banded row where a second
            -- colour on the words themselves would not.
            whole = covers_all(spans, text)
            -- difftastic's own display makes that distinction -- a
            -- changed string is tinted whole and the novel words in it
            -- come out bold -- but its JSON reports only the tint: every
            -- word of the string arrives as a change, with nothing to
            -- say which of them is the new one. So the emphasis is
            -- worked out here the same way difftastic works it out
            -- there, and what is drawn is its inverse: the words that
            -- ARE the edit keep the ordinary tint, and the sentence they
            -- landed in steps back from them. Nothing difftastic called
            -- changed is drawn as unchanged -- only as less of the
            -- story, which is what it is.
            prose_spans[row] = spans
            prose_fine[row] = emphasis and (emphasis[i + 1] or {}) or nil
            -- ...and whether this row lost anything at all, which is
            -- what says the step-back cannot be dimming a coincidence.
            --
            -- Off `pair`, which is the comparison the emphasis above it
            -- came from: `inline` is only one of the two ways that is
            -- produced, and a short literal comes through `block_diff`
            -- instead -- which is exactly the case this is for.
            --
            -- Written with an `if`, since `a and false or nil` is `nil`
            -- in Lua and `false` is the whole of what this has to say.
            --
            -- Only where this row HAS an old half. A row with no
            -- partner lost nothing because there was never anything for
            -- it to lose, and reading that as "the old atom is here
            -- whole" would step back part of a line that arrived
            -- carrying no sentence at all.
            -- `collapsed` is a fact about the hunk and is recorded
            -- whatever the pairing says; `lost` needs a partner for the
            -- row, since a row with none lost nothing only because
            -- there was never anything for it to lose.
            local about = { collapsed = hunk.count_a > hunk.count_b }
            if refit_new[i + 1] then
              -- Measured against its own old row, which is on it whole:
              -- nothing here was lifted from another row, and nothing
              -- was lost. See `refit_new` above.
              about = { collapsed = false, lost = false }
            elseif pair and pair.dels and result.pairs and result.pairs[row + 1] then
              local went = pair.dels[i + 1]
              about.lost = went ~= nil and #went > 0
            end
            prose_about[row] = about
          elseif not result.precise and inline then
            spans = inline.adds[i + 1] or {}
            -- Inserted text is inserted text whichever side of a
            -- replacement it sits on, so it is green rather than the
            -- hunk's own colour: the point of marking characters is
            -- that the eye can tell added from removed without reading.
            span_hl = "UatisAdd"
            -- A line the comparison marks end to end is a line that is
            -- genuinely all new; a band draws that more calmly than a
            -- range per token.
            ranged = not rewritten(spans, text)
          end

          -- A line inside a structural hunk that the backend reports no
          -- changes for is unchanged code that moved. Marking it at all
          -- -- banded, or from a comparison of our own -- would claim an
          -- edit the backend explicitly did not report.
          if result.precise and (not by_row[row] or #by_row[row] == 0) then
            token_marked[row] = true
            bare[row] = true
          elseif ranged and result.precise and #spans == 0 then
            -- Every span the backend reported turned out to be text the
            -- row already had. Nothing to mark, and nothing for the
            -- counts to fall back to: a band here would say the whole
            -- line is new when not one character of it is.
            token_marked[row] = true
            bare[row] = true
          elseif whole then
            -- Painted below. Whether anything on it steps back depends
            -- on whether it is prose, and if it is, on rows this hunk
            -- may not even contain.
            prose_band[row] = hl
            line_marked[row] = true
            token_marked[row] = true
          elseif ranged then
            for _, span in ipairs(joined(spans, text)) do
              local s = math.min(span.col_start, #text)
              local e = math.min(span.col_end, #text)
              if e > s then
                mark(row, s, {
                  end_col = e,
                  hl_group = span_hl,
                  priority = 100,
                })
              end
            end
            -- A prose atom among them steps back below, where the
            -- node it belongs to is known.
            token_marked[row] = true
          elseif inline and #spans == 0 then
            -- Nothing was inserted into this line at all: its text came
            -- through the change untouched and only moved. Marking it
            -- would claim a change that did not happen.
            token_marked[row] = true
            bare[row] = true
          else
            mark(row, 0, {
              line_hl_group = hl,
              priority = 100,
            })
            line_marked[row] = true
          end

        end
      end
      -- The blank rows a token-precise backend said nothing about.
      --
      -- A blank line has no atoms, so difftastic reports nothing for it,
      -- and the rule above -- a row the backend did not mention is code
      -- that only moved -- leaves it unpainted. Between two rows that
      -- ARE new, that rule is wrong: an added function with a blank line
      -- in the middle came out as two green blocks with a gap through
      -- it, and the gap is part of what was added. Line mode has always
      -- painted it, which is what makes the same change read as one
      -- block there and two here.
      --
      -- Only between rows painted WHOLE, and only inside this hunk. A
      -- blank row whose neighbours merely carry token marks is a blank
      -- line that was always there, between two lines that were edited;
      -- one at the edge of the hunk is as likely to be the old file's
      -- blank as the new one's, and nothing here can tell which.
      if result.precise and hunk.count_b > 2 then
        local first = hunk.start_b - 1
        local last = math.min(hunk.start_b - 2 + hunk.count_b, line_count - 1)
        local function blank(row)
          return line_text(row):match("^%s*$") ~= nil
        end
        local row = first + 1
        while row < last do
          if blank(row) and not line_marked[row]
            and not (by_row[row] and #by_row[row] > 0) then
            -- The whole run of them: two blank lines inside an added
            -- block are one gap, not two questions.
            local last_blank = row
            while last_blank + 1 < last and blank(last_blank + 1)
              and not line_marked[last_blank + 1] do
              last_blank = last_blank + 1
            end
            if line_marked[row - 1] and line_marked[last_blank + 1] then
              for at = row, last_blank do
                mark(at, 0, {
                  line_hl_group = hl,
                  priority = 100,
                })
                line_marked[at] = true
                token_marked[at] = true
              end
            end
            row = last_blank + 1
          else
            row = row + 1
          end
        end
      end

      local at = math.min(hunk.start_b, line_count)
      table.insert(anchors, at)
      -- ...and the rows this hunk covers, so the stop can be pulled
      -- forward to the first of them the reader can actually see.
      -- Recorded rather than resolved here: the prose pass draws below
      -- this loop, and until it has run there is no telling which rows
      -- end up carrying anything.
      spanned[at] = math.min(hunk.start_b + math.max(hunk.count_b, 1) - 1, line_count)
    end

    -- Nothing was removed from any of these lines, so there is no old
    -- text to recover and the before-image would only repeat what is
    -- already highlighted one line below it.
    -- Line mode always shows what a line was replaced by -- that IS the
    -- statement a line diff makes. Structural mode only shows a
    -- before-image when something was genuinely removed: wrapping an
    -- expression in parentheses moves the code, it does not delete it,
    -- and a full red copy of a line that is still on screen below reads
    -- as a much bigger change than happened.
    -- Line mode still states a substitution -- "this line became those
    -- lines" is what a line diff says -- unless the two sides line up and
    -- the edit was purely additive, where the old text is readable in the
    -- new line already. Structural mode goes further: moving code is not
    -- deleting it, so nothing that survives gets a before-image.
    --
    -- ...and where difftastic answered the same question itself, its
    -- answer is the one that counts. `content_survives` is our own
    -- reading of whether the old tokens are still on screen, and it can
    -- only look at a window of rows around the hunk with the rows other
    -- hunks claim taken out of it. An import list reflowed onto seven
    -- lines outruns both: difftastic splits it into a 1:1 replacement of
    -- the old line and a separate insertion below, so half of what
    -- survived sits in rows the window excludes and the rest past its
    -- far edge, and the old line came back as a full red copy of code
    -- every word of which is on screen underneath it, unmarked. Side by
    -- side got this right all along, because it draws the old window
    -- from these very spans.
    --
    -- Asked of the whole hunk, like the test beside it: a hunk none of
    -- whose old rows carries a removal removed nothing. Per row it would
    -- be the `)` problem again -- a before-image with some of its rows
    -- dropped is not readable as the code that was there.
    local nothing_removed = false
    if result.precise and hunk.count_a > 0 then
      nothing_removed = true
      for i = 0, hunk.count_a - 1 do
        if del_marked[hunk.start_a + i] then
          nothing_removed = false
          break
        end
      end
    end
    --
    -- ...and `content_survives` compares TOKENS, so a row that lost only
    -- whitespace is a row it cannot see anything leave. Right for the
    -- moves it exists to excuse, where whitespace changing is the move.
    -- Wrong for a row paired with its own old self that went nowhere: a
    -- comment with the space taken off its end is a change difftastic
    -- reports and the character comparison finds, and nothing arrived
    -- on the row to be lit -- so it was drawn as a dim band with no
    -- before-image, changed for a reason the reader could not see,
    -- while side by side had the space in red on the left all along.
    -- Where the sides correspond row for row, a row that lost something
    -- and gained nothing has only the before-image to show it in.
    local lost_only = false
    if inline then
      for i = 1, hunk.count_a do
        if #(inline.dels[i] or {}) > 0 and #(inline.adds[i] or {}) == 0 then
          lost_only = true
          break
        end
      end
    elseif result.pairs and hunk.count_a == hunk.count_b then
      -- ...and where the hunk is too long for `inline` -- a docstring
      -- is one atom, so difftastic makes all thirty-one rows of it one
      -- hunk for three trailing spaces -- the pairing answers for the
      -- one case that needs no character comparison: a hunk that is a
      -- whitespace cleanup and nothing else, every row its own old self
      -- or that with spaces taken out (`lost_space`). Nothing else,
      -- because anything more is what `content_survives` is for: a
      -- paragraph reflowed AND cleared of trailing spaces is a reflow,
      -- and drawn for the spaces it was thirty rows of red passage.
      local any = false
      for i = 0, hunk.count_b - 1 do
        local row = hunk.start_b + i
        local was, now = old_lines[result.pairs[row] or -1], line_text(row - 1)
        if result.pairs[row] ~= hunk.start_a + i then
          any = false
          break
        elseif lost_space(was, now) then
          any = true
        elseif was ~= now then
          any = false
          break
        end
      end
      lost_only = any
    end
    local pure_insertion = nothing_removed
      or (content_survives and not lost_only and (inline ~= nil or result.precise))

    -- Whether that alignment is a correspondence at all, or an order.
    --
    -- Putting each removed row directly above the new row it answers
    -- to is worth the layout only where it ANSWERS to it: the whole
    -- gain is that a mark on the new row can be checked against the
    -- line it was measured against, one row up. difftastic reports
    -- `aligned_lines` for every hunk, though, including a docstring of
    -- thirty-one lines rewritten as eighteen -- where there is no
    -- row-for-row anything to report and what comes back is the two
    -- blocks laid alongside each other in order. Spread on that, the
    -- old docstring is drawn as thirty-one red rows interleaved
    -- one-for-one with the new prose, each claiming to be what the
    -- line below it replaced, and four of them were.
    --
    -- So the pairs are asked whether they look like pairs. Where most
    -- of them do, the alignment is describing an edit and every row
    -- goes above its own. Where they do not, there is nothing finer to
    -- say than "these lines became those", and the block is that --
    -- which is also the only form the old prose is readable in.
    local function fit(a, b)
      local lo, hi = math.min(#a, #b), math.max(#a, #b)
      if hi == 0 then
        return 1
      end
      -- An edit distance is at least the difference in length, so a
      -- pair this far apart cannot reach the threshold and does not
      -- need measuring. Which is what keeps this cheap on the hunks
      -- where it matters: a rewrite pairs long lines against short
      -- ones, and those are the rows that never reach `similarity`.
      if lo / hi < config.diff.line.word_similarity or hi > 400 then
        return 0
      end
      return diff.similarity(a, b)
    end
    local function resembles(a, b)
      return fit(a, b) >= config.diff.line.word_similarity
    end
    -- ...or one line broken over several. `f(a=1, b=2)` reflowed as
    -- `f(` / `a=1, b=2` / `)` is anchored on `f(`, which is a sliver of
    -- the old line and nowhere near it in length -- so it never
    -- resembled it, and the before-image was re-paired with the
    -- argument row instead and measured against it, calling `f(` lost
    -- from a line that still opens with it. A row the backend put
    -- nothing on, whose whole text is still inside the old line, is
    -- the piece it kept there; an inserted line taking a changed one's
    -- partner -- what the re-pairing below is for -- comes back marked
    -- as the addition it is.
    local function split_from(old, at)
      local piece = vim.trim(line_text(at - 1))
      return piece ~= "" and not (by_row[at - 1] and #by_row[at - 1] > 0)
        and old:find(piece, 1, true) ~= nil
    end
    local alike = 0
    if result.anchor then
      for i = 0, hunk.count_a - 1 do
        local at = result.anchor[hunk.start_a + i]
        local old = old_lines[hunk.start_a + i] or ""
        if at and (resembles(old, line_text(at - 1)) or split_from(old, at)) then
          alike = alike + 1
        end
      end
    end
    local aligned = result.anchor ~= nil and alike * 2 > hunk.count_a

    -- ...and where it does not fit, the pairing that does.
    --
    -- difftastic aligns by walking the two token streams, so a line
    -- INSERTED above a changed one takes the changed line's partner:
    -- putting `assert isinstance(result, ConnectResult)` above a
    -- `return` whose subscript became an attribute reported the old
    -- return line as the new assert's opposite number, and the return
    -- that actually replaced it as an addition answering to nothing.
    -- Drawn that way the before-image sits above a line it has nothing
    -- to do with, with the line it really became one row further down
    -- -- so the reader is asked to compare two rows that were never
    -- the same code, and the comparison that matters is not drawn at
    -- all.
    --
    -- This does not overrule difftastic about what changed: every mark
    -- stays where its own answer put it. It is only about which row a
    -- removed line is drawn above, which is the one thing the
    -- alignment gets wrong here and the one thing it is used for.
    --
    -- All or nothing, and in order. A before-image is one statement --
    -- these lines became those -- so a hunk where some rows find a
    -- partner and the rest fall back into the block at the top of it
    -- would be two statements about one edit; and two old rows
    -- claiming one new row would say the new row replaced both.
    --
    -- Bounded, because the answer is measured rather than looked up: an
    -- edit distance per candidate pair, and a hunk of a hundred rows
    -- against a hundred would be ten thousand of them. Past a handful of
    -- rows either way it is not the case this exists for anyway -- a
    -- block that size is a substitution, where the alignment is an order
    -- and "these lines became those" is the whole of what there is to
    -- say.
    local fitted
    if result.anchor and not aligned and hunk.count_a > 0 and hunk.count_b > 0
      and hunk.count_a * hunk.count_b <= config.diff.line.refit_pairs then
      fitted = {}
      local at = hunk.start_b
      for i = 0, hunk.count_a - 1 do
        local old_row = hunk.start_a + i
        local text = old_lines[old_row] or ""
        local best, score
        for r = at, hunk.start_b + hunk.count_b - 1 do
          local s = fit(text, line_text(r - 1))
          if s >= config.diff.line.word_similarity and (not score or s > score) then
            best, score = r, s
          end
        end
        if not best then
          fitted = nil
          break
        end
        fitted[old_row] = best
        at = best + 1
      end
    end

    -- ...unless the hunk is the old code broken over more rows. A
    -- condition split one clause per line has no single row it became:
    -- every row is a piece of it, and the one that resembles it most is
    -- just the longest piece. Re-measured against that piece, the rest
    -- of the line -- the clauses now on the rows above and below -- came
    -- back as removed, when difftastic had rightly reported one word.
    -- So the re-fit has to beat the reading that the whole block is the
    -- old text reflowed: both compared with whitespace collapsed, since
    -- the line breaks and the indentation are what a reflow changes,
    -- and leading indentation shared with a row is what lifted a nested
    -- copy of this line over `word_similarity` when the same edit at the
    -- top level stayed under it. An inserted line taking a changed one's
    -- partner, which the re-fit is for, joins as two unrelated lines and
    -- loses to the row that really is the old line's new version.
    if fitted then
      local function flat(from, count, get)
        local parts = {}
        for r = from, from + count - 1 do
          table.insert(parts, get(r))
        end
        return vim.trim(table.concat(parts, " "):gsub("%s+", " "))
      end
      local old_flat = flat(hunk.start_a, hunk.count_a, function(r)
        return old_lines[r] or ""
      end)
      local new_flat = flat(hunk.start_b, hunk.count_b, function(r)
        return line_text(r - 1)
      end)
      if #old_flat <= 400 and #new_flat <= 400 then
        local whole = diff.similarity(old_flat, new_flat)
        local best = 0
        for old_row, at in pairs(fitted) do
          local a = vim.trim((old_lines[old_row] or ""):gsub("%s+", " "))
          local b = vim.trim(line_text(at - 1):gsub("%s+", " "))
          best = math.max(best, diff.similarity(a, b))
        end
        if whole >= best then
          fitted = nil
        end
      end
    end

    -- What each re-matched row actually lost, measured against the row
    -- it was matched to.
    --
    -- The backend's own report about that row is a comparison against a
    -- line it was never the old version of, and it says the same thing
    -- every time: everything changed. Drawn from that, the removed line
    -- is a solid red copy of a line the reader can see is still there
    -- one row below, with the two characters that actually went nowhere
    -- marked. The pairing having been redone, the answer has to be
    -- redone with it.
    --
    -- Character by character, which is the comparison a 1:1 hunk
    -- already gets: two lines that resemble each other this closely
    -- differ in a bracket or a name, and tokens are too coarse to say
    -- which. No `names` test either, for the same reason -- that test
    -- guards against dimming a whole block to point at stray
    -- punctuation across a reflow, and here the punctuation IS the
    -- edit: `result["connection_id"]` became `result.connection_id`.
    if fitted then
      for old_row, at in pairs(fitted) do
        local pair = diff.inline_diff(old_lines[old_row] or "", line_text(at - 1))
        refit[old_row] = pair.dels or {}
        -- The old revision's own window draws from the same answer, or
        -- the two layouts disagree about one edit: see `oldside.refresh`.
        del_fine[old_row] = refit[old_row]
        -- ...and the new row's indentation, measured against the row it
        -- was re-matched to. The marks on the new side were drawn from
        -- a pairing that had no row for this one, so the columns it
        -- gained at its front -- a row pulled right under a `try:` --
        -- are the one thing left unsaid about it. See `clip_indent` in
        -- diff.lua for why nothing else says it.
        local d = diff.indent_delta(old_lines[old_row], line_text(at - 1))
        if d and d.gained and at - 1 < line_count then
          mark(at - 1, d.gained[1], {
            end_col = d.gained[2],
            hl_group = "UatisAdd",
            priority = 100,
          })
        end
      end
    end

    -- Absent from the new side: draw it as virtual lines.
    if hunk.count_a > 0 and not pure_insertion and show_old then
      local virt, drawn = {}, 0

      -- Rows the backend aligned with a new line that reads exactly the
      -- same, in a hunk that is MOSTLY such rows.
      --
      -- `content_survives` is meant to catch this, and asking it of the
      -- block is right -- "was this taken away or did it move" is a
      -- question about the whole statement. But it answers by token
      -- span, tightly, because it is calibrated for moves: code that
      -- moved keeps its shape, so a match spread much wider than the old
      -- content is a near-miss rather than a survival. Growth is not a
      -- move. A docstring that gains a paragraph lands its old tokens
      -- across half again their own span, the block reports as gone, and
      -- all fourteen rows are drawn in red directly above the identical
      -- rows they supposedly replaced -- a full before-image of the file
      -- for four words added.
      --
      -- So where an alignment exists the question is asked again, per
      -- row, where it needs no heuristic at all: a row whose partner is
      -- byte-identical is on screen, in place, and a red copy above it
      -- says only that it moved down one. The same statement `carried`
      -- already makes where the sides pair up position by position.
      --
      -- Only when those rows outnumber the changed ones, though. A
      -- before-image is one statement -- these lines became those -- and
      -- dropping rows out of the middle of a real substitution leaves
      -- something nobody can read back as the code that was there:
      -- wrapping a call in parentheses keeps the closing `)` unchanged,
      -- and a before-image with the `)` taken out of it opens a bracket
      -- it never closes. Where most of the block came through, there is
      -- no such statement to spoil: the hunk is an edit INSIDE surviving
      -- code, and the rows that changed are the whole of what it did.
      --
      -- ...and where the alignment is WRONG, the line is still on screen
      -- -- just not where the pairing said it would be. A docstring that
      -- gains two lines in the middle is one changed atom to difftastic,
      -- so it lays the old sentences alongside the new ones in order and
      -- the last of them comes out against text it has nothing to do
      -- with. That row was drawn in red above the line it was paired
      -- with while the very same sentence was drawn in green four rows
      -- below, removed and added back at once, and both of those cannot
      -- be true. `moved_to` is the second reading: the row is on a new
      -- line the render already claims, so it is on screen either way.
      local intact = {}
      if result.anchor then
        for i = 0, hunk.count_a - 1 do
          local old_row = hunk.start_a + i
          local at = result.anchor[old_row]
          if (at and at >= hunk.start_b and at < hunk.start_b + hunk.count_b
            and line_text(at - 1) == old_lines[old_row])
            or (moved_to[hidx] or {})[old_lines[old_row] or ""] then
            intact[old_row] = true
          end
        end
      end
      local kept = vim.tbl_count(intact)
      if kept * 2 <= hunk.count_a then
        -- ...unless the rows are about to be drawn one above their own
        -- partner anyway. The majority test protects a passage -- a
        -- block drawn in one piece, where a hole is a bracket left
        -- open. Rows spread each above the line it became are no
        -- passage: there is a line of the new file between every two
        -- of them already, and an identical pair among them says
        -- nothing except that the line is there twice. A lone untouched
        -- row between two changed ones is swallowed into the hunk so
        -- that a wrap reads as one edit (`absorbs` in diff.lua), and
        -- where the hunk did not pair up line for line it came out
        -- drawn pale red above itself and dim green on itself --
        -- removed and added back at once, the reading `realign` and
        -- `carried` both exist to undo, reached by a third route.
        --
        -- Only the rows anchored on their own identical line, not the
        -- `moved_to` ones: those are on screen somewhere else, and
        -- somewhere else is not directly below.
        local own, rest = {}, 0
        for i = 0, hunk.count_a - 1 do
          if not intact[hunk.start_a + i] and not carried[i + 1] then
            rest = rest + 1
          end
        end
        local function on_own(old_row)
          local at = result.anchor[old_row]
          return at and at >= hunk.start_b and at < hunk.start_b + hunk.count_b
            and line_text(at - 1) == old_lines[old_row]
        end
        if aligned and not collapsed[hidx] and rest <= config.diff.line.spread_max then
          for old_row in pairs(intact) do
            if on_own(old_row) then
              own[old_row] = true
            end
          end
        end
        -- ...and the unchanged rows at the TOP of the block, which leave
        -- no hole. A hole is what the majority test is against -- a
        -- bracket opened in the passage and never closed -- and the
        -- block, hung under those rows' own new copies (below), reads on
        -- from them as the passage did. A docstring with its middle
        -- paragraph reworded was drawn in full, its opening line and the
        -- blank under it red directly above the identical rows.
        --
        -- The bottom only where the top went too. The rows there are
        -- under the NEW block, not the old one, so the old block taken
        -- off them stops short: a call reflowed down to its unchanged
        -- `)` was drawn opening a bracket nothing closed. With both ends
        -- off it is the inside of something whose ends are both on
        -- screen around it -- the paragraph, without the `"""` either
        -- side.
        if not collapsed[hidx] then
          local head = false
          for old_row = hunk.start_a, hunk.start_a + hunk.count_a - 1 do
            if not (intact[old_row] and on_own(old_row)) then
              break
            end
            own[old_row], head = true, true
          end
          for old_row = hunk.start_a + hunk.count_a - 1, hunk.start_a, -1 do
            if not (head and intact[old_row] and on_own(old_row)) then
              break
            end
            own[old_row] = true
          end
        end
        intact = own
      end

      -- The rows to draw. Normally the hunk's own; where the removal
      -- happened inside a line the old rows were folded into, the whole
      -- of what was folded, so the before-image is the construct that
      -- was there rather than the middle of it.
      local span = collapsed[hidx]
      local from = span and span.first or hunk.start_a
      local upto = span and span.last or (hunk.start_a + hunk.count_a - 1)

      -- ...and whether they are spread over the new side at all, which
      -- is a question about how many of them there are.
      --
      -- Putting a removed row directly above the row it became buys the
      -- reader one comparison they can check: two lines, adjacent, one
      -- the old version of the other. That is worth the layout while the
      -- before-image is a line or two. It stops being worth it when the
      -- before-image is a passage. Six lines each rewritten come out as
      -- red, green, red, green all the way down, and the old code is no
      -- longer anywhere on screen as CODE -- every line of it has a line
      -- of something else between it and the next, so the block that was
      -- there cannot be read back at all, which is the one thing a
      -- before-image is for.
      --
      -- So past a handful of rows they go back into one block above the
      -- hunk: old together, new together, the shape a patch has always
      -- had. Nothing else changes -- same lines, same order, same marks
      -- -- and the pairing is still on screen, one block up rather than
      -- one row up.
      --
      -- Counted over the rows that will actually be DRAWN, not over the
      -- hunk: a row already on screen inside the line below it, or one
      -- the alignment found still intact, puts nothing between two new
      -- rows and so costs the reader nothing. A twenty-line hunk with
      -- two rows that need a row of their own is two rows spread, not
      -- twenty.
      local spread = 0
      for old_row = from, upto do
        if old_lines[old_row] ~= nil and not carried[old_row - hunk.start_a + 1]
          and not intact[old_row] then
          spread = spread + 1
        end
      end
      spread = spread <= config.diff.line.spread_max

      -- A block whose first rows are one atom that the first new row is
      -- a version of.
      --
      -- The block is one passage above the hunk, old together, new
      -- together. But a docstring folded from five rows to one, with
      -- the two code rows under it taken out too, is not one passage
      -- that became another: the docstring became the new docstring,
      -- and the code rows simply went from where they were, which was
      -- under it. Drawn as one block above the new row, the reader is
      -- shown the old code above the docstring it used to follow, and
      -- has to work out that half the block is the row below it and the
      -- other half is not.
      --
      -- So where the block opens with a multi-row atom whose first row
      -- the backend paired with the hunk's first new row -- and the two
      -- resemble each other, which is what says the pairing is a
      -- correspondence and not the order the token walk fell into --
      -- the atom's rows go above that new row as one block, and the
      -- rows after it go where the alignment puts them: above the next
      -- new row there is one for, which is below the new atom. Two
      -- blocks, not a row-by-row spread, so the old code still reads as
      -- code; and split only at the atom's own edge, where the backend
      -- has said what the rows on each side of it were.
      local head_tail, rest_row, rest_above = nil, nil, nil
      if not spread and not span and hunk.count_b > 0 and result.pairs
        and result.pairs[hunk.start_b] == from
        and resembles(old_lines[from] or "", line_text(hunk.start_b - 1)) then
        local tail = atom_tail(del_marked, old_lines, from, upto)
        if tail and tail < upto then
          head_tail = tail
          local at = result.anchor and result.anchor[tail + 1]
          if at and at > hunk.start_b and at <= hunk.start_b + hunk.count_b then
            rest_row, rest_above = at - 1, true
          elseif hunk.start_b + hunk.count_b - 1 < line_count then
            rest_row, rest_above = hunk.start_b + hunk.count_b - 1, true
          else
            rest_row, rest_above = math.max(line_count - 1, 0), false
          end
        end
      end
      local head = {}

      for old_row = from, upto do
        local i = old_row - hunk.start_a
        local text = old_lines[old_row]
        -- A row of the span the removals never touched came through the
        -- edit: it is on screen, inside the line below. Drawn as what it
        -- is -- stepped back, the same way the surviving half of a line
        -- is -- rather than in the colour for code that went.
        local survived = span ~= nil and not del_marked[old_row]
        -- ...except where it was already drawn inside the line below, or
        -- is still sitting there unchanged.
        if text ~= nil and not carried[i + 1] and not intact[old_row] then
          -- Where the removed characters are known, the rest of the old
          -- line is context: it is drawn dimmed so the eye lands on what
          -- actually went away rather than on a solid red band that says
          -- "all of this" when most of it came back.
          -- ...unless what went away amounts to the whole line, in which
          -- case dimming the punctuation that happens to have survived
          -- draws islands of context inside a line nobody kept: the old
          -- line reads as removed, so it is drawn as removed.
          --
          -- Which of it went, where the backend can say. `inline` knows
          -- characters and answers first, but it exists only for a hunk
          -- whose two sides correspond line for line, which most do not.
          -- difftastic knows atoms and answers for the rest -- and its
          -- answer is the one the side-by-side window is already drawing
          -- its red from, so taking it here is what stops the two
          -- layouts disagreeing about the same edit.
          -- `self._conn.execute(sql, binds)` becoming `self._sql(sql,
          -- binds, private=True)` picked `_conn` and `execute` out of
          -- the line on the left and drew the whole of it solid red
          -- inline, which says the statement was replaced rather than
          -- that two names in it were.
          local dels = inline and inline.dels[i + 1]
          -- ...or, past where `inline` is offered, the row's own pair
          -- where all it lost was whitespace: drawn whole, three trailing
          -- spaces off a docstring came back as three solid red rows.
          local at = result.anchor and result.anchor[old_row]
          if (not dels or #dels == 0) and at and result.pairs and result.pairs[at] == old_row
            and lost_space(text, line_text(at - 1)) then
            dels = diff.inline_diff(text, line_text(at - 1)).dels
          end
          if (not dels or #dels == 0) and refit[old_row] then
            dels = refit[old_row]
          end
          -- ...or the comparison the emphasis itself came from, which is
          -- what the old WINDOW draws its red out of (`view.del_fine`).
          -- `inline` is only one of the two ways that answer is
          -- produced: a sentence reworded inside a multi-line node comes
          -- through `block_diff` instead, and without this the
          -- before-image fell through to the backend's whole-atom spans,
          -- found them covering the row, and drew the sentence solid red
          -- -- while the side-by-side window, reading the same
          -- `del_fine`, stepped it back and picked out the one word that
          -- went. One edit cannot read two ways in two layouts.
          if (not dels or #dels == 0) and result.precise then
            local reported = del_marked[old_row]
            dels = reported and (names(reported, text)
              or only_lost(from, upto, hunk.start_b,
                span and hunk.start_b or hunk.start_b + hunk.count_b - 1,
                del_marked, old_lines, line_text, by_row)) and reported or nil
          end
          if dels and rewritten(dels, text) then
            dels = nil
          end
          -- Last, and only where everything above came back with nothing
          -- usable: the comparison the emphasis itself came from, which
          -- is what the old WINDOW draws its red out of (`view.del_fine`).
          --
          -- Last because it is the COARSEST of the four. difftastic
          -- reports the old side token by token and knows
          -- `self.measure(box)` survived a line whose `total +=` went;
          -- this is a character comparison over the whole block and says
          -- the row went entire. Taken earlier it overruled a better
          -- answer.
          --
          -- But it is the only answer left for a sentence reworded
          -- inside a multi-line node: there the backend's spans cover
          -- the whole atom, `rewritten` throws them out, and the
          -- before-image fell through to solid red -- while the
          -- side-by-side window, reading this very table, stepped the
          -- sentence back and picked out the one word that went. One
          -- edit cannot read two ways in two layouts.
          --
          -- Through both gates the backend's own spans go through: not
          -- covering the row, and picking out something the reader can
          -- NAME. A call reflowed across three lines has honestly lost a
          -- bracket and two commas, and dimming a block to point at
          -- those is not a comparison anybody can read.
          --
          -- And through a third gate the old WINDOW is already
          -- applying to this very table: that what stays pale is a
          -- half of something rather than a remainder. Being a
          -- comparison across the whole BLOCK, this is the one source
          -- whose pale text can be scavenged out of a row that is not
          -- the one being drawn -- five rows of comment rewritten as
          -- six came back with `th` of `the` stepped back and its `e`
          -- lit, matched against a `th` two sentences away. `rewritten`
          -- passes that: the marks cover two thirds of the row, under
          -- `major_ratio`, and `is`, `group` and `this` did survive
          -- whole. `emphasis_ratio` is the test the old window makes of
          -- the same data, and it bands the row -- so inline said the
          -- edit was three words and side by side said it was the line.
          if (not dels or #dels == 0) and del_fine[old_row]
            and #del_fine[old_row] > 0
            and names(del_fine[old_row], text)
            and not rewritten(del_fine[old_row], text)
            and narrows_span(del_fine[old_row],
              { col_start = 0, col_end = #text }, text) ~= false then
            dels = del_fine[old_row]
          end
          -- ...and where that comparison was MADE and came back
          -- empty, the row is not one this had no source for: it is a
          -- row nothing was taken out of, and the whole of it is the
          -- part that did not change.
          --
          -- Missing and negative read the same way without this, and
          -- the difference is the whole row. A docstring that only
          -- gained a clause loses nothing on the rows it did not
          -- touch, so every source here answers nothing for them and
          -- the before-image banded them solid red -- while the old
          -- WINDOW, which has had the state all along (`fine ~= nil`
          -- rather than `#fine > 0` in `prose_marks`), stepped the
          -- same rows back whole. Red on the left, pale on the right,
          -- one edit.
          --
          -- Empty, not merely unnameable. A row whose `del_fine` holds
          -- a bracket and two commas DID lose them; `names` refuses to
          -- dim a block to point at punctuation, and what that leaves
          -- is a row drawn as removed, which is the rule above.
          --
          -- And only where the row is drawn as its own comparison,
          -- directly above the row it became. A before-image the reader
          -- is given as a BLOCK is one passage of the old code, and
          -- which of its rows individually lost nothing is not a
          -- question being asked of it: a call reflowed across three
          -- lines keeps its closing bracket, and greying that one row
          -- of four says the passage came apart rather than that it
          -- moved.
          --
          -- The first row of a head block is that comparison. The
          -- block is above this row BECAUSE its first row is the one
          -- the row became (`atom_tail` above), so that row is directly
          -- above its own new version with nothing between them, and
          -- pale there says the one true thing: this row stayed, the
          -- rows under it went. The side window already draws it so
          -- from the same `del_fine`. Only the first row -- the rest
          -- of the block is still the passage.
          local own_row = (spread and not span)
            or (head_tail ~= nil and old_row == from)
          if (not dels or #dels == 0) and del_fine[old_row]
            and #del_fine[old_row] == 0 and own_row then
            survived = true
          end
          local runs = syn and syn[old_row]
          local chunks = { { marker .. pad, "UatisSign" } }
          -- A row with nothing on it has nothing to pick a removal out
          -- of. A blank line inside a docstring is a row of the string's
          -- atom, so the backend has a span for it -- zero columns wide --
          -- and taken as one the row was padded in the dim band: in a
          -- class removed whole, every blank line of its `desc` came
          -- back as a stripe saying "this row stayed" between rows that
          -- all went. Unless the row was measured and found to survive,
          -- it is removed whole, like any blank line outside a string.
          if not text:match("%S") and not survived then
            dels = nil
          end
          if (dels and #dels > 0) or survived then
            -- One band per column range, with the old line's own syntax
            -- colours running through both of them: the two backgrounds
            -- say which words went, and the foreground goes on saying
            -- what the code was. `syntax.chunks` is asked for a slice at
            -- a time, since the group on top changes partway along the
            -- line and a run can straddle the boundary.
            local function band(from, to, hl)
              local part = {}
              for _, r in ipairs(runs or {}) do
                local rs, re = math.max(r[1], from), math.min(r[2], to)
                if re > rs then
                  table.insert(part, { rs - from, re - from, r[3] })
                end
              end
              vim.list_extend(chunks,
                syntax.chunks(text:sub(from + 1, to), part, hl))
            end
            -- `UatisDelete` carries a foreground of its own, which is
            -- right only where there is no syntax to put underneath it.
            local gone = runs and "UatisDeleteBg" or "UatisDelete"
            local at = 0
            -- Joined across whitespace, the same way the marks drawn on a
            -- real row are. The gap between two words that both went is
            -- not a word that stayed: `total += self.measure(box)` losing
            -- its `total` and its `+=` came back with the space between
            -- them at the step-back, so the row read as though a space
            -- had survived a deletion on either side of it. See `joined`.
            for _, d in ipairs(joined(vim.deepcopy(dels or {}), text)) do
              local s = math.min(d.col_start, #text)
              local e = math.min(d.col_end, #text)
              if s > at then
                band(at, s, "UatisDeleteDim")
              end
              if e > s then
                band(s, e, gone)
              end
              at = math.max(at, e)
            end
            if at < #text then
              band(at, #text, "UatisDeleteDim")
            end
            fill(chunks, "UatisDeleteDim")
          else
            local hl = "UatisDelete"
            if runs and text ~= "" then
              vim.list_extend(chunks, syntax.chunks(text, runs, "UatisDeleteBg"))
              hl = "UatisDeleteBg"
            else
              table.insert(chunks, { text ~= "" and text or " ", "UatisDelete" })
            end
            fill(chunks, hl)
          end
          -- Where the backend aligned the two files row by row, each
          -- removed line goes directly above the new line it answers to
          -- rather than into one block at the top of the hunk. Same
          -- lines, same order, same statement -- but a mark on a new row
          -- is then something the reader can check, because the row it
          -- was measured against is the one immediately above it.
          -- Without an alignment there is nothing finer to say than
          -- "these lines became those", and the block is that.
          -- A span is one statement about one line, so it goes as a
          -- block above that line -- not spread by an alignment which,
          -- for rows with no row of their own, says only where they came
          -- in the old file.
          local at = spread and not span
            and ((aligned and result.anchor[old_row]) or (fitted and fitted[old_row]))
          -- A line split in two is paired with one of its halves, and
          -- where that is the second the old line hung between them:
          -- `"""Spawn a new dirty worker."""` opened onto three rows
          -- came back with the opening `"""` dim and alone above its
          -- own before-image (`fitted` having moved it off the `"""`,
          -- which difftastic had right, onto the row that resembles it
          -- more). Where the row above the partner is in the hunk, has no
          -- partner but this line and is how the old line STARTS, the
          -- old line goes above that -- above where it now begins.
          while at and at - 1 >= hunk.start_b and result.pairs
            and (result.pairs[at - 1] == nil or result.pairs[at - 1] == old_row) do
            local head_text = vim.trim(line_text(at - 2))
            if head_text == "" or vim.trim(text):sub(1, #head_text) ~= head_text then
              break
            end
            at = at - 1
          end
          if at then
            local anchor = math.min(at - 1, math.max(line_count - 1, 0))
            answered[anchor] = true
            add_before(anchor, true, { chunks })
          elseif head_tail and old_row <= head_tail then
            table.insert(head, chunks)
          else
            table.insert(virt, chunks)
          end
          drawn = drawn + 1
        end
      end
      local row, above = delete_anchor(hunk, line_count)
      local after = hunk.count_b == 0 and hunk.start_b > 0 and hunk.start_b - 1 or nil
      if span then
        row, above = math.max(hunk.start_b - 1, 0), true
      elseif after and not head_tail and (function()
        for k, h in ipairs(result.hunks) do
          if k ~= hidx and h.count_b > 0 and after >= h.start_b - 1
            and after < h.start_b - 1 + h.count_b then
            return silent[k] == true
          end
        end
      end)() then
        -- A removal hung below a row another hunk changed, where that hunk
        -- drew no before-image at all: the rows between them were old-side only,
        -- so on screen the two are adjacent, and one went where the other
        -- came. A dict reflowed onto one line left its next rows paired
        -- by position, the new comment under it against a row of the old
        -- dict that survived in the one-liner -- so nothing was drawn
        -- above the comment, and the comment it replaced hung below it.
        row, above = after, true
      elseif intact[hunk.start_a] and result.anchor then
        -- The block's first rows were left out as still on screen, so
        -- the top of the hunk is one of them: hung there, the reworded
        -- paragraph sat above the docstring's unchanged first line,
        -- which then read as its replacement. It goes above the row
        -- its own first row answers to.
        for old_row = hunk.start_a, hunk.start_a + hunk.count_a - 1 do
          if not intact[old_row] and not carried[old_row - hunk.start_a + 1] then
            local at = result.anchor[old_row]
            if at and at > hunk.start_b and at < hunk.start_b + hunk.count_b then
              row, above = at - 1, true
            end
            break
          end
        end
      end
      if #head > 0 then
        answered[row] = true
        add_before(row, true, head)
        -- The rest were not what this row became; they are what went
        -- from under it. Not `answered`, since that would dim the row
        -- they are drawn above as the row's replacement.
        row, above = rest_row, rest_above
      end
      if #virt > 0 then
        if above and hunk.count_b > 0 then
          answered[row] = true
        end
        add_before(row, above, virt)
      end
      if drawn > 0 and hunk.count_b == 0 then
        table.insert(anchors, math.min(math.max(row + 1, 1), math.max(line_count, 1)))
      end
      silent[hidx] = drawn == 0
    elseif hunk.count_a > 0 and hunk.count_b == 0 and not pure_insertion then
      -- Nothing is drawn here, but something WAS removed here, and `]c`
      -- has to stop for it: side by side, the row it stops on is the row
      -- the other window is showing the removal against.
      local row = delete_anchor(hunk, line_count)
      table.insert(anchors, math.min(math.max(row + 1, 1), math.max(line_count, 1)))
    end
  end

  -- The emphasis is a statement about a NODE, so it is drawn once the
  -- whole node is known -- which is here, and not in the loop above.
  local marks, order = M.prose_marks(prose_spans, line_text, function(row)
    return prose_fine[row]
  end, result.prose, function(row)
    return prose_about[row]
  end)

  -- A banded row with no prose on it: nothing here to narrow, and the
  -- band is the whole of what it has to say.
  for row, band in pairs(prose_band) do
    if not marks[row] then
      paint(row, band, {}, line_text(row), line_count)
    end
  end

  for _, row in ipairs(order) do
    local p, text = marks[row], line_text(row)
    local band = prose_band[row]
    -- A blank row has no words for the stepping back to be about. One
    -- that is still marked is not the blank line it was -- a row the
    -- same on both sides has had its marks taken off already -- so it
    -- is new, and stepped back whole it striped a docstring added
    -- entire: every row green bar the blank one, which read as the one
    -- line that stayed. The mirror of the removed side's blank rows.
    if band and not text:match("%S") then
      p = { narrowed = false }
    end
    if not p.narrowed then
      if band then
        paint(row, band, {}, text, line_count)
      end
    elseif p.full and band then
      -- The atom is the whole row, so the ROW is what steps back --
      -- indentation, quotes and the run out to the window edge with it.
      -- Stepping back only the words would leave those at full strength
      -- around a sentence that is quieter than they are, which reads as
      -- a line striped rather than as a line to skim.
      paint(row, "UatisAddDim", p.fine, text, line_count, band)
    elseif band then
      -- An atom sharing its line with code steps back inside its own
      -- columns: the code beside it is a change of its own and has
      -- nothing to do with what the sentence gained.
      paint(row, band, p.quiet, text, line_count, "UatisAddDim")
    else
      -- ...and where the row was drawn token by token, the tints are
      -- already there and only the stepping back is left to do.
      for _, r in ipairs(p.quiet) do
        local s = math.min(r.col_start, #text)
        local e = math.min(r.col_end, #text)
        if e > s then
          mark(row, s, {
            end_col = e,
            hl_group = "UatisAddDim",
            priority = 110,
          })
        end
      end
    end
  end

  -- The line that replaced the one drawn in red above it, where nothing
  -- else on it says so.
  --
  -- A row the backend reported no additions on gets no mark, and that is
  -- right: hoisting `"|".join(col.types)` into a variable matches every
  -- token the shortened line kept against one somewhere in the old line,
  -- so difftastic calls the new row unchanged and reports the whole edit
  -- as removals from the left. Nothing was added to it, and painting it
  -- green would say something the backend explicitly did not.
  --
  -- But a red row sitting above a line with no mark on it reads as a
  -- deletion, with the line below it merely the next line of the file --
  -- when in fact that line is the answer to it. The quiet tint says the
  -- one thing that IS true of it: this is what the row above became.
  -- Not the full tint, which is for text that is new, and none of this
  -- row's is.
  --
  -- Only where a before-image was drawn above it, and only where the row
  -- carries nothing of its own: a row with marks already says what
  -- happened to it, and one with no before-image above it has no
  -- comparison to be the other half of.
  for row in pairs(answered) do
    if bare[row] then
      mark(row, 0, {
        line_hl_group = "UatisAddDim",
        priority = 100,
      })
    end
  end

  for _, key in ipairs(before_order) do
    local b = before[key]
    mark(b.row, 0, {
      virt_lines = b.virt,
      virt_lines_above = b.above,
      -- Anchored at column 0, left of the number column, so the marker
      -- occupies the sign position and the code lines up with real buffer
      -- text.
      virt_lines_leftcol = true,
      priority = 100,
    })
  end

  -- Code that only moved sideways.
  --
  -- A block wrapped in a guard is reindented, and difftastic is right to
  -- report nothing for those rows: not a token of them changed. But the
  -- INDENTATION did, and where the language counts it -- Python most of
  -- all -- that is the whole of what the wrapping did to those lines.
  -- Drawn as though nothing had happened, the reader sees `if x:` appear
  -- above a block that is silently one level deeper and has to check the
  -- column of every line under it by eye.
  --
  -- So the added whitespace is marked, and only that: the columns
  -- between where the line used to start and where it starts now. The
  -- code itself keeps its own colours and no claim is made about it,
  -- which is the difference between saying "this line moved right" and
  -- saying "this line is new".
  --
  -- Only where the rest of the line is byte-identical, so this can never
  -- be a second opinion about a line the backend already spoke for; and
  -- only where the run has a hunk directly ABOVE it, which is what a
  -- wrapper is. `if`, `for`, `with`, `try`, a brace -- the thing you put
  -- around a block opens above it and the block moves right underneath.
  --
  -- A file reindented THROUGHOUT reports no hunks at all: difftastic
  -- calls that cosmetic and nothing here is drawn. But a file reindented
  -- throughout AND edited in one place does have a hunk, and a run that
  -- merely ends next to it is not a block anything was put around --
  -- twelve reformatted lines lit up because line thirteen was edited,
  -- which buries the edit under the reformat. Above, and only above.
  if result.precise and result.pairs and config.diff.indent_marks then
    local touching = {}
    for _, h in ipairs(result.hunks or {}) do
      for row = h.start_b, h.start_b + math.max(h.count_b, 1) - 1 do
        touching[row] = true
      end
    end

    --- The columns a line gained at its front, or nil where it gained
    --- none or where anything else about it moved.
    local function gained(was, now)
      local before = was:match("^[ \t]*")
      local after = now:match("^[ \t]*")
      if #after <= #before or was:sub(#before + 1) ~= now:sub(#after + 1) then
        return nil
      end
      return #before, #after
    end

    local shifted = {}
    for new_row, old_row in pairs(result.pairs) do
      local was = old_lines[old_row]
      if was ~= nil and not touching[new_row]
        and (not by_row[new_row - 1] or #by_row[new_row - 1] == 0) then
        local from, to = gained(was, line_text(new_row - 1))
        if from then
          shifted[new_row] = { from = from, to = to }
        end
      end
    end

    --- A blank row the backend said nothing about. It has no indentation
    --- to have gained, and a wrapped block has them between its
    --- paragraphs: a run that stopped at one left everything under the
    --- first blank line of a `try:` body reading as untouched.
    local function gap(row)
      return not touching[row] and row >= 1 and not line_text(row - 1):match("%S")
    end

    for new_row, cols in pairs(shifted) do
      -- The run this row is in, and whether either end of it is against
      -- a hunk. Walked per row rather than grouped up front: the runs
      -- are short and there are at most a handful of them.
      local first = new_row
      while shifted[first - 1] or gap(first - 1) do
        first = first - 1
      end
      -- Two selections compared (`region.lua`) have no wrapper to look
      -- for: the reader picked both ends, so a run moved right is the
      -- answer to the question asked, not a reformat to keep out of the
      -- way of one.
      if touching[first - 1] or opts.indent_anywhere then
        mark(new_row - 1, cols.from, {
          end_col = cols.to,
          hl_group = "UatisAdd",
          priority = 100,
        })
      end
    end
  end

  -- A move says so at both ends, and `]c` stops at both: where the
  -- definition was -- one line, not its body in red, since nothing of
  -- it was removed -- and where it is now, above the edit of its old
  -- self that the rewritten answer has already drawn.
  --
  -- Side by side, at the end of the row rather than on a line of its
  -- own: a virtual line in one window and not the other puts every row
  -- below it a row out of step with its partner.
  local function note(row, arrow, text, above)
    if show_old then
      mark(row, 0, {
        virt_lines = { { { arrow .. pad, "UatisMove" }, { text, "UatisMove" } } },
        virt_lines_above = above,
        virt_lines_leftcol = true,
        priority = 100,
      })
    else
      mark(row, 0, {
        virt_text = { { "  " .. arrow .. " " .. text, "UatisMove" } },
        virt_text_pos = "eol",
        priority = 100,
      })
    end
  end
  for _, mv in ipairs(result.moves or {}) do
    local what = mv.name and (mv.name .. " ") or ""
    -- How much it changed is known where the two copies were compared,
    -- which for a move out of this file is the other file's view.
    local changes = mv.changes and (mv.changes == 0 and " · unchanged"
      or (mv.changes == 1 and " · 1 change" or (" · " .. mv.changes .. " changes"))) or ""
    local below = mv.at ~= nil and mv.at > line_count
    local at = mv.at and math.max(math.min(mv.at, line_count), 1)
    if mv.kind == "in" then
      note(mv.new.first - 1, "↤",
        ("%smoved from %s:%d%s"):format(what, mv.from.path, mv.from.first, changes), true)
      table.insert(anchors, mv.new.first)
    elseif mv.kind == "out" then
      note(at - 1, "↦", ("%smoved to %s:%d%s"):format(what, mv.to.path, mv.to.first, changes),
        not below)
      table.insert(anchors, at)
    else
      -- Each end points at the other.
      local down = mv.new.first >= mv.at
      note(mv.new.first - 1, down and "⇡" or "⇣",
        ("%smoved from line %d%s"):format(what, mv.old.first, changes), true)
      note(at - 1, down and "⇣" or "⇡",
        ("%smoved to line %d%s"):format(what, mv.new.first, changes), not below)
      table.insert(anchors, mv.new.first)
      table.insert(anchors, at)
    end
  end

  -- `]c` stops where there is something to look at.
  --
  -- difftastic reports a multi-line atom -- a docstring, a regex
  -- literal, any long string -- as ONE changed node, so the hunk covers
  -- every row of it while the marks, which know better, sit on the rows
  -- that actually differ. Anchored at the hunk, `]c` put the cursor on
  -- the opening `"""` of a seven-row docstring, with nothing on that
  -- row and the edit three rows below it -- which is the reader being
  -- told to go and find the change themselves, from a key whose whole
  -- job is to take them to it.
  --
  -- So the stop moves to the first row of the hunk carrying a mark. A
  -- hunk with nothing drawn on it anywhere keeps its own row: a pure
  -- deletion is anchored where the before-image hangs, and that row is
  -- the answer even though the change is not ON it.
  for i, at in ipairs(anchors) do
    local last = spanned[at]
    if last then
      for row = at, last do
        local found = vim.api.nvim_buf_get_extmarks(bufnr, M.ns,
          { base + row - 1, 0 }, { base + row - 1, -1 }, { limit = 1 })
        if #found > 0 then
          anchors[i] = row
          break
        end
      end
    end
  end

  table.sort(anchors)
  local uniq = {}
  for _, a in ipairs(anchors) do
    if uniq[#uniq] ~= a then
      table.insert(uniq, a)
    end
  end
  return uniq, del_fine, refit, rowwise
end

return M
