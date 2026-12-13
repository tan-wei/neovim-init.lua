---@type LazyPluginSpec
local M = {
  "projekt0n/github-nvim-theme",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "github_dark",
    "github_dark_dimmed",
    "github_dark_default",
    "github_dark_high_contrast",
    "github_dark_colorblind",
    "github_dark_tritanopia",
  }
end

return M
