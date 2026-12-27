---@type LazyPluginSpec
local M = {
  "Owen-Dechow/videre.nvim",
  cmd = "Videre",
  dependencies = {
    "Owen-Dechow/graph_view_yaml_parser", -- YAML support
    "Owen-Dechow/graph_view_toml_parser", -- TOML support
    "a-usr/xml2lua.nvim", -- XML support
  },
  opts = {
    box_style = "rounded",
  },
}

return M
