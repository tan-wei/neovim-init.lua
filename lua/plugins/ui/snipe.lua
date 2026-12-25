---@type LazyPluginSpec
local M = {
  "leath-dub/snipe.nvim",
  event = { "BufReadPost", "BufNewFile" },
}

M.opts = {}

return M
