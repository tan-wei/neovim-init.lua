---@type LazyPluginSpec
local M = {
  "tpope/vim-repeat",
  event = { "BufReadPost", "BufNewFile" },
}

return M
