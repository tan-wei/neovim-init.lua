---@type LazyPluginSpec
local M = {
  "olivercederborg/poimandres.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "poimandres"
end

M.config = function()
  local p = require "poimandres.palette"
  require("poimandres").setup {
    highlight_groups = {
      CodeBlock = { bg = p.background1 },
    },
  }
end

return M
