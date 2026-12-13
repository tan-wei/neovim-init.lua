---@type LazyPluginSpec
local M = {
  "Mofiqul/vscode.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "vscode"
end

M.config = true

return M
