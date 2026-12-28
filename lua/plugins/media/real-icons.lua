---@type LazyPluginSpec
local M = {
  "Mirsmog/real-icons.nvim",
  enabled = require("util.package").enabled_unix_only(),
  cond = function()
    local provider = require "util.provider"
    return require("user.config").icon_provider == "real-icons"
      and provider.kitty_graphics_support()
      and provider.executable_exist "magick"
  end,
  build = ":RealIcons install",
  event = "VeryLazy",
  cmd = "RealIcons",
}

-- Built-in real-icons.nvim integrations keyed by lazy plugin name.
local BUILTIN_INTEGRATIONS = {
  ["bufferline.nvim"] = "bufferline",
  ["lualine.nvim"] = "lualine",
  ["nvim-tree.lua"] = "nvim_tree",
  ["fzf-lua"] = "fzf_lua",
  ["snacks.nvim"] = "snacks_picker",
}

local function refresh_dropbars()
  local ok, bar_utils = pcall(require, "dropbar.utils.bar")
  if not ok or type(bar_utils.get) ~= "function" then
    return
  end
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    local bar = bar_utils.get { win = win }
    if bar and type(bar.update) == "function" then
      pcall(bar.update, bar)
    end
  end
end

local function attach_dropbar(real_icons)
  local ok, configs = pcall(require, "dropbar.configs")
  if not ok or not configs.opts or not configs.opts.icons or not configs.opts.icons.kinds then
    return false
  end

  local kinds = configs.opts.icons.kinds
  if kinds._real_icons_patched then
    return true
  end

  local orig_dir_icon = kinds.dir_icon
  local orig_file_icon = kinds.file_icon

  kinds.dir_icon = function(path)
    if real_icons.is_supported() and type(path) == "string" and path ~= "" then
      local seg = real_icons.segment("directory", path)
      if seg and seg.text and seg.text ~= "" then
        return seg.text .. " ", seg.hl
      end
    end
    if type(orig_dir_icon) == "function" then
      return orig_dir_icon(path)
    end
    return kinds.symbols.Folder, "DropBarIconKindFolder"
  end

  kinds.file_icon = function(path)
    if real_icons.is_supported() and type(path) == "string" and path ~= "" then
      local seg = real_icons.segment("file", path)
      if seg and seg.text and seg.text ~= "" then
        return seg.text .. " ", seg.hl
      end
    end
    if type(orig_file_icon) == "function" then
      return orig_file_icon(path)
    end
    return kinds.symbols.File, "DropBarIconKindFile"
  end

  kinds._real_icons_patched = true
  refresh_dropbars()
  return true
end

local function refresh_trouble()
  local ok, view_mod = pcall(require, "trouble.view")
  if not ok or type(view_mod._views) ~= "table" then
    return
  end
  for view in pairs(view_mod._views) do
    if view and type(view.render) == "function" then
      pcall(view.render, view)
    end
  end
end

local function attach_trouble(real_icons)
  local ok, format = pcall(require, "trouble.format")
  if not ok or not format.formatters or type(format.formatters.file_icon) ~= "function" then
    return false
  end

  if format.formatters._real_icons_patched then
    return true
  end

  local orig_file_icon = format.formatters.file_icon
  format.formatters.file_icon = function(ctx)
    local item = ctx and ctx.item
    local filename = item and item.filename
    if real_icons.is_supported() and type(filename) == "string" and filename ~= "" then
      local seg = real_icons.segment("file", filename)
      if seg and seg.text and seg.text ~= "" then
        return { text = seg.text .. " ", hl = seg.hl }
      end
    end
    return orig_file_icon(ctx)
  end

  format.formatters._real_icons_patched = true
  refresh_trouble()
  return true
end

-- Extra self-contained adapters (zero edits needed in target plugin specs).
local CUSTOM_ADAPTERS = {
  ["dropbar.nvim"] = attach_dropbar,
  ["trouble.nvim"] = attach_trouble,
}

M.config = function()
  local pkg = require "util.package"
  local real_icons = require "real-icons"

  -- oil hooks FileType=oil lazily without forcing oil.nvim to load.
  local integrations = {
    oil = true,
  }
  local pending_builtin = {}
  local pending_custom = {}
  local active_custom = {}

  for plugin, key in pairs(BUILTIN_INTEGRATIONS) do
    if pkg.is_loaded(plugin) then
      integrations[key] = true
    else
      pending_builtin[plugin] = key
    end
  end

  real_icons.setup {
    integrations = integrations,
  }

  for plugin, attach in pairs(CUSTOM_ADAPTERS) do
    if pkg.is_loaded(plugin) then
      if attach(real_icons) then
        active_custom[plugin] = true
      end
    else
      pending_custom[plugin] = attach
    end
  end

  local group = vim.api.nvim_create_augroup("UserRealIconsIntegrations", { clear = true })

  if next(pending_builtin) ~= nil or next(pending_custom) ~= nil then
    vim.api.nvim_create_autocmd("User", {
      group = group,
      pattern = "LazyLoad",
      callback = function(ev)
        local plugin = ev.data
        local builtin_key = pending_builtin[plugin]
        if builtin_key then
          pending_builtin[plugin] = nil
          vim.schedule(function()
            real_icons.enable_integration(builtin_key)
          end)
        end
        local custom_attach = pending_custom[plugin]
        if custom_attach then
          pending_custom[plugin] = nil
          vim.schedule(function()
            if custom_attach(real_icons) then
              active_custom[plugin] = true
            end
          end)
        end
      end,
    })
  end

  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "RealIconsUpdated",
    callback = function()
      if active_custom["dropbar.nvim"] then
        refresh_dropbars()
      end
      if active_custom["trouble.nvim"] then
        refresh_trouble()
      end
    end,
  })
end

return M
