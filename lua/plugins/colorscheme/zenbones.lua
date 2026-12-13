---@type LazyPluginSpec
local M = {
  "zenbones-theme/zenbones.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "zenbones",
    "zenwritten",
    "rosebones",
    "forestbones",
    "nordbones",
    "tokyobones",
    "seoulbones",
    "duckbones",
    "zenburned",
    "kanagawabones",
  }
end

return M
