local M = {}

local function with_harpoon(callback)
  return function()
    local ok, harpoon = pcall(require, "harpoon")
    if not ok then
      return
    end

    callback(harpoon, harpoon:list())
  end
end

local function feed_normal(keys)
  return function()
    vim.api.nvim_feedkeys(vim.keycode(keys), "m", false)
  end
end

local function demicolon_call(method, ...)
  local args = { ... }
  return function()
    require("plugins.keymap.demicolon")[method](unpack(args))
  end
end

local function portal_jump(builtin_name, forward)
  return demicolon_call("portal_jump", builtin_name, forward)
end

local function live_rename()
  local ok, lr = pcall(require, "live-rename")
  if ok then
    lr.rename { cursorpos = -1 }
  else
    vim.lsp.buf.rename()
  end
end

local function code_actions_preview()
  require("actions-preview").code_actions()
end

local function load_vim_highlighter()
  require("lazy").load { plugins = { "vim-highlighter" } }
end

local function highlighter_cmd(cmd)
  return function()
    local count = vim.v.count
    load_vim_highlighter()
    if vim.fn["highlighter#Command"](cmd, count) ~= 0 then
      vim.cmd.nohlsearch()
    end
  end
end

local function highlighter_visual_cmd(cmd)
  return function()
    local count = vim.v.count
    vim.api.nvim_feedkeys(vim.keycode "<Esc>", "nx", false)
    load_vim_highlighter()
    if vim.fn["highlighter#Command"](cmd, count) ~= 0 then
      vim.cmd.nohlsearch()
    end
  end
end

local function highlighter_find(arg)
  return function()
    if arg == "/x" then
      vim.api.nvim_feedkeys(vim.keycode "<Esc>", "nx", false)
    end
    load_vim_highlighter()
    local cmd = vim.fn["highlighter#Find"](arg)
    vim.api.nvim_feedkeys(":" .. cmd, "n", false)
  end
end

local function coerce_expand(mode_name)
  return function()
    return require("coerce.keymaps").which_key_expand[mode_name]()
  end
end

local function close_unpinned_buffers()
  require("util.buffer_close").close_unpinned()
end

local function yank_buffer_path(modifier)
  return function()
    local path = vim.fn.expand(modifier)
    if path == "" then
      vim.notify("Current buffer has no file path", vim.log.levels.WARN)
      return
    end
    vim.fn.setreg("+", path)
    vim.notify("Copied path: " .. path)
  end
end

