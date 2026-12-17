-- The merge request itself, in a float: what it is for, what CI made of
-- it, who has approved it -- and the keys to act on all three.
--
-- The description float grew into this because of where the questions
-- are asked from. "Should I approve this" is asked after reading what
-- it is for and what the pipeline said, and that is one window; a key
-- for it out in the buffer, three files away, is a key nobody
-- remembers is there.

local config = require("nemeton.config")
local detail = require("nemeton.detail")
local follow = require("nemeton.follow")
local session = require("nemeton.session")

local M = {}

M.win = nil
M.buf = nil

function M.close()
  if M.win and vim.api.nvim_win_is_valid(M.win) then
    vim.api.nvim_win_close(M.win, true)
  end
  M.win, M.buf = nil, nil
end

local function open_state()
  return M.win ~= nil and vim.api.nvim_win_is_valid(M.win)
end

local function drawn()
  return require("nemeton.threads").flatten(detail.description_chunks(session.current), 0)
end

-- The keys reached for every time, in the order they are asked for:
-- the two verdicts you came to give -- approve it, and send what you
-- wrote about it -- the thread window, and the merge the review was
-- for. The rest are `g?`'s, read out of the bindings below: naming all
-- ten across the top was a row cut off at the right-hand edge, and
-- what fell off it was the keys that end a merge request.
--
-- Reading every thread is not among the bindings. `c` is already the
-- window for what has been said off the code, and the threads that are
-- *on* the code are read where the code is -- in the gutter, on `]m`,
-- in the quickfix list. `:Nemeton conversation` still reads all of it.
--
-- Drawn again with the window, because a word changes: a merge waiting
-- on its pipeline is taken back with the key that set it.
local function hint()
  local k, mr = config.keys.detail, session.current or {}
  local open = mr.state == nil or mr.state == "opened"
  return detail.hint({
    { k.approve, "approve" },
    { k.publish, "send" },
    { k.comments, "threads" },
    { k.activity, "activity" },
    { open and k.merge, mr.merge_when_pipeline_succeeds and "unmerge" or "merge" },
  }, k.help)
end

--- Rewrites the float in place, for after something it shows changes.
function M.redraw()
  if not (open_state() and session.current) then
    return
  end
  local lines, hls, refs = drawn()
  vim.bo[M.buf].modifiable = true
  vim.api.nvim_buf_set_lines(M.buf, 0, -1, false, lines)
  vim.bo[M.buf].modifiable = false
  require("nemeton.marks").paint(M.buf, hls)
  follow.set(M.buf, refs, M.close)
  vim.wo[M.win].winbar = hint()
end

--- Closes this and opens `fn`'s window in its place, handing it the
--- way back here for its `q`.
---
--- The two are floats over the middle of the editor and one is in the
--- way of the other, so this one goes. But it is where the comments,
--- the pipeline and the description were reached from, and `q` on any
--- of them is the reader done with that and not with the merge request:
--- it comes back here, and `q` here is the one that puts them back in
--- the file.
local function instead(back, fn)
  return function()
    M.close()
    local done = false
    fn(function()
      -- Once: the composer goes back from its `q` and again from the
      -- `WinClosed` that closing it fires.
      if done then
        return
      end
      done = true
      back()
      M.open()
    end)
  end
end

function M.open()
  local mr = session.current
  if not mr then
    session.notify("no merge request open — :Nemeton to pick one", vim.log.levels.WARN)
    return
  end
  M.close()

  local k = config.keys.detail
  local back = require("nemeton.win").came_from()
  local lines, hls, refs = drawn()
  local jobs = instead(back, function(again)
    require("nemeton.jobs").open(again)
  end)
  M.win, M.buf = detail.float(lines, (" !%d "):format(mr.iid), {
    winbar = hint(),
    hls = hls,
    -- Drawn already, as a comment is: markdown's syntax over the top
    -- would colour the words a second time.
    filetype = false,
    quit = k.quit,
    help = k.help,
    keys = {
      {
        k.approve,
        function()
          -- Redrawn when the answer lands rather than now: what this
          -- window says about approvals is what GitLab says about them.
          require("nemeton").approve(nil, M.redraw)
        end,
        "approve, or take the approval back",
      },
      {
        k.publish,
        function()
          -- Same again: what this window says is unsent is on the
          -- screen, and sending it is the one thing that makes that
          -- count a lie.
          -- Turning until it has landed, which is seconds: a key that
          -- shows nothing for that long is a key pressed again.
          local spin = require("nemeton.spin")
          local done = spin.busy(M.buf)
          require("nemeton").publish(function()
            done()
            M.redraw()
          end)
        end,
        "send every comment kept unsent",
      },
      {
        k.comments,
        instead(back, function(again)
          require("nemeton.notes").open(nil, again)
        end),
        "every thread on the merge request, whole",
      },
      {
        k.activity,
        instead(back, function(again)
          require("nemeton.activity").open(again)
        end),
        "everything that has happened to it, newest first",
      },
      { k.pipeline, jobs, "what CI did, job by job" },
      {
        k.merge,
        function()
          require("nemeton").merge(M.redraw)
        end,
        "merge when the pipeline succeeds, after asking",
      },
      {
        k.close,
        function()
          require("nemeton").close_or_reopen(M.redraw)
        end,
        "close it, or reopen it, after asking",
      },
      {
        k.edit,
        instead(back, function(again)
          -- Redrawn when the answer lands: the window is back up before
          -- the forge has taken the change.
          require("nemeton").update(M.redraw, again)
        end),
        "change its title, draft, target, labels, reviewers or description",
      },
      {
        k.browser,
        function()
          if mr.web_url then
            follow.browse(mr.web_url)
          end
        end,
        "open it on GitLab",
      },
      {
        k.refresh,
        function()
          local spin = require("nemeton.spin")
          local done = spin.after(3, spin.busy(M.buf))
          local function redraw()
            done()
            M.redraw()
          end
          session.refresh_mr(redraw)
          session.refresh_approvals(redraw)
          session.refresh_changes(redraw)
        end,
        "refetch",
      },
      {
        k.follow,
        function()
          -- The CI row is `p` by another key, and comes back here the
          -- way `p` does; `follow` alone would leave for the file.
          local pos = vim.api.nvim_win_get_cursor(0)
          local ref = follow.at(M.buf, pos[1] - 1, pos[2])
          if ref and ref.kind == "pipeline" and config.comments.follow.pipeline == true then
            return jobs()
          end
          follow.here()
        end,
        "follow the link, sha, reference or pipeline under the cursor",
      },
      { k.who, require("nemeton.who").show, "where the link under the cursor goes" },
    },
  })
  follow.set(M.buf, refs, M.close)
  require("nemeton.who").attach(M.buf)
  return M.win
end

return M
