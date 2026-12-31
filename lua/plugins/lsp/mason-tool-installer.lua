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

  local mti = require "mason-tool-installer"
  local mason_packages = require "user.mason_packages"
  mti.setup {
    ensure_installed = mason_packages.filter_supported(mason_packages.tools),
    auto_update = true,
    start_delay = 3000,
    debounce_hours = 5,
    -- `tools` contains no DAP adapters; keep mason-nvim-dap unloaded until needed.
    integrations = {
      ["mason-nvim-dap"] = false,
    },
  }

  -- Upstream only hooks `VimEnter`; since this spec lazy-loads on BufReadPost/BufNewFile
  -- (after VimEnter on dashboard startups), invoke `run_on_start()` explicitly here.
  if vim.v.vim_did_enter == 1 then
    mti.run_on_start()
  end
end

return M
