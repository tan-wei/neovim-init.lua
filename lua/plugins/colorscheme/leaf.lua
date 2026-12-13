---@type LazyPluginSpec
local M = {
  "daschw/leaf.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "leaf"
end

M.opts = {
  contrast = "high",
}

return M
