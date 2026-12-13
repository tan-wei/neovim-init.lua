---@type LazyPluginSpec
local M = {
  "hachy/eva01.vim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "eva01",
    "eva01-LCL",
  }
end

return M
