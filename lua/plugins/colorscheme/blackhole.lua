---@type LazyPluginSpec
local M = {
  "biisal/blackhole",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "blackhole"
end

M.config = true

return M
