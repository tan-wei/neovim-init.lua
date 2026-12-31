---@type LazyPluginSpec
local M = {
  "gregorias/toggle.nvim",
  dependencies = {
    "folke/which-key.nvim",
  },
  event = { "BufReadPost", "BufNewFile" },
}

M.config = function()
  local toggle = require "toggle"
  local profile = require "user.profile"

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
  if profile.is_plugin_active "hardtime.nvim" then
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
  end

  -- Indent Blankline + hlchunk
  register_on_off("i", "indent-blankline", function()
    if not package.loaded["ibl.config"] then
      return true
    end
    return require("ibl.config").get_config(0).enabled == true
  end, function(new_value)
    require("ibl").setup_buffer(0, { enabled = new_value })
    if package.loaded["hlchunk"] and vim.g.indent_scope_mode == "both" then
      pcall(vim.cmd, new_value and "EnableHLChunk" or "DisableHLChunk")
      pcall(vim.cmd, new_value and "EnableHLLineNum" or "DisableHLLineNum")
    end
  end)

  -- Render Markdown (render-markdown.nvim, global)
  if profile.is_plugin_active "render-markdown.nvim" then
    local saved_headlines_markdown = nil
    local function sync_headlines_for_markdown(render_enabled)
      local headlines = package.loaded["headlines"]
      if not headlines or type(headlines.config) ~= "table" then
        return
      end
      if render_enabled then
        if headlines.config.markdown then
          saved_headlines_markdown = headlines.config.markdown
          headlines.config.markdown = false
        end
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
          if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].filetype == "markdown" then
            vim.api.nvim_buf_clear_namespace(buf, headlines.namespace, 0, -1)
          end
        end
      elseif saved_headlines_markdown ~= nil then
        headlines.config.markdown = saved_headlines_markdown
        saved_headlines_markdown = nil
        if vim.bo.filetype == "markdown" then
          pcall(headlines.refresh)
        end
      end
    end

    register_on_off("m", "render-markdown", function()
      if not package.loaded["render-markdown.state"] then
        return false
      end
      return require("render-markdown.api").get() == true
    end, function(new_value)
      if not new_value and not package.loaded["render-markdown"] then
        return
      end
      sync_headlines_for_markdown(new_value)
      require("render-markdown.api").set(new_value)
    end)
  end

  -- Pin buffer (syncs nvim-early-retirement + bufferline pin)
  register_on_off("p", "pin buffer", function()
    local ok, val = pcall(vim.api.nvim_buf_get_var, 0, "ignore_early_retirement")
    if ok and val then
      return true
    end
    if package.loaded["bufferline.groups"] then
      return require("bufferline.groups")._is_pinned { id = vim.api.nvim_get_current_buf() }
    end
    return false
  end, function(new_value)
    local bufnr = vim.api.nvim_get_current_buf()
    vim.api.nvim_buf_set_var(bufnr, "ignore_early_retirement", new_value)
    if package.loaded["bufferline.groups"] then
      local groups = require "bufferline.groups"
      local element = { id = bufnr }
      local is_pinned = groups._is_pinned(element)
      if new_value and not is_pinned then
        groups.add_element("pinned", element)
        require("bufferline.ui").refresh()
      elseif not new_value and is_pinned then
        groups.remove_element("pinned", element)
        require("bufferline.ui").refresh()
      end
    end
  end)

  -- Spell check (window)
  register_on_off("S", "spell check", function()
    return vim.wo.spell
  end, function(new_value)
    vim.wo.spell = new_value
  end)

  -- Twilight focus dimming (global)
  if profile.is_plugin_active "twilight.nvim" then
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
  end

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

  -- TunnelVision symbol focus dimming (buffer)
  if profile.is_plugin_active "tunnelvision.nvim" then
    register_on_off("v", "tunnel vision", function()
      return package.loaded["tunnelvision"] ~= nil and require("tunnelvision").is_active() == true
    end, function(new_value)
      if not new_value and not package.loaded["tunnelvision"] then
        return
      end
      if new_value then
        require("tunnelvision").on()
      else
        require("tunnelvision").off()
      end
    end)
  end

  -- LSP diagnostics (buffer)
  register_on_off("x", "diagnostics", function()
    return vim.diagnostic.is_enabled { bufnr = 0 }
  end, function(new_value)
    vim.diagnostic.enable(new_value, { bufnr = 0 })
  end)
end

return M
