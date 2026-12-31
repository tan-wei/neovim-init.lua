---@type vim.lsp.Config
local M = {
  before_init = function(_, config)
    config.settings = config.settings or {}
    config.settings.yaml = config.settings.yaml or {}
    config.settings.yaml.schemas = require("schemastore").yaml.schemas()
  end,
  settings = {
    yaml = {
      schemaStore = {
        enable = false,
        url = "",
      },
    },
  },
}

return M
