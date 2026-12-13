---@type LazyPluginSpec
local M = {
  "ph1losof/morta.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "morta"
end

M.config = true

return M
