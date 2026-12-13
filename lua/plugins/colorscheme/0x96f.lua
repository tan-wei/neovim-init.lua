---@type LazyPluginSpec
local M = {
  "0x96f-org/0x96f.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "0x96f"
end

return M
