---@type LazyPluginSpec
local M = {
  "jay-babu/mason-nvim-dap.nvim",
  dependencies = {
    "mason-org/mason.nvim",
  },
  cmd = { "DapInstall", "DapUninstall", "Mason" },
}

M.config = function()
  if vim.g.bootstrap_skip_mason_automatic_install then
    return
  end

  local mason_packages = require "user.mason_packages"
  require("mason-nvim-dap").setup {
    ensure_installed = mason_packages.filter_supported(mason_packages.dap_adapters),
  }
end

return M
