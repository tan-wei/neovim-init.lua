---@type LazyPluginSpec
local M = {
  "theamallalgi/zitchdog.vim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "zitchdog",
    "zitchdog-grape",
    "zitchdog-pine",
  }
end

return M
