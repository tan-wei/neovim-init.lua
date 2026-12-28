---@type LazyPluginSpec
local M = {
  "jay-babu/colorscheme-randomizer.nvim",
  tag = "v1.0.0",
  priority = 1000,
}

M.config = function()
  local randomizer = require "colorscheme-randomizer"
  local schemes = require("util.colorschemes").sync_global()

  randomizer.setup {
    apply_scheme = false,
    -- Schemes are registered explicitly via util.colorschemes; avoid scanning
    -- all lazy plugin directories on every startup.
    plugin_strategy = "none",
    colorschemes = schemes,
  }

  local pick_random_scheme = randomizer.randomize

  randomizer.randomize = function()
    local scheme = pick_random_scheme()
    if scheme then
      vim.cmd.colorscheme(scheme)
    end
    return scheme
  end

  if not vim.g.bootstrap_skip_colorscheme_randomizer then
    local saved = randomizer.result.curr_colorscheme
    if saved and vim.tbl_contains(schemes, saved) and pcall(vim.cmd.colorscheme, saved) then
      return
    end
    if #schemes > 0 then
      pcall(randomizer.randomize)
    end
  end
end

return M
