-- Rust through treesitter, as PHP is: yui tunes treesitter's groups, not the
-- regex syntax Rust falls back to without a parser (see colorschemes.lua).
return {
  "nvim-treesitter/nvim-treesitter",
  opts = { ensure_installed = { "rust" } },
}
