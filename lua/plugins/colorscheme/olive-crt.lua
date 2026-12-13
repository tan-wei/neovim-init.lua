---@type LazyPluginSpec
local M = {
  "vimcolorschemes/olive-crt.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "olive-crt"
end

M.opts = {}

return M
