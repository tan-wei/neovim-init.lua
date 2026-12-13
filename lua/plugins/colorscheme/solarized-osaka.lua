---@type LazyPluginSpec
local M = {
  "craftzdog/solarized-osaka.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "solarized-osaka"
end

M.config = true

return M
