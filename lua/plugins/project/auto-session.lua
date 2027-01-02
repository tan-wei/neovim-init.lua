---@type LazyPluginSpec
local M = {
  "rmagatti/auto-session",
  -- event = "VimEnter",
}

local LSP_STOP_TIMEOUT_MS = 500

local function stop_lsp_clients()
  for _, client in ipairs(vim.lsp.get_clients()) do
    local is_stopped = type(client.is_stopped) == "function" and client:is_stopped()
    if not is_stopped then
      -- Request graceful LSP shutdown, then force-terminate after a short
      -- timeout so servers that delay or ignore `shutdown` (e.g. lua_ls
      -- while indexing, or ccls) do not linger after switching sessions.
      local ok = pcall(client.stop, client, LSP_STOP_TIMEOUT_MS)
      if not ok then
        client:stop(true)
      end
    elseif not client._shutdown_timer then
      client:stop(true)
    end
  end
end

local function should_restore_overseer_tasks()
  return require("util.project_config").get "restore_overseer_tasks" == true
end

local function source_project_local_config()
  if vim.fn.exists ":ConfigLocalSource" > 0 then
    pcall(vim.cmd, "silent ConfigLocalSource")
    return
  end

  local ok, config_local = pcall(require, "config-local")
  if ok then
    pcall(config_local.source)
  end
end

--- Adapted from Overseer's third_party.md auto-session example.
--- Current auto-session persists auxiliary restore commands through
--- save_extra_cmds, which writes to the companion x.vim file.
local function save_overseer_tasks()
  if not should_restore_overseer_tasks() then
    return nil
  end

  local ok, task_list = pcall(require, "overseer.task_list")
  if not ok then
    return nil
  end

  local tasks = task_list.list_tasks { include_ephemeral = false, unique = false }
  if #tasks == 0 then
    return nil
  end

  local cmds = {}
  for _, task in ipairs(tasks) do
    local ok_serialize, serialized = pcall(task.serialize, task)
    if ok_serialize and serialized then
      local ok_json, json = pcall(vim.json.encode, serialized)
      if ok_json and json then
        json = json:gsub("\\/", "/")
        json = json:gsub("'", "\\'")
        table.insert(
          cmds,
          string.format(
            "lua if require('util.project_config').get('restore_overseer_tasks') == true then local ok, ov = pcall(require, 'overseer'); if ok then ov.new_task(vim.json.decode('%s')):start() end end",
            json
          )
        )
      end
    end
  end

  if #cmds == 0 then
    return nil
  end

  return cmds
end

local function clear_overseer_tasks()
  local ok, overseer = pcall(require, "overseer")
  if not ok then
    return
  end

  for _, task in ipairs(overseer.list_tasks { include_ephemeral = true, unique = false }) do
    task:dispose(true)
  end
end

local RESTORE_OPTION_GUARD_GROUP = "UserAutoSessionRestoreOptionGuard"
local GUARDED_WINDOW_OPTIONS = {
  { name = "winbar", fallback = "" },
  { name = "statuscolumn", fallback = "" },
  { name = "foldtext", fallback = "foldtext()" },
  { name = "foldexpr", fallback = "0" },
}
local GUARDED_BUFFER_OPTIONS = {
  { name = "indentexpr", fallback = "" },
  { name = "formatexpr", fallback = "" },
  { name = "omnifunc", fallback = "" },
  { name = "tagfunc", fallback = "" },
}

---@param vim_fn string
---@return boolean
local function is_autoload_fn_available(vim_fn)
  if vim.fn.exists("*" .. vim_fn) == 1 then
    return true
  end
  local prefix = vim_fn:match "^(.+)#[^#]+$"
  if not prefix then
    return false
  end
  local rel = "autoload/" .. prefix:gsub("#", "/") .. ".vim"
  return #vim.api.nvim_get_runtime_file(rel, false) > 0
end

