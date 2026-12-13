---@type LazyPluginSpec
local M = {
  "maxmx03/fluoromachine.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "fluoromachine"
end

return M
