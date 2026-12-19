---@type LazyPluginSpec
local M = {
  "b0o/nvim-tree-preview.lua",
  dependencies = {
    "nvim-lua/plenary.nvim",
    "3rd/image.nvim",
  },
  lazy = true,
}

M.opts = function()
  return {
    image_preview = {
      enable = require("util.provider").image_protocol_support(),
      patterns = {
        ".*%.avif$",
        ".*%.bmp$",
        ".*%.gif$",
        ".*%.heic$",
        ".*%.ico$",
        ".*%.jpeg$",
        ".*%.jpg$",
        ".*%.pdf$",
        ".*%.png$",
        ".*%.svg$",
        ".*%.webp$",
        ".*%.xpm$",
      },
    },
  }
end

return M
