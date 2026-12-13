---@type LazyPluginSpec
local M = {
  "roerohan/orng.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "orng"
end

M.config = true

return M
