---@type LazyPluginSpec
local M = {
  "mfussenegger/nvim-dap",
  dependencies = {
    "jay-babu/mason-nvim-dap.nvim",
    "rcarriga/nvim-dap-ui",
    "theHamsta/nvim-dap-virtual-text",
    "ravsii/nvim-dap-envfile",
    "jbyuki/one-small-step-for-vimkind",
    "mfussenegger/nvim-dap-python",
    "suketa/nvim-dap-ruby",
    { "tomblind/local-lua-debugger-vscode", build = "npm ci --legacy-peer-deps && npm run build" },
  },
  lazy = true,
}

M.config = function()
  local dap = require "dap"
  local icons = require "user.icons"

  vim.api.nvim_set_hl(0, "DapStoppedLine", { default = true, link = "Visual" })
  local signs = {
    DapBreakpoint = { text = icons.ui.Circle, texthl = "DiagnosticError" },
    DapBreakpointCondition = { text = icons.diagnostics.Question, texthl = "DiagnosticWarn" },
    DapLogPoint = { text = icons.ui.LogPoint, texthl = "DiagnosticInfo" },
    DapBreakpointRejected = { text = icons.ui.Close, texthl = "DiagnosticError" },
    DapStopped = {
      text = icons.ui.Next,
      texthl = "DiagnosticWarn",
      linehl = "DapStoppedLine",
      numhl = "DiagnosticWarn",
    },
  }
  for name, sign in pairs(signs) do
    vim.fn.sign_define(name, sign)
  end

  dap.adapters.gdb = {
    type = "executable",
    command = "gdb",
    args = { "-i", "dap" },
  }
  dap.adapters.codelldb = {
    type = "server",
    port = "${port}",
    executable = {
      command = "codelldb",
      args = { "--port", "${port}" },
    },
  }
  dap.adapters.delve = {
    type = "server",
    port = "${port}",
    executable = {
      command = "dlv",
      args = { "dap", "-l", "127.0.0.1:${port}" },
    },
  }
  dap.adapters["pwa-node"] = {
    type = "server",
    host = "localhost",
    port = "${port}",
    executable = {
      command = "js-debug-adapter",
      args = { "${port}" },
    },
  }
  dap.adapters.nlua = function(callback, config)
    callback { type = "server", host = config.host or "127.0.0.1", port = config.port or 8086 }
  end
  dap.adapters["lua-local"] = {
    type = "executable",
    command = "node",
    args = { vim.fn.stdpath "data" .. "/lazy/local-lua-debugger-vscode/extension/debugAdapter.js" },
    enrich_config = function(config, on_config)
      config.extensionPath = vim.fn.stdpath "data" .. "/lazy/local-lua-debugger-vscode"
      on_config(config)
    end,
  }
  dap.adapters.bash = function(callback, config)
    local bashdb = vim.fs.joinpath(vim.fn.stdpath "data", "mason", "opt", "bashdb")
    config.pathBashdb = vim.fs.joinpath(bashdb, "bashdb")
    config.pathBashdbLib = bashdb
    callback { type = "executable", command = "bash-debug-adapter" }
  end
  local dap_python = require "dap-python"
  dap_python.setup "debugpy-adapter"
  if package.loaded["venv-selector"] then
    local ok, vs = pcall(require, "venv-selector")
    local py = ok and type(vs.python) == "function" and vs.python() or nil
    if py and py ~= "" then
      dap_python.resolve_python = function()
        return py
      end
    end
  end
  require("dap-ruby").setup()
  local function prompt_executable()
    return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/", "file")
  end

  local codelldb_launch = {
    name = "Launch (CodeLLDB)",
    type = "codelldb",
    request = "launch",
    program = prompt_executable,
    cwd = "${workspaceFolder}",
    stopOnEntry = false,
  }
  local gdb_launch = {
    name = "Launch (GDB)",
    type = "gdb",
    request = "launch",
    program = prompt_executable,
    cwd = "${workspaceFolder}",
    stopAtBeginningOfMainSubprogram = true,
  }
  dap.configurations.cpp = require("util.os").is_macos() and { codelldb_launch, gdb_launch }
    or { gdb_launch, codelldb_launch }
  dap.configurations.c = dap.configurations.cpp

  local dapui = require "dapui"
  dap.listeners.after.event_initialized.dapui_config = function()
    dapui.open()
  end

  pcall(function()
    require("overseer").enable_dap()
  end)
end

M.keys = require("user.keymap.registry").lazy_keys "nvim-dap"

return M
