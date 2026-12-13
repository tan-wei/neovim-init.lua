---@type LazyPluginSpec
local M = {
  "samharju/synthweave.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "synthweave"
end

return M
