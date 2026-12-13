---@type LazyPluginSpec
local M = {
  "theJian/nvim-moonwalk",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "moonwalk"
end

M.config = true

return M
