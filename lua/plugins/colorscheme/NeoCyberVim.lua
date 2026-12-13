---@type LazyPluginSpec
local M = {
  "DonJulve/NeoCyberVim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "NeoCyberVim"
end

M.config = true

return M
