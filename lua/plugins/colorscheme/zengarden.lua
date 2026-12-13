---@type LazyPluginSpec
local M = {
  "tobi-wan-kenobi/zengarden",
  dependencies = {
    "rktjmp/lush.nvim",
  },
  lazy = true,
}

M.config = function()
  require("zengarden").setup {
    variant = "yellow",
  }
end

M.init = function()
  require("util.colorschemes").register "zengarden"
end

return M
