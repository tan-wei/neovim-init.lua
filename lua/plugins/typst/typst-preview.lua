---@type LazyPluginSpec
local M = {
  "chomosuke/typst-preview.nvim",
  version = "1.*",
  ft = "typst",
  cmd = {
    "TypstPreview",
    "TypstPreviewToggle",
    "TypstPreviewUpdate",
    "TypstPreviewStop",
    "TypstPreviewSyncCursor",
    "TypstPreviewFollowCursor",
    "TypstPreviewNoFollowCursor",
    "TypstPreviewFollowCursorToggle",
    "TypstPinMain",
    "TypstUnpinMain",
    "TypstExportPdf",
  },
}

---@param command string
---@param title string
---@param arguments any[]
---@param success_msg string
local function run_tinymist_command(command, title, arguments, success_msg)
  local bufnr = vim.api.nvim_get_current_buf()
  local clients = vim.lsp.get_clients { bufnr = bufnr, name = "tinymist" }
  local client = clients[1]
  if not client then
    vim.notify("tinymist LSP is not attached to the current buffer", vim.log.levels.WARN)
    return
  end

  client:exec_cmd({
    title = title,
    command = command,
    arguments = arguments,
  }, { bufnr = bufnr })

  if success_msg then
    vim.notify(success_msg)
  end
end

M.pin_main = function()
  local path = vim.api.nvim_buf_get_name(0)
  if path == "" then
    vim.notify("Current buffer has no file path", vim.log.levels.WARN)
    return
  end

  run_tinymist_command(
    "tinymist.pinMain",
    "Pin Typst main file",
    { path },
    "Tinymist: pinned main file to " .. vim.fn.fnamemodify(path, ":t")
  )
end

M.unpin_main = function()
  run_tinymist_command("tinymist.pinMain", "Unpin Typst main file", { vim.v.null }, "Tinymist: unpinned main file")
end

M.export_pdf = function()
  local path = vim.api.nvim_buf_get_name(0)
  if path == "" then
    vim.notify("Current buffer has no file path", vim.log.levels.WARN)
    return
  end

  run_tinymist_command(
    "tinymist.exportPdf",
    "Export Typst PDF",
    { path },
    "Tinymist: exporting PDF for " .. vim.fn.fnamemodify(path, ":t")
  )
end

M.config = function()
  local os_util = require "util.os"
  local provider = require "util.provider"
  local opts = {
    dependencies_bin = {
      tinymist = provider.executable_exist "tinymist" and "tinymist" or nil,
      websocat = provider.executable_exist "websocat" and "websocat" or nil,
    },
  }

  -- In WSL, open the localhost live preview directly in the Windows browser.
  if os_util.is_wsl() then
    opts.open_cmd = os_util.open_cmd() .. " %s"
  end

  require("typst-preview").setup(opts)

  vim.api.nvim_create_user_command("TypstPinMain", M.pin_main, { desc = "Pin current Typst buffer as main file" })
  vim.api.nvim_create_user_command("TypstUnpinMain", M.unpin_main, { desc = "Unpin Typst main file" })
  vim.api.nvim_create_user_command("TypstExportPdf", M.export_pdf, { desc = "Export current Typst file to PDF" })

  local registry = require "user.keymap.registry"
  local group = vim.api.nvim_create_augroup("user_typst_keymaps", { clear = true })
  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    pattern = "typst",
    callback = function(args)
      registry.apply_buffer("typst-preview.nvim", args.buf)
    end,
  })

  if vim.bo.filetype == "typst" then
    registry.apply_buffer("typst-preview.nvim", vim.api.nvim_get_current_buf())
  end
end

return M
