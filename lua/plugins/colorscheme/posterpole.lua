---@type LazyPluginSpec
local M = {
  "ilof2/posterpole.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "posterpole"
end

M.config = true

return M
