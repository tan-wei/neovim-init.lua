---@type LazyPluginSpec
local M = {
  "shabaraba/yozakura.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "yozakura"
end

M.opts = {
  palette = "night_blue", -- "teal_night" | "warm_gray" | "muted_rose" | "night_blue"
}

return M
