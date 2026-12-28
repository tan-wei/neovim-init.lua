---@type LazyPluginSpec
local M = {
  "benoror/gpg.nvim",
  event = { "BufReadPre *.gpg", "FileReadPre *.gpg" },
  cond = function()
    return vim.fn.executable "gpg" == 1
  end,
}

return M
