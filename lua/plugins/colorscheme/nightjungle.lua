---@type LazyPluginSpec
local M = {
  "tx3stn/nightjungle.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "nightjungle"
end

M.config = true

return M
