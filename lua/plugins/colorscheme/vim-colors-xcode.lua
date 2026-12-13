---@type LazyPluginSpec
local M = {
  "lunacookies/vim-colors-xcode",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "xcodedark",
    "xcodedarkhc",
  }
end

return M
