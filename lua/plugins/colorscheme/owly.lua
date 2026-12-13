---@type LazyPluginSpec
local M = {
  "OwlfaceGames/owly.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "owly"
end

return M
