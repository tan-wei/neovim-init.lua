---@type LazyPluginSpec
local M = {
  "Vigemus/iron.nvim",
  cmd = {
    "IronRepl",
    "IronRestart",
    "IronFocus",
    "IronHide",
  },
}

M.config = function()
  local common = require "iron.fts.common"
  local provider = require "util.provider"
  local is_windows = require("util.os").is_windows()

  local function first_command(candidates)
    for _, cmd in ipairs(candidates) do
      if provider.executable_exist(cmd[1]) then
        return cmd
      end
    end
    return candidates[#candidates]
  end

  local function python_repl_command()
    local venv_python = nil
    if package.loaded["venv-selector"] then
      local ok, vs = pcall(require, "venv-selector")
      local py = ok and type(vs.python) == "function" and vs.python() or nil
      if py and py ~= "" then
        venv_python = py
      end
    end

    if not venv_python then
      local venv = vim.env.VIRTUAL_ENV
      if venv and venv ~= "" then
        local candidate = is_windows and vim.fs.joinpath(venv, "Scripts", "python.exe")
          or vim.fs.joinpath(venv, "bin", "python")
        if vim.uv.fs_stat(candidate) then
          venv_python = candidate
        end
      end
    end

    if not venv_python then
      local cwd = vim.fn.getcwd()
      for _, folder in ipairs { ".venv", "venv" } do
        local candidate = is_windows and vim.fs.joinpath(cwd, folder, "Scripts", "python.exe")
          or vim.fs.joinpath(cwd, folder, "bin", "python")
        if vim.uv.fs_stat(candidate) then
          venv_python = candidate
          break
        end
      end
    end

    if venv_python then
      local bin_dir = vim.fs.dirname(venv_python)
      local venv_ipython = vim.fs.joinpath(bin_dir, is_windows and "ipython.exe" or "ipython")
      if vim.uv.fs_stat(venv_ipython) then
        return { venv_ipython, "--no-autoindent" }
      end
      return { venv_python }
    end

    return first_command {
      { "ipython", "--no-autoindent" },
      { "python3" },
      { "python" },
    }
  end

  -- Cling / ROOT / clang-repl use LLVM line editors rather than ANSI bracketed
  -- paste, and upstream iron.fts.cpp has a multi-line nil-return bug.
  local function plain_lines_format(lines)
    if #lines == 0 then
      return {}
    end
    local formatted = vim.deepcopy(lines)
    formatted[#formatted] = formatted[#formatted] .. "\13"
    return formatted
  end

  local cpp_repl = {
    command = function()
      return first_command {
        { "cling" },
        { "root", "-l" },
        { "clang-repl" },
      }
    end,
    format = plain_lines_format,
  }

  require("iron.core").setup {
    config = {
      scratch_repl = true,
      repl_definition = {
        c = cpp_repl,
        cpp = cpp_repl,
        cling = {
          command = { "cling" },
          format = plain_lines_format,
        },
        root = {
          command = { "root", "-l" },
          format = plain_lines_format,
        },
        clang_repl = {
          command = { "clang-repl" },
          format = plain_lines_format,
        },
        python = {
          command = python_repl_command,
          format = common.bracketed_paste_python,
          block_dividers = { "# %%", "#%%" },
        },
        lua = {
          command = function()
            return first_command { { "lua" }, { "luajit" } }
          end,
          format = common.bracketed_paste,
        },
        sh = {
          command = function()
            return first_command { { "bash" }, { "sh" } }
          end,
          format = common.bracketed_paste,
        },
        bash = {
          command = { "bash" },
          format = common.bracketed_paste,
        },
        zsh = {
          command = { "zsh" },
          format = common.bracketed_paste,
        },
        ruby = {
          command = function()
            return first_command { { "pry" }, { "irb" } }
          end,
          format = common.bracketed_paste,
        },
        javascript = {
          command = function()
            return first_command { { "node" }, { "bun" }, { "deno" } }
          end,
          format = common.bracketed_paste,
        },
        typescript = {
          command = function()
            return first_command { { "tsx" }, { "ts-node" }, { "deno" }, { "bun" }, { "node" } }
          end,
          format = common.bracketed_paste,
        },
      },
      repl_open_cmd = require("iron.view").split.vertical "40%",
    },
    keymaps = {},
    highlight = {
      italic = true,
    },
    ignore_blank_lines = true,
  }
end

return M
