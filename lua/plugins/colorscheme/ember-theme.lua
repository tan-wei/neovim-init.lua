---@type LazyPluginSpec
local M = {
  "ember-theme/nvim",
  name = "ember",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "ember",
    "ember-soft",
  }
end

M.config = function()
  require("ember").setup {}
end

return M
