local M = {}

local repo_root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
local ignored_errmsg_by_ft = {
  markdown = { "^E31: No such mapping$" },
}

local function is_ignored_errmsg(ft, msg)
  if msg == "" then
    return true
  end
  for _, pat in ipairs(ignored_errmsg_by_ft[ft] or {}) do
    if msg:match(pat) then
      return true
    end
  end
  return false
end

function M.check()
  local ok, err = xpcall(function()
    local profile = require "user.profile"
    local tier = profile.current()
    local lazy_stats = require("lazy").stats()
    local schemes = #require("util.colorschemes").all()

    local sample_files = {
      vim.fs.joinpath(repo_root, "init.lua"),
      vim.fs.joinpath(repo_root, "README.md"),
    }

    local started = vim.uv.hrtime()
    for _, path in ipairs(sample_files) do
      vim.v.errmsg = ""
      vim.cmd("silent edit " .. vim.fn.fnameescape(path))
      vim.wait(250, function()
        return false
      end, 50)
      if not is_ignored_errmsg(vim.bo.filetype, vim.v.errmsg) then
        error(string.format("[%s] %s: %s", tier, path, vim.v.errmsg))
      end
    end

    vim.v.errmsg = ""
    vim.api.nvim_exec_autocmds("InsertEnter", {})
    vim.wait(150, function()
      return false
    end, 50)
    if vim.v.errmsg ~= "" then
      error(string.format("[%s] InsertEnter: %s", tier, vim.v.errmsg))
    end

    assert(package.loaded["blink.cmp"], string.format("[%s] blink.cmp failed to load", tier))
    local lsp_clients = vim.lsp.get_clients()
    if tier == "minimum" then
      assert(#lsp_clients == 0, string.format("[minimum] expected 0 LSP clients, got %d", #lsp_clients))
    end

    local elapsed_ms = math.floor((vim.uv.hrtime() - started) / 1e6)
    print(
      string.format(
        "[profile:%-7s] plugins=%-3d loaded=%-2d colorschemes=%-3d lsp=%d startup=%.1fms smoke=%dms",
        tier,
        lazy_stats.count or 0,
        lazy_stats.loaded or 0,
        schemes,
        #lsp_clients,
        lazy_stats.startuptime or 0,
        elapsed_ms
      )
    )
  end, debug.traceback)

  if not ok then
    io.stderr:write(tostring(err) .. "\n")
    os.exit(1)
  end
end

return M
