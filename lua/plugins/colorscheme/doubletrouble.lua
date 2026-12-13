---@type LazyPluginSpec
local M = {
  "muchzill4/doubletrouble",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "doubletrouble"
end

return M
