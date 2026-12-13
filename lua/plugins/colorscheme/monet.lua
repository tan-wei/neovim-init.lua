---@type LazyPluginSpec
local M = {
  "fynnfluegge/monet.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "monet"
end

M.config = true

return M
