---@type LazyPluginSpec
local M = {
  "mfussenegger/nvim-dap",
  dependencies = {
    "jay-babu/mason-nvim-dap.nvim",
    "rcarriga/nvim-dap-ui",
    "theHamsta/nvim-dap-virtual-text",
    "jbyuki/one-small-step-for-vimkind",
    "suketa/nvim-dap-ruby",
    { "tomblind/local-lua-debugger-vscode", build = "npm ci --legacy-peer-deps && npm run build" },
  },
  lazy = true,
}

M.config = function()
  local dap = require "dap"

  dap.adapters.gdb = {
    type = "executable",
    command = "gdb",
    args = { "-i", "dap" },
  }
  dap.adapters.python = {
    type = "executable",
    command = "debugpy-adapter",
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
  dap.configurations.cpp = vim.fn.has "mac" == 1 and { codelldb_launch, gdb_launch } or { gdb_launch, codelldb_launch }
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
