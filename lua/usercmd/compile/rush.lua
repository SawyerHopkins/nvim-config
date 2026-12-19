-- Rush build commands with a live log window and quickfix integration.
--   :RushBuild [args]      rush build --verbose [args], from the repo root
--   :RushBuildHere [args]  rush build --to <project of the current file> [args]
--   :RushLog               reopen the log of the last build

local log_buf ---@type integer?
local running = false

local function log_win()
  if log_buf and vim.api.nvim_buf_is_valid(log_buf) then
    return vim.fn.win_findbuf(log_buf)[1]
  end
end

-- Show the log in a bottom split without moving the cursor. clear=true starts a new log.
local function open_log(clear)
  if not (log_buf and vim.api.nvim_buf_is_valid(log_buf)) then
    log_buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_name(log_buf, 'rush://build')
  end
  if clear then
    vim.api.nvim_buf_set_lines(log_buf, 0, -1, false, {})
  end
  if not log_win() then
    vim.api.nvim_open_win(log_buf, false, { split = 'below', win = -1, height = 12 })
  end
end

local function log_append(lines)
  if not (log_buf and vim.api.nvim_buf_is_valid(log_buf)) then return end
  local empty = vim.api.nvim_buf_line_count(log_buf) == 1
    and vim.api.nvim_buf_get_lines(log_buf, 0, 1, false)[1] == ''
  vim.api.nvim_buf_set_lines(log_buf, empty and 0 or -1, -1, false, lines)

  -- Follow the output, unless you're in the log window scrolling around
  local last = vim.api.nvim_buf_line_count(log_buf)
  for _, win in ipairs(vim.fn.win_findbuf(log_buf)) do
    if win ~= vim.api.nvim_get_current_win() then
      vim.api.nvim_win_set_cursor(win, { last, 0 })
    end
  end
end

-- Returns a vim.system stdout/stderr handler that splits the stream into
-- lines, appends them to the log as they arrive and collects them in `store`.
local function line_reader(store)
  local pending = ''
  return function(_, data)
    local lines
    if data then
      lines = vim.split(pending .. data, '\n', { plain = true })
      pending = table.remove(lines) -- last piece may be an incomplete line
    else -- end of stream
      lines = pending ~= '' and { pending } or {}
      pending = ''
    end
    if #lines == 0 then return end

    vim.schedule(function()
      for i, line in ipairs(lines) do
        lines[i] = line:gsub('\27%[[%d;]*m', ''):gsub('\r$', '') -- strip colour codes
        table.insert(store, lines[i])
      end
      log_append(lines)
    end)
  end
end

-- Turn rush build --verbose output into lines for the tsc errorformat,
-- with each project's relative paths made absolute.
local function qf_lines(out, folders, root)
  local lines, folder = {}, root
  for _, line in ipairs(out) do
    -- The end-of-build summary repeats the errors (truncated), so stop there
    if line:match('^==%[ [%u ]+: %d+ operations? %]') then break end

    -- "==[ a ]=======[ 1 of 2 ]==" starts a project's output
    local name = line:match('^==%[ (.-) %]=+%[ %d+ of %d+ %]')
    if name then folder = folders[name] or root end

    -- tsc paths are relative to the project folder, so make them absolute
    if line:match('^[^/%s(][^(]*%(%d+,%d+%)') then
      line = folder .. '/' .. line
    end

    table.insert(lines, line)
  end
  return lines
end

vim.api.nvim_create_user_command('RushBuild', function(opts)
  if running then
    vim.notify('RushBuild: a build is already running', vim.log.levels.WARN)
    return
  end

  local root = vim.fs.root(0, 'rush.json')
  if not root then
    vim.notify('RushBuild: no rush.json found above this file', vim.log.levels.ERROR)
    return
  end

  -- Map each Rush package name to its absolute project folder
  local list = vim.system({ 'rush', 'list', '--json' }, { cwd = root, text = true }):wait()
  local ok, data = pcall(vim.json.decode, list.stdout or '')
  if list.code ~= 0 or not ok then
    vim.notify('RushBuild: `rush list --json` failed', vim.log.levels.ERROR)
    return
  end
  local folders = {}
  for _, p in ipairs(data.projects) do
    folders[p.name] = p.fullPath
  end

  vim.cmd('compiler tsc')
  local efm = vim.bo.errorformat

  -- --verbose: without it Rush truncates long error output ("...N lines omitted...")
  local cmd = vim.list_extend({ 'rush', 'build', '--verbose' }, opts.fargs)

  open_log(true)
  log_append({ '$ ' .. table.concat(cmd, ' '), '' })

  local out, err = {}, {}
  running = true
  vim.system(cmd, {
    cwd = root,
    text = true,
    stdout = line_reader(out),
    stderr = line_reader(err),
  }, function(res)
    vim.schedule(function()
      running = false
      log_append({ '', ('[rush exited with code %d]'):format(res.code) })

      vim.fn.setqflist({}, ' ', { title = 'rush build', lines = qf_lines(out, folders, root), efm = efm })
      local has_errors = #vim.tbl_filter(function(e) return e.valid == 1 end, vim.fn.getqflist()) > 0

      -- Swap the log for the quickfix list when there's something to jump to;
      -- keep the log open if the build failed without any parsable errors.
      local win = log_win()
      if win and (res.code == 0 or has_errors) then
        pcall(vim.api.nvim_win_close, win, false)
      end
      vim.cmd('cwindow')

      if res.code == 0 then
        vim.notify('RushBuild: done')
      elseif has_errors then
        vim.notify('RushBuild: failed', vim.log.levels.ERROR)
      else
        vim.notify('RushBuild: failed, see the log', vim.log.levels.ERROR)
      end
    end)
  end)
end, { nargs = '*' })

vim.api.nvim_create_user_command('RushBuildHere', function(opts)
  -- The nearest package.json above the current file is the Rush project
  local dir = vim.fs.root(0, 'package.json')
  if not dir then
    vim.notify('RushBuildHere: no package.json found above this file', vim.log.levels.ERROR)
    return
  end

  local ok, pkg = pcall(vim.json.decode, table.concat(vim.fn.readfile(dir .. '/package.json'), '\n'))
  if not ok or type(pkg.name) ~= 'string' then
    vim.notify('RushBuildHere: could not read "name" from ' .. dir .. '/package.json', vim.log.levels.ERROR)
    return
  end

  vim.cmd.RushBuild({ args = vim.list_extend({ '--to', pkg.name }, opts.fargs) })
end, { nargs = '*' })

vim.api.nvim_create_user_command('RushLog', function()
  if not log_buf then
    vim.notify('RushLog: no build has run yet', vim.log.levels.WARN)
    return
  end
  open_log(false)
end, { nargs = 0 })
