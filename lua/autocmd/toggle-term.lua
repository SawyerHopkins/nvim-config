local autoCmdUtils = require('utils.autocmd')

vim.api.nvim_create_autocmd('TermOpen', {
  desc = 'Apply terminal navigation and escape key bindings',
  group = autoCmdUtils.augroup("toggle-term-keys"),
  pattern = 'term://*',
  callback = function ()
    local opts = {buffer = 0}
    vim.keymap.set('t', '<esc>', '<esc>', opts)
    vim.keymap.set('t', '<C-q>', [[<C-\><C-n>]], opts)
    vim.keymap.set('t', '<C-h>', [[<Cmd>wincmd h<CR>]], opts)
    vim.keymap.set('t', '<C-j>', [[<Cmd>wincmd j<CR>]], opts)
    vim.keymap.set('t', '<C-k>', [[<Cmd>wincmd k<CR>]], opts)
    vim.keymap.set('t', '<C-l>', [[<Cmd>wincmd l<CR>]], opts)
    vim.keymap.set('t', '<C-w>', [[<C-\><C-n><C-w>]], opts)
  end
})

