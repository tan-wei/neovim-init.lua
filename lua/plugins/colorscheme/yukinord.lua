---@type LazyPluginSpec
local M = {
  "adibhanna/yukinord.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "yukinord"
end

M.config = true

return M
