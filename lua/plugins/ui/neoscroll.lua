---@type LazyPluginSpec
local M = {
  "karb94/neoscroll.nvim",
  event = "VeryLazy",
  cond = function()
    return require("util.client").is_cui_client()
  end,
}

M.opts = {
  performance_mode = true,
}

return M
