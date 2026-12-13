---@type LazyPluginSpec
local M = {
  "nyngwang/nvimgelion",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "nvimgelion"
end

return M
