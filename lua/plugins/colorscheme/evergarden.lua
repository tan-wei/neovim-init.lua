---@type LazyPluginSpec
local M = {
  "evergardentheme/nvim",
  name = "evergarden",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "evergarden"
end

M.opts = {
  transparent_background = false,
  contrast_dark = "medium", -- 'hard'|'medium'|'soft'
  override_terminal = true,
  style = {
    tabline = { reverse = true, color = "green" },
    search = { reverse = false, inc_reverse = true },
    types = { italic = true },
    keyword = { italic = true },
    comment = { italic = true },
  },
  overrides = {}, -- add custom overrides
}

return M
