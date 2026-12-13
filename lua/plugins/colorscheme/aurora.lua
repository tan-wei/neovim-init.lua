---@type LazyPluginSpec
local M = {
  "ray-x/aurora",
  lazy = true,
}

M.init = function()
  vim.g.aurora_italic = 1
  vim.g.aurora_transparent = 1
  vim.g.aurora_bold = 1
  vim.g.aurora_darker = 1
  require("util.colorschemes").register "aurora"
end

return M
