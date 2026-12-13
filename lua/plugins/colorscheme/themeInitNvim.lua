---@type LazyPluginSpec
local M = {
  "initsyscall/themeInitNvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "nightSyscall"
end

return M
