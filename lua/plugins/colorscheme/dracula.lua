---@type LazyPluginSpec
local M = {
  "dracula/vim",
  name = "dracula",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "dracula"
end

return M
