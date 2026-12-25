---@type LazyPluginSpec
local M = {
  "rachartier/tiny-devicons-auto-colors.nvim",
  dependencies = {
    "nvim-tree/nvim-web-devicons",
  },
  event = { "BufReadPost", "BufNewFile" },
}

M.config = function()
  require("tiny-devicons-auto-colors").setup()
end

return M
