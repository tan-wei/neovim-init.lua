---@type LazyPluginSpec
local M = {
  "dgrco/hearthlight.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "hearthlight"
end

M.opts = {
  variant = "parchment", -- "parchment" | "ember" | "cinder" | "dusk"
  italics = true,
}

return M
