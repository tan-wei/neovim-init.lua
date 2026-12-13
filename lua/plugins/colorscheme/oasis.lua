---@type LazyPluginSpec
local M = {
  "uhs-robert/oasis.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "oasis-abyss",
    "oasis-cactus",
    "oasis-canyon",
    "oasis-desert",
    "oasis-dune",
    "oasis-lagoon",
    "oasis-mirage",
    "oasis-night",
    "oasis-rose",
    "oasis-sol",
    "oasis-starlight",
    "oasis-twilight",
  }
end

return M
