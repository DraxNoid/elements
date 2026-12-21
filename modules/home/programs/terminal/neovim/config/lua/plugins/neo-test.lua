return {
  "nvim-neotest/neotest",
  enabled = false,
  dependencies = {
    "nvim-neotest/nvim-nio",
    "V13Axel/neotest-pest",
    "nvim-lua/plenary.nvim", -- For running custom commands
  },
  config = function()
    local neotest = require("neotest")

    -- Function to run custom make commands
    local function run_custom_make_command(command)
      vim.fn.system(command)
      vim.notify("Running: " .. command, vim.log.levels.INFO)
    end

    neotest.setup({
      adapters = {
        require("neotest-pest")({
          pest_cmd = "~/.config/nvim/neotest-pest.sh",
        }),
      },
      -- Custom test runners for make commands
      custom_runners = {
        make_test = function(args)
          local test_file = args.file or ""
          run_custom_make_command("make test " .. test_file)
        end,
        make_test_filter = function(args)
          local filter = args.filter or ""
          run_custom_make_command("make test FILTER=" .. filter)
        end,
      },
    })
  end,
  keys = {
    -- Original neotest commands
    {
      "<leader>tn",
      function()
        require("neotest").run.run()
      end,
      desc = "Run nearest test",
    },
    {
      "<leader>tf",
      function()
        require("neotest").run.run(vim.fn.expand("%"))
      end,
      desc = "Run all tests in current file",
    },
    -- Custom make command keybindings
    {
      "<leader>tm",
      function()
        local file = vim.fn.expand("%")
        require("neotest").custom_runners.make_test({ file = file })
      end,
      desc = "Run make test for current file",
    },
    {
      "<leader>tM",
      function()
        require("neotest").custom_runners.make_test({})
      end,
      desc = "Run all make tests",
    },
    {
      "<leader>tf",
      function()
        -- Get the test name under cursor
        local test_name = require("neotest").run.get_test_name_at_cursor()
        if test_name then
          require("neotest").custom_runners.make_test_filter({ filter = test_name })
        else
          vim.notify("No test found under cursor", vim.log.levels.WARN)
        end
      end,
      desc = "Run make test with filter for test under cursor",
    },
  },
}
