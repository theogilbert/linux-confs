-- What CI actually did, job by job.
--
-- "failed" on the heading is where the question starts, not where it
-- ends: which job, in which stage, and for how long it ran before it
-- gave up. That is a table, and a table wants a window.

local config = require("nemeton.config")
local detail = require("nemeton.detail")
local follow = require("nemeton.follow")
local glab = require("nemeton.glab")
local marks = require("nemeton.marks")
local session = require("nemeton.session")
local threads = require("nemeton.threads")
local win = require("nemeton.win")

local M = {}

M.win = nil
M.buf = nil
-- Line number (1-based) -> the job drawn on it.
local rows = {}

function M.close()
  if M.win and vim.api.nvim_win_is_valid(M.win) then
    vim.api.nvim_win_close(M.win, true)
  end
  M.win, M.buf, rows = nil, nil, {}
end

--- The jobs as lines, grouped under their stages, and the job on each.
--- `nemeton.detail` draws them, because the pane under the queue draws
--- them too and one build read two ways is two windows to keep in step.
function M.lines(jobs)
  local chunks, map = detail.job_chunks(jobs)
  local lines, hls = threads.flatten(chunks, 0)
  return lines, hls, map
end

local function job_at()
  if not (M.win and vim.api.nvim_win_is_valid(M.win)) then
    return nil
  end
  return rows[vim.api.nvim_win_get_cursor(M.win)[1]]
end

local function draw(jobs, pipeline)
  local lines, hls, map = M.lines(jobs)
  rows = map
  vim.bo[M.buf].modifiable = true
  vim.api.nvim_buf_set_lines(M.buf, 0, -1, false, lines)
  vim.bo[M.buf].modifiable = false
  marks.paint(M.buf, hls)
  if M.win and vim.api.nvim_win_is_valid(M.win) then
    vim.api.nvim_win_set_config(M.win, {
      title = (" pipeline #%s · %s "):format(pipeline.id or "?", pipeline.word or "?"),
      title_pos = "center",
    })
  end
end

--- The jobs of the open merge request's head pipeline, in a float.
--- `back` is where `q` goes, as for `nemeton.notes`.
function M.open(back)
  local mr = session.current
  if not mr then
    session.notify("no merge request open — :Nemeton to pick one", vim.log.levels.WARN)
    return
  end
  local pipeline = detail.ci(mr)
  if not pipeline or not pipeline.id then
    session.notify(("!%d has no pipeline"):format(mr.iid), vim.log.levels.WARN)
    return
  end

  M.close()
  local width = math.min(math.floor(vim.o.columns * 0.6), 76)
  local height = math.max(4, math.floor(vim.o.lines * 0.5))
  M.buf = vim.api.nvim_create_buf(false, true)
  vim.bo[M.buf].bufhidden = "wipe"
  back = back or win.came_from()
  M.win = require("common.float").open(M.buf, {
    width = width,
    height = height,
    title = (" pipeline #%s "):format(pipeline.id),
  })
  vim.wo[M.win].cursorline = true

  local k = config.keys.jobs
  vim.wo[M.win].winbar = detail.hint({
    { k.log, "log" },
    { k.retry, "retry" },
  }, k.help)

  -- The merge request first, then its jobs: the head pipeline is the
  -- one the review was opened with until something asks again, and a
  -- push since has made it somebody else's. A merge request that will
  -- not answer leaves the pipeline we had, which is still a pipeline.
  local function load()
    local mine = M.buf
    local done = require("nemeton.spin").busy(mine)
    session.refresh_mr(function()
      if M.buf ~= mine then
        done()
        return
      end
      pipeline = detail.ci(mr) or pipeline
      glab.pipeline_jobs(mr.root, pipeline.id, function(data, err)
        done()
        if M.buf ~= mine or not vim.api.nvim_buf_is_valid(mine) then
          return
        end
        if not data then
          draw({}, pipeline)
          session.notify("could not read the jobs: " .. tostring(err), vim.log.levels.ERROR)
          return
        end
        draw(data, pipeline)
      end)
    end)
  end

  local bindings = {
    -- `q` puts the cursor back where it was; the keys below that
    -- close this window are on their way somewhere and must not.
    {
      k.quit,
      function()
        M.close()
        back()
      end,
      "close",
    },
    { k.refresh, load, "refetch" },
    -- In a tab, and this window is left standing in the one it was
    -- opened from: a log is read against the list of jobs it came out
    -- of, and closing the tab is how you get back to it.
    {
      k.log,
      function()
        local job = job_at()
        if job then
          require("nemeton.trace").open(job)
        end
      end,
      "what this job printed",
    },
    -- Asked about first, as everything here that spends somebody's
    -- runner is; and the list fetched again after, because the job
    -- that runs is a new one with a number of its own.
    {
      k.retry,
      function()
        local job = job_at()
        if not job then
          return
        end
        M.retry(mr, job, function()
          load()
        end)
      end,
      "run the job under the cursor again, after asking",
    },
    {
      k.browser,
      function()
        local job = job_at()
        local url = (job and job.web_url) or pipeline.url
        if url then
          follow.browse(url)
        end
      end,
      "open the job under the cursor on GitLab",
    },
  }
  detail.bind(M.buf, bindings, k.help, " jobs ")

  vim.api.nvim_buf_set_lines(M.buf, 0, -1, false, { "…" })
  vim.bo[M.buf].modifiable = false
  load()
  return M.win
end

--- Runs `job` again, once asked whether to: everything here that
--- spends somebody's runner is. `done` gets the new job, which is a job
--- of its own with a number of its own -- the one retried keeps its log.
function M.retry(mr, job, done)
  local name = job.name or ("job " .. job.id)
  require("nemeton.edit").confirm(
    ("Run %s again (%s)"):format(name, job.status or "?"),
    function(yes)
      if not yes then
        return
      end
      glab.retry_job(mr.root, job.id, function(data, err)
        if not data then
          session.notify("could not retry: " .. tostring(err), vim.log.levels.ERROR)
          return
        end
        session.notify(("%s is running again"):format(name))
        done(data)
      end)
    end,
    "Retry"
  )
end

return M
