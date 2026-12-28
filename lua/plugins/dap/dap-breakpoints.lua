local function has_saved_breakpoints()
  local is_win = jit and jit.os == "Windows"
  local sep = is_win and "\\" or "/"
  local cwd = vim.fn.getcwd()
  if is_win then
    cwd = cwd:gsub(":", "_")
  end
  local path = vim.fn.stdpath "data" .. "/nvim_checkpoints" .. sep .. cwd:gsub(sep, "_") .. ".json"
  local stat = vim.uv.fs_stat(path)
  return stat ~= nil and stat.size > 2
end

---@type LazyPluginSpec
local M = {
  "Carcuis/dap-breakpoints.nvim",
  dependencies = {
    "mfussenegger/nvim-dap",
    {
      "Weissle/persistent-breakpoints.nvim",
      lazy = true,
      opts = {
        load_breakpoints_event = nil,
      },
    },
  },
  cmd = {
    "DapBpNext",
    "DapBpPrev",
    "DapBpReveal",
    "DapBpLoad",
    "DapBpSave",
    "DapBpEdit",
    "DapBpEditAll",
    "DapBpToggle",
    "DapBpSet",
    "DapBpSetConditionalPoint",
    "DapBpSetHitConditionPoint",
    "DapBpSetLogPoint",
    "DapBpClearAll",
    "DapBpVirtEnable",
    "DapBpVirtDisable",
    "DapBpVirtToggle",
    "DapBpEditException",
  },
  init = function()
    local group = vim.api.nvim_create_augroup("UserDapBreakpointsLazyLoad", { clear = true })
    vim.api.nvim_create_autocmd({ "BufReadPost", "DirChanged" }, {
      group = group,
      callback = function(args)
        if args.event == "DirChanged" and package.loaded["dap-breakpoints"] then
          require("dap-breakpoints.api").load_breakpoints()
          return
        end
        if not package.loaded["dap-breakpoints"] and has_saved_breakpoints() then
          require("dap-breakpoints.api").load_breakpoints()
        end
      end,
    })
  end,
  opts = {
    auto_load = true,
    auto_save = true,
    auto_reveal_popup = true,
    virtual_text = {
      enabled = true,
      layout = {
        position = "eol",
        spaces = 4,
      },
    },
  },
}

M.keys = require("user.keymap.registry").lazy_keys "dap-breakpoints"

return M
