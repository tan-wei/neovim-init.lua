---@type LazyPluginSpec
local M = {
  "WhoIsSethDaniel/mason-tool-installer.nvim",
  dependencies = {
    "mason-org/mason.nvim",
  },
  event = { "BufReadPost", "BufNewFile" },
  cmd = {
    "MasonToolsInstall",
    "MasonToolsInstallSync",
    "MasonToolsUpdate",
    "MasonToolsUpdateSync",
    "MasonToolsClean",
  },
}

M.config = function()
  if vim.g.bootstrap_skip_mason_automatic_install then
    return
  end

  local mason_packages = require "user.mason_packages"
  require("mason-tool-installer").setup {
    ensure_installed = mason_packages.filter_supported(mason_packages.tools),
    auto_update = true,
    start_delay = 3000,
    debounce_hours = 5,
    -- `tools` contains no DAP adapters; keep mason-nvim-dap unloaded until needed.
    integrations = {
      ["mason-nvim-dap"] = false,
    },
  }
end

return M
