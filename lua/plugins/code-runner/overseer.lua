---@type LazyPluginSpec
local M = {
  "stevearc/overseer.nvim",
  event = { "BufReadPost", "BufNewFile" },
  cmd = {
    "OverseerRun",
    "OverseerShell",
    "OverseerToggle",
    "OverseerOpen",
    "OverseerClose",
    "OverseerTaskAction",
    "OverseerBuild",
  },
}

-- Third-party integrations are split across plugin configs:
-- lualine in lua/plugins/ui/lualine.lua,
-- neotest consumer in lua/plugins/test/neotest.lua and templates in lua/user/overseer/template/neotest.lua,
-- auto-session persistence in lua/plugins/project/auto-session.lua.
M.config = function()
  local overseer = require "overseer"

  overseer.setup {
    dap = false,
    disable_template_modules = {
      "overseer.template.just",
    },
  }

  require("util.overseer_progress").setup()

  overseer.add_template_hook({ name = "^just " }, function(task_defn, util)
    if type(task_defn.cmd) ~= "table" or task_defn.cmd[1] ~= "just" then
      return
    end

    util.remove_component(task_defn, "on_complete_notify")
    util.add_component(task_defn, { "on_complete_notify", statuses = { "SUCCESS" } }, {
      "on_output_quickfix",
      items_only = true,
      open = false,
      open_on_exit = "never",
      set_diagnostics = true,
      tail = false,
    }, { "on_result_diagnostics_trouble" })
  end)

  overseer.add_template_hook({ name = "^cargo " }, function(task_defn, util)
    if type(task_defn.cmd) ~= "table" or task_defn.cmd[1] ~= "cargo" then
      return
    end

    util.add_component(task_defn, {
      "on_output_quickfix",
      open = false,
      open_on_exit = "failure",
      open_height = 10,
      close = true,
      items_only = false,
      set_diagnostics = true,
      tail = false,
      focus = false,
    })
  end)

  overseer.register_template(require "user.overseer.template.cmake_tools")
  overseer.register_template(require "user.overseer.template.just")
  overseer.register_template(require "user.overseer.template.neotest")
  overseer.register_template(require "user.overseer.template.run_script")
end

--- Run an Overseer template via picker, always opening Overseer's native
--- parameter form when the chosen template defines visible parameters
--- (including optional/defaulted `just` recipe parameters).
function M.run()
  local template = require "overseer.template"
  local form = require "overseer.form"
  local form_utils = require "overseer.form.utils"

  local dir = vim.fn.getcwd()
  if vim.bo.buftype == "" then
    local bufname = vim.api.nvim_buf_get_name(0)
    if bufname ~= "" then
      dir = vim.fn.fnamemodify(bufname, ":p:h")
    end
  end
  local search_opts = { dir = dir, filetype = vim.bo.filetype }

  local function start_template(tmpl, params)
    template.build_task(tmpl, {
      params = params or {},
      search = search_opts,
      disallow_prompt = params ~= nil,
    }, function(err, task)
      if err then
        vim.notify(err, vim.log.levels.ERROR)
      elseif task then
        task:start()
      end
    end)
  end

  local function handle_tmpl(tmpl)
    local schema = tmpl.params or {}
    if type(schema) == "function" then
      schema = schema()
      form_utils.validate_params(schema)
    end

    local has_visible_params = false
    for _, defn in pairs(schema) do
      if defn.type ~= "opaque" then
        has_visible_params = true
        break
      end
    end

    if not has_visible_params then
      start_template(tmpl)
      return
    end

    form.open(tmpl.name, schema, {}, function(final_params)
      if final_params then
        start_template(tmpl, final_params)
      end
    end)
  end

  template.list(search_opts, function(templates)
    templates = vim.tbl_filter(function(tmpl)
      return not tmpl.hide
    end, templates)

    if #templates == 0 then
      vim.notify("No matching Overseer task templates found", vim.log.levels.WARN)
      return
    end
    if #templates == 1 then
      handle_tmpl(templates[1])
      return
    end

    vim.ui.select(templates, {
      prompt = "Task template:",
      kind = "overseer_template",
      format_item = function(tmpl)
        return tmpl.desc and string.format("%s (%s)", tmpl.name, tmpl.desc) or tmpl.name
      end,
    }, function(tmpl)
      if tmpl then
        handle_tmpl(tmpl)
      end
    end)
  end)
end

return M
