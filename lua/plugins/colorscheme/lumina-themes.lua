---@type LazyPluginSpec
local M = {
  "RazikSF/lumina-themes",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "lumina-aurora-dark",
    "lumina-canopy-dark",
    "lumina-cherenkov-dark",
    "lumina-dusk-dark",
    "lumina-ember-dark",
    "lumina-espresso-dark",
    "lumina-harbor-dark",
    "lumina-lagoon-dark",
    "lumina-nebula-dark",
    "lumina-olive-dark",
    "lumina-oxblood-dark",
    "lumina-parchment-dark",
    "lumina-polaire-dark",
    "lumina-quartz-dark",
    "lumina-rayleigh-dark",
    "lumina-vitrail-dark",
  }
end

return M
