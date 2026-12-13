---@type LazyPluginSpec
local M = {
  "sponkurtus2/angelic.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "angelic"
end

M.config = true

return M
