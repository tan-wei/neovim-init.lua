---@type LazyPluginSpec
local M = {
  "chrisatmachine/nvcode-color-schemes.vim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "nvcode",
    "snazzy",
    "xoria",
  }
end

return M
