---@type LazyPluginSpec
local M = {
  "wadackel/vim-dogrun",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "dogrun"
end

return M