---@param expr any
---@return boolean
local function has_unavailable_option_expr(expr)
  if type(expr) ~= "string" or expr == "" then
    return false
  end

  if expr:find "v:lua%." then
    for mod in expr:gmatch [=[v:lua%.require%s*%(*%s*['"]([^'"]+)['"]]=] do
      if not package.loaded[mod] and not pcall(require, mod) then
        return true
      end
    end

    local global_fn = expr:match "v:lua%.([%w_]+)%("
    if global_fn and global_fn ~= "require" and global_fn ~= "vim" and type(_G[global_fn]) ~= "function" then
      return true
    end
  end

  -- Also catch stale Vimscript autoload expressions (e.g. `nvim_treesitter#indent()`).
  local vim_fn = expr:match "^([%w_]+#[%w_#]+)%("
  if vim_fn and not is_autoload_fn_available(vim_fn) then
    return true
  end

  return false
end

---@param win integer
---@param spec { name: string, fallback: string }
local function sanitize_window_option(win, spec)
  local ok, val = pcall(vim.api.nvim_get_option_value, spec.name, { win = win, scope = "local" })
  if not ok or not has_unavailable_option_expr(val) then
    return
  end
  pcall(vim.api.nvim_set_option_value, spec.name, spec.fallback, { win = win, scope = "local" })
end

---@param buf integer
---@param spec { name: string, fallback: string }
local function sanitize_buffer_option(buf, spec)
  local ok, val = pcall(vim.api.nvim_get_option_value, spec.name, { buf = buf })
  if not ok or not has_unavailable_option_expr(val) then
    return
  end
  pcall(vim.api.nvim_set_option_value, spec.name, spec.fallback, { buf = buf })
end

local function sanitize_all_local_options()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_is_valid(win) then
      for _, spec in ipairs(GUARDED_WINDOW_OPTIONS) do
        sanitize_window_option(win, spec)
      end
    end
  end
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) then
      for _, spec in ipairs(GUARDED_BUFFER_OPTIONS) do
        sanitize_buffer_option(buf, spec)
      end
    end
  end
end

---@param rhs string
---@return boolean
local function has_unavailable_keymap_rhs(rhs)
  if type(rhs) ~= "string" or rhs == "" then
    return false
  end

  -- Missing Lua modules referenced directly in restored `<buffer>` maps (e.g. `nvim-treesitter.textsubjects`).
  for mod in rhs:gmatch [=[require%s*%(*%s*['"]([^'"]+)['"]]=] do
    if not package.loaded[mod] and not pcall(require, mod) then
      return true
    end
  end

  -- Missing plugin user commands invoked at the start of an Ex mapping (e.g. `<Cmd>:MkdnPrevHeadingSame<CR>`).
  local ex_body = rhs:match "^<[Cc][Mm][Dd]>%s*:?(.*)"
    or rhs:match "^:%s*(.*)"
    or rhs:match "^<[Cc]%-[Oo]>:%s*(.*)"
    or rhs:match "^<[Ee][Ss][Cc]>:%s*(.*)"
  if ex_body then
    ex_body = ex_body:gsub("^<[Cc]%-[Uu]>", ""):gsub("^'<,'>", ""):gsub("^%s+", "")
    while true do
      local stripped = ex_body
        :gsub("^[Ss][Ii][Ll][Ee][Nn][Tt]!?%s+", "")
        :gsub("^keepjumps%s+", "")
        :gsub("^keeppatterns%s+", "")
        :gsub("^noautocmd%s+", "")
      if stripped == ex_body then
        break
      end
      ex_body = stripped
    end
    if not ex_body:match "^[Ll][Uu][Aa][%s=]" then
      local cmd = ex_body:match "^([A-Z][%w_]*)"
      if cmd and vim.fn.exists(":" .. cmd) == 0 then
        return true
      end
    end
  end

  return false
end

local function sanitize_stale_buffer_keymaps()
  local modes = { "n", "x", "o", "i", "v" }
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) then
      for _, mode in ipairs(modes) do
        for _, map in ipairs(vim.api.nvim_buf_get_keymap(buf, mode)) do
          if type(map.rhs) == "string" and has_unavailable_keymap_rhs(map.rhs) then
            pcall(vim.keymap.del, mode, map.lhs, { buffer = buf })
          end
        end
      end
    end
  end
end

local function install_restore_option_guard()
  local group = vim.api.nvim_create_augroup(RESTORE_OPTION_GUARD_GROUP, { clear = true })
  vim.api.nvim_create_autocmd({ "WinLeave", "WinEnter", "BufEnter", "OptionSet" }, {
    group = group,
    callback = sanitize_all_local_options,
  })
end

local function clear_restore_option_guard()
  pcall(vim.api.nvim_del_augroup_by_name, RESTORE_OPTION_GUARD_GROUP)
end

