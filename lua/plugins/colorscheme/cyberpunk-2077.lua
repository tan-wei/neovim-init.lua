---@type LazyPluginSpec
local M = {
  "followLemmi/cyberpunk-2077.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "cyberpunk-2077"
end

M.config = function()
  require("cyberpunk-2077").setup()
end

return M
