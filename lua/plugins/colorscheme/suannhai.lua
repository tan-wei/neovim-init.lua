---@type LazyPluginSpec
local M = {
  "WeiTing1991/suannhai.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "suannhai-jiufen",
    "suannhai-lam-ni",
    "suannhai-rouiro",
    "suannhai-sumi",
    "suannhai-koiai",
  }
end

M.config = true

return M
