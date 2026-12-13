---@type LazyPluginSpec
local M = {
  "pablobfonseca/cyberpunk-theme",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "cyberpunk"
end

M.config = function()
  require("cyberpunk").setup()
end

return M
