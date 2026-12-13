---@type LazyPluginSpec
local M = {
  "waytoopurple/fieldlights.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "fieldlights"
end

M.config = true

return M
