--[[
Add neovim code testing support
--]]

--[[ INSTALL --]]

vim.pack.add({ 'https://github.com/nvim-neotest/nvim-nio' }, { confirm = false })
vim.pack.add({ 'https://github.com/nvim-neotest/neotest' }, { confirm = false })
vim.pack.add({ 'https://github.com/marilari88/neotest-vitest' }, { confirm = false })
vim.pack.add({ 'https://github.com/nvim-neotest/neotest-jest' }, { confirm = false })

--[[ SETUP --]]
local lib = require('neotest.lib')
local jest_util = require('neotest-jest.jest-util')
local jest_file_matcher = require('neotest-jest.util').defaultTestFileMatcher

local function project_root(path)
  return lib.files.match_root_pattern('package.json')(path)
end

require('neotest').setup({
  discovery = { enabled = false },
  adapters = {
    require('neotest-vitest')({
      filter_dir = function(name)
        return name ~= "node_modules"
      end,
      is_test_file = function(filePath)
        return filePath:match("%.test%.tsx?$") or filePath:match("%.spec%.tsx?$")
      end
    }),
    require("neotest-jest")({
      jestCommand = 'npm test --',
      -- Run Jest from the test file's project
      cwd = project_root,

      -- A test file is one whose own project depends on jest. (The default also
      -- falls back to <cwd>/package.json, which errors when the Rush root has none.)
      isTestFile = function(path)
        if not path or not jest_file_matcher(path) then
          return false
        end
        local root = project_root(path)
        return root ~= nil and jest_util.packageJsonHasJestDependency(root .. '/package.json')
      end,
    })
  }
})
