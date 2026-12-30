local function is_windows_arm64()
  if not require("util.os").is_windows() then
    return false
  end
  local uname = vim.uv.os_uname()
  local machine = (uname and uname.machine or ""):lower()
  return machine:find("arm64", 1, true) ~= nil or machine:find("aarch64", 1, true) ~= nil
end

local windows_arm64 = is_windows_arm64()

local lsp_servers = {
  "basedpyright",
  "bashls",
  "clangd",
  "cssls",
  "dockerls",
  "eslint",
  "gopls",
  "html",
  "jsonls",
  "just",
  "ltex_plus",
  "lua_ls",
  "marksman",
  "neocmake",
  "ruff",
  "rust_analyzer",
  "texlab",
  "tinymist",
  "tombi",
  "ts_ls",
  "yamlls",
}
-- solargraph depends on nokogiri, which has no aarch64-mingw-ucrt binary gem
-- and fails building bundled libxml2 via libtool on native Windows arm64.
if not windows_arm64 then
  table.insert(lsp_servers, "solargraph")
end

local dap_adapters = {
  "bash",
  "codelldb",
  "js",
  "python",
}
-- Upstream go-delve/delve blocks windows/arm64 in support_sentinel_windows.go
-- unless built with experimental -tags exp.winarm64 (not supported by Mason).
if not windows_arm64 then
  table.insert(dap_adapters, "delve")
end

local tools = {
  "actionlint",
  "ast_grep",
  "clang-format",
  "cmakelang",
  "cmakelint",
  "codespell",
  "commitlint",
  "cpplint",
  "dotenv-linter",
  "gofumpt",
  "goimports",
  "golangci-lint",
  "hadolint",
  "jq",
  "jq-lsp",
  "markdownlint-cli2",
  "prettier",
  "prettierd",
  "shellcheck",
  "shfmt",
  "stylua",
  "taplo",
  "tex-fmt",
  "typstyle",
  "uv",
  "yamllint",
}
if not windows_arm64 then
  table.insert(tools, "rubocop")
end

local M = {
  lsp_servers = lsp_servers,
  tools = tools,
  dap_adapters = dap_adapters,
}

local dap_adapter_set = {}
for _, adapter in ipairs(dap_adapters) do
  dap_adapter_set[adapter] = true
end

local function map_mason_name(name)
  local ok_mlsp, mlsp = pcall(require, "mason-lspconfig")
  if ok_mlsp then
    local mappings = mlsp.get_mappings()
    local lspconfig_to_package = mappings.lspconfig_to_package or mappings.lspconfig_to_mason or {}
    name = lspconfig_to_package[name] or name
  end

  -- Only load mason-nvim-dap's mapping table when actually resolving a DAP
  -- adapter, so filtering LSP servers/tools on file open doesn't pull in DAP.
  if dap_adapter_set[name] then
    local ok_mdap, mdap = pcall(require, "mason-nvim-dap.mappings.source")
    if ok_mdap then
      name = mdap.nvim_dap_to_package[name] or name
    end
  end

  return name
end

local function is_platform_unsupported(pkg)
  local ok_compiler, compiler = pcall(require, "mason-core.installer.compiler")
  if ok_compiler and type(compiler.parse) == "function" then
    local parsed = compiler.parse(pkg.spec, {})
    return parsed:is_failure() and parsed:err_or_nil() == "PLATFORM_UNSUPPORTED"
  end

  if type(pkg.is_installable) == "function" then
    return not pkg:is_installable()
  end

  return false
end

---@param packages string[]
---@return string[] supported
---@return string[] unsupported_mason_names
---@return string[] supported_mason_names
function M.filter_supported(packages)
  local ok_registry, registry = pcall(require, "mason-registry")
  if not ok_registry then
    return vim.deepcopy(packages), {}, vim.deepcopy(packages)
  end

  local supported = {}
  local unsupported_names = {}
  local supported_names = {}
  local seen_unsupported = {}
  local seen_supported = {}

  for _, item in ipairs(packages) do
    local mapped = map_mason_name(item)
    local ok_pkg, pkg = pcall(registry.get_package, mapped)
    if ok_pkg and pkg and is_platform_unsupported(pkg) then
      if not seen_unsupported[mapped] then
        seen_unsupported[mapped] = true
        table.insert(unsupported_names, mapped)
      end
    else
      table.insert(supported, item)
      if not seen_supported[mapped] then
        seen_supported[mapped] = true
        table.insert(supported_names, mapped)
      end
    end
  end

  table.sort(unsupported_names)
  table.sort(supported_names)
  return supported, unsupported_names, supported_names
end

return M
