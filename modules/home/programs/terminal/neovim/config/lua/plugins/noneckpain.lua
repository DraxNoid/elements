return {
  {
    "shortcuts/no-neck-pain.nvim",
    version = "*",
    opts = {
      width = 80, -- Set the default size to 140
      buffers = {
        wo = {
          cursorline = true,
          cursorcolumn = true,
          colorcolumn = "0",
          number = true,
          relativenumber = true,
          -- foldenable = true,
          list = true,
          wrap = true,
          linebreak = true,
        },
      },
      autocmds = {
        enableOnVimEnter = "safe",
        skipEnteringNoNeckPainBuffer = true,
      },
      intergrations = {
        dashboard = true,
        NeoTree = {
          reopen = false,
        },
      },
    },
    keys = {
      { "<leader>np", ":NoNeckPain<CR>", desc = "Toggle No Neck Pain" },
    },
  },
}
