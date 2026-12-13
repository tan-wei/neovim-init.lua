---@type LazyPluginSpec
local M = {
  "DanielEliasib/sweet-fusion",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "sweet-fusion"
end

M.opts = {
  transparency = false,
  dim_inactive = true,
}

return M
