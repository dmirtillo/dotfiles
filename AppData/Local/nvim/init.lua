vim.opt.number = true
vim.opt.mouse = 'a'
vim.opt.clipboard = 'unnamedplus'
vim.opt.termguicolors = true
vim.opt.background = 'dark'
if pcall(vim.cmd.packadd, 'catppuccin') then
  vim.cmd.colorscheme('catppuccin-mocha')
end

local function save()
  vim.cmd.write()
end
vim.keymap.set({ 'n', 'i' }, '<C-s>', save, { desc = 'Save' })
vim.keymap.set({ 'n', 'i' }, '<F2>', save, { desc = 'Save' })
vim.keymap.set({ 'n', 'i' }, '<F10>', '<Cmd>confirm quit<CR>', { desc = 'Close with confirmation' })
