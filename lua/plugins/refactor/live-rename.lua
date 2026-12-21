---@type LazyPluginSpec
local M = {
  "saecki/live-rename.nvim",
  event = "VeryLazy",
}

-- Auxiliary LSPs that advertise renameProvider for non-code symbols (e.g. .env
-- variable names) should be tried only after primary language servers.
local low_priority_clients = {
  ecolog = true,
}

local function order_rename_clients(clients)
  local primary = {}
  local secondary = {}

  for _, client in ipairs(clients) do
    if low_priority_clients[client.name] then
      table.insert(secondary, client)
    else
      table.insert(primary, client)
    end
  end

  vim.list_extend(primary, secondary)
  return primary
end

local function pick_rename_client(bufnr, win)
  local clients = vim.lsp.get_clients {
    bufnr = bufnr,
    method = "textDocument/rename",
  }
  if #clients <= 1 then
    return clients
  end

  local ordered = order_rename_clients(clients)
  local fallback = nil

  for _, client in ipairs(ordered) do
    if client:supports_method "textDocument/prepareRename" then
      local params = vim.lsp.util.make_position_params(win, client.offset_encoding)
      local resp = client:request_sync("textDocument/prepareRename", params, 1500, bufnr)
      if resp and resp.err == nil and resp.result ~= nil then
        return { client }
      end
      if resp == nil and not low_priority_clients[client.name] then
        return { client }
      end
    elseif not fallback then
      fallback = client
    end
  end

  return { fallback or ordered[1] }
end

M.opts = {}

M.config = function(_, opts)
  local live_rename = require "live-rename"
  live_rename.setup(opts)

  local orig_rename = live_rename.rename
  local orig_operatorfunc = live_rename.rename_operatorfunc

  -- live-rename picks clients[1] unconditionally, so when an auxiliary LSP like
  -- ecolog attaches before clangd/rust-analyzer/lua_ls, <F2> fails with
  -- "[LSP] rename, invalid position" on normal code symbols. Probe clients in
  -- priority order and hand live-rename the one that accepts the symbol.
  local function with_best_rename_client(fn, ...)
    local doc_buf = vim.api.nvim_get_current_buf()
    local doc_win = vim.api.nvim_get_current_win()
    local selected = pick_rename_client(doc_buf, doc_win)

    local orig_get_clients = vim.lsp.get_clients
    vim.lsp.get_clients = function(filter)
      if filter and filter.bufnr == doc_buf and filter.method == "textDocument/rename" then
        return selected
      end
      return orig_get_clients(filter)
    end

    local ok, err = pcall(fn, ...)
    vim.lsp.get_clients = orig_get_clients
    if not ok then
      error(err)
    end
  end

  live_rename.rename = function(rename_opts)
    return with_best_rename_client(orig_rename, rename_opts)
  end

  live_rename.rename_operatorfunc = function()
    return with_best_rename_client(orig_operatorfunc)
  end
end

return M
