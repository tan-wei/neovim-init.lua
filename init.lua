vim.loader.enable()

-- Load user config (must be first, before plugins read vim.g values)
local config = require "user.config"
vim.g.nvim_profile = config.profile
vim.g.completion_engine = config.completion_engine
vim.g.rainbow_delimiters_color_strategy = config.rainbow_delimiters_color_strategy
vim.g.colorful_winsep_color_mode = config.colorful_winsep_color_mode
vim.g.restore_overseer_tasks = config.restore_overseer_tasks
vim.g.dashboard_open_nvim_tree = config.dashboard_open_nvim_tree
vim.g.indent_scope_mode = config.indent_scope_mode
vim.g.mapleader = config.mapleader
vim.g.maplocalleader = config.maplocalleader

require "user.options"
require "user.lazy"
require("user.keymaps").setup()
require "user.autocommands"
