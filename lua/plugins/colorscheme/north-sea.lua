---@type LazyPluginSpec
local M = {
  "terkelg/north-sea.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "north-sea"
end

M.config = function()
  require("northsea").setup()
end

return M
