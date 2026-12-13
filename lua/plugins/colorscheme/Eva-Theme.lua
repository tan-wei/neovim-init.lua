---@type LazyPluginSpec
local M = {
  "sharpchen/Eva-Theme.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "Eva-Dark",
    "Eva-Dark-Bold",
    "Eva-Dark-Italic",
    "Eva-Dark-Italic-Bold",
  }
end

M.config = true

return M
