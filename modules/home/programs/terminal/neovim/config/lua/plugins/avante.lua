return {
  "yetone/avante.nvim",
  enabled = false,
  event = "VeryLazy",
  version = false, -- Never set this value to "*"! Never!
  opts = {
    -- add any opts here
    -- for example
    providers = {
      copilot = {
        model = "gpt-4.1",
      },
      ["copilot-fast"] = {
        __inherited_from = "copilot",
        model = "gemini-2.0-flash",
      },
    },
    provider = "copilot",
    cursor_applying_provider = "copilot-fast",
    auto_suggestion_provider = "copilot-fast",
    memory_summary_provider = "copilot",
    behaviour = {
      auto_suggestions = true,
      enable_claude_planning_mode = true,
      enable_claude_text_editor_tool_mode = true,
    },
    windows = {
      sidebar_header = {
        enable = false,
      },
    },
    disabled_tools = {
      "list_files", -- Built-in file operations
      "search_files",
      "read_file",
      "create_file",
      "rename_file",
      "delete_file",
      "create_dir",
      "rename_dir",
      "delete_dir",
    },
    mappings = {
      ---@class AvanteConflictMappings
      suggestion = {
        accept = "<M-CR>",
      },
    },
  },
  config = function()
    require("avante").setup({
      system_prompt = function()
        local hub = require("mcphub").get_hub_instance()
        return hub and hub:get_active_servers_prompt() or ""
      end,
      custom_tools = function()
        return {
          require("mcphub.extensions.avante").mcp_tool(),
        }
      end,
    })
  end,
  -- if you want to build from source then do `make BUILD_FROM_SOURCE=true`
  build = "make",
  -- build = "powershell -ExecutionPolicy Bypass -File Build.ps1 -BuildFromSource false" -- for windows
  dependencies = {
    "nvim-treesitter/nvim-treesitter",
    "stevearc/dressing.nvim",
    "nvim-lua/plenary.nvim",
    "MunifTanjim/nui.nvim",
    --- The below dependencies are optional,
    "nvim-mini/mini.pick", -- for file_selector provider mini.pick
    "nvim-telescope/telescope.nvim", -- for file_selector provider telescope
    "hrsh7th/nvim-cmp", -- autocompletion for avante commands and mentions
    "ibhagwan/fzf-lua", -- for file_selector provider fzf
    "nvim-tree/nvim-web-devicons", -- or echasnovski/mini.icons
    {
      -- for providers='copilot'
      "zbirenbaum/copilot.lua",
      opts = {
        suggestion = {
          enabled = false, -- disable copilot suggestions
        },
        panel = {
          enabled = false, -- disable copilot panel
          keymap = {
            open = "",
          },
        },
        filetypes = {
          ["*"] = false, -- disable copilot for all filetypes
        },
      },
    },
    {
      -- support for image pasting
      "HakonHarnes/img-clip.nvim",
      event = "VeryLazy",
      opts = {
        -- recommended settings
        default = {
          embed_image_as_base64 = false,
          prompt_for_file_name = false,
          drag_and_drop = {
            insert_mode = true,
          },
          -- required for Windows users
          use_absolute_path = true,
        },
      },
    },
    {
      -- Make sure to set this up properly if you have lazy=true
      "MeanderingProgrammer/render-markdown.nvim",
      opts = {
        file_types = { "markdown", "Avante" },
      },
      ft = { "markdown", "Avante" },
    },
  },
}
