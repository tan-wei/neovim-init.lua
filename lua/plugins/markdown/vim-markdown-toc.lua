---@type LazyPluginSpec
local M = {
  "mzlogin/vim-markdown-toc",
  -- Load on markdown buffers as well as commands so `vmt_auto_update_on_save`
  -- can fire on `:w` without running a TOC command first.
  ft = "markdown",
  cmd = {
    "GenTocGFM",
    "GenTocGitLab",
    "GenTocRedcarpet",
    "GenTocMarked",
    "GenTocModeline",
    "UpdateToc",
    "RemoveToc",
    "TocGoto",
  },
}

M.init = function()
  local project_config = require "util.project_config"

  vim.g.vmt_auto_update_on_save = project_config.get "vmt_auto_update_on_save"
  vim.g.vmt_dont_insert_fence = project_config.get "vmt_dont_insert_fence"
  vim.g.vmt_cycle_list_item_markers = project_config.get "vmt_cycle_list_item_markers"
  vim.g.vmt_list_item_chars = project_config.get "vmt_list_item_chars"
end

M.config = function()
  require("user.keymap.registry").attach_on_filetype("vim-markdown-toc", "markdown")
end

return M
