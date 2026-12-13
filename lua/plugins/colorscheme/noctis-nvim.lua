---@type LazyPluginSpec
local M = {
  "Old-Farmer/noctis-nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "noctis",
    "noctis-vscode",
    "noctis-azureus",
    "noctis-bordo",
    "noctis-obscuro",
    "noctis-sereno",
    "noctis-uva",
    "noctis-viola",
    "noctis-minimus",
  }
end

M.config = function()
  require("noctis").setup()
end

return M
