---@type LazyPluginSpec
local M = {
  "3rd/image.nvim",
  enabled = require("util.package").enabled_unix_only(),
  cond = function()
    return require("util.provider").image_protocol_support()
  end,
  lazy = true,
}

M.opts = {
  tmux_show_only_in_active_window = true,
}

return M
