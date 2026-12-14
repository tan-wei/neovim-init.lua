---@type LazyPluginSpec
local M = {
  "equalsraf/neovim-gui-shim",
  cond = function()
    return require("util.client").is_gui_client()
  end,
}

return M