local function ensure_plugin_loaded_for_restore(plugin)
  local ok_config, lazy_config = pcall(require, "lazy.core.config")
  if not ok_config then
    return false
  end

  local spec = lazy_config.plugins[plugin]
  if not spec or spec.enabled == false then
    return false
  end

  if spec._.loaded then
    return true
  end

  local ok_lazy, lazy = pcall(require, "lazy")
  if not ok_lazy then
    return false
  end

  lazy.load { plugins = { plugin } }
  return spec._.loaded
end

--- Save pinned buffer state (vim-early-retirement) so it survives session restore.
--- Returns a list of Lua commands that re-pin each buffer by setting b:ignore_early_retirement.
local function save_early_retirement_pins()
  local cmds = {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) then
      local ok, val = pcall(vim.api.nvim_buf_get_var, buf, "ignore_early_retirement")
      if ok and val then
        local name = vim.api.nvim_buf_get_name(buf)
        if name ~= "" then
          table.insert(
            cmds,
            string.format(
              "lua local b = vim.fn.bufnr(%q); if b ~= -1 then vim.api.nvim_buf_set_var(b, 'ignore_early_retirement', true) end",
              name
            )
          )
        end
      end
    end
  end
  return cmds
end

local function set_treesitter_context(enabled)
  if not package.loaded["treesitter-context"] then
    return
  end

  local ok, ts_context = pcall(require, "treesitter-context")
  if ok then
    pcall(enabled and ts_context.enable or ts_context.disable)
  end
end

--- Tear down any active NvimTree Explorer before sourcing a session file.
--- Otherwise, while `:source` runs `cd <target>` and opens a saved `NvimTree_*`
--- buffer, the stale Explorer (e.g. rooted at `~`) handles `BufEnter NvimTree_*`
--- with `getcwd() ~= self.absolute_path`, triggering a synchronous
--- `reload_explorer()` across every subdirectory of the old root (spawning git
--- probes and hundreds/thousands of fs_event watchers) right before
--- `SessionLoadPost` destroys it.
local function teardown_nvim_tree_before_restore()
  if not package.loaded["nvim-tree.core"] then
    return
  end

  local ok_api, api = pcall(require, "nvim-tree.api")
  if ok_api then
    pcall(api.tree.close_in_all_tabs)
  end

  local core = require "nvim-tree.core"
  local explorer = core.get_explorer()
  if explorer then
    pcall(explorer.destroy, explorer)
    core.reset_explorer()
  end
end

local function refresh_lualine()
  if not package.loaded["lualine"] then
    return
  end

  local ok, lualine = pcall(require, "lualine")
  if ok then
    pcall(lualine.refresh)
  end
end

local function set_winsep(action)
  if vim.fn.exists ":Winsep" == 2 then
    pcall(vim.cmd, "Winsep " .. action)
  end
end

local restore_layout_seq = 0
local restore_layout_paused = false
local saved_focus_disable = nil

local function pause_layout_for_restore()
  restore_layout_seq = restore_layout_seq + 1
  if not restore_layout_paused then
    saved_focus_disable = vim.g.focus_disable
    restore_layout_paused = true
  end
  vim.g.focus_disable = true
  set_winsep "disable"
end

local function has_nvim_tree_window()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_is_valid(win) then
      local buf = vim.api.nvim_win_get_buf(win)
      local name = vim.api.nvim_buf_get_name(buf)
      if vim.bo[buf].filetype == "NvimTree" or name:match "NvimTree_%d+$" then
        return true
      end
    end
  end
  return false
end

local function resume_layout_after_restore()
  local seq = restore_layout_seq
  local group = vim.api.nvim_create_augroup("UserAutoSessionLayoutResume", { clear = true })

  local function finish()
    if seq ~= restore_layout_seq then
      return
    end
    pcall(vim.api.nvim_clear_autocmds, { group = group })
    if restore_layout_paused then
      vim.g.focus_disable = saved_focus_disable
      saved_focus_disable = nil
      restore_layout_paused = false
    end
    set_winsep "enable"
  end

  if has_nvim_tree_window() then
    -- Wait for `nvim-tree.session.restore()` to finish reopening the sidebar
    -- before re-enabling `focus.nvim` and `colorful-winsep`, with a safety
    -- fallback so layout plugins never remain paused.
    vim.api.nvim_create_autocmd("User", {
      group = group,
      pattern = "NvimTreeSessionRestored",
      once = true,
      callback = function()
        vim.schedule(finish)
      end,
    })
    vim.defer_fn(finish, 2500)
  else
    vim.schedule(finish)
  end
