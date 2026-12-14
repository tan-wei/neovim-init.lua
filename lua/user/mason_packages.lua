local M = {
  lsp_servers = {
    "clangd",
    "jsonls",
    "just",
    "ltex_plus",
    "lua_ls",
    "marksman",
    "neocmake",
    "pyright",
    "rust_analyzer",
    "solargraph",
    "tombi",
    "yamlls",
  },
  tools = {
    "ast_grep",
    "black",
    "cmakelang",
    "cmakelint",
    "codespell",
    "commitlint",
    "cpplint",
    "dotenv-linter",
    "jq",
    "jq-lsp",
    "prettier",
    "prettierd",
    "shfmt",
    "taplo",
  },
  dap_adapters = {
    "bash",
    "codelldb",
    "cppdbg",
    "delve",
    "js",
    "python",
  },
}

local function map_mason_name(name)
  local ok_mlsp, mlsp = pcall(require, "mason-lspconfig")
  if ok_mlsp then
    local mappings = mlsp.get_mappings()
    local lspconfig_to_package = mappings.lspconfig_to_package or mappings.lspconfig_to_mason or {}
    name = lspconfig_to_package[name] or name
  end

  local ok_mdap, mdap = pcall(require, "mason-nvim-dap.mappings.source")
  if ok_mdap then
    name = mdap.nvim_dap_to_package[name] or name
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
