---@type LazyPluginSpec
local M = {
  "code-2026-theme/nvim",
  name = "code-2026-theme",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "dark-2026"
end

M.config = function()
  require("code-2026").setup {
    background = "dark",
    dim_inactive = false,
  }
end

return M
