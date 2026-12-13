---@type LazyPluginSpec
local M = {
  "theacodes/witchhazel",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "witchhazel"
end

return M
