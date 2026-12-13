---@type LazyPluginSpec
local M = {
  "tan-wei/zimablue.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "zimablue",
    "zimablue-pool",
    "zimablue-storm",
    "zimablue-sunset",
    "zimablue-volcano",
  }
end

return M
