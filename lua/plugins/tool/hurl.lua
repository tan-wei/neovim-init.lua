---@type LazyPluginSpec
local M = {
  "jellydn/hurl.nvim",
  dependencies = {
    "MunifTanjim/nui.nvim",
    "nvim-lua/plenary.nvim",
    "nvim-treesitter/nvim-treesitter",
  },
  ft = "hurl",
  cmd = {
    "HurlRunner",
    "HurlRunnerAt",
    "HurlRunnerToEntry",
    "HurlRunnerToEnd",
    "HurlRerun",
    "HurlVerbose",
    "HurlVeryVerbose",
    "HurlToggleMode",
    "HurlShowLastResponse",
    "HurlSetEnvFile",
    "HurlSelectEnvFile",
    "HurlSetVariable",
    "HurlManageVariable",
    "HurlDebugInfo",
  },
}

M.opts = {
  debug = false,
  show_notification = false,
  mode = "split",
  auto_close = false,
  env_file = { "vars.env" },
  formatters = {
    json = { "jq" },
    html = { "prettier", "--parser", "html" },
    xml = { "tidy", "-xml", "-i", "-q" },
  },
}

local function notify_missing_hurl()
  vim.notify_once(
    "`hurl` CLI is not installed. Install it (e.g. `brew install hurl`) to execute .hurl requests.",
    vim.log.levels.WARN,
    { title = "hurl.nvim" }
  )
end

M.config = function(_, opts)
  require("hurl").setup(opts)

  local registry = require "user.keymap.registry"
  local group = vim.api.nvim_create_augroup("user_hurl_keymaps", { clear = true })

  local function attach(bufnr)
    if vim.bo[bufnr].filetype ~= "hurl" then
      return
    end
    registry.apply_buffer("hurl.nvim", bufnr)
    if not require("util.provider").executable_exist "hurl" then
      notify_missing_hurl()
    end
  end

  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    pattern = "hurl",
    callback = function(event)
      attach(event.buf)
    end,
  })

  attach(vim.api.nvim_get_current_buf())
end

return M
