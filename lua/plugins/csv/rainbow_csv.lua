---@type LazyPluginSpec
local M = {
  "mechatroner/rainbow_csv",
  ft = { "csv", "tsv" },
}

local function apply_csv_rainbow_links()
  local rainbow = require "util.rainbow"
  rainbow.setup()

  -- Preserve colorscheme-native `csvCol1..8` when defined; otherwise link
  -- cleanly to the shared theme-native `RainbowDelimiter*` palette.
  for i, slot in ipairs(rainbow.SLOTS) do
    vim.api.nvim_set_hl(0, "csvCol" .. i, { link = slot.delimiter, default = true })
  end
  vim.api.nvim_set_hl(0, "csvCol8", { link = "Comment", default = true })
end

M.init = function()
  -- By linking to csvColN directly, any colorscheme customizations to those
  -- groups are automatically reflected in rainbow_csv as well.
  vim.g.rcsv_colorlinks = {
    "csvCol1",
    "csvCol2",
    "csvCol3",
    "csvCol4",
    "csvCol5",
    "csvCol6",
    "csvCol7",
    "csvCol8",
    "NONE",
    "Title",
  }
end

M.config = function()
  apply_csv_rainbow_links()

  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("UserRainbowCsvThemeLinks", { clear = true }),
    callback = apply_csv_rainbow_links,
  })
end

return M
