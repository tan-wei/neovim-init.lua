---@type LazyPluginSpec
local M = {
  "dasupradyumna/midnight.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "midnight"
end

return M
