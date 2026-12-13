---@type LazyPluginSpec
local M = {
  "AstroNvim/astrotheme",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "astrodark",
    "astromars",
  }
end

M.config = true

return M
