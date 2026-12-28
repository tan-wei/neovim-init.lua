---@type LazyPluginSpec
local M = {
  "bngarren/checkmate.nvim",
  ft = "markdown",
}

M.opts = {
  files = {
    "todo.md",
  },
  keys = false,
  use_metadata_keymaps = false,
}

M.config = function(_, opts)
  require("checkmate").setup(opts)

  require("user.keymap.registry").attach_on_filetype("checkmate.nvim", "markdown", {
    events = { "FileType", "BufEnter" },
    pattern = { "markdown", "todo.md" },
    predicate = function(bufnr)
      return vim.fs.basename(vim.api.nvim_buf_get_name(bufnr)) == "todo.md"
    end,
  })
end

return M