end

M.config = function()
  local restore_attempted = false

  require("auto-session").setup {
    log_level = vim.log.levels.ERROR,
    root_dir = vim.fn.stdpath "data" .. "/sessions/",
    suppress_dirs = { "~/", "~/Projects", "~/Downloads", "/" },
    git_use_branch_name = true,
    enable_last_session = false,
    auto_save = true,
    auto_create = false,
    lsp_stop_on_restore = stop_lsp_clients,
    session_lens = {
      picker = "fzf",
      previewer = true,
    },
    bypass_save_filetypes = require("util.filetypes").list({ "dashboard", "picker" }, { "oil", "Outline", "terminal" }),
    close_unsupported_windows = {
      preserve_filetypes = { "NvimTree" },
    },
    save_extra_cmds = {
      save_early_retirement_pins,
      save_overseer_tasks,
    },
    pre_save_cmds = {
      function()
        ------------------------------------------------
        -- ref: https://github.com/b0o/nvim-conf/blob/3f9c92550f79921326a453f3140be9dcf843eb3d/lua/user/fn.lua#L352
        -- Close Outline before saving session to prevent exit hang
        if require("util.package").is_loaded "outline.nvim" then
          pcall(vim.cmd, "OutlineClose")
        end

        local status_ok, _ = pcall(require, "scope")
        if status_ok then
          vim.cmd [[ScopeSaveState]]
        end

        set_treesitter_context(false)
        ------------------------------------------------
      end,
    },
    post_save_cmds = {
      function()
        ------------------------------------------------
        -- ref: https://github.com/b0o/nvim-conf/blob/3f9c92550f79921326a453f3140be9dcf843eb3d/lua/user/fn.lua#L352
        set_treesitter_context(true)

        -- Refresh winsep separators after session save window changes
        vim.schedule(function()
          if not package.loaded["colorful-winsep.view"] then
            return
          end
          pcall(function()
            require("colorful-winsep.view").render()
          end)
        end)
        ------------------------------------------------
      end,
    },
    pre_restore_cmds = {
      function()
        restore_attempted = true
      end,
      pause_layout_for_restore,
      teardown_nvim_tree_before_restore,
      source_project_local_config,
      clear_overseer_tasks,
      function()
        -- Session restore replays local winbar/foldtext/statuscolumn options.
        -- Preload active plugins first, then guard against stale v:lua
        -- expressions from removed or higher-tier plugins (e.g. edgy, dropbar,
        -- ufo, statuscol) before redraws evaluate them.
        ensure_plugin_loaded_for_restore "dropbar.nvim"
        ensure_plugin_loaded_for_restore "nvim-ufo"
        install_restore_option_guard()
      end,
    },
    post_restore_cmds = {
      function()
        clear_restore_option_guard()
        sanitize_all_local_options()
        sanitize_stale_buffer_keymaps()
      end,
      source_project_local_config,
      function()
        local status_ok, _ = pcall(require, "scope")
        if status_ok then
          vim.cmd [[ScopeLoadState]]
        end

        if require("util.package").is_loaded "cmake-tools.nvim" then
          vim.notify("Change CWD to " .. vim.fn.getcwd() .. " for cmake-tools.nvim")
          require("util.cmake_project").select_root(vim.fn.getcwd())
          refresh_lualine()
        end

        set_treesitter_context(true)

        local session_name = require("auto-session.lib").current_session_name(true)

        vim.opt.titlestring = "Neovim @ [session: " .. session_name .. "]"
      end,
      resume_layout_after_restore,
    },
    no_restore_cmds = {
      function(is_startup)
        if is_startup and not restore_attempted and vim.v.this_session == "" and not vim.g.in_pager_mode then
          vim.api.nvim_exec_autocmds("User", { pattern = "AutoSessionNoRestore" })
        end
      end,
    },
    cwd_change_handling = true,
    pre_cwd_changed_cmds = {
      function()
        -- Stop LSP clients synchronously before cwd change.
        -- Using vim.defer_fn causes a race: auto-session wipes buffers before
        -- LSP has fully detached, leading to "Failed to delete autocmd" errors.
        stop_lsp_clients()

        set_winsep "disable"
      end,
    },
    post_cwd_changed_cmds = {
      function()
        refresh_lualine()
        vim.defer_fn(function()
          vim.cmd "filetype detect"
        end, 1000)

        set_winsep "enable"
      end,
    },
  }
end

return M
