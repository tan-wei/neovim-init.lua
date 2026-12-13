---@type LazyPluginSpec
local M = {
  "Aejkatappaja/cendre",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "cendre"
end

M.config = function()
  require("cendre").setup {
    background = "hard", -- "hard" | "medium" | "soft"
    italic_virtual_text = true,
  }
end

return M
