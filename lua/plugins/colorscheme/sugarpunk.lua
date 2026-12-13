---@type LazyPluginSpec
local M = {
  "nikita-edel/sugarpunk.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "sugarpunk"
end

return M
