-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- Configure line wrapping with proper indentation
vim.opt.breakindent = true -- Enable break indent
vim.opt.breakindentopt = "shift:2,min:40,sbr" -- Configure break indent
vim.opt.showbreak = "↪ " -- Show break indicator
vim.opt.linebreak = true -- Break at word boundaries
vim.opt.wrap = true -- Enable line wrapping
vim.g.lazyvim_php_lsp = "phpactor" -- Set the default PHP LSP to phpactor
vim.o.tabstop = 4 -- Set tab width to 4 spaces
vim.o.shiftwidth = 4 -- Set indentation width to 4 spaces

-- vim.lsp.config("laravel_lsp", {
--   cmd = { "laravel-lsp" },
--   filetypes = { "php", "blade" },
--   root_dir = function(bufnr, on_dir)
--     local root = vim.fs.root(bufnr, "artisan")
--
--     if root then
--       on_dir(root)
--     end
--   end,
-- })
--
-- vim.lsp.enable("laravel_lsp")
