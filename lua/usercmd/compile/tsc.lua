vim.api.nvim_create_user_command('TscRun', function(opts)
  -- The nearest package.json above the current file is the Rush project root
  local root = vim.fs.root(0, 'package.json')
  if not root then
    vim.notify('TscBuild: no package.json found above this file', vim.log.levels.ERROR)
    return
  end

  vim.cmd('compiler tsc')
  vim.opt_local.makeprg = 'npm run ' .. opts.args

  -- Run :make from the project root, then switch back to the previous cwd
  local prev = vim.fn.chdir(root)
  local ok, err = pcall(vim.cmd, 'make')
  vim.fn.chdir(prev)

  if not ok then
    vim.notify(err, vim.log.levels.ERROR)
    return
  end

  vim.cmd('cwindow')
end, { nargs = 1 })
