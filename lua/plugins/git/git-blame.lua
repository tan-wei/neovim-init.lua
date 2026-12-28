---@type LazyPluginSpec
local M = {
  "f-person/git-blame.nvim",
  event = { "BufReadPost", "BufNewFile" },
}

M.opts = {
  enabled = true,
  display_virtual_text = false,
  date_format = "%r",
  message_template = "<author> (<date>)",
  ignored_filetypes = require("util.filetypes").ui_exclude { "markdown" },
  delay = 1000,
  use_blame_commit_file_urls = true,
}

return M
