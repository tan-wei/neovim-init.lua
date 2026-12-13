---@type LazyPluginSpec
local M = {
  "2nthony/vitesse.nvim",
  dependencies = {
    "tjdevries/colorbuddy.nvim",
  },
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "vitesse"
end

return M
