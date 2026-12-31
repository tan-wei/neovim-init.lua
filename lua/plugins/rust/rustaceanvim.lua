---@type LazyPluginSpec
local M = {
  "mrcjkb/rustaceanvim",
  lazy = false,
}

M.init = function()
  vim.g.rustaceanvim = {
    server = {
      -- Shared LSP attach behavior (keymaps, inlay hints, codelens, navbuddy,
      -- workspace diagnostics) runs via the unified `LspAttach` autocmd in
      -- `lua/user/lsp/handlers.lua`.
      settings = {
        ["rust-analyzer"] = {
          diagnostics = {
            enable = true,
          },
          checkOnSave = true,
          check = {
            command = "check",
            allTargets = true,
          },
          hover = {
            actions = {
              enable = true,
              gotoTypeDef = true,
              implementations = true,
              references = true,
              run = true,
            },
          },
          runnables = {
            command = "cargo",
          },
          lens = {
            enable = true,
            implementations = {
              enable = true,
            },
            references = {
              enable = true,
            },
            methodReferences = {
              enable = true,
            },
          },
          semanticTokens = {
            enable = true,
          },
        },
      },
    },
  }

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
