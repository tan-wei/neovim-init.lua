---@type LazyPluginSpec
local M = {
  "bytebeast/winteriscoming.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "winteriscoming-blue",
    "winteriscoming-black",
  }
end

M.config = true

return M
