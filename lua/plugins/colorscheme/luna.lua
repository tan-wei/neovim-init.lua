---@type LazyPluginSpec
local M = {
  "WTFox/luna.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "luna"
end

M.config = true

return M
