---@type LazyPluginSpec
local M = {
  "benoror/gpg.nvim",
  event = { "BufReadPre *.gpg", "FileReadPre *.gpg" },
  cond = function()
    return require("util.provider").executable_exist "gpg"
  end,
}

return M
