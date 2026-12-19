---@type LazyPluginSpec
local M = {
  "arminveres/md-pdf.nvim",
  enabled = require("util.os").is_linux(),
  ft = { "markdown" },
}
local function directory_exists(path)
  local stat = vim.uv.fs_stat(path)
  return stat and stat.type == "directory"
end

M.config = function()
  if not directory_exists "/usr/share/fonts/pandoc-fonts" then
    vim.defer_fn(function()
      vim.notify("/usr/share/fonts/pandoc-fonts does not exist, md-pdf.nvim is not useable", vim.log.levels.WARN)
    end, 1000)
    return
  end

  local templates_location = vim.fn.stdpath "config" .. "/Pandoc-Themes/"
  local template = templates_location .. "purple-plain.tex"

  local os_util = require "util.os"

  require("md-pdf").setup {
    preview_cmd = function()
      if os_util.is_wsl() then
        return os_util.open_cmd()
      end
      return vim.fn.executable "firefox" == 1 and "firefox" or os_util.open_cmd()
    end,
    fonts = nil,
    pandoc_user_args = {
      "--template=" .. template,
      "--mathml",
      "--wrap=preserve",
    },
    output_path = ".",
    pdf_engine = "xelatex",
  }
end

return M
