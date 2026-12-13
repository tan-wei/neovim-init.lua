---@type LazyPluginSpec
local M = {
  "oonamo/ef-themes.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "ef-autumn",
    "ef-bio",
    "ef-cherie",
    "ef-dark",
    "ef-dream",
    "ef-duo-dark",
    "ef-elea-dark",
    "ef-maris-dark",
    "ef-melissa-dark",
    "ef-night",
    "ef-owl",
    "ef-rosa",
    "ef-symbiosis",
    "ef-trio-dark",
    "ef-tritanopia-dark",
    "ef-winter",
  }
end

return M
