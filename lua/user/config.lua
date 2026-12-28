-- User configuration file
-- This file is loaded before everything else, so all options set here
-- will be available to plugins and other configuration files.
-- Machine-local overrides live in gitignored `lua/user/local.lua`.

---@class UserConfig
---@field profile UserProfileTier
---@field completion_engine string
---@field mapleader string
---@field maplocalleader string
---@field rainbow_delimiters_color_strategy string
---@field colorful_winsep_color_mode "flow"|"static"
---@field restore_overseer_tasks boolean
---@field dashboard_open_nvim_tree boolean
---@field indent_scope_mode "both"|"scope"|"line_num"
---@field icon_provider "real-icons"|"devicons"

local profile = require "user.profile"
local active_profile = profile.current()
local local_overrides = profile.local_overrides()

---@type UserConfig
local M = {
  profile = active_profile,
  -- Completion engine: "nvim-cmp" or "blink"
  completion_engine = "blink",
  mapleader = "\\",
  maplocalleader = " ",
  -- Rainbow delimiter colors: "theme" or "fixed"
  rainbow_delimiters_color_strategy = "theme",
  -- Colorful winsep color mode: "flow" (same-hue breathing flow around CursorLineNr) or "static" (link to CursorLineNr)
  colorful_winsep_color_mode = "static",
  restore_overseer_tasks = false,
  -- Ensure nvim-tree sidebar is open on the left when the dashboard (snacks.dashboard or alpha) opens
  dashboard_open_nvim_tree = active_profile ~= "minimum",
  -- Indent scope mode:
  --   "both"     -> ibl rainbow scope + hlchunk animated rainbow chunk arrow (nested) & line_num
  --   "scope"    -> ibl rainbow scope line only (no hlchunk, no scope line_num)
  --   "line_num" -> rainbow scope line_num only over ibl background guides (no hlchunk, no scope line)
  indent_scope_mode = active_profile == "full" and "both" or "scope",
  -- File icon provider preference:
  --   "real-icons" -> prefer Kitty-graphics PNG/SVG icons when supported
  --                   (Unix + full tier + Kitty/Ghostty + ImageMagick),
  --                   falling back to nvim-web-devicons otherwise
  --   "devicons"   -> always use Nerd Font icons (nvim-web-devicons)
  icon_provider = "real-icons",
}

-- Merge any machine-local scalar overrides from lua/user/local.lua
for key, value in pairs(local_overrides) do
  if key ~= "profile" and key ~= "extra_plugins" and key ~= "disabled_plugins" and M[key] ~= nil then
    M[key] = value
  end
end

return M
