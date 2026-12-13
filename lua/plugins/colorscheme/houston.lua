---@type LazyPluginSpec
local M = {
  "devbydaniel/houston.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "houston"
end

M.config = true

return M
