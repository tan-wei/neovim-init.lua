---@type LazyPluginSpec
local M = {
  "mrcjkb/rustaceanvim",
  lazy = false,
}

local CARGO_ERRORFORMAT = [[%Eerror: %\%%(aborting %\|could not compile%\)%\@!%m,]]
  .. [[%Eerror[E%n]: %m,]]
  .. [[%Inote: %m,]]
  .. [[%Wwarning: %\%%(%.%# warning%\)%\@!%m,]]
  .. [[%C %#--> %f:%l:%c,]]
  .. [[%E  left:%m,%C right:%m %f:%l:%c,%Z,]]
  .. [[%.%#panicked at \'%m\'\, %f:%l:%c]]

---@type rustaceanvim.Executor
local overseer_executor = {
  execute_command = function(command, args, cwd, opts)
    local ok, overseer = pcall(require, "overseer")
    if not ok then
      return require("rustaceanvim.executors.termopen").execute_command(command, args, cwd, opts)
    end

    local cmd = vim.list_extend({ command }, args or {})
    local task = overseer.new_task {
      name = table.concat(cmd, " "),
      cmd = cmd,
      cwd = cwd,
      env = opts and opts.env or nil,
      default_component_params = {
        errorformat = CARGO_ERRORFORMAT,
      },
      components = {
        "on_exit_set_status",
        "on_complete_notify",
        { "on_complete_dispose", require_view = { "SUCCESS", "FAILURE" } },
        {
          "on_output_quickfix",
          open = false,
          open_on_exit = "failure",
          open_height = 10,
          close = true,
          items_only = false,
          set_diagnostics = true,
          tail = false,
          focus = false,
        },
      },
    }
    task:start()
  end,
}

M.init = function()
  vim.g.rustaceanvim = function()
    return {
      tools = {
        executor = overseer_executor,
        test_executor = "neotest",
        crate_test_executor = overseer_executor,
      },
      -- Shared LSP attach behavior (keymaps, inlay hints, codelens, navbuddy,
      -- workspace diagnostics) runs via the unified `LspAttach` autocmd in
      -- `lua/user/lsp/handlers.lua`.
      server = require "user.lsp.settings.rust_analyzer",
    }
  end

  -- Reload rust-analyzer workspace when mod.rs or Cargo.toml is saved.
  -- Query active rust-analyzer clients directly instead of buffer 0, since
  -- Cargo.toml buffers only attach crates.nvim and not rust-analyzer.
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = vim.api.nvim_create_augroup("rust_analyzer_reload", { clear = true }),
    pattern = { "mod.rs", "Cargo.toml" },
    desc = "Reload rust-analyzer workspace on mod.rs or Cargo.toml changes",
    callback = function(args)
      local saved_file = args.file ~= "" and vim.fs.normalize(args.file) or nil
      for _, client in ipairs(vim.lsp.get_clients { name = "rust-analyzer" }) do
        local root = client.root_dir and vim.fs.normalize(client.root_dir) or nil
        if not saved_file or not root or vim.fs.relpath(root, saved_file) ~= nil then
          client:request("rust-analyzer/reloadWorkspace", nil, function() end)
        end
      end
    end,
  })
end

return M
