---@type LazyPluginSpec
local M = {
  "hyperb1iss/silkcircuit",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "silkcircuit"
end

M.config = function()
  require("silkcircuit").setup {
    variant = "neon", -- Theme variant: "neon" | "vibrant" | "soft" | "glow" | "dawn"
  }
end

return M
