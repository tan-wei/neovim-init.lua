---@type LazyPluginSpec
local M = {
  "LucaasHenrique/irwtsayh.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "irwtsayh"
end

return M
