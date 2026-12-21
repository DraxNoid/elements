return {
  { "nvim-mini/mini.pairs", version = false },
  { "nvim-mini/mini.diff", version = false },
  {
    "nvim-mini/mini.splitjoin",
    version = false,
    keys = {
      { "<leader>sE", "<cmd>MiniSplitjoinJoin<cr>", desc = "Join lines" },
      { "<leader>se", "<cmd>MiniSplitjoinSplit<cr>", desc = "Split lines" },
    },
  },
  { "nvim-mini/mini.surround", version = false },
}
