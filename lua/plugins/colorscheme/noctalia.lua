---@type LazyPluginSpec
local M = {
  "keremimo/noctalia.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "noctalia"
end

M.config = true

return M
