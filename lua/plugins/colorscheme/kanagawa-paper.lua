---@type LazyPluginSpec
local M = {
  "thesimonho/kanagawa-paper",
  branch = "neovim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "kanagawa-paper-ink"
end

M.config = true

return M
