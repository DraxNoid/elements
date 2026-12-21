-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

-- dressing.nvim (avante dep) overrides vim.ui.input; reassert Snacks.input once everything is loaded.
vim.schedule(function()
  if _G.Snacks and _G.Snacks.input and _G.Snacks.input.input then
    vim.ui.input = _G.Snacks.input.input
  end
end)
