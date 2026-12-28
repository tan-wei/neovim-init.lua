---@type LazyPluginSpec
local M = {
  "dusk1644/loong.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "loong"
  require("util.colorschemes").register "loong-blade"
end

return M
