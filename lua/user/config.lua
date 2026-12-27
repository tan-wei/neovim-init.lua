-- User configuration file
-- This file is loaded before everything else, so all options set here
-- will be available to plugins and other configuration files.

---@class UserConfig
---@field completion_engine string
---@field mapleader string
---@field maplocalleader string
---@field rainbow_delimiters_color_strategy string
---@field colorful_winsep_color_mode "flow"|"static"
---@field restore_overseer_tasks boolean
---@field dashboard_open_nvim_tree boolean
---@field indent_scope_mode "both"|"scope"|"line_num"

---@type UserConfig
local M = {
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
  dashboard_open_nvim_tree = true,
  -- Indent scope mode:
  --   "both"     -> ibl rainbow scope + hlchunk animated rainbow chunk arrow (nested) & line_num
  --   "scope"    -> ibl rainbow scope line only (no hlchunk, no scope line_num)
  --   "line_num" -> rainbow scope line_num only over ibl background guides (no hlchunk, no scope line)
  indent_scope_mode = "both",
}

return M
