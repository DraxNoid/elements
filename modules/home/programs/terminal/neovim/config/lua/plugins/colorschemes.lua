-- Rust under yui. yui is tuned for treesitter: bold for keywords and types,
-- faded punctuation, plain everything else. Rust marks many more tokens than
-- PHP (paths, macros, attributes, lifetimes, the < > of generics), and Nvim's
-- default links make all of them bold, so these send them back to plain.
-- Needs the Rust treesitter parser: without it Rust falls back to Vim's regex
-- syntax, which yui doesn't tune.
local function yui_rust()
  local fg = vim.api.nvim_get_hl(0, { name = "Normal" }).fg
  -- Defined but empty: adds neither colour nor weight, so the token is plain
  -- text, or keeps the faded colour of the punctuation it overlaps.
  local plain = {}
  -- rust-analyzer's tokens sit on top of treesitter's and bold adds up across
  -- the layers: nocombine drops the bold treesitter gave the same token.
  local reset = { fg = fg, nocombine = true }
  local groups = {
    ["@module.rust"] = plain, -- std::, fmt::
    ["@operator.rust"] = plain, -- & = ! ? and the < > of generics
    ["@function.macro.rust"] = plain, -- println!, derive
    ["@attribute.rust"] = plain, -- the a of 'a
    ["@attribute.builtin.rust"] = plain, -- '_, 'static
    -- Some, None, Ok, Err: names rather than literals, as yui treats Haskell's Just
    ["@constant.builtin.rust"] = plain,
    ["@punctuation.special.rust"] = { link = "@punctuation" }, -- the # of #[...]
    ["@lsp.type.namespace.rust"] = plain,
    ["@lsp.type.operator.rust"] = plain,
    ["@lsp.type.macro.rust"] = plain,
    ["@lsp.type.decorator.rust"] = plain, -- derive
    ["@lsp.type.derive.rust"] = reset, -- Debug in #[derive(Debug)]
    ["@lsp.type.lifetime.rust"] = reset, -- 'a, quote included
    ["@lsp.type.enumMember.rust"] = reset, -- Some, Error::Full
  }
  for group, hl in pairs(groups) do
    vim.api.nvim_set_hl(0, group, hl)
  end
end

return {
  -- {
  --   "nvim-treesitter/nvim-treesitter",
  --   enabled = false,
  -- },
  {
    "loctvl842/monokai-pro.nvim",
    enabled = false,
    opts = {
      filter = "ristretto",
    },
  },
  {
    "cideM/yui",
    config = function()
      vim.api.nvim_create_autocmd("ColorScheme", {
        pattern = "yui",
        callback = function()
          vim.api.nvim_set_hl(0, "AvanteConflictCurrent", { link = "DiffDelete" })
          vim.api.nvim_set_hl(0, "AvanteConflictIncoming", { link = "DiffAdd" })
          vim.api.nvim_set_hl(0, "AvanteToBeDeletedWOStrikethrough", { link = "DiffDelete" })
          vim.api.nvim_set_hl(0, "@type", { link = "Type" })
          -- vim.api.nvim_set_hl(0, "@constant", { link = "Constant" })
          yui_rust()
        end,
      })
    end,
  },
  {
    "ourway/vim-bruin",
  },
}
