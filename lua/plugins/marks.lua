--[[
Adds mark highlighting
--]]

--[[ INSTALL --]]

vim.pack.add({ "https://github.com/chentoast/marks.nvim" }, { confirm = false })

--[[ SETUP --]]

require('marks').setup({
  builtin_marks = { ".", "<", ">", "^" },
})

-- Highlight the whole line of each mark (marks.nvim only colors the sign and number)
local function mark_line_hl()
  vim.api.nvim_set_hl(0, 'MarkSignLineHL', { default = true, link = 'MiniStatuslineModeCommand' })
end
mark_line_hl()
vim.api.nvim_create_autocmd('ColorScheme', { callback = mark_line_hl })

for c in ('abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ'):gmatch('.') do
  vim.fn.sign_define('Marks_' .. c, {
    text = c, texthl = 'MarkSignHL', numhl = 'MarkSignNumHL', linehl = 'MarkSignLineHL',
  })
end
