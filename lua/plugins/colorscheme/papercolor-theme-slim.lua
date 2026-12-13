---@type LazyPluginSpec
local M = {
  "pappasam/papercolor-theme-slim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "PaperColorSlim"
end

return M
