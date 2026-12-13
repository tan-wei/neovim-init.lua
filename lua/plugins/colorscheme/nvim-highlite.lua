---@type LazyPluginSpec
local M = {
  "Iron-E/nvim-highlite",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "highlite",
    "highlite-ayu",
    "highlite-everforest",
    "highlite-gruvbox",
    "highlite-gruvbox-material",
    "highlite-iceberg",
    "highlite-molokai",
    "highlite-papercolor",
    "highlite-seoul256",
    "highlite-solarized8",
    "highlite-sonokai",
  }
end

return M
