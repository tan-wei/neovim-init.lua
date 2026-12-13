---@type LazyPluginSpec
local M = {
  "Shadorain/shadotheme",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "shado"
end

return M
