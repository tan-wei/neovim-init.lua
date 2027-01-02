local profile = require "user.profile"

---@type LazyPluginSpec
local M = {
  "nvim-tree/nvim-tree.lua",
  dependencies = profile.at_least "medium" and {
    "nvim-tree/nvim-web-devicons",
    "b0o/nvim-tree-preview.lua",
  } or {
    "nvim-tree/nvim-web-devicons",
  },
  event = { "BufReadPost", "BufNewFile", "SessionLoadPost" },
  cmd = {
    "NvimTreeToggle",
    "NvimTreeOpen",
    "NvimTreeFocus",
    "NvimTreeFindFile",
    "NvimTreeClose",
    "BdeleteOrClose",
  },
}

M.init = function()
  -- disable netrw at the very start of our init.lua
  vim.g.loaded_netrw = 1
  vim.g.loaded_netrwPlugin = 1

  -- Load nvim-tree eagerly only when Neovim is launched with a directory path.
  if vim.fn.argc(-1) > 0 then
    local first_arg = vim.fn.argv(0)
    if type(first_arg) == "string" and vim.fn.isdirectory(first_arg) == 1 then
      vim.api.nvim_create_autocmd("VimEnter", {
        once = true,
        callback = function()
          require("lazy").load { plugins = { "nvim-tree.lua" } }
        end,
      })
    end
  end

  local dashboard_group = vim.api.nvim_create_augroup("UserDashboardNvimTree", { clear = true })

  local function ensure_nvim_tree_for_dashboard(ev)
    if vim.g.dashboard_open_nvim_tree ~= true or vim.g.in_pager_mode then
      return
    end

    local target_win = vim.api.nvim_get_current_win()
    if ev.match == "SnacksDashboardOpened" then
      -- Only open the sidebar for the main (non-floating) startup dashboard,
      -- not for floating `<leader>A` overlays.
      local main_win = nil
      for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_config(win).relative == "" then
          local buf = vim.api.nvim_win_get_buf(win)
          if vim.api.nvim_buf_is_valid(buf) and vim.b[buf].snacks_main then
            main_win = win
            break
          end
        end
      end
      if not main_win then
        return
      end
      target_win = main_win
    end

    vim.schedule(function()
      if vim.g.dashboard_open_nvim_tree ~= true or not vim.api.nvim_win_is_valid(target_win) then
        return
      end
      local ft = vim.bo[vim.api.nvim_win_get_buf(target_win)].filetype
      if not require("util.filetypes").set({ "dashboard" })[ft] then
        return
      end

      require("lazy").load { plugins = { "nvim-tree.lua" } }
      local api = require "nvim-tree.api"
      if not api.tree.is_visible() then
        api.tree.open { focus = false, find_file = false }
        if vim.api.nvim_win_is_valid(target_win) then
          vim.api.nvim_set_current_win(target_win)
        end
      end
    end)
  end

  vim.api.nvim_create_autocmd("User", {
    group = dashboard_group,
    pattern = { "SnacksDashboardOpened", "AlphaReady" },
    callback = ensure_nvim_tree_for_dashboard,
  })
end

