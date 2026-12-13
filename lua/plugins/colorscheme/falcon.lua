---@type LazyPluginSpec
local M = {
  "fenetikm/falcon",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "falcon"
end

return M
