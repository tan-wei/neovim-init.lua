---@type LazyPluginSpec
local M = {
  "AlexvZyl/nordic.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "nordic"
end

M.config = function()
  require("nordic").setup {
    on_highlight = function(highlights, palette)
      highlights.PmenuSel = {
        fg = palette.white1,
        bg = palette.blue2,
        bold = true,
      }
    end,
  }
end

return M