M.config = function()
  local nvim_tree = require "nvim-tree"
  local nvim_tree_api = require "nvim-tree.api"
  local ok_preview, preview = pcall(require, "nvim-tree-preview")

  -- Smart buffer close: delete buffer (preserving window layout), then close
  -- tab/quit if nothing real remains.
  -- Uses snacks.bufdelete (built into snacks.nvim)
  vim.api.nvim_create_user_command("BdeleteOrClose", function(opts)
    local bufnr = opts.args ~= "" and tonumber(opts.args) or vim.api.nvim_get_current_buf()
    local ok, _ = pcall(require("snacks").bufdelete.delete, bufnr)
    if not ok then
      return
    end
    -- After Bdelete, check if any real file buffer remains in this tab
    local has_real = false
    for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if vim.api.nvim_win_get_config(w).relative == "" then
        local buf = vim.api.nvim_win_get_buf(w)
        local name = vim.api.nvim_buf_get_name(buf)
        if name ~= "" and not name:match "NvimTree_" then
          has_real = true
          break
        end
      end
    end
    if not has_real then
      if #vim.api.nvim_list_tabpages() > 1 then
        vim.cmd "tabclose"
      else
        vim.cmd "qa"
      end
    end
  end, { nargs = "?" })

  vim.api.nvim_create_autocmd("User", {
    pattern = "AutoSessionNoRestore",
    callback = function()
      local focused_win = vim.api.nvim_get_current_win()
      nvim_tree_api.tree.open { focus = false, find_file = true }
      if vim.api.nvim_win_is_valid(focused_win) then
        vim.api.nvim_set_current_win(focused_win)
      end
    end,
  })

  -- Auto close: when :q on the last real window, close everything so Neovim exits
  vim.api.nvim_create_autocmd("QuitPre", {
    callback = function()
      -- Don't close nvim-tree when exiting oil buffers
      if vim.bo.ft == "oil" then
        return
      end

      local normal_wins = {}
      for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if
          vim.api.nvim_win_is_valid(w)
          and vim.api.nvim_win_get_config(w).relative == ""
          and not vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(w)):match "NvimTree_"
        then
          table.insert(normal_wins, w)
        end
      end
      -- Current window is about to be :q'd; if it's the only normal one,
      -- close all other windows (nvim-tree, other tabs) so :q exits Neovim.
      if #normal_wins == 1 then
        -- Save session with all tabs intact before we close anything
        local as_ok, auto_session = pcall(require, "auto-session")
        if as_ok then
          auto_session.auto_save_session()
          -- Prevent VimLeavePre from overwriting with a single-tab session
          require("auto-session.config").enabled = false
        end

        local curwin = vim.api.nvim_get_current_win()
        for _, w in ipairs(vim.api.nvim_list_wins()) do
          if w ~= curwin and vim.api.nvim_win_is_valid(w) then
            local ok, cfg = pcall(vim.api.nvim_win_get_config, w)
            if ok and cfg.relative == "" then
              pcall(vim.api.nvim_win_close, w, true)
            end
          end
        end
      end
    end,
  })

  -- QuickFixDecorator
  -- Credit: https://github.com/b0o/dotfiles/blob/ae8391421e025fb22dacad47eb1bb954b04bfa40/config/nvim/lua/user/plugins/nvim-tree/decorator-quickfix.lua
  local QuickfixDecorator = require("nvim-tree.api").decorator.UserDecorator:extend()

  local augroup = vim.api.nvim_create_augroup("nvim-tree-decorator-quickfix", { clear = true })
  local qf_buf_augroup = vim.api.nvim_create_augroup("nvim-tree-decorator-quickfix-buf", { clear = true })

  local qf_paths = {}
  local last_qf_tick = -1
  local qf_synced_this_tick = false

  local function sync_qf_paths(force)
    local tick = vim.fn.getqflist({ changedtick = 0 }).changedtick or 0
    if not force and tick == last_qf_tick then
      return
    end
    last_qf_tick = tick

    local paths = {}
    for _, item in ipairs(vim.fn.getqflist()) do
      local bufnr = item.bufnr
      if bufnr and bufnr > 0 and vim.api.nvim_buf_is_valid(bufnr) then
        local name = vim.api.nvim_buf_get_name(bufnr)
        if name ~= "" then
          paths[vim.fs.normalize(name)] = true
        end
      end
    end
    qf_paths = paths
  end

  local function reload_tree_qf()
    sync_qf_paths(true)
    require("nvim-tree.api").tree.reload()
  end

  local autocmds_setup = false
  local function setup_autocmds()
    if autocmds_setup then
      return
    end
    autocmds_setup = true
    sync_qf_paths(true)

    vim.api.nvim_create_autocmd("QuickfixCmdPost", {
      group = augroup,
      callback = reload_tree_qf,
    })

    vim.api.nvim_create_autocmd("FileType", {
      pattern = "qf",
      group = augroup,
      callback = function(evt)
        sync_qf_paths(false)
        vim.api.nvim_clear_autocmds { group = qf_buf_augroup, buffer = evt.buf }
        vim.api.nvim_create_autocmd("TextChanged", {
          buffer = evt.buf,
          group = qf_buf_augroup,
          callback = reload_tree_qf,
        })
      end,
    })
  end

  function QuickfixDecorator:new()
    self.enabled = true
    self.highlight_range = "none"
    self.icon_placement = "signcolumn"
    self.qf_icon = { str = "", hl = { "QuickFixLine" } }
    self:define_sign(self.qf_icon)
    setup_autocmds()
  end

  local function is_qf_item(node)
    if node.name == ".." or node.type == "directory" or not node.absolute_path then
      return false
    end
    if not qf_synced_this_tick then
      qf_synced_this_tick = true
      sync_qf_paths(false)
      vim.schedule(function()
        qf_synced_this_tick = false
      end)
    end
    return qf_paths[vim.fs.normalize(node.absolute_path)] == true
  end

  function QuickfixDecorator:icons(node)
    if is_qf_item(node) then
      return { self.qf_icon }
    end
    return nil
  end

  function QuickfixDecorator:highlight_group(node)
    if is_qf_item(node) then
      return "QuickFixLine"
    end
    return nil
  end

  -- JjDecorator: surfaces Jujutsu file/directory status (including JJ conflicts
  -- invisible to Git in colocated JJ-over-Git repos and all changes in pure JJ
  -- repos) using the shared `util.jj_status` cache.
  local jj_status = require "util.jj_status"
  local JjDecorator = require("nvim-tree.api").decorator.UserDecorator:extend()
  local jj_augroup = vim.api.nvim_create_augroup("nvim-tree-decorator-jj", { clear = true })
  local jj_autocmds_setup = false

  local function setup_jj_autocmds()
    if jj_autocmds_setup then
      return
    end
    jj_autocmds_setup = true
    jj_status.setup()

    vim.api.nvim_create_autocmd("User", {
      group = jj_augroup,
      pattern = "JjStatusUpdated",
      callback = function()
        if nvim_tree_api.tree.is_visible() then
          pcall(nvim_tree_api.tree.reload)
        end
      end,
    })
  end

  function JjDecorator:new()
    self.enabled = true
    self.highlight_range = "none"
    self.icon_placement = "before"
    self.jj_icons = {
      conflict = { str = "", hl = { "NvimTreeGitMergeIcon" } },
      modified = { str = "", hl = { "NvimTreeGitDirtyIcon" } },
      added = { str = "U", hl = { "NvimTreeGitNewIcon" } },
      renamed = { str = "➜", hl = { "NvimTreeGitRenamedIcon" } },
      deleted = { str = "", hl = { "NvimTreeGitDeletedIcon" } },
    }
    for _, icon in pairs(self.jj_icons) do
      self:define_sign(icon)
    end
    setup_jj_autocmds()
  end

  function JjDecorator:icons(node)
    if not node or node.name == ".." or not node.absolute_path then
      return nil
    end

    local state = jj_status.get_for_path(node.absolute_path)
    if not state then
      return nil
    end

    local norm_path = vim.fs.normalize(node.absolute_path)
    local status = node.type == "directory" and (state.dir_status and state.dir_status[norm_path])
      or (state.file_status and state.file_status[norm_path])
    if not status then
      return nil
    end

    -- In colocated JJ-over-Git repos, avoid duplicating non-conflict icons
    -- already rendered by nvim-tree's built-in Git decorator; always show JJ
    -- conflicts since Git does not track them.
    if status ~= "conflict" and type(node.get_git_xy) == "function" then
      local git_xy = node:get_git_xy()
      if git_xy ~= nil and next(git_xy) ~= nil then
        return nil
      end
    end

    local icon = self.jj_icons[status]
    return icon and { icon } or nil
  end

  nvim_tree.setup {
    sync_root_with_cwd = true,
    respect_buf_cwd = false,
    update_focused_file = {
      enable = true,
      update_root = false,
      ignore_list = { "/tmp" },
    },
    renderer = {
      root_folder_modifier = ":t",
      icons = {
        glyphs = {
          default = "",
          symlink = "",
          folder = {
            arrow_open = "",
            arrow_closed = "",
            default = "",
            open = "",
            empty = "",
            empty_open = "",
            symlink = "",
            symlink_open = "",
          },
          git = {
            unstaged = "",
            staged = "S",
            unmerged = "",
            renamed = "➜",
            untracked = "U",
            deleted = "",
            ignored = "◌",
          },
        },
      },
      decorators = {
        "Git",
        JjDecorator,
        "Open",
        "Hidden",
        "Modified",
        "Bookmark",
        "Diagnostics",
        QuickfixDecorator,
        "Copied",
        "Cut",
      },
    },
    diagnostics = {
      enable = true,
      show_on_dirs = true,
      icons = {
        hint = "",
        info = "",
        warning = "",
        error = "",
      },
    },
    filters = {
      git_ignored = false,
    },
    git = {
      timeout = 5000,
    },
    on_attach = function(bufnr)
      local api = require "nvim-tree.api"

      api.config.mappings.default_on_attach(bufnr)

      local function opts(desc)
        return { desc = "nvim-tree: " .. desc, buffer = bufnr, noremap = true, silent = true, nowait = true }
      end

      if ok_preview then
        vim.keymap.set("n", "P", preview.watch, opts "Preview (Watch)")
        vim.keymap.set("n", "<Esc>", preview.unwatch, opts "Close Preview/Unwatch")
        vim.keymap.set("n", "<C-f>", function()
          return preview.scroll(4)
        end, opts "Scroll Down")
        vim.keymap.set("n", "<C-b>", function()
          return preview.scroll(-4)
        end, opts "Scroll Up")

        -- Smart tab behavior: Only preview files, expand/collapse directories (recommended)
        vim.keymap.set("n", "<Tab>", function()
          local ok, node = pcall(api.tree.get_node_under_cursor)
          if ok and node then
            if node.type == "directory" then
              api.node.open.edit()
            else
              preview.node(node, { toggle_focus = true })
            end
          end
        end, opts "Preview")
      end
    end,
  }

  -- Upstream restores only once per process, and its synchronous `DirChanged`
  -- handler (`sync_root_with_cwd = true`) can collide with `auto-session`'s
  -- `cwd_change_handling` (e.g. `:Z other-project`): while `core.init()` waits
  -- on `git.load_project()` (`vim.wait`), `nvim-tree.session.restore()` runs
  -- via `vim.schedule`, re-enters `core.init()`, and destroys the same Explorer
  -- twice (E367). Coordinate both autocmds so they never overlap.
  local restore_pending = false

  for _, autocmd in ipairs(vim.api.nvim_get_autocmds { group = "NvimTree", event = "DirChanged" }) do
    vim.api.nvim_del_autocmd(autocmd.id)
    vim.api.nvim_create_autocmd("DirChanged", {
      group = "NvimTree",
      callback = function()
        if restore_pending then
          return
        end
        vim.schedule(function()
          if restore_pending then
            return
          end
          require("nvim-tree.actions.tree.change-dir").fn(vim.uv.cwd())
        end)
      end,
    })
  end

  for _, autocmd in ipairs(vim.api.nvim_get_autocmds { group = "NvimTree", event = "SessionLoadPost" }) do
    if autocmd.once then
      vim.api.nvim_del_autocmd(autocmd.id)
      vim.api.nvim_create_autocmd("SessionLoadPost", {
        group = "NvimTree",
        callback = function()
          if restore_pending then
            return
          end
          restore_pending = true

          -- Tear down any stale Explorer from the previous project before
          -- `session.restore()` runs, so `lib.open()` always re-initializes at
          -- the restored cwd without double-destroying an old Explorer.
          local core = require "nvim-tree.core"
          local explorer = core.get_explorer()
          local cwd = vim.uv.cwd()
          if
            explorer
            and cwd
            and explorer.absolute_path
            and vim.fs.normalize(explorer.absolute_path) ~= vim.fs.normalize(cwd)
          then
            pcall(explorer.destroy, explorer)
            core.reset_explorer()
          end

          require("nvim-tree.session").restore()
          vim.schedule(function()
            -- Upstream wipes the active placeholder inside nvim_win_call.
            -- This can leave curbuf pointing at the tree in a file window.
            local buf = vim.api.nvim_win_get_buf(0)
            if vim.api.nvim_get_current_buf() ~= buf then
              vim.api.nvim_set_current_buf(buf)
            end
            restore_pending = false
            vim.api.nvim_exec_autocmds("User", { pattern = "NvimTreeSessionRestored" })
          end)
        end,
      })
    end
  end

  -- Automatically open file upon creation
  local api = require "nvim-tree.api"
  api.events.subscribe(api.events.Event.FileCreated, function(file)
    vim.cmd("edit " .. vim.fn.fnameescape(file.fname))
  end)
end

return M
