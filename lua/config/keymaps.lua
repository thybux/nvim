-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

vim.keymap.set("n", "<leader>yp", ':let @+ = expand("%:p")<CR>', { desc = "Yank absolute path" })
vim.keymap.set("n", "<leader>yr", ':let @+ = expand("%")<CR>', { desc = "Yank relative path" })
vim.keymap.set("n", "<leader>yn", ':let @+ = expand("%:t")<CR>', { desc = "Yank filename" })
