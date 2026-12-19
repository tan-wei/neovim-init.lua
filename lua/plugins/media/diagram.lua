---@type LazyPluginSpec
local M = {
  "3rd/diagram.nvim",
  dependencies = {
    "3rd/image.nvim",
  },
  enabled = require("util.package").enabled_unix_only(),
  cond = function()
    return require("util.provider").image_protocol_support()
  end,
  ft = { "markdown", "norg" },
}

M.opts = {}

return M
