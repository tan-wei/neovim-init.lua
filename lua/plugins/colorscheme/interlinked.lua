---@type LazyPluginSpec
local M = {
  "daaanny90/interlinked.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "interlinked"
end

M.opts = {
  bold_keyowrds = true,
}

return M