function M.entries()
  -- Keep leader families grouped by letter so available slots stay obvious.
  return {
    -- [ / ] --
    { "[", group = "previous", mode = "n" },
    { "[r", desc = "previous reference", mode = "n" },
    -- { "[F", desc = "previous function start", mode = { "n", "x", "o" } },
    -- { "[C", desc = "previous class start", mode = { "n", "x", "o" } },
    -- { "[o", desc = "previous loop start", mode = { "n", "x", "o" } },
    -- { "[S", desc = "previous scope", mode = { "n", "x", "o" } },
    -- { "[z", desc = "previous fold", mode = { "n", "x", "o" } },
    -- { "[D", desc = "previous conditional", mode = { "n", "x", "o" } },
    { "]", group = "next", mode = "n" },
    { "]r", desc = "next reference", mode = "n" },
    -- { "]F", desc = "next function start", mode = { "n", "x", "o" } },
    -- { "]C", desc = "next class start", mode = { "n", "x", "o" } },
    -- { "]o", desc = "next loop start", mode = { "n", "x", "o" } },
    -- { "]S", desc = "next scope", mode = { "n", "x", "o" } },
    -- { "]z", desc = "next fold", mode = { "n", "x", "o" } },
    -- { "]D", desc = "next conditional", mode = { "n", "x", "o" } },

    {
      "gzd",
      "<cmd>lua require('goto-preview').goto_preview_definition()<cr>",
      desc = "Preview definition",
      mode = "n",
      conflict = { note = "Reviewed normal-mode g-family slot for goto-preview" },
    },
    {
      "gzt",
      "<cmd>lua require('goto-preview').goto_preview_type_definition()<cr>",
      desc = "Preview type definition",
      mode = "n",
      conflict = { note = "Reviewed normal-mode g-family slot for goto-preview" },
    },
    {
      "gzi",
      "<cmd>lua require('goto-preview').goto_preview_implementation()<cr>",
      desc = "Preview implementation",
      mode = "n",
      conflict = { note = "Reviewed normal-mode g-family slot for goto-preview" },
    },
    {
      "gzr",
      "<cmd>lua require('goto-preview').goto_preview_references()<cr>",
      desc = "Preview references",
      mode = "n",
      conflict = { note = "Reviewed normal-mode g-family slot for goto-preview" },
    },
    {
      "gzP",
      "<cmd>lua require('goto-preview').close_all_win()<cr>",
      desc = "Close previews",
      mode = "n",
      conflict = { note = "Reviewed normal-mode g-family slot for goto-preview" },
    },

    { "cr", group = "+Coerce word", expand = coerce_expand "normal_mode", mode = "n" },
    { "gCr", group = "+Coerce motion", expand = coerce_expand "motion_mode", mode = "n" },
    { "gCr", group = "+Coerce visual", expand = coerce_expand "visual_mode", mode = "x" },

    -- <leader><leader> (quick) --
    -- High-frequency L2 quick shortcuts. Existing <leader> equivalents are kept
    -- with transition comments below and can be removed once these feel natural.
    { "<leader><leader>", group = "quick", mode = { "n", "x" } },
    {
      "<leader><leader>a",
      code_actions_preview,
      desc = "quick code [a]ction",
      mode = { "n", "x" },
    },
    {
      "<leader><leader>b",
      "<cmd>lua require('buffer_manager.ui').toggle_quick_menu()<cr>",
      desc = "quick [b]uffer menu",
      mode = "n",
    },
    {
      "<leader><leader>g",
      function()
        require("grug-far").open()
      end,
      desc = "quick [g]rug-far search & replace",
      mode = "n",
    },
    {
      "<leader><leader>g",
      function()
        require("grug-far").with_visual_selection()
      end,
      desc = "quick [g]rug-far search & replace selection",
      mode = "x",
    },
    { "<leader><leader>o", "<cmd>Outline<cr>", desc = "quick [o]utline", mode = "n" },
    { "<leader><leader>r", live_rename, desc = "quick [r]ename", mode = "n" },
    {
      "<leader><leader>s",
      function()
        require("flash").jump()
      end,
      desc = "quick [s]earch (flash)",
      mode = "n",
    },
    {
      "<leader><leader>S",
      function()
        require("flash").treesitter()
      end,
      desc = "quick [S]earch treesitter (flash)",
      mode = "n",
    },
    { "<leader><leader>t", "<cmd>Trouble diagnostics toggle<cr>", desc = "quick [t]rouble diagnostics", mode = "n" },

    -- A --
    {
      "<leader>A",
      function()
        if Snacks and Snacks.config and Snacks.config.dashboard and Snacks.config.dashboard.enabled then
          Snacks.dashboard.open()
        elseif vim.fn.exists ":Alpha" == 2 then
          vim.cmd "Alpha"
        end
      end,
      desc = "[A] Dashboard",
      mode = "n",
    },

    -- a --
    { "<leader>a", group = "[a]st swap", mode = "n" },
    {
      "<leader>an",
      function()
        require("nvim-treesitter-textobjects.swap").swap_next "@parameter.inner"
      end,
      desc = "[a]st swap [n]ext parameter",
      mode = "n",
    },
    {
      "<leader>ap",
      function()
        require("nvim-treesitter-textobjects.swap").swap_previous "@parameter.inner"
      end,
      desc = "[a]st swap [p]rev parameter",
      mode = "n",
    },
    {
      "<leader>af",
      function()
        require("nvim-treesitter-textobjects.swap").swap_next "@function.outer"
      end,
      desc = "[a]st swap next [f]unction",
      mode = "n",
    },
    {
      "<leader>aF",
      function()
        require("nvim-treesitter-textobjects.swap").swap_previous "@function.outer"
      end,
      desc = "[a]st swap prev [F]unction",
      mode = "n",
    },

    -- B --

    -- b --
    { "<leader>b", group = "[b]uffer", mode = "n" },
    { "<leader>bb", demicolon_call("bufferline_jump", false), desc = "[b]uffer [b]ack (prev)", mode = "n" },
    { "<leader>bn", demicolon_call("bufferline_jump", true), desc = "[b]uffer [n]ext", mode = "n" },
    -- Transition: also mapped to yoi / [oi / ]oi; can be removed once familiar
    {
      "<leader>bi",
      "<cmd>lua require 'ibl'.setup_buffer(0, { enabled = false })<cr>",
      desc = "[b]uffer [i]ndent-blankline off",
      mode = "n",
    },
    { "<leader>bc", "<cmd>BdeleteOrClose<cr>", desc = "[b]uffer [c]lose", mode = "n" },
    {
      "<leader>bC",
      function()
        require("snacks").bufdelete.delete { force = true }
      end,
      desc = "[b]uffer [C]lose force",
      mode = "n",
    },
    {
      "<leader>ba",
      function()
        require("snacks").bufdelete.all()
      end,
      desc = "[b]uffer close [a]ll",
      mode = "n",
    },
    {
      "<leader>bo",
      function()
        require("util.buffer_close").close_others()
      end,
      desc = "[b]uffer close [o]thers",
      mode = "n",
    },
    { "<leader>bO", group = "[b]uffer [O]ther file", mode = "n" },
    { "<leader>bOo", "<cmd>Other<cr>", desc = "[b]uffer [O]ther [o]pen", mode = "n" },
    { "<leader>bOt", "<cmd>Other test<cr>", desc = "[b]uffer [O]ther [t]est", mode = "n" },
    { "<leader>bOv", "<cmd>OtherVSplit<cr>", desc = "[b]uffer [O]ther [v]split", mode = "n" },
    { "<leader>bOs", "<cmd>OtherSplit<cr>", desc = "[b]uffer [O]ther [s]plit", mode = "n" },
    { "<leader>bOc", "<cmd>OtherClear<cr>", desc = "[b]uffer [O]ther [c]lear memory", mode = "n" },
    { "<leader>bu", close_unpinned_buffers, desc = "[b]uffer close [u]npinned", mode = "n" },
    { "<leader>bx", group = "[b]uffer batch close ([x])", mode = "n" },
    {
      "<leader>bxx",
      function()
        require("util.buffer_close").open_menu()
      end,
      desc = "[b]uffer batch close ([x]) menu ([x])",
      mode = "n",
    },
    {
      "<leader>bxo",
      function()
        require("util.buffer_close").close_outside_cwd()
      end,
      desc = "[b]uffer batch close ([x]) [o]utside cwd",
      mode = "n",
    },
    {
      "<leader>bxs",
      function()
        require("util.buffer_close").close_saved()
      end,
      desc = "[b]uffer batch close ([x]) [s]aved (unmodified)",
      mode = "n",
    },
    {
      "<leader>bxh",
      function()
        require("util.buffer_close").close_hidden()
      end,
      desc = "[b]uffer batch close ([x]) [h]idden (not visible)",
      mode = "n",
    },
    {
      "<leader>bxe",
      function()
        require("util.buffer_close").close_unnamed()
      end,
      desc = "[b]uffer batch close ([x]) [e]mpty / unnamed",
      mode = "n",
    },
    {
      "<leader>bxd",
      function()
        require("util.buffer_close").pick_close_by_directory()
      end,
      desc = "[b]uffer batch close ([x]) by [d]irectory",
      mode = "n",
    },
    {
      "<leader>bxf",
      function()
        require("util.buffer_close").pick_close_by_filetype()
      end,
      desc = "[b]uffer batch close ([x]) by [f]iletype",
      mode = "n",
    },
    { "<leader>be", "<cmd>enew<cr>", desc = "[b]uffer [e]mpty new", mode = "n" },
    { "<leader>br", "<cmd>edit!<cr>", desc = "[b]uffer [r]eload", mode = "n" },
    { "<leader>by", yank_buffer_path "%:.", desc = "[b]uffer [y]ank relative path", mode = "n" },
    { "<leader>bY", yank_buffer_path "%:p", desc = "[b]uffer [Y]ank full path", mode = "n" },
    {
      "<leader>b<Tab>",
      function()
        if vim.fn.bufnr "#" == -1 then
          vim.notify("No alternate buffer", vim.log.levels.WARN)
          return
        end
        vim.cmd "buffer #"
      end,
      desc = "[b]uffer alternate ([<Tab>])",
      mode = "n",
    },
    -- Transition: also mapped to yoi / [oi / ]oi; can be removed once familiar
    {
      "<leader>bI",
      "<cmd>lua require 'ibl'.setup_buffer(0, { enabled = true })<cr>",
      desc = "[b]uffer [I]ndent-blankline on",
      mode = "n",
    },
    { "<leader>bp", "<cmd>BufferLinePick<cr>", desc = "[b]uffer [p]ick", mode = "n" },
    { "<leader>bP", "<cmd>BufferLinePickClose<cr>", desc = "[b]uffer [P]ick close", mode = "n" },
    { "<leader>bf", "<cmd>FzfLua buffers<cr>", desc = "[b]uffer [f]ind", mode = "n" },
    {
      "<leader>bh",
      function()
        require("util.buffer_close").close_left()
      end,
      desc = "[b]uffer close left ([h])",
      mode = "n",
    },
    {
      "<leader>bl",
      function()
        require("util.buffer_close").close_right()
      end,
      desc = "[b]uffer close right ([l])",
      mode = "n",
    },
    { "<leader>bH", "<cmd>BufferLineMovePrev<cr>", desc = "[b]uffer move left ([H])", mode = "n" },
    { "<leader>bL", "<cmd>BufferLineMoveNext<cr>", desc = "[b]uffer move right ([L])", mode = "n" },
    -- Transition: also mapped to <leader><leader>b; can be removed once familiar
    {
      "<leader>bm",
      "<cmd>lua require('buffer_manager.ui').toggle_quick_menu()<cr>",
      desc = "[b]uffer [m]anager menu",
      mode = "n",
    },
    {
      "<leader>bM",
      "<cmd>lua require('snipe').open_buffer_menu()<cr>",
      desc = "[b]uffer snipe [M]enu",
      mode = "n",
    },
    { "<leader>bs", group = "[b]uffer [s]ort", mode = "n" },
    { "<leader>bsd", "<cmd>BufferLineSortByDirectory<cr>", desc = "[b]uffer [s]ort by [d]irectory", mode = "n" },
    { "<leader>bsl", "<cmd>BufferLineSortByExtension<cr>", desc = "[b]uffer [s]ort by [l]anguage", mode = "n" },
    { "<leader>bst", "<cmd>BufferLineSortByTabs<cr>", desc = "[b]uffer [s]ort by [t]abs", mode = "n" },
    {
      "<leader>bsr",
      "<cmd>BufferLineSortByRelativeDirectory<cr>",
      desc = "[b]uffer [s]ort by [r]elative directory",
      mode = "n",
    },

    -- C --
    { "<leader>C", group = "[C]pp", mode = "n" },
    { "<leader>Cs", "<cmd>ClangdSwitchSourceHeader<cr>", desc = "[C]pp [s]witch source/header", mode = "n" },
    -- Transition: also mapped to yoh / [oh / ]oh; can be removed once familiar
    {
      "<leader>Ci",
      function()
        vim.lsp.inlay_hint.enable(false, { bufnr = 0 })
      end,
      desc = "[C]pp [i]nlay hints off",
      mode = "n",
    },
    -- Transition: also mapped to yoh / [oh / ]oh; can be removed once familiar
    {
      "<leader>CI",
      function()
        vim.lsp.inlay_hint.enable(true, { bufnr = 0 })
      end,
      desc = "[C]pp [I]nlay hints on",
      mode = "n",
    },
    { "<leader>Ca", "<cmd>ClangdAST<cr>", desc = "[C]pp view [a]bstract syntax tree", mode = "n" },
    { "<leader>CS", "<cmd>ClangdSymbolInfo<cr>", desc = "[C]pp view [S]ymbol info", mode = "n" },
    { "<leader>Ct", "<cmd>ClangdTypeHierarchy<cr>", desc = "[C]pp view [t]ype hierarchy", mode = "n" },
    { "<leader>Cm", "<cmd>ClangdMemoryUsage<cr>", desc = "[C]pp view [m]emory usage", mode = "n" },
    { "<leader>CD", "<cmd>DogeGenerate<cr>", desc = "[C]pp [D]oge docblock", mode = "n" },
    { "<leader>Ch", group = "[C]pp [h]ierarchy (ccls)", mode = "n" },
    { "<leader>Chi", "<cmd>CclsIncomingCallsHierarchy<cr>", desc = "[C]pp [h]ierarchy [i]ncoming calls", mode = "n" },
    { "<leader>Cho", "<cmd>CclsOutgoingCallsHierarchy<cr>", desc = "[C]pp [h]ierarchy [o]utgoing calls", mode = "n" },
    { "<leader>Chb", "<cmd>CclsBaseHierarchy<cr>", desc = "[C]pp [h]ierarchy [b]ase classes", mode = "n" },
    { "<leader>Chd", "<cmd>CclsDerivedHierarchy<cr>", desc = "[C]pp [h]ierarchy [d]erived classes", mode = "n" },
    { "<leader>Chm", "<cmd>CclsMemberHierarchy<cr>", desc = "[C]pp [h]ierarchy [m]ember vars", mode = "n" },
    {
      "<leader>Chf",
      "<cmd>CclsMemberFunctionHierarchy<cr>",
      desc = "[C]pp [h]ierarchy member [f]unctions",
      mode = "n",
    },
    { "<leader>Cht", "<cmd>CclsMemberTypeHierarchy<cr>", desc = "[C]pp [h]ierarchy member [t]ypes", mode = "n" },
    { "<leader>Chv", "<cmd>CclsVars<cr>", desc = "[C]pp [h]ierarchy [v]ariables", mode = "n" },

    -- c --
    { "<leader>c", "<cmd>BdeleteOrClose<cr>", desc = "[c]lose current buffer", mode = "n" },

    -- D --
    { "<leader>D", group = "[D]ebug", mode = { "n", "x" } },

    -- d --
    { "<leader>d", "<cmd>lua require('dropbar.api').pick()<cr>", desc = "[d]ropbar pick", mode = "n" },

    -- E --
    { "<leader>E", group = "[E] file ops (Genghis)", mode = { "n", "x" } },
    {
      "<leader>En",
      function()
        require("genghis").createNewFile()
      end,
      desc = "[E] file [n]ew (same dir)",
      mode = "n",
    },
    {
      "<leader>EN",
      function()
        require("genghis").createNewFileInFolder()
      end,
      desc = "[E] file [N]ew in folder",
      mode = "n",
    },
    {
      "<leader>Er",
      function()
        require("genghis").renameFile()
      end,
      desc = "[E] file [r]ename (LSP)",
      mode = "n",
    },
    {
      "<leader>Em",
      function()
        require("genghis").moveAndRenameFile()
      end,
      desc = "[E] file [m]ove & rename (LSP)",
      mode = "n",
    },
    {
      "<leader>Em",
      function()
        vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "nx", false)
        require("genghis").moveSelectionToNewFile()
      end,
      desc = "[E] [m]ove selection to new file",
      mode = "x",
    },
    {
      "<leader>EM",
      function()
        require("genghis").moveToFolderInCwd()
      end,
      desc = "[E] file [M]ove to folder",
      mode = "n",
    },
    {
      "<leader>Ed",
      function()
        require("genghis").duplicateFile()
      end,
      desc = "[E] file [d]uplicate",
      mode = "n",
    },
    {
      "<leader>ED",
      function()
        require("genghis").trashFile()
      end,
      desc = "[E] file [D]elete (trash)",
      mode = "n",
    },
    {
      "<leader>Ex",
      function()
        require("genghis").chmodx()
      end,
      desc = "[E] file chmod +[x]",
      mode = "n",
    },
    {
      "<leader>Eo",
      function()
        require("genghis").showInSystemExplorer()
      end,
      desc = "[E] file [o]pen in system explorer",
      mode = "n",
    },
    {
      "<leader>Ej",
      demicolon_call("genghis_file_jump", true),
      desc = "[E] next file in folder ([j])",
      mode = "n",
    },
    {
      "<leader>Ek",
      demicolon_call("genghis_file_jump", false),
      desc = "[E] prev file in folder ([k])",
      mode = "n",
    },
    { "<leader>Ey", group = "[E] file [y]ank path/file", mode = "n" },
    {
      "<leader>Eyr",
      function()
        require("genghis").copyRelativePath()
      end,
      desc = "[E] [y]ank [r]elative path",
      mode = "n",
    },
    {
      "<leader>Eyp",
      function()
        require("genghis").copyFilepath()
      end,
      desc = "[E] [y]ank absolute [p]ath",
      mode = "n",
    },
    {
      "<leader>Ey~",
      function()
        require("genghis").copyFilepathWithTilde()
      end,
      desc = "[E] [y]ank path with [~]",
      mode = "n",
    },
    {
      "<leader>Eyn",
      function()
        require("genghis").copyFilename()
      end,
      desc = "[E] [y]ank file[n]ame",
      mode = "n",
    },
    {
      "<leader>Eyd",
      function()
        require("genghis").copyRelativeDirectoryPath()
      end,
      desc = "[E] [y]ank relative [d]irectory",
      mode = "n",
    },
    {
      "<leader>EyD",
      function()
        require("genghis").copyDirectoryPath()
      end,
      desc = "[E] [y]ank absolute [D]irectory",
      mode = "n",
    },
    {
      "<leader>Eyf",
      function()
        require("genghis").copyFileItself()
      end,
      desc = "[E] [y]ank [f]ile itself (macOS)",
      mode = "n",
    },

    -- e --
    { "<leader>e", "<cmd>NvimTreeToggle<cr>", desc = "[e]xplorer (NvimTree)", mode = "n" },

    -- F --
    {
      "<leader>F",
      "<cmd>FzfLua live_grep<cr>",
      desc = "[F]ind text (grep)",
      mode = "n",
    },

    -- f --
    {
      "<leader>f",
      "<cmd>FzfLua files<cr>",
      desc = "[f]ind files",
      mode = "n",
    },

    -- G --
    { "<leader>G", group = "[G]it / JJ", mode = "n" },
    { "<leader>Gb", "<cmd>J bookmark list<cr>", desc = "[G] JJ [b]ookmarks", mode = "n" },
    { "<leader>Gc", "<cmd>JJDiffConflicts<cr>", desc = "[G] JJ diff [c]onflicts", mode = "n" },
    { "<leader>Gd", "<cmd>Jdiff<cr>", desc = "[G] JJ [d]iff current file", mode = "n" },
    { "<leader>GD", "<cmd>Difft<cr>", desc = "[G] [D]ifftastic diff", mode = "n" },
    { "<leader>GP", "<cmd>DifftPick<cr>", desc = "[G] Difftastic [P]ick commit", mode = "n" },
    { "<leader>Gj", "<cmd>LazyJui<cr>", desc = "[G] JJ UI ([j]jui)", mode = "n" },
    { "<leader>Gl", "<cmd>J log<cr>", desc = "[G] JJ [l]og", mode = "n" },
    { "<leader>Gm", "<cmd>J describe<cr>", desc = "[G] JJ describe ([m]essage)", mode = "n" },
    { "<leader>Gn", "<cmd>J new<cr>", desc = "[G] JJ [n]ew change", mode = "n" },
    { "<leader>Gq", "<cmd>J squash<cr>", desc = "[G] JJ s[q]uash", mode = "n" },
    { "<leader>Gr", "<cmd>J resolve<cr>", desc = "[G] JJ [r]esolve conflicts", mode = "n" },
    { "<leader>Gs", "<cmd>J status<cr>", desc = "[G] JJ [s]tatus", mode = "n" },
    { "<leader>Gu", "<cmd>J undo<cr>", desc = "[G] JJ [u]ndo", mode = "n" },

    -- g --
    { "<leader>g", group = "[g]it", mode = "n" },
    { "<leader>gB", "<cmd>lua require 'gitsigns'.blame_line()<cr>", desc = "[g]it [B]lame line", mode = "n" },
    { "<leader>gb", "<cmd>FzfLua git_branches<cr>", desc = "[g]it [b]ranches", mode = "n" },
    { "<leader>gc", "<cmd>FzfLua git_commits<cr>", desc = "[g]it [c]ommits", mode = "n" },
    { "<leader>gC", "<cmd>CodeDiff<cr>", desc = "[g]it [C]odeDiff", mode = "n" },
    { "<leader>gd", "<cmd>Gitsigns diffthis HEAD<cr>", desc = "[g]it [d]iff HEAD", mode = "n" },
    { "<leader>gD", "<cmd>DiffviewOpen<cr>", desc = "[g]it [D]iffview open", mode = "n" },
    { "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", desc = "[g]it file [h]istory (Diffview)", mode = "n" },
    { "<leader>gH", "<cmd>DiffviewFileHistory<cr>", desc = "[g]it repo [H]istory (Diffview)", mode = "n" },
    { "<leader>gl", "<cmd>LazyGit<cr>", desc = "[g]it [l]azygit", mode = "n" },
    { "<leader>gm", "<cmd>GitMessenger<cr>", desc = "[g]it [m]essenger", mode = "n" },
    { "<leader>gn", "<cmd>Neogit<cr>", desc = "[g]it [n]eogit", mode = "n" },
    { "<leader>gj", demicolon_call("gitsigns_hunk_jump", true), desc = "[g]it next hunk ([j])", mode = "n" },
    { "<leader>gk", demicolon_call("gitsigns_hunk_jump", false), desc = "[g]it prev hunk ([k])", mode = "n" },
    { "<leader>gp", "<cmd>lua require 'gitsigns'.preview_hunk()<cr>", desc = "[g]it [p]review hunk", mode = "n" },
    { "<leader>gr", "<cmd>lua require 'gitsigns'.reset_hunk()<cr>", desc = "[g]it [r]eset hunk", mode = "n" },
    { "<leader>gR", "<cmd>lua require 'gitsigns'.reset_buffer()<cr>", desc = "[g]it [R]eset buffer", mode = "n" },
    { "<leader>gs", "<cmd>lua require 'gitsigns'.stage_hunk()<cr>", desc = "[g]it [s]tage hunk", mode = "n" },
    { "<leader>gu", "<cmd>lua require 'gitsigns'.undo_stage_hunk()<cr>", desc = "[g]it [u]ndo stage hunk", mode = "n" },
    { "<leader>go", "<cmd>FzfLua git_status<cr>", desc = "[g]it [o]pen changed file", mode = "n" },
    { "<leader>gv", group = "[g]it [v]git", mode = "n" },
    { "<leader>gvd", "<cmd>VGit project_diff_preview<cr>", desc = "[g]it [v]git project [d]iff", mode = "n" },
    { "<leader>gvf", "<cmd>VGit buffer_diff_preview<cr>", desc = "[g]it [v]git [f]ile diff", mode = "n" },
    { "<leader>gvb", "<cmd>VGit buffer_blame_preview<cr>", desc = "[g]it [v]git line [b]lame", mode = "n" },
    { "<leader>gvh", "<cmd>VGit buffer_history_preview<cr>", desc = "[g]it [v]git file [h]istory", mode = "n" },
    { "<leader>gvl", "<cmd>VGit project_logs_preview<cr>", desc = "[g]it [v]git commit [l]og", mode = "n" },
    { "<leader>gvc", "<cmd>VGit project_commits_preview<cr>", desc = "[g]it [v]git browse [c]ommits", mode = "n" },
    { "<leader>gvs", "<cmd>VGit project_stash_preview<cr>", desc = "[g]it [v]git [s]tashes", mode = "n" },

    -- H --
    { "<leader>H", group = "[H]ighlight", mode = { "n", "x" } },
    { "<leader>Hs", highlighter_cmd "+", desc = "[H]ighlight [s]et word (count = color)", mode = "n" },
    { "<leader>Hs", highlighter_visual_cmd "+x", desc = "[H]ighlight [s]et selection (count = color)", mode = "x" },
    { "<leader>He", highlighter_cmd "-", desc = "[H]ighlight [e]rase word / one-time", mode = "n" },
    { "<leader>He", highlighter_visual_cmd "-x", desc = "[H]ighlight [e]rase selection / one-time", mode = "x" },
    { "<leader>Hc", highlighter_cmd "clear", desc = "[H]ighlight [c]lear all", mode = "n" },
    { "<leader>Hl", highlighter_cmd "+%", desc = "[H]ighlight [l]ine position", mode = "n" },
    { "<leader>Hl", highlighter_visual_cmd "+x%", desc = "[H]ighlight [l]ine selection position", mode = "x" },
    { "<leader>Hf", highlighter_find "/", desc = "[H]ighlight [f]ind pattern", mode = "n" },
    { "<leader>Hf", highlighter_find "/x", desc = "[H]ighlight [f]ind selected pattern", mode = "x" },
    {
      "<leader>Hn",
      demicolon_call("highlighter_jump", ">", "<", true),
      desc = "[H]ighlight [n]ext same-pattern",
      mode = "n",
    },
    {
      "<leader>Hp",
      demicolon_call("highlighter_jump", ">", "<", false),
      desc = "[H]ighlight [p]rev same-pattern",
      mode = "n",
    },
    {
      "<leader>H]",
      demicolon_call("highlighter_jump", "]", "[", true),
      desc = "[H]ighlight next same-color []]",
      mode = "n",
    },
    {
      "<leader>H[",
      demicolon_call("highlighter_jump", "]", "[", false),
      desc = "[H]ighlight prev same-color [[]",
      mode = "n",
    },
    {
      "<leader>H}",
      demicolon_call("highlighter_jump", "}", "{", true),
      desc = "[H]ighlight next nearest [}]",
      mode = "n",
    },
    {
      "<leader>H{",
      demicolon_call("highlighter_jump", "}", "{", false),
      desc = "[H]ighlight prev nearest [{]",
      mode = "n",
    },
    {
      "<leader>Hq",
      function()
        vim.schedule(function()
          if require("hlslens").exportLastSearchToQuickfix() then
            vim.cmd "cw"
          end
        end)
        vim.cmd.nohlsearch()
      end,
      desc = "[H]ighlight export search to [q]uickfix",
      mode = "n",
    },
    { "<leader>Ht", group = "[H]ighlight [t]unnel vision", mode = "n" },
    { "<leader>Htt", "<cmd>TunnelVision toggle<cr>", desc = "[H]ighlight [t]unnel [t]oggle", mode = "n" },
    { "<leader>Hta", "<cmd>TunnelVision add<cr>", desc = "[H]ighlight [t]unnel [a]dd track", mode = "n" },
    { "<leader>Htf", "<cmd>TunnelVision mode flow<cr>", desc = "[H]ighlight [t]unnel [f]low mode", mode = "n" },
    { "<leader>Htd", "<cmd>TunnelVision mode dynamic<cr>", desc = "[H]ighlight [t]unnel [d]ynamic mode", mode = "n" },
    { "<leader>Htc", "<cmd>TunnelVision off<cr>", desc = "[H]ighlight [t]unnel [c]lear", mode = "n" },
    {
      "<leader>Htj",
      demicolon_call("tunnelvision_jump", true),
      desc = "[H]ighlight [t]unnel next ([j])",
      mode = "n",
    },
    {
      "<leader>Htk",
      demicolon_call("tunnelvision_jump", false),
      desc = "[H]ighlight [t]unnel prev ([k])",
      mode = "n",
    },

    -- h --
    { "<leader>h", "<cmd>nohlsearch<cr>", desc = "no [h]ighlight search", mode = "n" },

    -- I --

    -- i --

    -- J --

    -- j --
    { "<leader>j", group = "[j]ump", mode = { "n", "x" } },
    { "<leader>jj", portal_jump("jumplist", true), desc = "[j]ump forward ([j])", mode = "n" },
    { "<leader>jk", portal_jump("jumplist", false), desc = "[j]ump backward ([k])", mode = "n" },
    { "<leader>jc", group = "[j]ump [c]hangelist", mode = "n" },
    { "<leader>jcj", portal_jump("changelist", true), desc = "[j]ump [c]hangelist forward ([j])", mode = "n" },
    { "<leader>jck", portal_jump("changelist", false), desc = "[j]ump [c]hangelist backward ([k])", mode = "n" },
    { "<leader>jg", group = "[j]ump [g]rapple", mode = "n" },
    { "<leader>jgj", portal_jump("grapple", true), desc = "[j]ump [g]rapple forward ([j])", mode = "n" },
    { "<leader>jgk", portal_jump("grapple", false), desc = "[j]ump [g]rapple backward ([k])", mode = "n" },
    { "<leader>jh", group = "[j]ump [h]arpoon", mode = "n" },
    { "<leader>jhj", portal_jump("harpoon", true), desc = "[j]ump [h]arpoon forward ([j])", mode = "n" },
    { "<leader>jhk", portal_jump("harpoon", false), desc = "[j]ump [h]arpoon backward ([k])", mode = "n" },
    { "<leader>jq", group = "[j]ump [q]uickfix", mode = "n" },
    { "<leader>jqj", portal_jump("quickfix", true), desc = "[j]ump [q]uickfix forward ([j])", mode = "n" },
    { "<leader>jqk", portal_jump("quickfix", false), desc = "[j]ump [q]uickfix backward ([k])", mode = "n" },
    {
      "<leader>jv",
      function()
        local jump2d = require "mini.jump2d"
        jump2d.start(jump2d.builtin_opts.word_start)
      end,
      desc = "[j]ump to [v]isible word",
      mode = { "n", "x" },
    },
    {
      "<leader>jl",
      function()
        local jump2d = require "mini.jump2d"
        jump2d.start(jump2d.builtin_opts.line_start)
      end,
      desc = "[j]ump to visible [l]ine",
      mode = { "n", "x" },
    },

    -- K --

    -- k --

    -- L --
    { "<leader>L", group = "[L]ine diff", mode = { "n", "x" } },
    { "<leader>Ld", ":Linediff<cr>", desc = "[L]ine [d]iff selection", mode = { "n", "x" } },
    { "<leader>Lr", "<cmd>LinediffReset<cr>", desc = "[L]ine diff [r]eset", mode = "n" },

    -- l --
    { "<leader>l", group = "[l]sp", mode = { "n", "x" } },
    -- Transition: also mapped to <leader><leader>a; can be removed once familiar
    {
      "<leader>la",
      code_actions_preview,
      desc = "[l]sp code [a]ctions",
      mode = { "n", "x" },
    },
    { "<leader>ld", "<cmd>FzfLua diagnostics_document<cr>", desc = "[l]sp [d]ocument diagnostics", mode = "n" },
    { "<leader>lD", "<cmd>FzfLua lsp_document_symbols<cr>", desc = "[l]sp [D]ocument symbols", mode = "n" },
    -- Transition: also mapped to yof / [of / ]of (and yoF global); can be removed once familiar
    { "<leader>lf", "<cmd>FormatEnable<cr>", desc = "[l]sp [f]ormat on", mode = "n" },
    -- Transition: also mapped to yof / [of / ]of (and yoF global); can be removed once familiar
    { "<leader>lF", "<cmd>FormatDisable!<cr>", desc = "[l]sp [F]ormat off", mode = "n" },
    { "<leader>lh", "<cmd>lua vim.lsp.buf.hover()<cr>", desc = "[l]sp [h]over", mode = "n" },
    { "<leader>li", "<cmd>checkhealth vim.lsp<cr>", desc = "[l]sp [i]nfo", mode = "n" },
    { "<leader>lI", "<cmd>Mason<cr>", desc = "[l]sp [I]nstall (Mason)", mode = "n" },
    {
      "<leader>lj",
      demicolon_call("diagnostic_jump", true),
      desc = "[l]sp next diagnostic ([j])",
      mode = "n",
    },
    {
      "<leader>lk",
      demicolon_call("diagnostic_jump", false),
      desc = "[l]sp prev diagnostic ([k])",
      mode = "n",
    },
    { "<leader>ll", "<cmd>lua vim.lsp.codelens.run()<cr>", desc = "[l]sp code[l]ens", mode = "n" },
    -- Transition: also mapped to <leader><leader>o; can be removed once familiar
    { "<leader>lo", "<cmd>Outline<cr>", desc = "[l]sp [o]utline", mode = "n" },
    { "<leader>lq", "<cmd>lua vim.diagnostic.setloclist()<cr>", desc = "[l]sp loclist diagnostics ([q])", mode = "n" },
    -- Transition: also mapped to <leader><leader>r; can be removed once familiar
    { "<leader>lr", live_rename, desc = "[l]sp [r]ename", mode = "n" },
    {
      "<leader>ls",
      function()
        if vim.g.completion_engine ~= "blink" then
          local ok, lsp_signature = pcall(require, "lsp_signature")
          if ok then
            lsp_signature.toggle_float_win()
            return
          end
        end
        vim.lsp.buf.signature_help()
      end,
      desc = "[l]sp [s]ignature help",
      mode = "n",
    },
    { "<leader>lS", "<cmd>FzfLua lsp_live_workspace_symbols<cr>", desc = "[l]sp workspace [S]ymbols", mode = "n" },
    { "<leader>lv", "<cmd>VenvSelect<cr>", desc = "[l]sp [v]env select", mode = "n" },
    { "<leader>lR", group = "[l]sp [R]efactor", mode = { "n", "x" } },
    {
      "<leader>lRs",
      function()
        require("refactoring").select_refactor()
      end,
      desc = "[l]sp [R]efactor [s]elect",
      mode = { "n", "x" },
    },
    {
      "<leader>lRe",
      function()
        return require("refactoring").extract_func()
      end,
      desc = "[l]sp [R]efactor [e]xtract function",
      mode = { "n", "x" },
      expr = true,
    },
    {
      "<leader>lRE",
      function()
        return require("refactoring").extract_func_to_file()
      end,
      desc = "[l]sp [R]efactor [E]xtract function to file",
      mode = { "n", "x" },
      expr = true,
    },
    {
      "<leader>lRv",
      function()
        return require("refactoring").extract_var()
      end,
      desc = "[l]sp [R]efactor extract [v]ariable",
      mode = { "n", "x" },
      expr = true,
    },
    {
      "<leader>lRi",
      function()
        return require("refactoring").inline_var()
      end,
      desc = "[l]sp [R]efactor [i]nline variable",
      mode = { "n", "x" },
      expr = true,
    },
    {
      "<leader>lRI",
      function()
        return require("refactoring").inline_func()
      end,
      desc = "[l]sp [R]efactor [I]nline function",
      mode = { "n", "x" },
      expr = true,
    },

    -- M --
    { "<leader>M", group = "[M]arks (grapple)", mode = "n" },
    {
      "<leader>Mg",
      "<cmd>lua require('grapple').toggle()<cr>",
      desc = "[M]ark [g]rapple toggle (anonymous tag)",
      mode = "n",
    },
    {
      "<leader>Mj",
      function()
        vim.ui.input({ prompt = "Grapple tag (index or name): " }, function(input)
          if not input or input == "" then
            return
          end
          local index = tonumber(input)
          if index then
            require("grapple").select { index = index }
          else
            require("grapple").select { name = input }
          end
        end)
      end,
      desc = "[M]ark [j]ump grapple tag",
      mode = "n",
    },
    {
      "<leader>Ms",
      "<cmd>lua require('grapple').toggle_scopes()<cr>",
      desc = "[M]ark [s]copes popup",
      mode = "n",
    },
    { "<leader>Mt", "<cmd>lua require('grapple').toggle_tags()<cr>", desc = "[M]ark [t]ags popup", mode = "n" },

    -- m --
    { "<leader>m", group = "[m]arks (harpoon)", mode = "n" },
    {
      "<leader>ma",
      with_harpoon(function(_, list)
        local item = list.config.create_list_item(list.config)
        if item.value == nil or item.value == "" then
          return
        end

        local _, index = list:get_by_value(item.value)
        if index then
          list:remove_at(index)
          return
        end

        list:add(item)
      end),
      desc = "[m]ark [a]dd / toggle current file",
      mode = "n",
    },
    {
      "<leader>mm",
      with_harpoon(function(harpoon, list)
        harpoon.ui:toggle_quick_menu(list)
      end),
      desc = "[m]ark [m]enu",
      mode = "n",
    },
    {
      "<leader>mn",
      demicolon_call("harpoon_jump", true),
      desc = "[m]ark [n]ext file",
      mode = "n",
    },
    {
      "<leader>mp",
      demicolon_call("harpoon_jump", false),
      desc = "[m]ark [p]rev file",
      mode = "n",
    },
    {
      "<leader>m1",
      with_harpoon(function(_, list)
        list:select(1)
      end),
      desc = "[m]ark file [1]",
      mode = "n",
    },
    {
      "<leader>m2",
      with_harpoon(function(_, list)
        list:select(2)
      end),
      desc = "[m]ark file [2]",
      mode = "n",
    },
    {
      "<leader>m3",
      with_harpoon(function(_, list)
        list:select(3)
      end),
      desc = "[m]ark file [3]",
      mode = "n",
    },
    {
      "<leader>m4",
      with_harpoon(function(_, list)
        list:select(4)
      end),
      desc = "[m]ark file [4]",
      mode = "n",
    },

    -- N --

    -- n --
    { "<leader>n", group = "[n]ode", mode = "n" },
    { "<leader>na", "<cmd>NodeAction<cr>", desc = "[n]ode [a]ction", mode = "n" },

    -- O --

    -- o --
    {
      "<leader>o",
      function()
        require("fzf-lua-frecency").frecency { cwd_only = true }
      end,
      desc = "smart [o]pen",
      mode = "n",
    },

    -- P --
    { "<leader>P", group = "[P]rint debug", mode = { "n", "x" } },
    {
      "<leader>Pv",
      function()
        require("debugprint").debugprint { variable = true }
      end,
      desc = "[P]rint debug [v]ar below",
      mode = { "n", "x" },
    },
    {
      "<leader>PV",
      function()
        require("debugprint").debugprint { above = true, variable = true }
      end,
      desc = "[P]rint debug [V]ar above",
      mode = { "n", "x" },
    },
    {
      "<leader>Pe",
      function()
        return require("debugprint").debugprint { motion = true }
      end,
      desc = "[P]rint debug [e]xp/motion below",
      mode = "n",
      expr = true,
    },
    {
      "<leader>PE",
      function()
        return require("debugprint").debugprint { motion = true, above = true }
      end,
      desc = "[P]rint debug [E]xp/motion above",
      mode = "n",
      expr = true,
    },
    {
      "<leader>Pi",
      function()
        require("debugprint").debugprint { variable = true, ignore_treesitter = true }
      end,
      desc = "[P]rint debug [i]nput expr below",
      mode = "n",
    },
    {
      "<leader>PI",
      function()
        require("debugprint").debugprint { above = true, variable = true, ignore_treesitter = true }
      end,
      desc = "[P]rint debug [I]nput expr above",
      mode = "n",
    },
    {
      "<leader>Pp",
      function()
        require("debugprint").debugprint {}
      end,
      desc = "[P]rint debug [p]lain below",
      mode = "n",
    },
    {
      "<leader>PP",
      function()
        require("debugprint").debugprint { above = true }
      end,
      desc = "[P]rint debug [P]lain above",
      mode = "n",
    },
    {
      "<leader>Pc",
      "<cmd>Debugprint commenttoggle<cr>",
      desc = "[P]rint debug [c]omment toggle",
      mode = "n",
    },
    {
      "<leader>Pc",
      ":Debugprint commenttoggle<cr>",
      desc = "[P]rint debug [c]omment toggle selection",
      mode = "x",
    },
    {
      "<leader>Pd",
      "<cmd>Debugprint delete<cr>",
      desc = "[P]rint debug [d]elete all",
      mode = "n",
    },
    {
      "<leader>Pd",
      ":Debugprint delete<cr>",
      desc = "[P]rint debug [d]elete selection",
      mode = "x",
    },
    {
      "<leader>Ps",
      "<cmd>Debugprint search<cr>",
      desc = "[P]rint debug [s]earch project",
      mode = "n",
    },
    {
      "<leader>Pq",
      "<cmd>Debugprint qflist<cr>",
      desc = "[P]rint debug [q]uickfix list",
      mode = "n",
    },
    {
      "<leader>Pr",
      "<cmd>Debugprint resetcounter<cr>",
      desc = "[P]rint debug [r]eset counter",
      mode = "n",
    },
    {
      "<leader>Pl",
      function()
        require("util.debugprint_loggers").select()
      end,
      desc = "[P]rint debug [l]ogger select",
      mode = "n",
    },

    -- p --
    { "<leader>p", group = "[p]opup (overlook)", mode = "n" },
    {
      "<leader>pd",
      function()
        require("overlook.api").peek_definition()
      end,
      desc = "[p]opup peek [d]efinition",
      mode = "n",
    },
    {
      "<leader>pc",
      function()
        require("overlook.api").close_all()
      end,
      desc = "[p]opup [c]lose all",
      mode = "n",
    },
    {
      "<leader>pu",
      function()
        require("overlook.api").restore_popup()
      end,
      desc = "[p]opup [u]ndo close",
      mode = "n",
    },
    {
      "<leader>pU",
      function()
        require("overlook.api").restore_all_popups()
      end,
      desc = "[p]opup [U]ndo close all",
      mode = "n",
    },
    {
      "<leader>pf",
      function()
        require("overlook.api").switch_focus()
      end,
      desc = "[p]opup switch [f]ocus",
      mode = "n",
    },
    {
      "<leader>ps",
      function()
        require("overlook.api").open_in_split()
      end,
      desc = "[p]opup open in [s]plit",
      mode = "n",
    },
    {
      "<leader>pv",
      function()
        require("overlook.api").open_in_vsplit()
      end,
      desc = "[p]opup open in [v]split",
      mode = "n",
    },
    {
      "<leader>pt",
      function()
        require("overlook.api").open_in_tab()
      end,
      desc = "[p]opup open in [t]ab",
      mode = "n",
    },
    {
      "<leader>po",
      function()
        require("overlook.api").open_in_original_window()
      end,
      desc = "[p]opup open in [o]riginal window",
      mode = "n",
    },

    -- Q --
    { "<leader>Q", group = "[Q]uickfix / Loclist", mode = "n" },
    {
      "<leader>Qq",
      function()
        require("quicker").toggle()
      end,
      desc = "[Q]uickfix toggle ([q])",
      mode = "n",
    },
    {
      "<leader>Ql",
      function()
        require("quicker").toggle { loclist = true }
      end,
      desc = "[Q]uickfix [l]oclist toggle",
      mode = "n",
    },

    -- q --
    { "<leader>q", group = "[q]uick macro", mode = "n" },
    { "<leader>qq", feed_normal "q", desc = "[q]uick macro record ([q])", mode = "n" },
    { "<leader>qp", feed_normal "Q", desc = "[q]uick macro [p]lay", mode = "n" },
    { "<leader>qs", feed_normal "<C-q>", desc = "[q]uick macro [s]witch slot", mode = "n" },
    { "<leader>qe", feed_normal "cq", desc = "[q]uick macro [e]dit", mode = "n" },
    { "<leader>qy", feed_normal "yq", desc = "[q]uick macro [y]ank", mode = "n" },
    { "<leader>qd", feed_normal "dq", desc = "[q]uick macro [d]elete all", mode = "n" },
    { "<leader>qb", feed_normal "##", desc = "[q]uick macro add [b]reakpoint", mode = "n" },

    -- R --
    { "<leader>R", group = "[R]epl", mode = { "n", "x" } },
    { "<leader>Rr", "<cmd>IronRepl<cr>", desc = "[R]epl [r]un", mode = "n" },
    { "<leader>Rs", "<cmd>IronRestart<cr>", desc = "[R]epl re[s]tart", mode = "n" },
    { "<leader>RS", "<cmd>SnipRun<cr>", desc = "[R]epl [S]nipRun", mode = "n" },
    { "<leader>Rf", "<cmd>IronFocus<cr>", desc = "[R]epl [f]ocus", mode = "n" },
    { "<leader>Rh", "<cmd>IronHide<cr>", desc = "[R]epl [h]ide", mode = "n" },
    {
      "<leader>Rc",
      function()
        require("iron.core").send_file()
      end,
      desc = "[R]epl send [c]urrent file",
      mode = "n",
    },
    {
      "<leader>Rl",
      function()
        require("iron.core").send_until_cursor()
      end,
      desc = "[R]epl send until [l]ine",
      mode = "n",
    },
    {
      "<leader>RL",
      function()
        require("iron.core").send_line()
      end,
      desc = "[R]epl send current [L]ine",
      mode = "n",
    },
    {
      "<leader>Rv",
      function()
        require("iron.core").visual_send()
      end,
      desc = "[R]epl send [v]isual selection",
      mode = "x",
    },
    {
      "<leader>Rm",
      function()
        require("iron.core").run_motion "send_motion"
      end,
      desc = "[R]epl send [m]otion",
      mode = "n",
    },

    -- r --
    { "<leader>r", group = "[r]un", mode = "n" },
    { "<leader>rc", "<cmd>RunCode<cr>", desc = "[r]un [c]ode (project if supported)", mode = "n" },
    { "<leader>rf", "<cmd>RunFile<cr>", desc = "[r]un current [f]ile", mode = "n" },
    { "<leader>rs", "<cmd>RunClose<cr>", desc = "[r]un [s]top runner", mode = "n" },

    -- S --
    {
      "<leader>S",
      function()
        require("rip-substitute").sub()
      end,
      desc = "[S]ubstitute in buffer (rip-substitute)",
      mode = { "n", "x" },
    },

    -- s --
    { "<leader>s", group = "[s]earch", mode = { "n", "x" } },
    -- Transition: also mapped to <leader><leader>s; can be removed once familiar
    {
      "<leader>ss",
      function()
        require("flash").jump()
      end,
      desc = "[s]earch fla[s]h",
      mode = "n",
    },
    -- Transition: also mapped to <leader><leader>S; can be removed once familiar
    {
      "<leader>sS",
      function()
        require("flash").treesitter()
      end,
      desc = "[s]earch treesitter ([S])",
      mode = "n",
    },
    {
      "<leader>sy",
      "<cmd>YankyRingHistory<cr>",
      desc = "[s]earch [y]ank history",
      mode = { "n", "x" },
    },
    -- Transition: also mapped to <leader><leader>g; can be removed once familiar
    {
      "<leader>sg",
      function()
        require("grug-far").open()
      end,
      desc = "[s]earch & replace ([g]rug-far)",
      mode = "n",
    },
    -- Transition: also mapped to <leader><leader>g; can be removed once familiar
    {
      "<leader>sg",
      function()
        require("grug-far").with_visual_selection()
      end,
      desc = "[s]earch & replace selection ([g]rug-far)",
      mode = "x",
    },
    {
      "<leader>sf",
      function()
        require("grug-far").open {
          prefills = {
            paths = vim.fn.expand "%",
          },
        }
      end,
      desc = "[s]earch & replace current [f]ile",
      mode = "n",
    },
    {
      "<leader>sf",
      function()
        require("grug-far").with_visual_selection {
          prefills = {
            paths = vim.fn.expand "%",
          },
        }
      end,
      desc = "[s]earch & replace selection in [f]ile",
      mode = "x",
    },
    {
      "<leader>si",
      function()
        require("grug-far").open {
          visualSelectionUsage = "auto-detect",
        }
      end,
      desc = "[s]earch [i]n range",
      mode = "x",
    },
    { "<leader>s.", "<cmd>FzfLua resume<cr>", desc = "[s]earch resume last [.]", mode = "n" },
    { "<leader>s:", "<cmd>FzfLua command_history<cr>", desc = "[s]earch command history [:]", mode = "n" },
    { "<leader>s/", "<cmd>FzfLua search_history<cr>", desc = "[s]earch history [/]", mode = "n" },
    { "<leader>sa", "<cmd>FzfLua astgrep<cr>", desc = "[s]earch [a]st-grep", mode = "n" },
    { "<leader>sb", "<cmd>FzfLua blines<cr>", desc = "[s]earch [b]uffer lines", mode = "n" },
    {
      "<leader>sc",
      function()
        require("util.colorschemes").pick()
      end,
      desc = "[s]earch [c]olorschemes",
      mode = "n",
    },
    { "<leader>sC", "<cmd>FzfLua commands<cr>", desc = "[s]earch [C]ommands", mode = "n" },
    { "<leader>sd", "<cmd>FzfLua diagnostics_workspace<cr>", desc = "[s]earch workspace [d]iagnostics", mode = "n" },
    { "<leader>sh", "<cmd>FzfLua help_tags<cr>", desc = "[s]earch [h]elp tags", mode = "n" },
    { "<leader>sk", "<cmd>FzfLua keymaps<cr>", desc = "[s]earch [k]eymaps", mode = "n" },
    { "<leader>sm", "<cmd>FzfLua marks<cr>", desc = "[s]earch [m]arks", mode = "n" },
    { "<leader>sM", "<cmd>FzfLua man_pages<cr>", desc = "[s]earch [M]an pages", mode = "n" },
    {
      "<leader>so",
      function()
        require("fzf-lua-frecency").frecency()
      end,
      desc = "[s]earch frecent [o]pen files",
      mode = "n",
    },
    { "<leader>sp", "<cmd>FzfLua builtin<cr>", desc = "[s]earch [p]ickers", mode = "n" },
    { "<leader>sr", "<cmd>FzfLua oldfiles<cr>", desc = "[s]earch [r]ecent files", mode = "n" },
    { "<leader>sR", "<cmd>FzfLua registers<cr>", desc = "[s]earch [R]egisters", mode = "n" },
    { "<leader>st", "<cmd>TodoFzfLua<cr>", desc = "[s]earch [t]odos", mode = "n" },
    { "<leader>sw", "<cmd>FzfLua grep_cword<cr>", desc = "[s]earch [w]ord under cursor", mode = "n" },
    { "<leader>sw", "<cmd>FzfLua grep_visual<cr>", desc = "[s]earch selected [w]ord", mode = "x" },

    -- T --
    { "<leader>T", group = "[T]erminal", mode = "n" },
    { "<leader>Tf", "<cmd>ToggleTerm direction=float<cr>", desc = "[T]erminal [f]loat", mode = "n" },
    { "<leader>Th", "<cmd>ToggleTerm size=10 direction=horizontal<cr>", desc = "[T]erminal [h]orizontal", mode = "n" },
    { "<leader>Tv", "<cmd>ToggleTerm size=80 direction=vertical<cr>", desc = "[T]erminal [v]ertical", mode = "n" },
    {
      "<leader>Tn",
      function()
        require("util.toggleterm").new_tagged()
      end,
      desc = "[T]erminal [n]ew (tagged)",
      mode = "n",
    },
    {
      "<leader>Ts",
      function()
        require("util.toggleterm").select()
      end,
      desc = "[T]erminal [s]elect",
      mode = "n",
    },
    {
      "<leader>Tr",
      function()
        require("util.toggleterm").rename()
      end,
      desc = "[T]erminal [r]ename tag",
      mode = "n",
    },
    { "<leader>Ta", "<cmd>ToggleTermToggleAll<cr>", desc = "[T]erminal toggle [a]ll", mode = "n" },

    -- t --
    { "<leader>t", group = "[t]able / toc / test", mode = "n" },
    -- Transition: also mapped to yoT / [oT / ]oT; can be removed once familiar
    { "<leader>tm", "<cmd>TableModeToggle<cr>", desc = "[t]able [m]ode toggle", mode = "n" },
    -- Transition: also mapped to <localleader>og / or / ou; can be removed once familiar
    { "<leader>tg", "<cmd>GenTocGFM<cr>", desc = "[t]oc [g]enerate", mode = "n" },
    { "<leader>tr", "<cmd>RemoveToc<cr>", desc = "[t]oc [r]emove", mode = "n" },
    { "<leader>tu", "<cmd>UpdateToc<cr>", desc = "[t]oc [u]pdate", mode = "n" },
    { "<leader>tn", "<cmd>lua require('neotest').run.run()<cr>", desc = "[t]est [n]earest", mode = "n" },
    {
      "<leader>td",
      function()
        if vim.bo.filetype == "c" or vim.bo.filetype == "cpp" then
          vim.notify("Neotest DAP debugging is not supported for C/C++ (neotest-ctest)", vim.log.levels.WARN)
          return
        end
        require("neotest").run.run { strategy = "dap" }
      end,
      desc = "[t]est [d]ebug nearest test",
      mode = "n",
    },
    { "<leader>tl", "<cmd>lua require('neotest').run.run_last()<cr>", desc = "[t]est run [l]ast", mode = "n" },
    {
      "<leader>tc",
      "<cmd>lua require('neotest').run.run(vim.fn.expand('%'))<cr>",
      desc = "[t]est [c]urrent file",
      mode = "n",
    },
    { "<leader>ts", "<cmd>lua require('neotest').summary.toggle()<cr>", desc = "[t]est [s]ummary toggle", mode = "n" },
    {
      "<leader>to",
      "<cmd>lua require('neotest').output.open({ enter = false })<cr>",
      desc = "[t]est [o]utput open",
      mode = "n",
    },
    {
      "<leader>tp",
      "<cmd>lua require('neotest').output_panel.toggle()<cr>",
      desc = "[t]est output [p]anel toggle",
      mode = "n",
    },
    {
      "<leader>tw",
      "<cmd>lua require('neotest').watch.toggle(vim.fn.expand('%'))<cr>",
      desc = "[t]est [w]atch current file",
      mode = "n",
    },
    {
      "<leader>tj",
      demicolon_call("neotest_jump", true, { status = "failed" }),
      desc = "[t]est next failed ([j])",
      mode = "n",
    },
    {
      "<leader>tk",
      demicolon_call("neotest_jump", false, { status = "failed" }),
      desc = "[t]est prev failed ([k])",
      mode = "n",
    },

    -- U --

    -- u --
    { "<leader>u", group = "[u]ndo", mode = { "n", "x" } },
    { "<leader>ut", "<cmd>Atone toggle<cr>", desc = "[u]ndo [t]ree (Atone)", mode = "n" },
    { "<leader>uu", ":SelectUndoLine<cr>", desc = "[u]ndo selected lines ([u])", mode = "x" },
    { "<leader>uU", ":SelectUndoSweep<cr>", desc = "[u]ndo sweep selected lines ([U])", mode = "x" },
    { "<leader>uc", ":SelectUndoPartial<cr>", desc = "[u]ndo selected [c]hars", mode = "x" },

    -- V --
    { "<leader>V", "<cmd>VennToggle<cr>", desc = "[V]enn ASCII diagram toggle", mode = "n" },

    -- v --
    { "<leader>v", group = "[v]isits", mode = "n" },
    { "<leader>vv", "<cmd>lua require('mini.visits').select_path()<cr>", desc = "[v]isit [v]iew paths", mode = "n" },
    { "<leader>vl", "<cmd>lua require('mini.visits').select_label()<cr>", desc = "[v]isit [l]abels", mode = "n" },
    {
      "<leader>vj",
      demicolon_call("visits_jump", true),
      desc = "[v]isit next path ([j])",
      mode = "n",
    },
    {
      "<leader>vk",
      demicolon_call("visits_jump", false),
      desc = "[v]isit prev path ([k])",
      mode = "n",
    },

    -- W --
    { "<leader>W", group = "[W]indow", mode = "n" },
    { "<leader>Wp", "<cmd>WindowPick<cr>", desc = "[W]indow [p]ick", mode = "n" },
    { "<leader>Ws", "<cmd>WinShift<cr>", desc = "[W]indow [s]hift mode", mode = "n" },
    { "<leader>Wx", "<cmd>WinShift swap<cr>", desc = "[W]indow swap ([x])", mode = "n" },

    -- w --
    { "<leader>w", group = "[w]orkspace", mode = "n" },
    { "<leader>wl", "<cmd>AutoSession search<cr>", desc = "[w]orkspace [l]oad session", mode = "n" },
    { "<leader>ws", "<cmd>AutoSession save<cr>", desc = "[w]orkspace [s]ave session", mode = "n" },
    { "<leader>wd", "<cmd>AutoSession deletePicker<cr>", desc = "[w]orkspace [d]elete session", mode = "n" },
    -- Transition: also mapped to yoa / [oa / ]oa; can be removed once familiar
    { "<leader>wt", "<cmd>AutoSession toggle<cr>", desc = "[w]orkspace [t]oggle autosave", mode = "n" },

    -- X --

    -- x --
    { "<leader>x", group = "e[x]tra effects", mode = "n" },
    { "<leader>xg", "<cmd>CellularAutomaton game_of_life<cr>", desc = "e[x]tra [g]ame of life", mode = "n" },
    { "<leader>xr", "<cmd>CellularAutomaton make_it_rain<cr>", desc = "e[x]tra [r]ain", mode = "n" },

    -- Y --

    -- y --
    { "<leader>y", group = "[y]azi", mode = "n" },
    { "<leader>yc", "<cmd>Yazi cwd<cr>", desc = "[y]azi [c]wd", mode = "n" },
    { "<leader>yy", "<cmd>Yazi<cr>", desc = "[y]azi current file ([y])", mode = "n" },
    { "<leader>yt", "<cmd>Yazi toggle<cr>", desc = "[y]azi [t]oggle last session", mode = "n" },

    -- Z --

    -- z --

    -- ==========================================================================
    -- <localleader> (buffer / filetype-local, Space)
    -- Keep localleader families grouped by letter so available slots stay obvious.
    -- ==========================================================================

    -- A --

    -- a --

    -- B --

    -- b --

    -- C --

    -- c --

    -- D --

    -- d --

    -- E --

    -- e --

    -- F --

    -- f --

    -- G --

    -- g --

    -- H --

    -- h --
    { "<localleader>h", group = "[h]ttp (hurl)", mode = "n" },

    -- I --

    -- i --

    -- J --

    -- j --

    -- K --

    -- k --

    -- L --

    -- l --
    { "<localleader>l", group = "[l]ink (mkdnflow)", mode = { "n", "x" } },

    -- M --

    -- m --

    -- N --

    -- n --

    -- O --

    -- o --
    { "<localleader>o", group = "[o]utline / toc", mode = "n" },

    -- P --

    -- p --
    { "<localleader>p", group = "[p]review / export", mode = "n" },

    -- Q --

    -- q --

    -- R --

    -- r --

    -- S --

    -- s --

    -- T --
    { "<localleader>T", group = "[T]odo (checkmate)", mode = { "n", "v" } },

    -- t --
    { "<localleader>t", group = "[t]able", mode = "n" },

    -- U --

    -- u --

    -- V --

    -- v --

    -- W --

    -- w --

    -- X --

    -- x --
    -- <localleader>x: bullets.vim toggle checkbox (buffer-local in lua/user/keymap/buffer.lua)

    -- Y --

    -- y --

    -- Z --

    -- z --
  }
end

return M
