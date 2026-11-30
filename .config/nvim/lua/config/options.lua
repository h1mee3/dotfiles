local opt = vim.opt
opt.number = true
opt.relativenumber = true
opt.shiftwidth = 4
opt.tabstop = 4
opt.expandtab = true
opt.smartindent = true
opt.termguicolors = true
opt.clipboard = "unnamedplus"
opt.mouse = "a"

-- Disable netrw early for nvim-tree
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1
