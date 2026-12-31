---@type LazyPluginSpec
local M = {
  "kevinhwang91/nvim-bqf",
  dependencies = require("user.profile").at_least "medium" and {
    "nvim-treesitter/nvim-treesitter",
    "junegunn/fzf",
  } or {
    "junegunn/fzf",
  },
  ft = "qf",
}

M.config = function()
  require("bqf").setup {
    auto_enable = true,
    auto_resize_height = true,
    preview = {
      auto_preview = true,
    },
  }
end

return M
