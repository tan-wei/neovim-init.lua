---@type LazyPluginSpec
local M = {
  "equalsraf/neovim-gui-shim",
  cond = function()
    local client = require "util.client"
    return client.is_neovim_qt() or client.is_goneovim()
  end,
}

return M
