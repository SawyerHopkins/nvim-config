local neotest = require('neotest')

vim.keymap.set('n', '<leader>jr', function ()
  neotest.run.run()
end, { desc = 'Run test' })

vim.keymap.set('n', '<leader>jd', function ()
  neotest.run.run({strategy = "dap"})
end, { desc = 'Run debug test' })

vim.keymap.set('n', '<leader>jf', function ()
  neotest.run.run(vim.fn.expand("%"))
end, { desc = 'Run tests' })

vim.keymap.set('n', '<leader>ja', function ()
  neotest.run.run(vim.uv.cwd())
end, { desc = 'Run all tests' })

vim.keymap.set('n', '<leader>js', function ()
  require("neotest").summary.toggle()
end, { desc = 'Run all tests' })

vim.keymap.set('n', '<leader>jo', function ()
  require("neotest").output.open({ enter = true })
end, { desc = 'Open test output' })

vim.keymap.set('n', '<leader>jO', function ()
  require("neotest").output_panel.toggle()
end, { desc = 'Toggle test ouput panel' })

vim.keymap.set('n', '<leader>jS', function ()
  require("neotest").run.stop()
end, { desc = 'Stop test runner' })
