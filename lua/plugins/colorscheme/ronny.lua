---@type LazyPluginSpec
local M = {
  "judaew/ronny.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "ronny"
end

M.config = function()
  require("ronny").setup {
    display = {
      monokai_original = false,
      only_CursorLineNr = true,
      hi_relativenumber = true,
      hi_unfocus_window = false,
      hi_formatted_text = true,
      hi_comment_italic = true,
    },
  }
end

return M
