---@type LazyPluginSpec
local M = {
  "oneslash/helix-nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "helix"
end

return M
