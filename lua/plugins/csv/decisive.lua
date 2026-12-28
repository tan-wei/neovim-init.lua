---@type LazyPluginSpec
local M = {
  "emmanueltouzery/decisive.nvim",
  ft = { "csv", "tsv" },
}

M.config = function()
  require("decisive").setup { enable_text_objects = false }
  require("user.keymap.registry").attach_on_filetype("decisive.nvim", { "csv", "tsv" })
end

return M
