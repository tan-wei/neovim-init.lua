---@type LazyPluginSpec
local M = {
  "MarkChuCarroll/mlavender",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "mlavender"
end

return M
