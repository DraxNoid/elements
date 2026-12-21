return {
  "nvim-neo-tree/neo-tree.nvim",
  keys = {
    { "<leader>e", ":Neotree float reveal<cr>" },
  },
  opts = {
    window = {
      position = "float",
      width = 40,
      height = 20,
    },
    filesystem = {
      follow_current_file = {
        enabled = true,
      },
      filtered_items = {
        visible = true,
        show_hidden_count = true,
        hide_dotfiles = false,
        hide_gitignored = false,
        hide_by_name = {
          -- '.git',
          ".DS_Store",
          -- 'thumbs.db',
        },
      },
    },
  },
}
