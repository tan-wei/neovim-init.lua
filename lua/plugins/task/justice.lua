---@type LazyPluginSpec
local M = {
  "chrisgrieser/nvim-justice",
  dependencies = {
    "folke/snacks.nvim",
  },
  cmd = "Justice",
}

M.opts = {}

M.config = function(_, opts)
  -- Upstream sends `showRecipe` / `showVariables` at TRACE with `timeout = false`
  -- assuming `snacks.notifier`; upgrade to INFO so `noice.nvim` displays them.
  local justice_utils = require "justice.utils"
  local justice_config = require "justice.config"

  justice_utils.replaceNotif = function(msg, level, notif_opts)
    msg = vim.trim(msg or "")
    if msg == "" then
      return
    end
    local resolved = vim.log.levels[(level or "info"):upper()] or vim.log.levels.INFO
    local final_opts = vim.tbl_extend("force", {}, notif_opts or {})
    final_opts.id = nil
    if final_opts.timeout == false then
      final_opts.timeout = nil
    end
    final_opts.icon = final_opts.icon or justice_config.config.window.icons.just
    final_opts.title = final_opts.title and ("Just: " .. final_opts.title) or "Just"
    vim.notify(msg, math.max(resolved, vim.log.levels.INFO), final_opts)
  end

  require("justice").setup(opts)

  local justice_actions = require "justice.actions"
  local orig_run_recipe = justice_actions.runRecipe

  local function format_task_name(recipe)
    local parts = { "just", recipe.name }
    if type(recipe.paramInputByUser) == "table" then
      for _, param in ipairs(recipe.paramInputByUser) do
        if type(param) == "string" then
          local trimmed = vim.trim(param)
          if trimmed ~= "" then
            table.insert(parts, trimmed:find "%s" and string.format("%q", trimmed) or trimmed)
          end
        end
      end
    end
    return table.concat(parts, " ")
  end

  -- Delegate non-terminal recipes to `overseer.nvim` for PTY live output,
  -- lualine spinner progress, `noice.nvim` completion notifications, and
  -- automatic Quickfix on failure.
  justice_actions.runRecipe = function(recipe)
    if recipe.mode == "terminal" then
      return orig_run_recipe(recipe)
    end

    local ok, overseer = pcall(require, "overseer")
    if not ok then
      return orig_run_recipe(recipe)
    end

    vim.cmd "silent! update"

    local task = overseer.new_task {
      name = format_task_name(recipe),
      cmd = recipe:getRunArgs(),
      cwd = recipe.justfile and vim.fs.dirname(recipe.justfile) or nil,
      components = {
        "on_exit_set_status",
        "on_complete_notify",
        { "on_complete_dispose", require_view = { "SUCCESS", "FAILURE" } },
        {
          "on_output_quickfix",
          open = false,
          open_on_exit = recipe.mode == "quickfix" and "always" or "failure",
          open_height = 10,
          close = recipe.mode ~= "quickfix",
          items_only = false,
          set_diagnostics = true,
          tail = false,
          focus = false,
        },
      },
    }
    task:subscribe("on_complete", function()
      vim.schedule(function()
        pcall(vim.cmd.checktime)
      end)
    end)
    task:start()
  end
end

return M
