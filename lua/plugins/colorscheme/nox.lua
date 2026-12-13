---@type LazyPluginSpec
local M = {
  "codeomnium-x/nox.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "nox"
end

M.config = true

return M
