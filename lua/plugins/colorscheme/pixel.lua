---@type LazyPluginSpec
local M = {
  "bjarneo/pixel.nvim",
  lazy = true,
}

M.init = function()
  if require("util.client").is_cui_client() then
    require("util.colorschemes").register "pixel"
  end
end

return M
