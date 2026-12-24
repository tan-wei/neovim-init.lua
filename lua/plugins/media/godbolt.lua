---@type LazyPluginSpec
local M = {
  -- Upstream moved from the archived GitHub mirror (dchinmay2/godbolt.nvim) to SourceHut.
  url = "https://git.sr.ht/~chinmay/godbolt.nvim",
  cmd = { "Godbolt", "GodboltCompiler" },
}

local function build_language_config(compiler, flags)
  local options = {}
  if type(flags) == "string" and flags ~= "" then
    options.userArguments = flags
  end

  return {
    compiler = compiler,
    options = options,
  }
end

local function apply_godbolt_config()
  local project_config = require "util.project_config"
  local godbolt = require "godbolt"

  local languages = {
    cpp = build_language_config(project_config.get "godbolt_cpp_compiler", project_config.get "godbolt_cpp_flags"),
    c = build_language_config(project_config.get "godbolt_c_compiler", project_config.get "godbolt_c_flags"),
    rust = build_language_config(project_config.get "godbolt_rust_compiler", project_config.get "godbolt_rust_flags"),
  }

  godbolt.setup {
    languages = languages,
    quickfix = {
      enable = true,
      auto_open = true,
    },
    url = project_config.get "godbolt_url",
  }

  -- `godbolt.setup()` uses `tbl_deep_extend("force", ...)`, which would retain
  -- stale `options.userArguments` when switching to a project with empty flags.
  -- Replace the managed language entries directly so resets take full effect.
  for lang, cfg in pairs(languages) do
    godbolt.config.languages[lang] = cfg
  end
end

M.config = function()
  apply_godbolt_config()

  vim.api.nvim_create_autocmd("User", {
    group = vim.api.nvim_create_augroup("user_godbolt_project_config", { clear = true }),
    pattern = "ProjectConfigChanged",
    callback = apply_godbolt_config,
  })
end

return M
