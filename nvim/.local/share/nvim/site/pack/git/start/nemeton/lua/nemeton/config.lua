-- One table, hardcoded, read from here rather than written inline at its
-- use site -- so adding a real config layer later is "make this table
-- overridable" instead of "find every hardcoded string across nine
-- modules".

return {
  -- Which merge requests the list asks for. A reviewer wants the ones
  -- that are open and not yet merged; everything else is history.
  list = {
    per_page = 30,
    -- "opened" | "merged" | "closed" | "all", or a list of the first
    -- three -- { "opened", "merged" }. What a queue *opens* on: `s` in
    -- the window ticks them on and off, for the merged one you are
    -- reading to find out how something came to be done that way.
    state = "opened",
    -- What stands beside the number of an open merge request that has
    -- moved -- a comment, a push, a label -- since you last had its
    -- review open here. Nothing on one you have never opened, nor on
    -- a merged or closed one. `false` for no column at all.
    updated = "●",
    -- Passed to `glab mr list --order`. Recently touched first is the
    -- order a review queue is actually worked in.
    order = "updated_at",
    -- The floating window, as a fraction of the editor.
    width = 0.7,
    height = 0.6,
    -- ...and never more rows of merge requests than this, whatever the
    -- fraction comes to: the rest are scrolled to. A queue is read a
    -- screenful at a time, and the room under it is the pane's.
    rows = 15,

    -- Whether the rows say what CI made of each merge request.
    --
    -- GitLab's merge request list carries no pipeline, so it is asked
    -- for -- in the one GraphQL call that carries `stats` and
    -- `approvals` too, for the whole page of open rows at once.
    ci = true,

    -- Whether the rows say how far each merge request has got through
    -- its approvals.
    --
    -- GitLab's list carries no approvals either; they are in the same
    -- GraphQL call as `ci`. The glyph and the count only -- who has
    -- been in is `<leader>md`, or the pane under the list. The count
    -- is the paid edition's: on the free one there is no number of
    -- approvals required, and a row says only whether anybody has.
    approvals = true,

    -- Whether the rows say how many comments you have written on each
    -- merge request and not sent.
    --
    -- On, and it costs a second call per row: a draft note is yours
    -- and GitLab puts it in no list payload. Worth it, because of
    -- where an unsent comment lives -- on the forge, not in this
    -- editor. It is still there tomorrow, and on a machine you are not
    -- sitting at, and this queue is the only place you would ever be
    -- told about it.
    --
    -- The merge requests you are in (`<leader>mM`) say it too, for the
    -- same call each.
    drafts = true,

    -- How many of the per-row calls above -- `drafts`, the one GraphQL
    -- has nothing for -- are allowed to be in flight at once. Each is a
    -- process that starts, authenticates and opens its own connection:
    -- thirty together are slower end to end than six at a time, and
    -- take the machine down with them while they run.
    concurrency = 6,

    -- Whether the rows say how much each merge request changes.
    --
    -- In the same GraphQL call as `ci` and `approvals`: REST publishes
    -- no line totals anywhere, so the REST way to put "+120 −34" on
    -- thirty rows is to fetch thirty entire diffs. A GitLab whose
    -- GraphQL will not answer leaves the three columns empty by itself.
    stats = true,

    -- Rows of the pane under the list -- the changelog, or the
    -- description, of whichever merge request the cursor is on. At most
    -- this many: the list stays where it is when the pane opens, and
    -- the pane takes the room under it, which on a short screen is less
    -- than this. The list gives up rows of its own first, from the
    -- bottom, so that its top edge -- and the row you were reading --
    -- does not move.
    preview_height = 29,

    -- Whether the merge requests open on a project are written down, so
    -- that the prompt `:Nemeton open` puts up can be typed into before
    -- the forge has answered |nemeton-open|.
    --
    -- That prompt exists because it is faster than opening the queue,
    -- and it completes over a list only the forge has -- so without
    -- this it waited on a subprocess and a round trip before it could
    -- be typed into at all, which is the one thing it was supposed not
    -- to do. What is kept is a number and a title per merge request and
    -- nothing else, and it is replaced by the fetch it is shown
    -- alongside. `false` to write nothing and wait for the forge.
    remember = true,

    -- ...and where. Nil is `$XDG_STATE_HOME/nemeton/merge-requests.json`
    -- -- beside the log and beside what the composer kept, because one
    -- directory per plugin is easier to find and easier to delete than
    -- two.
    remember_path = nil,

    -- Whether an editor started on the branch of a merge request it has
    -- written down as open opens that review by itself, and says so
    -- once it has: the markers are in the gutter by the time you look. Which merge
    -- request comes off the disk alone, so an editor started anywhere
    -- else pays nothing and asks nobody; the review itself is the
    -- forge's answer. Needs `remember`.
    resume = true,

    -- ...and whether that review is drawn at once from what the forge
    -- answered last time, kept on disk per merge request, while it is
    -- asked again: the gutter is full as the editor comes up rather
    -- than a round trip later. What people wrote is then on disk,
    -- 0600, beside `merge-requests.json`; a merge request found merged
    -- or closed has its copy deleted. `false` to wait for the forge.
    cache_review = true,

    -- Whether the list comes up on what the forge listed last time, one
    -- file per repository and states ticked, while it is asked again:
    -- listing is the slowest call there is on a large project, and a
    -- queue that is there to be read on the keypress is read while the
    -- forge thinks. The forge's answer replaces it, the cursor kept on
    -- the merge request it was on. What people wrote is then on disk,
    -- 0600, beside the reviews `cache_review` keeps. `false` to wait.
    cache = true,

    -- ...and the same for the merge requests you are in, across the
    -- forge (`<leader>mM`): that list is a dozen calls, some of them on
    -- the ones before, and its rows and their statuses are up on the
    -- keypress instead, replaced once the forge has said them all again.
    -- `false` to wait.
    cache_involved = true,

    -- ...and the bar down the left of each of them there, which says
    -- which lines are one merge request: its first line, the ones
    -- between, and its last. One cell each; `false` for no bar.
    bar = { "╭", "│", "╰" },
  },

  -- The project's issues, which are kept here whole -- every issue and
  -- every comment on it -- so that a search is over all of them as you
  -- type rather than a round trip a keystroke, and over what was said
  -- under an issue as well as what it says, which the forge's own
  -- search is not |nemeton-issues-cache|.
  issues = {
    -- Whether they are written to disk. On, because the first sync of a
    -- project is a few hundred calls and nobody should pay for it twice.
    -- What is written includes confidential issues this token can read,
    -- in a file only you can read (0600); `false` writes nothing, keeps
    -- them for this editor session only, and syncs again on the next.
    cache = true,

    -- Where. Nil is `$XDG_STATE_HOME/nemeton/issues/`, one file per
    -- project, beside the log and the merge requests the prompt
    -- remembers.
    cache_dir = nil,

    -- How many issues a call of the sync asks for. The comments come
    -- with them, a hundred an issue, and the forge scores that shape at
    -- half its complexity ceiling whatever the page: this is how long
    -- one call takes, not whether it is allowed.
    page = 50,

    -- How many days the cache goes without being compared, comment by
    -- comment, against the forge. An edited comment, a deleted one and
    -- a deleted issue are the three changes nothing reports: the forge
    -- does not move an issue's `updated_at` for them, and they are not
    -- events. So once a week every issue's comment ids and edit times
    -- are asked for -- no bodies, a call a hundred issues -- and what
    -- differs is fetched again. `r` in the list does it now.
    sweep_days = 7,

    -- Whether an issue opens with its comments in the pane beside it.
    -- On, because an issue is mostly its conversation; `c` in the
    -- issue's tab opens and closes the pane either way.
    comments = true,

    -- Where an issue opens when nothing says otherwise -- `<CR>` in
    -- the list, `:Nemeton issue`, a link followed: "tab", a tab of its
    -- own; "split", a split of the window it is opened from with the
    -- comments under it; "vsplit", one beside it. The list has a key
    -- for each as well.
    open = "tab",
  },

  comments = {
    -- What sits in the gutter on a line that carries a thread. Two
    -- glyphs, because "there is a conversation here" and "there is an
    -- unanswered conversation here" are different facts and a reviewer
    -- navigates by the second one.
    --
    -- Nerd Font speech bubbles: filled for a thread still owed an
    -- answer, hollow for one that is settled. Filled and hollow rather
    -- than two different shapes -- the gutter is read at a glance and in
    -- the corner of the eye, where weight carries and detail does not.
    -- Without a Nerd Font these render as a box; "●" and "○" are the
    -- pair to fall back to.
    sign_open = "", -- nf-fa-comment
    sign_resolved = "", -- nf-fa-comment_o

    -- ...and what stands in the gutter beside the *other* lines of the
    -- conversation being read, where it was written over a selection
    -- and is about several. Drawn only while a thread is on the screen
    -- in the pane (|nemeton-pane-window|), and only above the line it
    -- is anchored to -- that one keeps its bubble.
    --
    -- The rail the thread carries down its left in the pane, so the
    -- block out here and the block in there are the same edge; it takes
    -- the colour of the same state. `false` to leave the gutter to the
    -- bubbles alone.
    sign_span = "▎",

    -- ...and the ground under those same lines, as a share of
    -- `ground`.
    --
    -- What the gutter alone could not say. Every line carrying a thread
    -- has a bubble on it, and they are all the same bubble: with three
    -- conversations in a file, nothing on the code says which of them
    -- is the one in the pane. The rail above says where a block starts
    -- -- but only where there is a block, and a comment on one line has
    -- no lines above it to put a rail on. On the anchor line itself the
    -- bubble is drawn instead, since a sign column one cell wide draws
    -- the higher priority alone.
    --
    -- So a band, on the whole of the code the conversation is about.
    -- It is the same ground the conversation itself is drawn on next
    -- door, which is what makes the two one block read in two windows
    -- -- and it says it whatever the sign column is set to, and on a
    -- thread about a single line as well.
    --
    -- A share rather than a number, because it is the same colour at a
    -- different strength -- and *stronger* than the ground next door
    -- rather than weaker, which is the way round it took a while to
    -- see. The band in the pane is under prose, on a window that is
    -- nothing but this conversation, and it has only to say "these
    -- lines belong together". This one is a needle: it is somewhere in
    -- a screenful of code that all looks like code, and the question it
    -- answers -- "which line is this about?" -- is asked by a reader
    -- who is looking for it. A share of a twentieth of the way off the
    -- page is a band nobody finds. `false` for no band, and the gutter
    -- alone.
    reading_ground = 2,

    -- ...and what stands on the anchor line itself while the thread is
    -- being read, in place of its bubble.
    --
    -- The band and the rail say which lines; this says which line,
    -- and says it in the one cell on the screen a reader looking for
    -- "where is this comment" looks first. A bubble there said only
    -- that a conversation exists, which every other bubble in the file
    -- says too, and the band under it is the same lift the cursor line
    -- has. Over the bubble in priority, so a one-cell sign column
    -- draws this one; `false` keeps the bubble. "▸" without a Nerd
    -- Font.
    sign_reading = "", -- nf-fa-caret_right

    -- ...and whether the line numbers of those same lines take the
    -- thread's colour, where 'number' is on. A number is what a line
    -- is found by, and one in the colour of the conversation is found
    -- from across the screen. `false` for the numbers as they were.
    reading_number = true,

    -- ...and a comment you have written and not sent yet. A pencil
    -- rather than a third bubble: an unsent comment is not a state of
    -- the conversation, it is a state of you. "✎" without a Nerd Font.
    sign_draft = "", -- nf-fa-pencil

    -- Whether a line with a thread also gets its first line of text at
    -- the end of the line. Off by default: the gutter says where to
    -- look, and the eye should not have to read a truncated sentence to
    -- decide whether to open it. Ignored while the conversations are
    -- expanded, where the note it summarises is the next line down.
    virt_text = false,

    -- Which side of the code the pane the conversations are read in
    -- opens on: "right" or "bottom".
    --
    -- Every thread in the file, one at a time, in a window of its own.
    -- The code keeps its shape and the prose gets a width to be set at;
    -- what that costs is the anchoring, which the pane buys back by
    -- naming the line each conversation is on and by moving with you.
    -- The gutter says which lines carry one.
    expand = "right",

    -- The `User` autocommand that means "the review has moved on to
    -- another file", and closes the pane.
    --
    -- The pane is the conversations of the file beside it, and when
    -- that file is the next one in the change, the conversation it was
    -- reading is about code no longer on the screen. But the file
    -- changing is not that: a jump to a definition in the next file
    -- over and `<C-o>` back is reading the comment, one step longer,
    -- and from in here the two look the same. What tells them apart
    -- is whatever draws the diff and walks its files -- `]f`, `]c`
    -- off the last hunk -- so that plugin says so, with a `User` event
    -- named here, and this one listens. Neither needs the other
    -- installed. uatis fires "UatisFile"; nothing by default, and the
    -- pane then closes only on `q`, `<leader>mx`, or the window going.
    file_walk = false,

    -- ...and which window that pane is a split of.
    --
    -- "window" splits the one the code is in, so the pane arrives
    -- beside that window and the rest of the screen keeps the layout
    -- the reviewer built. "editor" puts it against the edge of the
    -- whole editor -- full height down the right, full width along the
    -- bottom -- which is where the quickfix window already opens and
    -- where a reader of one file at a time wants it. "auto" is
    -- "window" when the code is a file of the review and "editor" when
    -- it is not -- a pane is not wedged beside a file it says nothing
    -- about.
    expand_anchor = "auto",

    -- How big the pane opens: columns for one on the right, rows for
    -- one along the bottom. Only where it starts -- it is an ordinary
    -- window afterwards, resized like any other.
    pane_width = 60,
    pane_height = 15,

    -- Whether the head of a note also carries the commit it was
    -- written against -- eight digits, after the date.
    --
    -- The other half of "when". A review comment is about code at a
    -- moment, and "27 Aug" says which afternoon while this says which
    -- push: an answer written before the fix was pushed and one written
    -- after it read the same otherwise. `git show` on it says what the
    -- file said then.
    --
    -- The push that was current when the note was written, out of the
    -- merge request's versions, which is one more call per refresh:
    -- the note's own position is no record of it, since GitLab moves
    -- a position forward on every push it can trace the line through.
    -- Comments on a line only; one on the merge request as a whole was
    -- written against no commit and gets none.
    head_commit = true,

    -- What a thread says where a push has changed the code it is about
    -- since it was written -- GitLab's "changed this line in version 3
    -- of the diff" -- as a line in the thread at the moment it
    -- happened, with the commit of that push to `<C-]>` and `K` on.
    -- The glyph it opens with; false says nothing.
    changed = "↻",

    -- What a thread says where an issue was filed to follow it up --
    -- GitLab's "created #12 to continue this discussion" -- as a line
    -- in the thread at the moment it happened, the issue to `<C-]>` and
    -- `K` on; a tick instead where filing it resolved the thread. The
    -- glyph it opens with; false says nothing.
    followed = "↗",

    -- Whether a `:name:` in a comment is drawn as the emoji GitLab
    -- would have drawn -- `:tada:` as the picture rather than as seven
    -- characters and two colons.
    --
    -- Drawn only: what is sent when a comment is written or rewritten
    -- is the text its author typed, colons and all, because that is
    -- what the forge renders and what the next person to edit it has to
    -- see. A suggestion is left alone too -- it is code, and code that
    -- says `:tada:` says `:tada:`.
    --
    -- `nemeton.emoji` holds the names it knows, which is what a review
    -- is written with rather than the whole of gemoji; one it does not
    -- know is left as it was typed.
    emoji = true,

    -- Whether what a comment points at is drawn in a colour of its own:
    -- `@somebody`, the commit a note blames, and the issue (`#12`) or
    -- merge request (`!7`) it points at, on this project or with a
    -- project in front (`group/proj#12`).
    --
    -- They are the things in a comment that are not prose but a
    -- reference to something outside it -- a person to be asked, a
    -- commit to go and read, a page on the forge -- and all are found
    -- by scanning rather than by reading the sentence they are in.
    -- `NemetonMention` and `NemetonCommit` are the colours, blue by
    -- default; an issue and a merge request are drawn as the link
    -- they are, in `NemetonLink`, and a label the project has,
    -- `~bug`, as a chip in its own colour.
    --
    -- In a settled thread as well as an open one. The rest of one is
    -- dimmed, because it is history; the commit it names is not history
    -- and is exactly what somebody reading a resolved argument came for.
    --
    -- Also what `follow` below has to work with: a reference nobody
    -- marked is a reference `<C-]>` cannot find.
    references = true,

    -- Whether resolving a thread walks on to the next one owed an
    -- answer, as `]r` would.
    --
    -- Resolving is the end of reading a thread, and the next thing
    -- owed an answer is where the key in the hand was about to go
    -- anyway; the pane follows, as it follows `]r`. Not while another
    -- thread on the same line is still open: that is in the pane being
    -- read, and the cursor goes to it. Reopening is the start of
    -- reading one and stays put. `false` stays put either way.
    resolve_next = true,

    -- Whether a markdown link is drawn as the words it was given rather
    -- than as the brackets it was typed in.
    --
    -- `[the failing job](https://…/-/jobs/1234)` is four words and a
    -- hundred characters of where they point, and the hundred are the
    -- part that wraps a two-line comment across five. Drawn as "the
    -- failing job", in `NemetonLink`, the sentence is the sentence its
    -- author wrote -- and where it goes is not lost: `<C-]>` on it
    -- follows it, which is what the underlining on a page is for.
    --
    -- A picture -- `![alt](src)` -- is drawn as its alt text for the
    -- same reason and one more: a terminal has nowhere to put a
    -- picture, and the alt text is the sentence its author wrote for
    -- exactly this case.
    --
    -- Only how it is drawn. Rewriting a comment sends back the text its
    -- author wrote, brackets and URLs and all.
    links = true,

    -- Whether the weight a comment was written with is drawn as
    -- weight: `**must**` in bold, `*maybe*` in italic, `~~was~~` struck
    -- through, and `` `a_b` `` in the colour of code without the
    -- backticks that made it code.
    --
    -- These are the marks a reviewer reaches for to say which word of a
    -- sentence carries it, and read as the asterisks they were typed
    -- with they say it about the punctuation instead. Drawn, the
    -- emphasis is where its author put it and the sentence is four
    -- characters shorter.
    --
    -- A code span is drawn first and nothing inside one is read as
    -- markup: `` `a_b` `` is an identifier, and a URL inside backticks
    -- is a string somebody quoted rather than a page to go to.
    --
    -- `NemetonBold`, `NemetonItalic`, `NemetonStrike` and `NemetonCode`
    -- are the groups. The first three carry no colour of their own --
    -- a bold word in a settled thread is dim and bold, and a bold link
    -- is still a link.
    --
    -- Only how it is drawn. Rewriting a comment sends back the text its
    -- author typed, asterisks and all.
    styles = true,

    -- Whether `## why` is drawn as "why", in the colour a name is drawn
    -- in, rather than as the hashes it was typed with.
    --
    -- There is no larger type in a terminal, so a heading here is a
    -- colour and a line of its own -- which is what says "heading"
    -- everywhere else in this plugin. The hashes said the same thing in
    -- a notation, and a notation is what a rendered comment is not.
    --
    -- The level is a weight rather than a size, for the same reason:
    -- `NemetonHeading1` down to `NemetonHeading6`, underlined and bold
    -- at the top, quiet and italic at the bottom, so that a comment
    -- with two levels of heading in it reads as two levels.
    headings = true,

    -- Whether a pipe table is drawn as a table: ruled, with the columns
    -- lined up and the alignments its delimiter row asked for.
    --
    -- Markdown's table is a table only in the sense that the columns
    -- are named -- the cells line up in the source when its author
    -- lined them up by hand, and what is read here is somebody else's
    -- hand. Ruled, the columns line up because they are columns, which
    -- is the whole reason the author reached for a table.
    --
    -- Too wide for the window, the columns give up room from the widest
    -- first and a cell that still does not fit is cut with an ellipsis:
    -- a ruled table cannot wrap, because a rule that wraps is two
    -- rules.
    tables = true,

    -- Whether a formula is drawn as the characters it would be printed
    -- with: `$$…$$` and a ```math fence as a block, `$…$` and $`…`$ in
    -- a sentence, all in `NemetonMath`. A substitution, not a
    -- typesetter: `\alpha \le x^2` is `α ≤ x²` and a fraction is
    -- `a/b` on one line, and a command it does not know is left as it
    -- was written. `false` leaves the TeX.
    math = true,

    -- What a list item is drawn with in place of the `-`, `*` or `+` it
    -- was typed with, one per level of nesting and round again past
    -- the last: the disc, the circle and the square the page draws.
    -- An item that wraps hangs under its own words rather than under
    -- the bullet, and a numbered list is numbered the way the page
    -- numbers it -- on from its first number, whatever the rest say,
    -- since `1.` on every line is how most people write one. `false`
    -- leaves the lists as they were typed.
    bullets = { "•", "◦", "▪" },
    -- ...and a task's box, open and done, for `- [ ]` and `- [x]`.
    -- Text-presentation codepoints, for the reason `ci`'s are: U+2611,
    -- the ticked box, is in Unicode's emoji set and comes out of an
    -- emoji font in that font's colours and two cells wide.
    tasks = { "☐", "✓" },

    -- What stands down the side of a citation -- the lines a note
    -- starts with `>` -- in place of the `>` on each of them.
    --
    -- A citation is the one part of a note that is not its author
    -- speaking: the sentence they are answering, pasted in front of
    -- the answer. The page sets it off with a bar and greys it, and so
    -- does this, in `NemetonCitation`; what was quoted is read as
    -- markdown too, so a heading in it is a heading and `> > so` is a
    -- citation inside one. U+258E, the rail's own glyph, since it is
    -- the same idea one step in; "│ " without it, and `false` to leave
    -- the `>`s as they were typed.
    citation = "▎ ",

    -- Whether a suggestion is drawn in a box instead of behind the
    -- fence GitLab wrote it with.
    --
    -- ```suggestion:-1+0 is not something anybody wrote to be read: it
    -- is markup the forge invented so a button on the page can apply
    -- the block. What it did do was say where the code started and
    -- stopped, and the box says that better -- the two halves of the
    -- diff are two bands, and a band with a ragged right edge in the
    -- middle of a paragraph is a stain rather than a block.
    --
    -- `false` draws the fence lines again, and the halves under them.
    suggest_box = true,

    -- Whether the reactions on a note are drawn under it, and whether
    -- they are fetched at all.
    --
    -- A row of pictures with a count beside each -- what the page a
    -- comment was written on shows, and the half of a review that is
    -- said without saying anything: three thumbs on a suggestion is
    -- the argument being over, and nobody writes "agreed" three times.
    -- Yours are drawn in a colour of their own, because the key that
    -- adds one takes it back.
    --
    -- The names of the people who gave them are not drawn. That is a
    -- hover on the web page and a line of usernames in here, and a
    -- review is read for what people wrote.
    --
    -- `false` is a lighter GraphQL call on every refresh: the whole of
    -- this is one request beside the discussions -- the approvals ride
    -- in it too -- and none of it is needed to read or write a comment.
    -- See `glab.review_facts`, which
    -- fails quietly for the same reason -- an instance too old for the
    -- field, or a token without `read_api`, is a review drawn without
    -- pictures rather than an error after every post.
    reactions = true,

    -- ...and whether the cursor resting on one says who gave it, in a
    -- float the next move takes away. The names are not drawn under
    -- the note -- that is a hover on the web page, and this is the
    -- hover here. Resting is `CursorHold`, which is 'updatetime':
    -- four seconds as Neovim ships and a few hundred milliseconds in
    -- most configs. `false` leaves the key (`K` in the windows that
    -- draw a conversation), which asks the same thing on purpose.
    hover = true,

    -- ...and which of them the key offers, in the order it offers
    -- them.
    --
    -- A short list on purpose, and the same argument as the emoji
    -- names themselves: gemoji is eighteen hundred pictures and a
    -- review is written with a dozen. A picker of eighteen hundred is
    -- a picker nobody reaches the end of, and the reaction you want is
    -- one of the first four every time.
    --
    -- Anything already on the note is offered too, whatever this says,
    -- so a reaction somebody else gave from the web page is one you
    -- can join or -- if it is yours -- take back.
    reaction_names = {
      "thumbsup",
      "heart",
      "thumbsdown",
      "tada",
      "rocket",
      "eyes",
      "thinking",
      "confused",
      "clap",
      "white_check_mark",
    },

    -- What `<C-]>` does with the thing under the cursor, in the windows
    -- that draw a conversation.
    --
    -- One entry per kind of reference. `false` is nothing at all. A
    -- function is yours, and is called with two arguments: what is
    -- written, and where it points.
    --
    --   mention  ("alice", "https://gitlab.example.com/alice")
    --   commit   ("a1b2c3d4", "https://…/-/commit/a1b2c3d4")
    --   issue    ("#12", "https://…/-/issues/12")
    --   mr       ("!7", "https://…/-/merge_requests/7")
    --   thread   ("1234", "https://…/-/merge_requests/7#note_1234")
    --   path     ("the failing job", "https://…/-/jobs/1234")
    --   url      ("the docs", "https://example.com/docs")
    --
    -- The text is the useful half for a commit -- `:Git show a1b2c3d4`,
    -- a diff view, a terminal -- and the URL is the useful half for a
    -- link. Both are handed over either way, and the second is nil
    -- where this plugin cannot work out a page: a mention read with no
    -- merge request open has no forge to be a user of. A `thread` gets
    -- a third argument as well: the thread itself, where the comment it
    -- names is one this review has open, and nil where it is not; a
    -- `url` or `path` gets a fourth: the file of this repository the
    -- link names, `{ path, line, last }`, and nil for anything else.
    -- A `commit` is fetched before your function is called, where the
    -- clone has not got it -- a commit of a branch you have not pulled
    -- -- and is handed over as the whole sha.
    --
    -- `true` is the built-in, which is the quietest thing that is still
    -- an answer: `User alice`, `commit a1b2c3d4`, `issue #12`, and a
    -- link put on the clipboard. Nothing is opened and no window moves -- a key that
    -- took the editor somewhere would be a key pressed once by accident
    -- and then never again -- and what the reader usually wanted is the
    -- string anyway: the sha to `git show`, the name to ask around
    -- about, the URL to send to somebody.
    --
    -- `thread` is the exception, and it is the one kind where going
    -- there *is* the quiet answer: the destination is a conversation in
    -- the review already open, in this editor, and the reader who
    -- pressed the key on "see !7 (comment 1234)" asked to be shown it.
    -- A comment on another merge request has nowhere to go and falls
    -- back to the clipboard, with the reason said out loud. A link to
    -- a file of this repository is the other, for the same reason: the
    -- forge's `…/-/blob/<ref>/src/app.lua#L12` names a file on the
    -- disk, and `true` opens it on the line. A file the checkout has
    -- not got is a page, and is copied like one. And an issue of this
    -- project -- `#12`, `group/proj#12`, or a link to its page -- is a
    -- tab this editor opens, so `true` opens it there; one of another
    -- project is copied. `issue = false` leaves a link to one to `url`.
    --
    -- `url` and `path` are the two halves of what was one `link`: a
    -- page anywhere, and a page on this forge written as the path to
    -- one. Both quiet by default, and apart so that they need not be --
    -- `path = function(_, href) vim.ui.open(href) end` opens the job
    -- and the issue in a browser and leaves somebody's blog post on the
    -- clipboard. A config that still says `link` is read as both.
    follow = {
      mention = true,
      commit = true,
      issue = true,
      -- One of this project read in a float, with the review of it a
      -- key away; `mr = function(text) require("nemeton").open(
      -- text:match("%d+$")) end` goes straight to the review instead.
      mr = true,
      thread = true,
      url = true,
      path = true,
      -- What CI made of the merge request: the jobs window for the
      -- review open, and for any other its page, copied as a link is.
      pipeline = true,
    },

    -- Which file and which revision a buffer is showing the OLD side
    -- of, for a buffer this plugin did not open: a function taking a
    -- buffer number and returning `{ path = ..., sha = ... }`, or nil
    -- for an ordinary buffer.
    --
    -- Not needed for a view that tells common.nvim's `source` what its
    -- buffers show, as uatis does: that is asked first.
    --
    -- What it is for: a line the change deleted is in no buffer of the
    -- branch, so the only place to put a cursor on one is a buffer
    -- holding the file as it was. This plugin does not draw that
    -- buffer -- reviewing in the file you are editing is its whole
    -- shape -- so it takes one from whoever did.
    --
    -- Which is also why this is a function of yours rather than a list
    -- of plugin names: your diff view need not have heard of nemeton,
    -- nemeton need not have heard of it, and the two are introduced
    -- here, in your config, which is the only place that knows you run
    -- both.
    --
    --   old_side = function(bufnr)
    --     local view = require("uatis.oldside").view_for(bufnr)
    --     if view then
    --       return { path = view.old_path or view.relpath, sha = view.rev }
    --     end
    --   end,
    --
    -- Asked when a key is pressed rather than watched for, so nothing
    -- has to fire an event or set anything up in advance, and nothing
    -- goes stale when the view redraws.
    --
    -- Unset, two things still answer: `b:nemeton_old`, the same table
    -- put on the buffer by whatever made it, and the buffer's own name
    -- -- `<scheme>://…/<sha>/<path>`, which is how fugitive, diffview
    -- and gitsigns all name one, and which therefore works with no
    -- config at all. The `sha` has to be what the merge request is
    -- measured against either way |nemeton-old-side|.
    old_side = nil,

    -- Whether resolved threads are drawn at all. They are still fetched
    -- either way -- toggling this is a redraw, not a refetch.
    show_resolved = true,

    -- Whether `]r` and `[r` stop at a resolved thread as well. Off: the
    -- walk is "what is left", and a settled conversation is history.
    -- This is only where an editor session starts -- `f` in the pane
    -- changes it, and the pane's header says which way it is.
    walk_resolved = false,
    -- ...and at a conversation on the merge request as a whole, before
    -- the code. On: those are what a review is opened with. Where a
    -- session starts too, and changed by the same `f`.
    walk_overall = true,
    -- ...and at a conversation you started that somebody else resolved,
    -- even while resolved ones are stepped over: settled for them, but
    -- an answer you have not read. Changed by the same `f`.
    walk_mine_resolved = true,
    -- ...and only at the conversations you started, whatever the boxes
    -- above let through: the pass that asks what became of your own
    -- comments. Off, and changed by the same `f`.
    walk_started = false,
    -- ...and in which order. "owed": what is waiting on you first -- an
    -- answer to you in a conversation you are in, then the ones you
    -- have not joined, then yours somebody else resolved, then your
    -- unsent ones, then the ones where you spoke last -- and the order
    -- of the files within each. "file": the order of the files, for a
    -- pass that reads the change top to bottom. Changed by the same `f`.
    walk_order = "owed",

    -- Whether a link to a commit is drawn as the commit's short sha.
    --
    -- A permalink is a hundred characters whose only content is the
    -- forty at the end of it, and a comment with two of them in it is
    -- mostly URL. On, `a1b2c3d4` stands where the link was -- what git
    -- would have called the commit anyway, and enough to go to the page
    -- with. Off, a comment is drawn exactly as it was written.
    --
    -- Only how it is drawn: rewriting a comment sends back the text its
    -- author wrote, links and all.
    short_commits = true,

    -- Whether the code in a suggestion is drawn in the colours of the
    -- language it is written in -- under the code, in the peek float,
    -- in the every-thread window, and in the composer while it is being
    -- written.
    --
    -- On, and it costs a treesitter parse of the suggested lines, once
    -- per block and cached. Off, a suggestion is what it was: green for
    -- the lines it would add and red for the ones it would replace,
    -- which says what the block is and nothing about what it says. The
    -- `+` and the `-` keep those two colours either way.
    --
    -- Nothing to install: it uses the parser you already have for the
    -- language, and a file whose language has none is drawn plainly.
    syntax = true,

    -- The left rail drawn down a thread, in place of a box around it.
    -- A box has to close, a closing rule has to know how wide the
    -- window is, and the same thread is drawn into the buffer, the peek
    -- float and the overall-notes window at three different widths.
    -- U+258E; "│" is the fallback for a font without it.
    rail = "▎",

    -- What a reply is indented by, in front of the rail's own space.
    -- A thread on a busy line is a conversation among conversations:
    -- without this, the second thread's opening note and the first
    -- thread's third reply are the same shape, and the only way to tell
    -- an answer from a new argument is to read both. Set it to "" to
    -- have every note start in the same column again.
    reply_indent = "  ",

    -- ...and what stands in that indent on the line a reply opens with.
    -- Indentation alone is a weak signal: it is two spaces, it is the
    -- same two spaces a wrapped line gets, and on a narrow float it is
    -- gone. The mark says outright that this note answers the one
    -- above. U+21B3; make it the same display width as `reply_indent`,
    -- or the author of a reply stops lining up with what they said.
    reply_mark = "↳ ",

    -- How far the ground under an expanded conversation stands off the
    -- page: 0 is the file's own background, 1 is the colour its text is
    -- drawn in. Lighter in a dark colourscheme, darker in a light one,
    -- and either way the same background rather than a colour from
    -- somewhere else.
    --
    -- Enough of it to win an argument it is in the middle of: a
    -- conversation is not the only thing painting backgrounds on these
    -- lines -- a diff plugin puts red and green ones on the code above
    -- and below -- and a ground a whisper away from the file's own
    -- reads as one more band of that. A settled conversation gets half
    -- as much, so that an argument still going on stands off the page
    -- and one that is over sinks back towards it. `false` for no band
    -- at all, where the rail and the dimming carry it alone.
    --
    -- The whole of how far off the page it goes: the band is then
    -- leant towards the colour of an open thread, and put back at the
    -- lightness this number asked for. What is written on it -- the
    -- date, the file, every count in the plugin, all in the comment
    -- colour -- is read against it, and a band lifted by something
    -- other than this is a band nobody agreed to.
    ground = 0.05,

    -- Whether the head of each note gets a band of its own as well.
    --
    -- Backgrounds are the one signal in these windows that cannot be
    -- stacked -- a thread with an answer and a suggestion in it already
    -- carries the block's ground, the answer's, the code it was written
    -- against and both halves of the diff -- so this one earns its
    -- place by being the quietest of them: `heading` is a sixth of the
    -- way into a colour, which is a heading you find without reading
    -- and not a bar across the note. `false` where the block's ground
    -- and the author's own colour are enough.
    head_band = true,

    -- How far the ground under an *answer* stands off the page, as a
    -- multiple of `ground` above.
    --
    -- Above 1 and a reply is a step further off than the note it
    -- answers; 1 leaves it flush, which is where the indent and the
    -- arrow are the whole of what says so -- and both of them are two
    -- characters at the head of a line, which is where the eye is not
    -- when it has just finished the line above.
    reply_ground = 2.4,

    -- ...and how far the ground under the code a thread is *about*
    -- stands off, on the same scale |nemeton-drift|.
    --
    -- Code drawn on the ground the prose is on, in the colour the
    -- prose is in, is told from the comment under it by being indented
    -- like code -- and two lines of context over a one-line comment
    -- read as three lines of somebody writing oddly. A band says "this
    -- is the file" before a word of it is read. Further off than an
    -- answer, because the two are never side by side and the quotation
    -- is the one thing in the block that is not prose. `false` for the
    -- conversation's own ground under it, where what has become of
    -- each line is the only band the block carries.
    quote_ground = 3,

    -- Whether each line of that quotation carries its line number, in
    -- a column of its own inside the band.
    --
    -- The quotation is read to find the code out on the file, and a
    -- number is what a file is found by -- `:20`, or the eye running
    -- down the gutter. A line the branch has removed is under no
    -- number and gets none. `false` for the code alone.
    quote_numbers = true,

    -- ...and what is ruled under it, between the file and the first
    -- word said about it. The band says "this is the file"; the rule
    -- says where the file stops. `false` for the two bands to meet.
    quote_rule = "─",

    -- ...and what marks the lines the thread was written over, inside
    -- the band where the context above them has a space: the context
    -- is there to be read past, and the lines are the ones the comment
    -- is about. In the colour the gutter marks them with out on the
    -- code (`sign_span`). One cell wide; `false` for no mark.
    quote_span = "▎",

    -- What the comments window rules between two threads, with where
    -- the one under it sits written into the rule -- `src/app.lua:3`,
    -- or "on the merge request". Each thread is drawn whole in there,
    -- answers and quoted code, and the rule is where one conversation
    -- stops and the next starts. `false` for the place alone.
    thread_rule = "─",

    -- Which colour the ground under a conversation leans towards.
    accent = "Normal",

    -- ...and which colour a *resolved* one leans towards instead, and
    -- how far, on the 0-to-1 scale. Its own colour rather than the
    -- accent's, because "this is over" is the one thing about a thread
    -- read off a column of them before a word of any: green, at the
    -- lightness the ground already had, so what is written on it reads
    -- the same. `nil` for the accent's lean, `false` for none.
    settled_accent = "NemetonResolved",
    settled_lean = 0.5,

    -- ...and which colour that band leans towards, which need not be
    -- the one the ground under it leans towards -- and is not.
    --
    -- `true`: the colour of the thread the head belongs to, an open
    -- thread's or a resolved one's. It is the one place in the block
    -- where saying so is nearly free -- the head is one line of the
    -- several a note takes, and it is the line naming who is talking,
    -- which is the line you are on when you want to know whether the
    -- argument is over. The ground under it stays the calmer colour the
    -- whole conversation is on.
    --
    -- The other two answers are `accent`'s: `false` for no lean, where
    -- lightness alone tells the head from the body -- and lightness is
    -- the one direction that costs whatever is written on the band --
    -- or the name of a group to borrow from. Only drawn at all where
    -- `head_band` is on.
    heading_accent = "DiagnosticHint",

    -- ...and how far it leans, on the same 0-to-1 scale. Nothing to
    -- lean into without a colour, where a heading is a step up in
    -- lightness instead.
    --
    -- A sixteenth of the way, because of what it is leaning into: the
    -- colour of an open thread is a diagnostic colour, which is a
    -- colour chosen to be seen from across the room. Far enough into
    -- one and the head of every note is a bar rather than a shade of
    -- the conversation under it -- and the head carries the quietest
    -- group in the plugin, the date, in the comment colour, which has
    -- to stay readable against whatever this makes. Enough to find
    -- without reading, and no more. 0 for a heading told apart by
    -- lightness alone.
    heading = 0.2,

    -- The widest a line of a comment is drawn, in columns.
    --
    -- Wrapping happens whatever this is set to -- a conversation is
    -- drawn as virtual lines, and virtual lines cannot be scrolled
    -- sideways, so a line past the edge of the window is a line that
    -- cannot be read at all. This is the *other* limit: prose set
    -- across the whole of a wide editor is prose the eye loses its
    -- place in on the way back to the next line. `false` to wrap to
    -- the window and nothing narrower.
    wrap = 80,

    -- Whether the pane (|nemeton-pane-window|) wraps at all.
    --
    -- The floats have to: they are drawn over the code and there is
    -- nowhere for a long line to go. The pane is a real window with a
    -- real buffer, so a line too long for it can be scrolled to like
    -- any other -- and off, a comment keeps the shape it was written
    -- in. That is worth more than it sounds: a fenced block, a ruled
    -- table and the two halves of a suggestion are all things whose
    -- meaning is in their columns, and none of them survive being
    -- folded at the edge of a sixty-column pane.
    --
    -- Off by default for the other half of it as well. A wrapped line
    -- comes back at column zero, outside the rail that runs down the
    -- left of the thread -- so the one part of the block that says
    -- where it starts and stops is missing from exactly the lines that
    -- needed it most. `true` to wrap to the pane's width (and to
    -- `wrap` above, whichever is narrower) and accept that.
    pane_wrap = false,

    -- How many lines above the ones a thread is anchored to are quoted
    -- with it.
    --
    -- A comment on one line is a comment about a line that had
    -- something before it: the call the argument is passed to, the
    -- `if` the branch belongs to, the name of the function all of it
    -- is inside. Quoted on its own, that line is a string with no
    -- sentence around it -- and the window where this matters most is
    -- the one read with no file open at all, where there is nothing
    -- else to look at. Two is enough to say where you are without
    -- turning a two-line comment into a page of code. 0 for the
    -- anchored lines and nothing else.
    context = 2,

    -- What the head of a comment says while it is on its way to the
    -- forge |nemeton-sending|.
    --
    -- Posting is a keypress and then a round trip, and half a second of
    -- nothing is long enough to wonder whether the key worked. So the
    -- comment is drawn where it is going straight away and this is what
    -- says it is not there yet -- gone the moment the forge answers and
    -- the refresh brings back the real one. A word rather than a glyph:
    -- it is on the screen for a second, and a spinner nobody has time
    -- to identify says less than the thing it stands for. `false` to
    -- draw the comment with nothing to mark it.
    sending = "sending…",

    -- Height cap on the peek float, in lines.
    peek_height = 20,
  },

  -- What a pipeline or a job's state is drawn as. One glyph per state,
  -- and the several GitLab words that mean the same thing share one:
  -- there are four spellings of "it has not started yet".
  --
  -- Text-presentation codepoints, on purpose. U+2714 HEAVY CHECK MARK
  -- -- which the tick used to be -- is in Unicode's emoji set, and a
  -- terminal with an emoji font will draw it from there: a picture, in
  -- that font's own colour, in place of a tick in the green this plugin
  -- asked for. U+2713 is the same shape with no emoji in it. Same for
  -- the cross (U+2717, not U+2716) and the triangle (U+25B8, not
  -- U+25B6). Nerd Font icons go here just as well.
  ci = {
    passed = "✓",
    failed = "✗",
    running = "◐",
    waiting = "◌",
    manual = "▸",
    canceled = "⊘",
    skipped = "⊙",
    -- A status this plugin has never heard of: drawn, with GitLab's own
    -- word beside it, rather than left out.
    unknown = "•",
  },

  -- A job's log, drawn in the colours it printed. `saturation` scales
  -- how strong they are, hue and lightness kept: 1 is as the runner
  -- asked, 0 is grey. A runner picks its colours for a terminal it
  -- flashes past in, and xterm's red at full strength on every line
  -- of a stack trace is a siren rather than a word; at 0.6 it still
  -- says red. The terminal's own 256 (`notermguicolors`) are not
  -- touched -- the number is all there is to send.
  --
  -- `refresh` is how many seconds apart the log of a job still running
  -- is fetched again, for as long as its tab is the one in front of
  -- you; a log out of sight is not read, and is caught up the moment it
  -- is back. false fetches it only on `R`.
  job_log = {
    saturation = 0.6,
    refresh = 5,
  },

  -- What a choice ticked on and off is drawn with, in the floats that
  -- sort a list or say what a window shows: a box ticked and not, and
  -- one of a group -- "newest first" or "oldest first" -- chosen and
  -- not. Text-presentation codepoints, for the reason `ci`'s are.
  checklist = {
    on = "✓",
    off = "·",
    chosen = "●",
    other = "○",
  },

  -- What turns in the title of the merge request lists and the issue
  -- list while they wait on the forge: the frames, in order, and the
  -- milliseconds each is up for. Unlike `comments.sending` these waits
  -- are seconds, not one -- a first sync of the issues is minutes -- and
  -- the words already in the window say what for; what they cannot say
  -- is that the call has not died. `false` for nothing turning.
  spinner = {
    frames = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" },
    interval = 100,
  },

  compose = {
    -- Rows of the split you write a comment in. Small on purpose: a
    -- review comment is a paragraph, and a window the size of the file
    -- invites an essay.
    height = 10,

    -- Whether closing the composer with something in it keeps it, and
    -- gives it back the next time the same comment is written.
    --
    -- Across restarts, which is the whole point of it: `nvim` gets
    -- restarted between reading a merge request and finishing the
    -- sentence about it more often than anybody would like. What is
    -- remembered is what is in the buffer -- so a composer emptied and
    -- closed is a comment thrown away, and that is how one is thrown
    -- away on purpose.
    --
    -- This is the one thing here that writes what you typed to disk.
    -- It is deleted three ways: when the comment is sent or kept on the
    -- forge, when the composer is closed with nothing in it, and when
    -- it is `remember_days` old. `false` keeps nothing, which is what
    -- this did before there was a setting.
    remember = true,

    -- ...and how long an unfinished one is worth keeping. Anything past
    -- this is something you walked away from a month ago. `false` never
    -- forgets, which is a file that only grows.
    remember_days = 30,

    -- Where they are kept. `nil` is `$XDG_STATE_HOME/nemeton/
    -- composing.json`, beside the log -- state rather than cache,
    -- because losing it loses what somebody wrote.
    remember_path = nil,

    -- Completion for the `@` in front of a name, from the people on
    -- this project. On `<C-x><C-o>` in the composer, and the list is
    -- fetched when the window opens so that the keystroke does not wait
    -- for a forge.
    mentions = true,

    -- Completion for the `#` in front of an issue and the `!` in front
    -- of a merge request, from what is open on this project, most
    -- recently touched first: the number where you know it, and the
    -- title where -- as usual -- you know roughly what it was called.
    -- Fetched when the composer opens, every time, since an issue is
    -- filed more often than a member joins.
    numbers = true,

    -- Completion for the `:name:` of an emoji, from the shortcodes
    -- GitLab draws as pictures. On `<C-x><C-o>` in the composer, like
    -- the names above and through the same one `omnifunc`: which of
    -- them is being typed is the sigil in front of the cursor.
    emoji = true,

    -- ...and the menu on its own, as the `:` is typed. Same footnote as
    -- `mention_menu` below: it needs a Neovim that can hold
    -- `completeopt` for one buffer.
    emoji_menu = true,

    -- ...and the menu on its own, as the `@` is typed.
    --
    -- Needs a Neovim that can hold `completeopt` for one buffer (0.11
    -- and newer): a menu that chooses for you is worse than no menu,
    -- and this plugin will not set a global option to get one. On an
    -- older Neovim the key above still completes.
    mention_menu = true,

    -- ...and as the `#` or the `!` is typed, with the same footnote.
    -- Not on a `#` alone at the start of a line, which is how a
    -- heading starts.
    number_menu = true,
  },

  -- Where "copied" puts a link: the one `<leader>mL` makes, and the
  -- one `<C-]>` falls back to for a reference that is a page somewhere
  -- (`comments.follow`).
  --
  -- Nil is common.yank: the unnamed register, the `+` register where
  -- the editor has a clipboard -- which is where "copied" means what a
  -- reader outside this editor thinks it means -- and the terminal's own
  -- by OSC 52 where it has none (`vim.g.common_yank_osc52 = true` sends
  -- it always: an ssh session whose `+` is a clipboard on the wrong
  -- machine). A function is yours, called with the string.
  clipboard = nil,

  -- What `o` does with the page it is on -- the merge request in the
  -- queue and in the description, a job, a commit. Nil opens it with
  -- `vim.ui.open`, and copies it (through `clipboard` above) where
  -- that has nothing to open it with. `"copy"` always copies: for the
  -- editor at the far end of an ssh session, where a browser opened
  -- is one opened on a desktop nobody is at. A function is yours,
  -- called with the URL.
  browser = nil,

  keys = {
    -- Global, for the one thing you do before there is a session to
    -- have buffer-local keys in.
    global = {
      list = "<leader>ml",
      -- ...and the other way in, for the reviewer who knows which one:
      -- a prompt for the number, completing over what is open by
      -- number and by title. `:Nemeton open` is it typed. Under
      -- `<leader>mo`, which is "open by number" for both things that
      -- have one: `m` a merge request, `i` an issue.
      open = "<leader>mom",
      -- The project's issues, searched as you type. Beside the queue's
      -- key, and global like it: an issue needs no review open.
      issues = "<leader>mi",
      -- An issue by number, or by what it says: the prompt completes
      -- with the list's own search.
      issue = "<leader>moi",
      -- Your to-do list on the forge: reviews asked of you, comments
      -- that name you, pipelines of yours that broke -- across every
      -- project, so it needs no review open and no repository either.
      todos = "<leader>mt",
      -- The open merge requests you are in, across every project:
      -- assigned to you, a review asked of you, a comment that named
      -- you, or one you wrote. Capital, beside the queue's `<leader>ml`
      -- that is this project's.
      involved = "<leader>mM",
      -- A permalink to the line, or to the selection, on the clipboard:
      -- what you paste into a comment to point at code the comment is
      -- not on, or into a chat window to point at code at all. Global
      -- rather than a review key, because the page it links to is the
      -- project's and not a merge request's: with none open the
      -- project is asked of the forge and the revision is HEAD. Under
      -- the same prefix as the review keys all the same, since it is
      -- a link to the forge and not to git.
      link = "<leader>mL",
      -- The commits that have touched the file you are reading, and
      -- what each did to it -- `git log --follow -p`, in a window.
      -- Global for the reason the link is: it is a question about the
      -- file and not about a merge request, and it is asked of the
      -- checkout rather than of the forge. Unbound, because it is
      -- asked once per file at most; `:Nemeton history` is it typed.
      history = false,
    },
    -- The review keys, bound while a merge request is open and taken
    -- away again when it is closed.
    --
    -- Everywhere, not only on the files of the repository: `]r` means
    -- "the next thing owed an answer", and that is a question asked as
    -- often from the quickfix list, the terminal the tests ran in or a
    -- file of another project as from the code itself. The ones that
    -- are about the line under the cursor are out there too, and say so
    -- when there is no line to be about.
    --
    -- What is bound by default is what acts on the line under the
    -- cursor. Everything else a review needs is a window, and the
    -- window it is in is `description` -- which is why that is the only
    -- one of these that opens one.
    session = {
      expand = "<leader>mx", -- the conversations themselves, in the pane
      peek = "<leader>mp", -- the thread under the cursor, in a float
      comment = "<leader>ma", -- a new thread on this line
      suggest = "<leader>ms", -- visual mode: suggest a change to these lines
      description = "<leader>md", -- the merge request itself, in a float
      -- On a key rather than one letter further in, unlike the rest of
      -- the verbs below: ending a review is not something you go to a
      -- window to do, and a mode you cannot leave from where you are
      -- standing is a mode you leave by restarting the editor.
      close = "<leader>mq", -- put the review away: markers, keys and all
      -- Not `]m`: that is the method motion Neovim's own ftplugins
      -- give Python and Ruby, and taking it while a review is on is a
      -- review that cannot get round the code it is about. Nor `]t`,
      -- which Neovim has bound to the tag list since 0.11.
      next = "]r",
      prev = "[r",

      -- The rest are here, unbound, because a review is a dozen keys
      -- under one prefix and a dozen keys under one prefix is a menu
      -- nobody has learnt. Each of these is either a key on the merge
      -- request's own window -- `<leader>md`, and then one letter --
      -- or a `:Nemeton` verb typed once in a review, which is about as
      -- often as any of them is wanted. Give one a string to have it on
      -- a key as well; nothing else has to change.
      notes = false, -- `t` on <leader>md -- every thread, whole
      approve = false, -- `x` there -- approve it, or take it back
      jobs = false, -- `p` there -- what CI did, job by job
      publish = false, -- `s` there -- send every comment kept unsent
      threads = false, -- :Nemeton threads -- every thread, as a quickfix list
      toggle = false, -- :Nemeton comments -- the markers on and off
      link = false, -- moved to `keys.global.link`: it needs no review open

      -- ...and the five verbs that act on a conversation that is
      -- already there, which are `r`, `x`, `I`, `e` and `d` in the pane
      -- (|nemeton-pane-window|).
      --
      -- Out here they were four keys that each asked a question the
      -- pane answers by being open: which thread on this line, and
      -- which comment in it. Answering out of a picker what you could
      -- have answered by putting the cursor on it is the long way
      -- round, and a review is read in the pane anyway -- the gutter
      -- says where the conversations are, `]r` walks them, and the one
      -- you are reading is the one in front of you.
      --
      -- What stays bound on the code is what the pane cannot do: start
      -- a comment where the cursor is.
      reply = false, -- :Nemeton reply -- `r` in the pane
      resolve = false, -- :Nemeton resolve -- `x` there
      edit = false, -- :Nemeton edit -- `e` there
      delete = false, -- :Nemeton delete -- `d` there
      issue = false, -- :Nemeton follow-up -- `I` there
    },
    -- The MR list window.
    list = {
      select = "<CR>",
      -- Open, merged, closed or all, one of them ticked in a float.
      -- A review queue is what is open, which is what the window opens
      -- on; "how did we end up doing it this way" is a question about
      -- one that is merged, and it is asked often enough to want a key
      -- and rarely enough not to want a setting.
      state = "s",
      -- One more page of them, under the ones on the screen. A queue
      -- of what is open is a page long; a queue of what is merged is a
      -- history, and what is being looked for in a history is usually
      -- further down than thirty rows.
      more = "]",
      -- A merge request of your own, for the branch you are on. `+`
      -- rather than a letter: nothing in this window is a motion, and
      -- the one key here that writes rather than reads should not look
      -- like the ones that read.
      create = "+",
      -- Merge the row under the cursor when its pipeline succeeds, or
      -- take that back. Asks first, as the same letter does in the
      -- merge request's own window.
      merge = "m",
      refresh = "r",
      browser = "o",
      quit = "q",
      -- ...and the list of all of them, which is what the bar across the
      -- top says about the keys past the few reached for every time:
      -- there are more of them than a winbar has room to name.
      help = "g?",
      commits = "c", -- the changelog of the row under the cursor
      description = "d", -- what the row under the cursor says it is for
      -- ...and what CI made of it, job by job, in the same pane. The
      -- column says "failed" and the question that follows is always
      -- "which job" -- which is a question about a merge request you
      -- have not opened yet, and often the answer to whether to open
      -- it. The same letter the merge request's own window puts the
      -- pipeline on.
      jobs = "p",
      -- ...and what has been said on it, which is the rest of "is it
      -- worth opening": a merge request with nobody's questions on it
      -- reads differently from one with a long argument. Not `c`, as it
      -- is in the merge request's own window: here that is the commits.
      comments = "n",
      -- ...and everything that has happened to it, newest first: who
      -- pushed, who approved, what was relabelled. The same letter as
      -- in the merge request's own window.
      activity = "a",
      -- The pane, scrolled from the list: it is not focusable, so the
      -- comments of a long argument are below its bottom edge with no
      -- other way down to them. The keys a picker scrolls its preview
      -- with, which in a queue a page or two long are not missed as
      -- motions.
      scroll_down = "<C-d>",
      scroll_up = "<C-u>",
    },
    -- The window holding every comment on the merge request, one line
    -- each. The same keys as the every-thread window below, because it
    -- is the same threads read at a different depth: <CR> is the way
    -- *into* the code and `r` answers where you are sitting.
    notes = {
      code = "<CR>", -- read it: beside its code, or in the pane for one on no line
      reply = "r",
      add = "a", -- a comment on the merge request, posted on its own
      thread = "t", -- a thread, one that can be resolved
      edit = "e", -- rewrite one of the comments in this thread
      delete = "d", -- delete one of them, after asking
      issue = "I", -- file an issue to follow the thread up, resolving it
      follow = "<C-]>", -- what the word under the cursor points at
      who = "K", -- who reacted, when, what commit, where a link goes
      -- A link to the thread under the cursor on the clipboard. The
      -- same key as on a line of code, because it is the same gesture
      -- -- a link to what the cursor is on -- and the one key in these
      -- windows that is not a letter for that reason.
      link = "<leader>mL",
      refresh = "R",
      quit = "q",
      help = "g?", -- every key above, in a float
    },
    -- The merge request's own window: what it is for, what CI made of
    -- it, who has approved it, and the keys to act on all three.
    -- Deliberately none of hjkl, and nothing that starts a motion you
    -- would use to read with: this is a window of prose, it is scrolled
    -- and searched like any other, and a key here that moves the cursor
    -- somewhere else instead is a window you cannot read.
    detail = {
      -- `x`, as on a thread: the key that crosses something off, and
      -- an approval is the merge request crossed off your list.
      approve = "x", -- approve it, or take the approval back
      -- The other verdict, and the one the whole review has been
      -- written towards: sending it. `gs` rather than `s`, which is the
      -- key a jump plugin is most often given, and a window of prose is
      -- a window it is used in.
      publish = "gs", -- send every comment kept unsent
      -- `t` for threads, which is a motion given up: asked for, and
      -- the one motion a window of prose can most easily do without.
      comments = "t", -- every thread on it, whole
      -- Everything that has happened to it, newest first: what changed
      -- since you last looked, in one list rather than four places.
      activity = "a", -- comments, edits, pushes, labels, approvals, state
      pipeline = "p", -- what CI did, job by job
      -- The two that end it, each asked about before it is done: a
      -- merge cannot be taken back, and a close is a message to
      -- everybody watching the merge request.
      merge = "m", -- merge when the pipeline succeeds, or take that back
      close = "c", -- close it, or reopen a closed one
      -- What it says it is, once it has been said: the window it was
      -- opened with, filled in, and one change sent from it.
      edit = "e", -- its title, draft, target, labels, reviewers, description
      browser = "o",
      refresh = "r",
      follow = "<C-]>", -- the link, sha or reference under the cursor
      who = "K", -- where the link under the cursor goes
      quit = "q",
      help = "g?", -- every key above, in a float
    },

    -- The activity window, from `a` on the merge request's own.
    activity = {
      -- A commit a push brought, or a link or reference in what was
      -- said: whatever `comments.follow` says to do with one.
      follow = "<C-]>",
      -- The event under the cursor whole -- to the second, and all of
      -- what was said -- or the commit or the link under it.
      who = "K",
      browser = "o", -- the event under the cursor on GitLab
      refresh = "r",
      quit = "q",
      help = "g?",
    },

    -- The project's issues, in a float: the merge request queue's keys
    -- wherever the two do the same thing, and `/`, which is the reason
    -- the issues are kept here at all.
    issue_list = {
      select = "<CR>", -- open it, where `issues.open` says
      tab = "<C-t>", -- open it in a tab
      split = "<C-x>", -- ...in a split, its comments under it
      vsplit = "<C-v>", -- ...in a split beside the window
      search = "/", -- narrow the list as you type |nemeton-issues-search|
      -- In the search box, out of insert mode: what can be typed in it,
      -- the filters and how they are written, in a float.
      search_help = "g?",
      description = "d", -- what it says, under the list
      state = "s", -- open, closed, or both, ticked in a float
      create = "+", -- file one |nemeton-issue-create-window|
      browser = "o",
      -- Asks the forge what changed -- and compares every comment, which
      -- otherwise happens once a week (`issues.sweep_days`).
      refresh = "r",
      quit = "q",
      help = "g?", -- every key above, in a float
    },

    -- An issue you are about to file: the merge request create window's
    -- keys, since it is the same window with other fields.
    issue_create = {
      field = "<CR>", -- change the field under the cursor
      submit = "<C-s>", -- file it
      discard = "X", -- throw away what has been typed
      quit = "q", -- close it; what is typed is here again next time
      help = "g?", -- every key above, in a float
    },

    -- The comments beside an issue: the comments window's keys, since it
    -- is the same conversation with the same verbs.
    issue_comments = {
      reply = "r",
      add = "a", -- a comment on the issue, on its own
      thread = "t", -- a thread on the issue, that people can answer
      edit = "e",
      delete = "d",
      react = "+",
      follow = "<C-]>", -- what the word under the cursor points at
      who = "K", -- who reacted, when, what commit, where a link goes
      link = "<leader>mL", -- a link to the comment under the cursor, copied
      refresh = "R",
      quit = "q", -- closes the pane, not the issue
      help = "g?", -- every key above, in a float
    },

    -- An issue, in its tab: the merge request window's keys wherever
    -- the two do the same thing, so that a hand that knows one knows
    -- the other.
    issue = {
      comments = "c", -- what has been said under it, in a pane beside it
      describe = "e",
      retitle = "R",
      -- Each a line of names with the rest searched as they are typed,
      -- and one change sent when it is answered: labels come in threes.
      labels = "l",
      assignees = "a",
      close = "x", -- close it, or reopen a closed one, after asking
      browser = "o",
      refresh = "r",
      follow = "<C-]>", -- the link under the cursor in the description
      who = "K", -- what the #12 or !7 under the cursor is called
      quit = "q", -- closes it, and its comments with it
      help = "g?", -- every key above, in a float
    },

    -- A comment of another merge request of this project, linked to --
    -- from an issue, say -- and read in a float where the link is.
    linked = {
      open = "<CR>", -- open the review it is in, on it
      browser = "o",
      follow = "<C-]>",
      quit = "q",
      help = "g?",
    },

    -- Every thread on the merge request, read as conversation rather
    -- than as a list of places to jump to.
    conversation = {
      code = "<CR>", -- go to the code the thread under the cursor is about
      reply = "r",
      edit = "e",
      delete = "d",
      issue = "I", -- file an issue to follow the thread up, resolving it
      follow = "<C-]>", -- what the word under the cursor points at
      who = "K", -- who reacted, when, what commit, where a link goes
      link = "<leader>mL", -- a link to the comment under the cursor, copied
      refresh = "R",
      quit = "q",
      help = "g?", -- every key above, in a float
    },

    -- The pane the conversations of one file are read in, beside the
    -- code rather than in it. The same keys as the every-thread window
    -- above, because it is the same threads read in a narrower window:
    -- <CR> is the way *into* the code and `r` answers where you are
    -- sitting. `q` folds the conversations away rather than only
    -- closing the window -- the pane is what expanded means while it
    -- is on.
    pane = {
      code = "<CR>", -- go to the code the thread under the cursor is about
      reply = "r",
      -- The comment under the cursor rather than one picked out of a
      -- list: the whole conversation is drawn here, so the reader is
      -- already pointing at the one they mean.
      edit = "e",
      delete = "d",
      -- ...and the one verb here that is about the whole thread: an
      -- argument is settled as a whole. `x` because it crosses one off
      -- and because `r` and `R` are both spoken for.
      resolve = "x",
      -- ...or settled by handing it on: an issue to follow it up, filled
      -- the way the forge's "create issue to resolve thread" fills one,
      -- and the thread resolved as it is filed. Capital, because it
      -- opens a form rather than acting where the cursor is.
      issue = "I",
      -- What the word under the cursor points at: a link, a commit, the
      -- person a comment is calling on. Vim's own key for "go to the
      -- thing under the cursor", doing what it has always done -- see
      -- `comments.follow`, which is what it does it with.
      follow = "<C-]>",
      -- A reaction on the comment under the cursor: a picker of the
      -- names a review is actually written with, and the one you pick
      -- toggles -- reacting again with the same emoji is how GitLab
      -- takes one back, and it is the only gesture there is.
      --
      -- `+` because nothing in this window is a motion and this is the
      -- one key here that adds something without opening a window to
      -- write it in. The same reasoning as `+` in the queue, and the
      -- same shape: a key that writes should not look like the letters
      -- that read.
      react = "+",
      -- ...and who gave the one under the cursor, in a float the next
      -- move takes away -- or, on the head of a note, exactly when it
      -- was written and when its commit was made. Vim's own key for
      -- "what is this", and on a reaction the same answer the cursor
      -- resting on it gives (`comments.hover`).
      who = "K",
      -- A link to the comment under the cursor, on the clipboard: what
      -- the forge's own "copy link" on a comment gives you, from the
      -- window it is read in. The same key as on a line of code, since
      -- it is the same gesture, and a comment is what is under the
      -- cursor in here.
      link = "<leader>mL",
      -- What `]r` stops at, ticked in a float: the conversations on the
      -- merge request as a whole, and the resolved ones -- for the rest
      -- of the session (`comments.walk_overall`, `.walk_resolved`). On
      -- the pane because the pane's header is where it is said which.
      filter = "f",
      refresh = "R",
      quit = "q",
      -- ...and the list of all of them, since there are now more than a
      -- header has room to name. Vim's own key for "what can I do
      -- here", which is what it is being asked.
      help = "g?",
    },

    -- The pipeline's jobs.
    jobs = {
      log = "<CR>", -- what the job under the cursor printed, in a tab
      browser = "o", -- the job under the cursor, on GitLab
      retry = "R", -- run the job under the cursor again, after asking
      refresh = "r",
      quit = "q",
      help = "g?", -- every key above, in a float
    },
    -- One job's log. A tab of its own rather than a float: a build log
    -- is thousands of lines that are read by searching, and a window
    -- over the middle of the editor is the wrong shape for that -- so
    -- what is bound here is only what a float would have needed.
    log = {
      refresh = "R", -- a running job has more of it every second
      -- run this job again, after asking, and follow the new run. Not
      -- `R` as in the jobs window: that is the refetch here.
      retry = "<C-r>",
      browser = "o",
      quit = "q", -- closes the tab
      help = "g?", -- every key above, in a float
    },

    -- A file's history: the commits that have touched it, and then one
    -- commit's patch to it in a tab of its own, the way a job's log
    -- is. `J` and `K` step through the commits from inside the patch
    -- -- down the list is back in time, and the two keys move the way
    -- the eye would on it; neither means anything in a buffer that
    -- cannot be edited.
    history = {
      show = "<CR>", -- what the commit under the cursor did to the file
      older = "J", -- in the patch: the commit before this one
      newer = "K", -- ...and the one after
      browser = "o", -- the commit, on GitLab
      quit = "q", -- close the list, or the patch's tab
      help = "g?", -- every key above, in a float
    },

    -- The to-do list.
    todos = {
      open = "<CR>", -- open it: here if it is of this repository, on GitLab if not
      body = "p", -- what it says, in a float
      done = "d", -- mark it done
      filter = "f", -- show one kind of to-do, and the next, and all again
      browser = "o", -- open it on GitLab
      refresh = "r",
      quit = "q",
      help = "g?", -- every key above, in a float
    },

    -- The merge requests you are in, across the forge.
    involved = {
      open = "<CR>", -- open it: here if it is of this repository, on GitLab if not
      -- A merge request at a time, each being several lines.
      next = "j",
      prev = "k",
      -- Narrow the rows as you type: `12` or `!12` is its number, any
      -- other word is looked for in its project, title, author, state
      -- and the words for why it is there. Not `/`, which stays vim's
      -- own search of the buffer; `i` is typing, and a list cannot be
      -- typed into otherwise.
      search = "i",
      filter = "f", -- which ways in and which states, ticked in a float
      sort = "s", -- what the rows are in order of, and which way round
      description = "d", -- what it says, under the list
      activity = "a", -- everything that has happened to it, in the same pane
      scroll_down = "<C-d>", -- the pane, scrolled from the list
      scroll_up = "<C-u>",
      browser = "o", -- open it on GitLab
      refresh = "r", -- ask again about the row under the cursor
      refresh_all = "R", -- ask again about every row
      quit = "q",
      help = "g?", -- every key above, in a float
    },

    -- The one-line box a word is asked for in -- a search, a number,
    -- a name. `<Esc>` there dismisses it, as it does vim's own `/`, so
    -- this is the key that leaves insert mode and keeps it, for its
    -- normal-mode keys (the search's `g?`). `<C-\><C-n>` does it too.
    prompt = {
      normal = "<C-S-n>",
    },

    -- A float of choices ticked on and off -- what a list is sorted
    -- by, what a window shows -- each applied as it is ticked. In
    -- visual mode `toggle` ticks every line selected.
    checklist = {
      toggle = "<Space>",
      toggle_alt = "<CR>", -- the same, for the hand that expects it
      all = ">", -- tick every box
      none = "<", -- untick every box
      reset = "r", -- back to what was ticked when it opened
      quit = "q",
      help = "g?", -- every key above, in a float
    },

    -- The window a merge request of your own is written in. Nothing
    -- here is a motion either: it is a form, `<CR>` changes the field
    -- the cursor is on, and the rest are the two ways out of it.
    create = {
      field = "<CR>", -- change the field under the cursor
      -- The same key the composer sends on, for the same reason: this
      -- is the end of writing something, and there is one key in this
      -- plugin for that.
      submit = "<C-s>", -- open the merge request
      refresh = "r", -- ask CI and git again
      -- Capital, and alone among these: `q` keeps everything and this
      -- is the key that does not, so it should not be next to anything
      -- pressed by accident.
      discard = "X", -- throw away what has been typed
      quit = "q", -- close it; what is typed is here again next time
      help = "g?", -- every key above, in a float
    },

    -- The composer.
    -- Writing a comment ends one of two ways, and the usual one is
    -- keeping it: a review is written as a whole and sent as a whole,
    -- and a comment posted the moment it is typed is a comment its
    -- author cannot take back after reading the next file.
    --
    -- So `keep` is what `:w` does, and what <C-s> does, and posting on
    -- the spot is the other key. Swap the two strings to swap them
    -- back: nothing else knows which is which.
    compose = {
      keep = "<C-s>", -- into the review, to go out with the rest of it
      post = "<C-p>", -- straight to the merge request, now
      cancel = "q",
      -- A suggestion block over the lines the comment is about, with
      -- them already in it -- GitLab's fence, and the button under it
      -- that lets the author take the edit as it is written.
      --
      -- Because a comment turns into one halfway through writing it.
      -- You start out saying what is wrong with a line and get as far
      -- as "it should be" before noticing that saying it is longer
      -- than showing it -- and until now the way through was to throw
      -- the paragraph away, go back to the code and press `suggest`
      -- instead. This is that key, from in here, with what you have
      -- already written kept.
      --
      -- `<C-b>`, and in insert mode alone. It is one of the few
      -- control keys that does nothing at all there -- Vim dropped
      -- `i_CTRL-B` years ago -- and insert is the mode you are in when
      -- the sentence turns into a diff. In normal mode it is still
      -- page-up, which is a key this window has no business taking:
      -- the other two ways out took the control letters that mean
      -- anything, and none of them is worth a motion.
      --
      -- Bound only where there are lines to put in the block: a
      -- comment on the merge request as a whole is about no code, and
      -- a comment on the old side of the diff is about code the branch
      -- does not have to patch.
      suggest = "<C-b>",
      help = "g?", -- every key above, in a float
    },
  },

  -- Every subprocess this plugin runs, written down -- what was run,
  -- where, how long it took, and what it said if it failed. Off is one
  -- line away, but on by default: the failures worth debugging in a
  -- review are the ones that happened twenty minutes ago.
  --
  -- Never the token: the environment is logged by name and by presence,
  -- `GITLAB_TOKEN=<set>`, and arguments and error output are scrubbed on
  -- the way in. See lua/nemeton/log.lua.
  log = {
    enabled = true,

    -- nil is $XDG_STATE_HOME/nemeton/nemeton.log, and
    -- ~/.local/state/nemeton/nemeton.log where XDG_STATE_HOME is unset.
    -- A string overrides it, `~` and all.
    path = nil,

    -- One rotation, at this size: past it the file becomes
    -- nemeton.log.old and a new one starts. Two files bound the disk.
    -- 0 or nil never rotates.
    max_bytes = 1024 * 1024,
  },

  -- Everything reaches GitLab through this one binary. Named here so a
  -- user with it somewhere odd has one line to change.
  glab = {
    bin = "glab",

    -- Whether to point the branch a checkout leaves you on at the
    -- branch it came from.
    --
    -- `glab mr checkout` tracks it against
    -- `refs/merge-requests/<iid>/head` instead, so that `git pull`
    -- follows the merge request. Nothing on this side has a remote
    -- branch: git can no longer say whether you are ahead or behind,
    -- and neither can anything that reads git -- a statusline, lazygit,
    -- which draws a branch with no upstream it can count against as a
    -- question mark.
    --
    -- For a merge request from this project the two are the same
    -- commits under two names, so this sets the ordinary upstream
    -- afterwards: one `git fetch`, one `git branch --set-upstream-to`.
    -- Never for one from a fork -- its source branch is not on this
    -- remote, and a branch of the same name that happens to be is a
    -- different branch entirely -- and never for a checkout under a
    -- name of your own, which is not a branch this configured.
    --
    -- `false` to leave what glab wrote alone.
    track = true,
    -- Seconds before a call is considered hung. The forge is on the far
    -- side of a network and an editor that never answers is worse than
    -- one that says it gave up.
    --
    -- A list is tries: a call that only reads is given the first, asked
    -- again with the next if that runs out, and so on -- because a call
    -- that hangs usually hangs on its connection, and the same call sent
    -- again answers at once. One that writes, and `mr checkout`, is
    -- given the last alone: a POST that timed out may have landed, and
    -- sending it again posts it twice. A number is one try for all.
    timeout = { 5, 10, 30 },

    -- Which GitLab. Left nil, glab works it out for itself -- from the
    -- git remote of the repository you are in, then from `glab auth
    -- login`'s config -- which is right on nearly every machine, and is
    -- why this is nil rather than "gitlab.com".
    --
    -- Set it for a self-managed instance that glab cannot infer:
    -- "gitlab.example.com", or a full URL if it is not https. Exported
    -- as GITLAB_HOST for every call.
    --
    -- One sharp edge, and it is glab's: with GITLAB_HOST set, glab
    -- refuses to work in a repository whose remotes point somewhere else
    -- -- "none of the git remotes configured for this repository
    -- correspond to the GITLAB_HOST environment variable". So a value
    -- here is a statement that every repository you review lives on that
    -- host. If you work across two instances, leave this nil and let the
    -- remote decide, or make it a function of `vim.fn.getcwd()`.
    --
    -- string | fun(): string | nil
    host = nil,

    -- The host to ask where there is no project to ask it of: the
    -- to-do list or the merge requests you are in, opened outside a
    -- GitLab repository. Yours and not a project's, so it can be asked
    -- anywhere -- but of which forge is what a repository's remote
    -- would have said. Nil, and it is `host` above, and with that nil
    -- too glab's own `host` setting (`glab config set host ...`, which
    -- is gitlab.com until you change it); the window's title names
    -- whichever was asked.
    --
    -- Its token is glab's for that host (`glab auth login --hostname`),
    -- not `token` below, unless `host` names this same one: a token
    -- configured for one forge is not sent to another.
    --
    -- string | fun(): string | nil
    backup_host = nil,

    -- The token, exported as GITLAB_TOKEN. Also nil by default: `glab
    -- auth login` puts one in the system keyring, and a token in a
    -- dotfile is a token in a backup, in a screen share, and eventually
    -- in a repository.
    --
    -- Set it to a FUNCTION to read it from somewhere that is not a
    -- dotfile -- it is called once per editor session and cached:
    --
    --   token = function()
    --     return vim.trim(vim.fn.system("pass show gitlab/token"))
    --   end
    --
    -- A plain string works too, for a scratch machine or a value you
    -- pull out of your own environment:
    --
    --   token = os.getenv("WORK_GITLAB_TOKEN")
    --
    -- string | fun(): string | nil
    token = nil,

    -- What to do when glab says the credentials are no good -- a 401,
    -- or no token anywhere at all. On, nemeton asks for one (masked, and
    -- kept in memory for this editor session only) and retries the call
    -- that failed. Off, the call just fails and says why.
    --
    -- On by default because of when it happens: a token expires in the
    -- middle of a review, and the alternative is a failed comment, a
    -- trip to a terminal, `glab auth login`, and a lost train of thought.
    prompt_for_token = true,
  },
}
