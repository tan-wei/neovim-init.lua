---@type LazyPluginSpec
local M = {
  "mason-org/mason.nvim",
  dependencies = {
    "mason-org/mason-lspconfig.nvim",
  },
  event = { "BufReadPre", "BufNewFile" },
  cmd = {
    "Mason",
    "MasonInstall",
    "MasonUninstall",
    "MasonUninstallAll",
    "MasonLog",
    "MasonUpdate",
  },
}

M.init = function()
  -- Expose Mason-installed executables on PATH without loading mason.nvim eagerly.
  local mason_bin = vim.fs.joinpath(vim.fn.stdpath "data", "mason", "bin")
  local sep = require("util.os").is_windows() and ";" or ":"
  local path = vim.env.PATH or ""
  if not vim.tbl_contains(vim.split(path, sep, { plain = true }), mason_bin) then
    vim.env.PATH = mason_bin .. (path ~= "" and (sep .. path) or "")
  end
end

M.config = function()
  local skip_automatic_install = vim.g.bootstrap_skip_mason_automatic_install

  local settings = {
    ui = {
      border = "rounded",
      icons = {
        package_installed = "✓",
        package_pending = "➜",
        package_uninstalled = "✗",
      },
    },
    log_level = vim.log.levels.INFO,
    max_concurrent_installers = 4,
    registry_cache = {
      refresh = not skip_automatic_install,
    },
  }

  -- Must run before mason_packages.filter_supported() / mason-lspconfig so
  -- mason-registry sources are initialized before mappings are cached.
  require("mason").setup(settings)

  if skip_automatic_install then
    return
  end

  local mason_packages = require "user.mason_packages"
  local ensure_installed_servers = mason_packages.filter_supported(mason_packages.lsp_servers)

  require("mason-lspconfig").setup {
    ensure_installed = ensure_installed_servers,
    automatic_enable = false,
  }
end

return M
