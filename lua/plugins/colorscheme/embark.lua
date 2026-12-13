---@type LazyPluginSpec
local M = {
  "embark-theme/vim",
  name = "embark",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "embark"
end

return M
