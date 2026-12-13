---@type LazyPluginSpec
local M = {
  "houssamouhra/pinkcodes.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "pinkcodes"
end

M.config = true

return M
