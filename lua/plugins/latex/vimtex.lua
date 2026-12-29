---@type LazyPluginSpec
local M = {
  "NvimTeX/vimtex",
  lazy = false, -- NOTE: Do not lazy load the plugin
}

local function configure_viewer(configured_method)
  local os_util = require "util.os"
  local method = configured_method

  if method == nil or method == "" then
    if os_util.is_macos() then
      method = "skim"
    elseif os_util.is_windows() then
      method = "general"
    elseif os_util.is_wsl() then
      local provider = require "util.provider"
      if provider.executable_exist "SumatraPDF.exe" or not provider.executable_exist "zathura" then
        method = "general"
      else
        method = "zathura"
      end
    else
      method = "zathura"
    end
  end

  vim.g.vimtex_view_method = method

  if method == "skim" then
    vim.g.vimtex_view_skim_sync = 1
    vim.g.vimtex_view_skim_activate = 1
  elseif method == "general" then
    if os_util.is_windows() then
      vim.g.vimtex_view_general_viewer = "SumatraPDF.exe"
      vim.g.vimtex_view_general_options = "-reuse-instance -forward-search @tex @line @pdf"
    elseif os_util.is_wsl() then
      vim.g.vimtex_view_general_viewer = vim.fn.stdpath "config" .. "/scripts/vimtex_sumatrapdf_wsl.sh"
      vim.g.vimtex_view_general_options = "-forward-search @tex @line @pdf"
    end
  end
end

local function apply_vimtex_config()
  local project_config = require "util.project_config"

  configure_viewer(project_config.get "vimtex_view_method")

  local engine = project_config.get "vimtex_compiler_engine"
  local out_dir = project_config.get "vimtex_out_dir"

  vim.g.vimtex_compiler_method = "latexmk"
  vim.g.vimtex_compiler_latexmk_engines = {
    _ = engine,
  }
  vim.g.vimtex_compiler_latexmk = {
    aux_dir = "",
    out_dir = out_dir,
    callback = 1,
    continuous = 1,
    executable = "latexmk",
    options = {
      "-verbose",
      "-file-line-error",
      "-synctex=1",
      "-interaction=nonstopmode",
    },
  }

  -- Avoid popping up quickfix on harmless warnings (e.g. Overfull \hbox).
  vim.g.vimtex_quickfix_open_on_warning = 0
end

M.init = function()
  apply_vimtex_config()

  local vimtex_group = vim.api.nvim_create_augroup("user_vimtex_project_config", { clear = true })

  -- `M.init` runs before nvim-config-local sources `.nvim/nvim.lua`, so reapply
  -- VimTeX globals whenever project-local config loads, reloads, or resets.
  vim.api.nvim_create_autocmd("User", {
    group = vimtex_group,
    pattern = "ProjectConfigChanged",
    callback = apply_vimtex_config,
  })

  vim.api.nvim_create_autocmd("User", {
    group = vimtex_group,
    pattern = "VimtexEventCompiling",
    callback = function()
      require("util.task_progress").start("vimtex", { icon = "", label = "LaTeX", pattern = "sand" })
    end,
  })

  vim.api.nvim_create_autocmd("User", {
    group = vimtex_group,
    pattern = {
      "VimtexEventCompileSuccess",
      "VimtexEventCompileFailed",
      "VimtexEventCompileStopped",
    },
    callback = function()
      require("util.task_progress").stop "vimtex"
    end,
  })
end

return M
