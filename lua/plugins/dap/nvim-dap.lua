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

  local has_gdb = require("util.provider").executable_exist "gdb"
  if has_gdb then
    dap.adapters.gdb = {
      type = "executable",
      command = "gdb",
      args = { "-i", "dap" },
    }
  end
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
  -- Resolve the active interpreter dynamically on each launch so :VenvSelect
  -- changes take effect even after nvim-dap is loaded, while still falling back
  -- to local .venv/venv directories (dap-python skips its own fallback whenever
  -- resolve_python is set).
  dap_python.resolve_python = function()
    if package.loaded["venv-selector"] then
      local ok, vs = pcall(require, "venv-selector")
      local py = ok and type(vs.python) == "function" and vs.python() or nil
      if py and py ~= "" then
        return py
      end
    end

    local is_windows = require("util.os").is_windows()
    local roots = { vim.fn.getcwd() }
    for _, client in ipairs(vim.lsp.get_clients { bufnr = 0 }) do
      if client.config.root_dir and not vim.tbl_contains(roots, client.config.root_dir) then
        table.insert(roots, client.config.root_dir)
      end
    end

    for _, root in ipairs(roots) do
      for _, folder in ipairs { ".venv", "venv", ".env", "env" } do
        local candidate = is_windows and vim.fs.joinpath(root, folder, "Scripts", "python.exe")
          or vim.fs.joinpath(root, folder, "bin", "python")
        if vim.uv.fs_stat(candidate) then
          return candidate
        end
      end
    end

    return nil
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
  if has_gdb then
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
  else
    dap.configurations.cpp = { codelldb_launch }
  end
  dap.configurations.c = dap.configurations.cpp

  dap.configurations.go = {
    {
      type = "delve",
      name = "Launch file",
      request = "launch",
      program = "${file}",
    },
    {
      type = "delve",
      name = "Launch package",
      request = "launch",
      program = "${fileDirname}",
    },
    {
      type = "delve",
      name = "Debug test",
      request = "launch",
      mode = "test",
      program = "${file}",
    },
    {
      type = "delve",
      name = "Debug test (package)",
      request = "launch",
      mode = "test",
      program = "./${relativeFileDirname}",
    },
  }

  local js_configs = {
    {
      type = "pwa-node",
      request = "launch",
      name = "Launch file",
      program = "${file}",
      cwd = "${workspaceFolder}",
    },
    {
      type = "pwa-node",
      request = "attach",
      name = "Attach to process",
      processId = require("dap.utils").pick_process,
      cwd = "${workspaceFolder}",
    },
  }
  for _, ft in ipairs { "javascript", "typescript", "javascriptreact", "typescriptreact" } do
    dap.configurations[ft] = js_configs
  end

  local bash_configs = {
    {
      type = "bash",
      request = "launch",
      name = "Launch file",
      program = "${file}",
      cwd = "${fileDirname}",
      file = "${file}",
      pathBash = "bash",
      pathCat = "cat",
      pathMkfifo = "mkfifo",
      pathPkill = "pkill",
      args = {},
      env = {},
      terminalKind = "integrated",
    },
  }
  dap.configurations.sh = bash_configs
  dap.configurations.bash = bash_configs

  dap.configurations.lua = {
    {
      type = "nlua",
      request = "attach",
      name = "Attach to running Neovim instance",
    },
  }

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
