---@type LazyPluginSpec
local M = {
  "igorgue/danger",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "danger_dark"
end

M.config = true

return M
