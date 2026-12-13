---@type LazyPluginSpec
local M = {
  "stefanopitton/flow.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "flow"
end

M.config = true

return M
