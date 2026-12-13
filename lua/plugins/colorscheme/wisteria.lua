---@type LazyPluginSpec
local M = {
  "masisz/wisteria.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "wisteria"
end

M.config = function()
  require("wisteria").setup()
end

return M
