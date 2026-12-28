---@type LazyPluginSpec
local M = {
  "karawangdev/Karawang-theme",
  lazy = true,
}

M.init = function(plugin)
  vim.opt.rtp:append(plugin.dir .. "/ports/neovim")
  require("util.colorschemes").register {
    "karawang-sanggabuana",
    "karawang-industrial",
  }
end

return M
