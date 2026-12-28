---@type LazyPluginSpec
local M = {
  -- "zbirenbaum/neodim",
  "ALVAROPING1/neodim", -- maintainance fork
  branch = "fix-nvim-0.11",
  event = "LspAttach",
}

M.config = function()
  require("neodim").setup {
    refresh_delay = 75,
    alpha = 0.75,
    blend_color = "#000000",
    hide = {
      underline = true,
      virtual_text = true,
      signs = true,
    },
    regex = {
      "[uU]nused",
      "[nN]ever [rR]ead",
      "[nN]ot [rR]ead",
    },
    priority = 128,
    disable = require("util.filetypes").ui_exclude(),
  }
end

return M
