---@type LazyPluginSpec
local M = {
  "kshinya7/amaranth.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "amaranth"
end

return M
