---@type LazyPluginSpec
local M = {
  "gregorias/toggle.nvim",
  dependencies = {
    "folke/which-key.nvim",
  },
  event = "VeryLazy",
}

M.config = function()
  local toggle = require "toggle"

  toggle.setup {
    keymaps = {
      toggle_option_prefix = "yo",
      previous_option_prefix = "[o",
      next_option_prefix = "]o",
      status_dashboard = "yos",
    },
    keymap_registry = require("toggle.keymap").keymap_registry(),
    notify_on_set_default_option = true,
  }

  local function register_on_off(key, name, get_state, set_state)
    toggle.register(
      key,
      toggle.option.NotifyOnSetOption(toggle.option.OnOffOption {
        name = name,
        get_state = get_state,
        set_state = set_state,
      })
    )
  end

  -- Built-in options from toggle.nvim:
  -- b (background), cl (conceallevel), d (diff), D (diff all), l (list),
  -- n (number), r (relativenumber), w (wrap), - (cursorline), s (status dashboard).

  -- AutoSession autosave (global)
  register_on_off("a", "auto-session autosave", function()
    if not package.loaded["auto-session.config"] then
      return false
    end
    return require("auto-session.config").auto_save == true
  end, function(new_value)
    require("auto-session.config").auto_save = new_value
  end)

  -- Autoformat on save (buffer)
  register_on_off("f", "autoformat (buffer)", function()
    return not (vim.b.disable_autoformat or vim.g.disable_autoformat)
  end, function(new_value)
    if new_value then
      vim.b.disable_autoformat = false
      vim.g.disable_autoformat = false
    else
      vim.b.disable_autoformat = true
    end
  end)

  -- Autoformat on save (global)
  register_on_off("F", "autoformat (global)", function()
    return not vim.g.disable_autoformat
  end, function(new_value)
    vim.g.disable_autoformat = not new_value
  end)

  -- Gitsigns current line blame (global)
  register_on_off("g", "git line blame", function()
    if not package.loaded["gitsigns.config"] then
      return false
    end
    return require("gitsigns.config").config.current_line_blame == true
  end, function(new_value)
    require("gitsigns").toggle_current_line_blame(new_value)
  end)

  -- LSP inlay hints (buffer)
  register_on_off("h", "inlay hints", function()
    return vim.lsp.inlay_hint.is_enabled { bufnr = 0 }
  end, function(new_value)
    vim.lsp.inlay_hint.enable(new_value, { bufnr = 0 })
  end)

  -- Hardtime keymap training (global)
  register_on_off("H", "hardtime", function()
    return package.loaded["hardtime"] ~= nil and require("hardtime").is_plugin_enabled == true
  end, function(new_value)
    if not new_value and not package.loaded["hardtime"] then
      return
    end
    local hardtime = require "hardtime"
    if new_value then
      hardtime.enable()
    else
      hardtime.disable()
    end
  end)

  -- Indent Blankline (buffer)
  register_on_off("i", "indent-blankline", function()
    if not package.loaded["ibl.config"] then
      return true
    end
    return require("ibl.config").get_config(0).enabled == true
  end, function(new_value)
    require("ibl").setup_buffer(0, { enabled = new_value })
  end)

  -- Pin buffer (vim-early-retirement: ignore_early_retirement)
  register_on_off("p", "pin buffer", function()
    local ok, val = pcall(vim.api.nvim_buf_get_var, 0, "ignore_early_retirement")
    return ok and val or false
  end, function(new_value)
    vim.api.nvim_buf_set_var(0, "ignore_early_retirement", new_value)
  end)

  -- Spell check (window)
  register_on_off("S", "spell check", function()
    return vim.wo.spell
  end, function(new_value)
    vim.wo.spell = new_value
  end)

  -- Twilight focus dimming (global)
  register_on_off("t", "twilight", function()
    return package.loaded["twilight.view"] ~= nil and require("twilight.view").enabled == true
  end, function(new_value)
    if not new_value and not package.loaded["twilight.view"] then
      return
    end
    if new_value then
      require("twilight").enable()
    else
      require("twilight").disable()
    end
  end)

  -- Table Mode (vim-table-mode, buffer)
  register_on_off("T", "table mode", function()
    local ok, val = pcall(vim.api.nvim_buf_get_var, 0, "table_mode_active")
    return ok and (val == 1 or val == true) or false
  end, function(new_value)
    if not new_value and vim.g.loaded_table_mode ~= 1 then
      return
    end
    vim.cmd(new_value and "TableModeEnable" or "TableModeDisable")
  end)

  -- LSP diagnostics (buffer)
  register_on_off("x", "diagnostics", function()
    return vim.diagnostic.is_enabled { bufnr = 0 }
  end, function(new_value)
    vim.diagnostic.enable(new_value, { bufnr = 0 })
  end)
end

return M
