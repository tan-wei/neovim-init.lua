---@type LazyPluginSpec
local M = {
  "rmehri01/onenord.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "onenord"
end

return M
