---@type LazyPluginSpec
local M = {
  "dgrco/mokka.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "mokka"
end

M.opts = {
  variant = "mokka", -- "mokka" | "mariana"
}

return M
