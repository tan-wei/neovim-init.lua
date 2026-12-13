---@type LazyPluginSpec
local M = {
  "scottmckendry/cyberdream.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "cyberdream"
end

return M
