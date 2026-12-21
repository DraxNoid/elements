return {
  "iamcco/markdown-preview.nvim",
  cmd = { "MarkdownPreviewToggle", "MarkdownPreview", "MarkdownPreviewStop" },
  ft = { "markdown" },
  build = function()
    -- the plugin is lazy-loaded, so load it first or mkdp#util#install doesn't exist yet
    require("lazy").load({ plugins = { "markdown-preview.nvim" }, wait = true })
    vim.fn["mkdp#util#install"]()
  end,
}
