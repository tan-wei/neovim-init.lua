---@type LazyPluginSpec
local M = {
  "b0o/nvim-tree-preview.lua",
  dependencies = (require("user.profile").is_full() and require("util.package").enabled_unix_only()) and {
    "nvim-lua/plenary.nvim",
    "3rd/image.nvim",
  } or {
    "nvim-lua/plenary.nvim",
  },
  lazy = true,
}

M.opts = function()
  return {
    image_preview = {
      enable = require("user.profile").is_full() and require("util.provider").image_protocol_support(),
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
