---@type LazyPluginSpec
local M = {
  "jakewvincent/mkdnflow.nvim",
  ft = "markdown",
}

M.opts = {
  -- Keep only mkdnflow's unique link/notebook capabilities enabled; disable
  -- modules that overlap with bullets.vim, vim-table-mode, checkmate.nvim,
  -- nvim-ufo/fold-cycle, esqueleto.nvim, and central keymaps.
  modules = {
    bib = true,
    buffers = true,
    conceal = true,
    cursor = true,
    links = true,
    paths = true,
    notebook = true,
    backlinks = true,
    lists = false,
    tables = false,
    to_do = false,
    folds = false,
    foldtext = false,
    templates = false,
    maps = false,
    yaml = false,
    completion = false,
  },
  links = {
    conceal = true,
  },
}

M.config = function(_, opts)
  require("mkdnflow").setup(opts)
  require("user.keymap.registry").attach_on_filetype("mkdnflow.nvim", "markdown")
end

return M
