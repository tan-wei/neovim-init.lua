---@type LazyPluginSpec
local M = {
  "ATTron/bebop.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "bebop"
end

M.opts = {
  transparent = false,
  terminal_colors = true,
  preset = "spike", -- "default", "spike", or "faye"
}

return M
