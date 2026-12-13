---@type LazyPluginSpec
local M = {
  "webhooked/kanso.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "kanso",
    "kanso-zen",
    "kanso-ink",
    "kanso-mist",
  }
end

M.config = true

return M
