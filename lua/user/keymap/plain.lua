local default_opts = { noremap = true, silent = true }
local yanky_plug_opts = { remap = true, silent = true }
local builtin = require "user.keymap.builtin"

local function refjump_repeatable_map(forward)
  return function()
    local ok, demicolon_jump = pcall(require, "demicolon.jump")
    if not ok then
      require("refjump").reference_jump { forward = forward }
      return
    end

    local references
    demicolon_jump.repeatably_do(function(opts)
      require("refjump").reference_jump(opts, references, function(refs)
        references = refs
      end)
    end, { forward = forward })
  end
end

local function hlslens_search_map(forward)
  return function()
    local ok, dj = pcall(require, "demicolon.jump")
    local action = function(opts)
      local is_forward = opts and opts.forward
      if is_forward == nil then
        is_forward = forward
      end
      local motion = is_forward and "n" or "N"
      local ok2 = pcall(vim.cmd, "normal! " .. vim.v.count1 .. motion)
      require("hlslens").start()
      if not ok2 then
        vim.notify(string.format("Pattern not found: %s", vim.fn.getreg "/"), vim.log.levels.WARN)
      end
    end
    if ok then
      dj.repeatably_do(action, { forward = forward })
    else
      action { forward = forward }
    end
  end
end

local function toggle_profile()
  local prof = require "profile"
  if prof.is_recording() then
    prof.stop()
    vim.ui.input({ prompt = "Save profile to:", completion = "file", default = "profile.json" }, function(filename)
      if filename then
        prof.export(filename)
        vim.notify(string.format("Wrote %s", filename))
      end
    end)
  else
    prof.start "*"
  end
end

local function coerce_show_or_fallback(prefix, mode, mode_name)
  return function()
    local ok_wk, wk = pcall(require, "which-key")
    local ok_config, wk_config = pcall(require, "which-key.config")
    local ready = ok_wk
      and ok_config
      and wk.did_setup
      and wk_config.loaded
      and wk_config.triggers
      and wk_config.triggers.modes
    if ready then
      local shown = pcall(wk.show, {
        keys = prefix,
        mode = mode,
      })
      if shown then
        return
      end
    end

    require("coerce.keymaps").action(require("coerce.mode")[mode_name])
  end
end

local function luasnip_change_choice(step, fallback_key)
  return function()
    if package.loaded["luasnip"] then
      local luasnip = require "luasnip"
      if luasnip.choice_active() then
        luasnip.change_choice(step)
        return
      end
    end
    vim.api.nvim_feedkeys(vim.keycode(fallback_key), "n", false)
  end
end

local function marks_maps()
  local function call(method)
    return function()
      require("marks")[method]()
    end
  end

  local maps = {
    {
      mode = "n",
      lhs = "m",
      rhs = call "set",
      desc = "marks: set",
      opts = default_opts,
      conflict = { builtin = builtin.get("n", "m") },
    },
    { mode = "n", lhs = "m,", rhs = call "set_next", desc = "marks: set next", opts = default_opts },
    { mode = "n", lhs = "m;", rhs = call "toggle", desc = "marks: toggle", opts = default_opts },
    {
      mode = "n",
      lhs = "m]",
      rhs = function()
        require("plugins.keymap.demicolon").marks_jump("next", "prev", true)
      end,
      desc = "marks: next",
      opts = default_opts,
    },
    {
      mode = "n",
      lhs = "m[",
      rhs = function()
        require("plugins.keymap.demicolon").marks_jump("next", "prev", false)
      end,
      desc = "marks: prev",
      opts = default_opts,
    },
    { mode = "n", lhs = "m:", rhs = call "preview", desc = "marks: preview", opts = default_opts },
    {
      mode = "n",
      lhs = "m}",
      rhs = function()
        require("plugins.keymap.demicolon").marks_jump("next_bookmark", "prev_bookmark", true)
      end,
      desc = "marks: next bookmark",
      opts = default_opts,
    },
    {
      mode = "n",
      lhs = "m{",
      rhs = function()
        require("plugins.keymap.demicolon").marks_jump("next_bookmark", "prev_bookmark", false)
      end,
      desc = "marks: prev bookmark",
      opts = default_opts,
    },
    { mode = "n", lhs = "dm", rhs = call "delete", desc = "marks: delete", opts = default_opts },
    { mode = "n", lhs = "dm-", rhs = call "delete_line", desc = "marks: delete line", opts = default_opts },
    { mode = "n", lhs = "dm=", rhs = call "delete_bookmark", desc = "marks: delete bookmark", opts = default_opts },
    { mode = "n", lhs = "dm<Space>", rhs = call "delete_buf", desc = "marks: delete buf", opts = default_opts },
  }

  for i = 0, 9 do
    maps[#maps + 1] = {
      mode = "n",
      lhs = "m" .. i,
      rhs = call("set_bookmark" .. i),
      desc = "marks: set bookmark " .. i,
      opts = default_opts,
    }
    maps[#maps + 1] = {
      mode = "n",
      lhs = "dm" .. i,
      rhs = call("delete_bookmark" .. i),
      desc = "marks: delete bookmark " .. i,
      opts = default_opts,
    }
  end

  return maps
end

local function bufferline_goto_maps()
  local maps = {}
  for i = 1, 9 do
    maps[#maps + 1] = {
      mode = "n",
      lhs = "<M-" .. i .. ">",
      rhs = "<cmd>BufferLineGoToBuffer " .. i .. "<cr>",
      desc = "Buffer: go to slot " .. i,
      opts = default_opts,
    }
  end
  return maps
end

---@type UserKeymapGroup[]
return {
  {
    plugin = "bufferline.nvim",
    family = "plain",
    maps = bufferline_goto_maps(),
  },
  {
    plugin = "core",
    family = "plain",
    maps = {
      { mode = "n", lhs = "<C-Up>", rhs = ":resize -2<CR>", opts = default_opts },
      { mode = "n", lhs = "<C-Down>", rhs = ":resize +2<CR>", opts = default_opts },
      { mode = "n", lhs = "<C-Left>", rhs = ":vertical resize -2<CR>", opts = default_opts },
      { mode = "n", lhs = "<C-Right>", rhs = ":vertical resize +2<CR>", opts = default_opts },
      {
        mode = "n",
        lhs = "<S-l>",
        rhs = function()
          vim.cmd(vim.fn.exists ":BufferLineCycleNext" == 2 and "BufferLineCycleNext" or "bnext")
        end,
        desc = "Next visible buffer",
        opts = default_opts,
        conflict = { builtin = builtin.get("n", "<S-l>") },
      },
      {
        mode = "n",
        lhs = "<S-h>",
        rhs = function()
          vim.cmd(vim.fn.exists ":BufferLineCyclePrev" == 2 and "BufferLineCyclePrev" or "bprevious")
        end,
        desc = "Previous visible buffer",
        opts = default_opts,
        conflict = { builtin = builtin.get("n", "<S-h>") },
      },
      { mode = "i", lhs = "jk", rhs = "<ESC>", opts = default_opts },
      { mode = "i", lhs = "kj", rhs = "<ESC>", opts = default_opts },
      { mode = "v", lhs = "<", rhs = "<gv^", opts = default_opts, conflict = { builtin = builtin.get("v", "<") } },
      { mode = "v", lhs = ">", rhs = ">gv^", opts = default_opts, conflict = { builtin = builtin.get("v", ">") } },
      { mode = "v", lhs = "p", rhs = '"_dP', opts = default_opts, conflict = { builtin = builtin.get("v", "p") } },
      {
        mode = "x",
        lhs = "J",
        rhs = ":m '>+1<CR>gv=gv",
        opts = default_opts,
        conflict = { builtin = builtin.get("x", "J") },
      },
      {
        mode = "x",
        lhs = "K",
        rhs = ":m '<-2<CR>gv=gv",
        opts = default_opts,
        conflict = { builtin = builtin.get("x", "K") },
      },
    },
  },
  {
    plugin = "hlslens",
    family = "plain",
    maps = {
      {
        mode = "n",
        lhs = "n",
        rhs = hlslens_search_map(true),
        desc = "Next match",
        conflict = { builtin = builtin.get("n", "n"), note = "Replaces builtin n with hlslens" },
      },
      {
        mode = "n",
        lhs = "N",
        rhs = hlslens_search_map(false),
        desc = "Prev match",
        conflict = { builtin = builtin.get("n", "N"), note = "Replaces builtin N with hlslens" },
      },
      {
        mode = "n",
        lhs = "*",
        rhs = [[*<Cmd>lua require('hlslens').start()<CR>]],
        opts = { noremap = true, silent = true },
        conflict = { builtin = builtin.get("n", "*") },
      },
      {
        mode = "n",
        lhs = "#",
        rhs = [[#<Cmd>lua require('hlslens').start()<CR>]],
        opts = { noremap = true, silent = true },
        conflict = { builtin = builtin.get("n", "#") },
      },
      {
        mode = "n",
        lhs = "g*",
        rhs = [[g*<Cmd>lua require('hlslens').start()<CR>]],
        opts = { noremap = true, silent = true },
        conflict = { builtin = builtin.get("n", "g*") },
      },
      {
        mode = "n",
        lhs = "g#",
        rhs = [[g#<Cmd>lua require('hlslens').start()<CR>]],
        opts = { noremap = true, silent = true },
        conflict = { builtin = builtin.get("n", "g#") },
      },
    },
  },
  {
    plugin = "cybu",
    family = "bracket",
    maps = {
      {
        mode = "n",
        lhs = "[b",
        rhs = function()
          require("plugins.keymap.demicolon").cybu_jump(false)
        end,
        desc = "Previous buffer (cybu)",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "b",
          direction = "prev",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = "n",
        lhs = "]b",
        rhs = function()
          require("plugins.keymap.demicolon").cybu_jump(true)
        end,
        desc = "Next buffer (cybu)",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "b",
          direction = "next",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
    },
  },
  {
    plugin = "nvim-scrollview",
    family = "bracket",
    maps = {
      {
        mode = "n",
        lhs = "[S",
        rhs = function()
          require("plugins.keymap.demicolon").scrollview_jump(false)
        end,
        desc = "Previous scrollview sign",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "S",
          direction = "prev",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = "n",
        lhs = "]S",
        rhs = function()
          require("plugins.keymap.demicolon").scrollview_jump(true)
        end,
        desc = "Next scrollview sign",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "S",
          direction = "next",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
    },
  },
  {
    plugin = "gitsigns.nvim",
    family = "bracket",
    maps = {
      {
        mode = "n",
        lhs = "[g",
        rhs = function()
          require("plugins.keymap.demicolon").gitsigns_hunk_jump(false)
        end,
        desc = "Previous git hunk",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "g",
          direction = "prev",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = "n",
        lhs = "]g",
        rhs = function()
          require("plugins.keymap.demicolon").gitsigns_hunk_jump(true)
        end,
        desc = "Next git hunk",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "g",
          direction = "next",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
    },
  },
  {
    plugin = "core",
    family = "bracket",
    maps = {
      {
        mode = "n",
        lhs = "[q",
        rhs = function()
          require("plugins.keymap.demicolon").quickfix_jump(false)
        end,
        desc = "Previous quickfix item",
        opts = default_opts,
        conflict = { builtin = builtin.get("n", "[q") },
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "q",
          direction = "prev",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = "n",
        lhs = "]q",
        rhs = function()
          require("plugins.keymap.demicolon").quickfix_jump(true)
        end,
        desc = "Next quickfix item",
        opts = default_opts,
        conflict = { builtin = builtin.get("n", "]q") },
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "q",
          direction = "next",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = "n",
        lhs = "[l",
        rhs = function()
          require("plugins.keymap.demicolon").loclist_jump(false)
        end,
        desc = "Previous location-list item",
        opts = default_opts,
        conflict = { builtin = builtin.get("n", "[l") },
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "l",
          direction = "prev",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = "n",
        lhs = "]l",
        rhs = function()
          require("plugins.keymap.demicolon").loclist_jump(true)
        end,
        desc = "Next location-list item",
        opts = default_opts,
        conflict = { builtin = builtin.get("n", "]l") },
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "l",
          direction = "next",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
    },
  },
  {
    plugin = "jj_status",
    family = "bracket",
    maps = {
      {
        mode = "n",
        lhs = "[G",
        rhs = function()
          require("plugins.keymap.demicolon").jj_hunk_jump(false)
        end,
        desc = "Previous JJ hunk",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "G",
          direction = "prev",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = "n",
        lhs = "]G",
        rhs = function()
          require("plugins.keymap.demicolon").jj_hunk_jump(true)
        end,
        desc = "Next JJ hunk",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "G",
          direction = "next",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
    },
  },
  {
    plugin = "refjump.nvim",
    family = "bracket",
    maps = {
      {
        mode = "n",
        lhs = "[r",
        rhs = refjump_repeatable_map(false),
        desc = "previous reference",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "r",
          direction = "prev",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = "n",
        lhs = "]r",
        rhs = refjump_repeatable_map(true),
        desc = "next reference",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "r",
          direction = "next",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
    },
  },
  {
    plugin = "neotest",
    family = "bracket",
    maps = {
      {
        mode = "n",
        lhs = "]t",
        rhs = function()
          require("plugins.keymap.demicolon").neotest_jump(true)
        end,
        desc = "Next test",
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "t",
          direction = "next",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = "n",
        lhs = "[t",
        rhs = function()
          require("plugins.keymap.demicolon").neotest_jump(false)
        end,
        desc = "Previous test",
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "t",
          direction = "prev",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = "n",
        lhs = "]T",
        rhs = function()
          require("plugins.keymap.demicolon").neotest_jump(true, { status = "failed" })
        end,
        desc = "Next failed test",
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "T",
          direction = "next",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = "n",
        lhs = "[T",
        rhs = function()
          require("plugins.keymap.demicolon").neotest_jump(false, { status = "failed" })
        end,
        desc = "Previous failed test",
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "T",
          direction = "prev",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
    },
  },
  {
    plugin = "sort.nvim",
    family = "bracket",
    maps = {
      {
        mode = { "n", "x" },
        lhs = "[e",
        rhs = function()
          require("plugins.keymap.demicolon").sort_delimiter_jump(false)
        end,
        opts = default_opts,
        desc = "Previous delimiter",
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "e",
          direction = "prev",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = { "n", "x" },
        lhs = "]e",
        rhs = function()
          require("plugins.keymap.demicolon").sort_delimiter_jump(true)
        end,
        opts = default_opts,
        desc = "Next delimiter",
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "e",
          direction = "next",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
    },
  },
  {
    plugin = "nvim-treesitter-textobjects",
    family = "bracket",
    maps = {
      {
        mode = { "n", "x", "o" },
        lhs = "[F",
        rhs = function()
          require("plugins.keymap.demicolon").ts_textobject_jump("@function.outer", "textobjects", "start", false)
        end,
        desc = "Previous function start",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "F",
          direction = "prev",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = { "n", "x", "o" },
        lhs = "]F",
        rhs = function()
          require("plugins.keymap.demicolon").ts_textobject_jump("@function.outer", "textobjects", "start", true)
        end,
        desc = "Next function start",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "F",
          direction = "next",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = { "n", "x", "o" },
        lhs = "[f",
        rhs = function()
          require("plugins.keymap.demicolon").ts_textobject_jump("@function.outer", "textobjects", "end", false)
        end,
        desc = "Previous function end",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "f",
          direction = "prev",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = { "n", "x", "o" },
        lhs = "]f",
        rhs = function()
          require("plugins.keymap.demicolon").ts_textobject_jump("@function.outer", "textobjects", "end", true)
        end,
        desc = "Next function end",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "f",
          direction = "next",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = { "n", "x", "o" },
        lhs = "[C",
        rhs = function()
          require("plugins.keymap.demicolon").ts_textobject_jump("@class.outer", "textobjects", "start", false)
        end,
        desc = "Previous class start",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "C",
          direction = "prev",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = { "n", "x", "o" },
        lhs = "]C",
        rhs = function()
          require("plugins.keymap.demicolon").ts_textobject_jump("@class.outer", "textobjects", "start", true)
        end,
        desc = "Next class start",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "C",
          direction = "next",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = { "n", "x", "o" },
        lhs = "[O",
        rhs = function()
          require("plugins.keymap.demicolon").ts_textobject_jump(
            { "@loop.inner", "@loop.outer" },
            "textobjects",
            "start",
            false
          )
        end,
        desc = "Previous loop start",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "O",
          direction = "prev",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = { "n", "x", "o" },
        lhs = "]O",
        rhs = function()
          require("plugins.keymap.demicolon").ts_textobject_jump(
            { "@loop.inner", "@loop.outer" },
            "textobjects",
            "start",
            true
          )
        end,
        desc = "Next loop start",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "O",
          direction = "next",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = { "n", "x", "o" },
        lhs = "[K",
        rhs = function()
          require("plugins.keymap.demicolon").ts_textobject_jump("@conditional.outer", "textobjects", "either", false)
        end,
        desc = "Previous conditional",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "K",
          direction = "prev",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = { "n", "x", "o" },
        lhs = "]K",
        rhs = function()
          require("plugins.keymap.demicolon").ts_textobject_jump("@conditional.outer", "textobjects", "either", true)
        end,
        desc = "Next conditional",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "K",
          direction = "next",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = { "n", "x", "o" },
        lhs = "[,",
        rhs = function()
          require("plugins.keymap.demicolon").ts_textobject_jump("@parameter.inner", "textobjects", "start", false)
        end,
        desc = "Previous parameter",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = ",",
          direction = "prev",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = { "n", "x", "o" },
        lhs = "],",
        rhs = function()
          require("plugins.keymap.demicolon").ts_textobject_jump("@parameter.inner", "textobjects", "start", true)
        end,
        desc = "Next parameter",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = ",",
          direction = "next",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = { "n", "x", "o" },
        lhs = "[Z",
        rhs = function()
          require("plugins.keymap.demicolon").ts_textobject_jump("@fold", "folds", "start", false)
        end,
        desc = "Previous treesitter fold",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "Z",
          direction = "prev",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
      {
        mode = { "n", "x", "o" },
        lhs = "]Z",
        rhs = function()
          require("plugins.keymap.demicolon").ts_textobject_jump("@fold", "folds", "start", true)
        end,
        desc = "Next treesitter fold",
        opts = default_opts,
        symbol = {
          family = "bracket",
          role = "motion",
          namespace = "Z",
          direction = "next",
          repeatable = true,
          repeat_engine = "demicolon",
        },
      },
    },
  },
  {
    plugin = "nvim-treesitter-textobjects",
    family = "plain",
    maps = {
      {
        mode = { "x", "o" },
        lhs = "af",
        rhs = function()
          require("nvim-treesitter-textobjects.select").select_textobject("@function.outer", "textobjects")
        end,
        desc = "outer function",
        opts = default_opts,
      },
      {
        mode = { "x", "o" },
        lhs = "if",
        rhs = function()
          require("nvim-treesitter-textobjects.select").select_textobject("@function.inner", "textobjects")
        end,
        desc = "inner function",
        opts = default_opts,
      },
      {
        mode = { "x", "o" },
        lhs = "ac",
        rhs = function()
          require("nvim-treesitter-textobjects.select").select_textobject("@class.outer", "textobjects")
        end,
        desc = "outer class",
        opts = default_opts,
      },
      {
        mode = { "x", "o" },
        lhs = "ic",
        rhs = function()
          require("nvim-treesitter-textobjects.select").select_textobject("@class.inner", "textobjects")
        end,
        desc = "inner class",
        opts = default_opts,
      },
      {
        mode = { "x", "o" },
        lhs = "aa",
        rhs = function()
          require("nvim-treesitter-textobjects.select").select_textobject("@parameter.outer", "textobjects")
        end,
        desc = "outer parameter",
        opts = default_opts,
      },
      {
        mode = { "x", "o" },
        lhs = "ia",
        rhs = function()
          require("nvim-treesitter-textobjects.select").select_textobject("@parameter.inner", "textobjects")
        end,
        desc = "inner parameter",
        opts = default_opts,
      },
      {
        mode = { "x", "o" },
        lhs = "al",
        rhs = function()
          require("nvim-treesitter-textobjects.select").select_textobject("@loop.outer", "textobjects")
        end,
        desc = "outer loop",
        opts = default_opts,
      },
      {
        mode = { "x", "o" },
        lhs = "il",
        rhs = function()
          require("nvim-treesitter-textobjects.select").select_textobject("@loop.inner", "textobjects")
        end,
        desc = "inner loop",
        opts = default_opts,
      },
      {
        mode = { "x", "o" },
        lhs = "aC",
        rhs = function()
          require("nvim-treesitter-textobjects.select").select_textobject("@conditional.outer", "textobjects")
        end,
        desc = "outer conditional",
        opts = default_opts,
      },
      {
        mode = { "x", "o" },
        lhs = "iC",
        rhs = function()
          require("nvim-treesitter-textobjects.select").select_textobject("@conditional.inner", "textobjects")
        end,
        desc = "inner conditional",
        opts = default_opts,
      },
      {
        mode = { "x", "o" },
        lhs = "a/",
        rhs = function()
          require("nvim-treesitter-textobjects.select").select_textobject("@comment.outer", "textobjects")
        end,
        desc = "outer comment",
        opts = default_opts,
      },
      {
        mode = { "x", "o" },
        lhs = "i/",
        rhs = function()
          require("nvim-treesitter-textobjects.select").select_textobject("@comment.inner", "textobjects")
        end,
        desc = "inner comment",
        opts = default_opts,
      },
      {
        mode = { "x", "o" },
        lhs = "a=",
        rhs = function()
          require("nvim-treesitter-textobjects.select").select_textobject("@assignment.outer", "textobjects")
        end,
        desc = "outer assignment",
        opts = default_opts,
      },
      {
        mode = { "x", "o" },
        lhs = "i=",
        rhs = function()
          require("nvim-treesitter-textobjects.select").select_textobject("@assignment.inner", "textobjects")
        end,
        desc = "inner assignment",
        opts = default_opts,
      },
    },
  },
  {
    plugin = "yanky.nvim",
    family = "plain",
    maps = {
      {
        mode = { "n", "x" },
        lhs = "y",
        rhs = "<Plug>(YankyYank)",
        opts = yanky_plug_opts,
        conflict = { builtin = builtin.get("n", "y") },
      },
      {
        mode = "n",
        lhs = "p",
        rhs = "<Plug>(YankyPutAfter)",
        opts = yanky_plug_opts,
        conflict = { builtin = builtin.get("n", "p") },
      },
      {
        mode = "n",
        lhs = "P",
        rhs = "<Plug>(YankyPutBefore)",
        opts = yanky_plug_opts,
        conflict = { builtin = builtin.get("n", "P") },
      },
      {
        mode = "n",
        lhs = "gp",
        rhs = "<Plug>(YankyGPutAfter)",
        opts = yanky_plug_opts,
        conflict = { builtin = builtin.get("n", "gp") },
      },
      {
        mode = "n",
        lhs = "<C-p>",
        rhs = "<Plug>(YankyPreviousEntry)",
        opts = yanky_plug_opts,
        conflict = { builtin = builtin.get("n", "<C-p>") },
      },
      {
        mode = "n",
        lhs = "<C-n>",
        rhs = "<Plug>(YankyNextEntry)",
        opts = yanky_plug_opts,
        conflict = { builtin = builtin.get("n", "<C-n>") },
      },
      {
        mode = "n",
        lhs = "]p",
        rhs = "<Plug>(YankyPutIndentAfterLinewise)",
        opts = yanky_plug_opts,
        conflict = { builtin = builtin.get("n", "]p") },
        symbol = { family = "bracket", role = "action", namespace = "p", direction = "next", repeatable = false },
      },
      {
        mode = "n",
        lhs = "[p",
        rhs = "<Plug>(YankyPutIndentBeforeLinewise)",
        opts = yanky_plug_opts,
        conflict = { builtin = builtin.get("n", "[p") },
        symbol = { family = "bracket", role = "action", namespace = "p", direction = "prev", repeatable = false },
      },
      {
        mode = "n",
        lhs = "]P",
        rhs = "<Plug>(YankyPutIndentAfterLinewise)",
        opts = yanky_plug_opts,
        conflict = { builtin = builtin.get("n", "]P") },
        symbol = { family = "bracket", role = "action", namespace = "P", direction = "next", repeatable = false },
      },
      {
        mode = "n",
        lhs = "[P",
        rhs = "<Plug>(YankyPutIndentBeforeLinewise)",
        opts = yanky_plug_opts,
        conflict = { builtin = builtin.get("n", "[P") },
        symbol = { family = "bracket", role = "action", namespace = "P", direction = "prev", repeatable = false },
      },
      {
        mode = "n",
        lhs = ">p",
        rhs = "<Plug>(YankyPutIndentAfterShiftRight)",
        opts = yanky_plug_opts,
        symbol = { family = "operator", role = "action", namespace = "p", repeatable = false },
      },
      {
        mode = "n",
        lhs = "<p",
        rhs = "<Plug>(YankyPutIndentAfterShiftLeft)",
        opts = yanky_plug_opts,
        symbol = { family = "operator", role = "action", namespace = "p", repeatable = false },
      },
      {
        mode = "n",
        lhs = ">P",
        rhs = "<Plug>(YankyPutIndentBeforeShiftRight)",
        opts = yanky_plug_opts,
        symbol = { family = "operator", role = "action", namespace = "P", repeatable = false },
      },
      {
        mode = "n",
        lhs = "<P",
        rhs = "<Plug>(YankyPutIndentBeforeShiftLeft)",
        opts = yanky_plug_opts,
        symbol = { family = "operator", role = "action", namespace = "P", repeatable = false },
      },
      {
        mode = "n",
        lhs = "=p",
        rhs = "<Plug>(YankyPutAfterFilter)",
        opts = yanky_plug_opts,
        symbol = { family = "operator", role = "action", namespace = "p", repeatable = false },
      },
      {
        mode = "n",
        lhs = "=P",
        rhs = "<Plug>(YankyPutBeforeFilter)",
        opts = yanky_plug_opts,
        symbol = { family = "operator", role = "action", namespace = "P", repeatable = false },
      },
    },
  },
  {
    plugin = "high-str.nvim",
    family = "plain",
    maps = {
      { mode = "v", lhs = "<F3>", rhs = ":<c-u>HSHighlight 1<CR>", opts = default_opts },
      { mode = "v", lhs = "<F4>", rhs = ":<c-u>HSRmHighlight<CR>", opts = default_opts },
    },
  },
  {
    plugin = "overseer.nvim",
    family = "plain",
    maps = {
      {
        mode = "n",
        lhs = "<F5>",
        rhs = function()
          require("lazy").load { plugins = { "overseer.nvim" } }
          require("plugins.code-runner.overseer").run()
        end,
        desc = "Overseer: Run task (prompt for optional params)",
        opts = default_opts,
      },
      {
        mode = "n",
        lhs = "<F7>",
        rhs = function()
          require("lazy").load { plugins = { "overseer.nvim" } }
          vim.cmd.OverseerShell()
        end,
        desc = "Overseer: Run shell command",
        opts = default_opts,
      },
    },
  },
  {
    plugin = "colorscheme-randomizer",
    family = "plain",
    maps = {
      {
        mode = "",
        lhs = "<F8>",
        rhs = "<cmd>lua require('colorscheme-randomizer').randomize()<cr>",
        desc = "Randomize colorscheme",
        opts = default_opts,
      },
      {
        mode = "",
        lhs = "<S-F8>",
        rhs = "<cmd>lua require('util.colorschemes').pick()<cr>",
        desc = "Pick registered colorscheme",
        opts = default_opts,
      },
      {
        mode = "",
        lhs = "<F20>",
        rhs = "<cmd>lua require('util.colorschemes').pick()<cr>",
        desc = "Pick registered colorscheme (Shift-F8)",
        opts = default_opts,
      },
    },
  },
  {
    plugin = "flash.nvim",
    family = "plain",
    maps = {
      {
        mode = { "n", "x", "o" },
        lhs = "f",
        rhs = function()
          require("plugins.keymap.demicolon").flash_jump { key = "f", forward = true }
        end,
        desc = "Flash f",
        conflict = { builtin = builtin.get("n", "f"), note = "Replaces builtin f character motion with Flash" },
      },
      {
        mode = { "n", "x", "o" },
        lhs = "F",
        rhs = function()
          require("plugins.keymap.demicolon").flash_jump { key = "F", forward = false }
        end,
        desc = "Flash F",
        conflict = { builtin = builtin.get("n", "F"), note = "Replaces builtin F character motion with Flash" },
      },
      {
        mode = { "n", "x", "o" },
        lhs = "t",
        rhs = function()
          require("plugins.keymap.demicolon").flash_jump { key = "t", forward = true }
        end,
        desc = "Flash t",
        conflict = { builtin = builtin.get("n", "t"), note = "Replaces builtin t character motion with Flash" },
      },
      {
        mode = { "n", "x", "o" },
        lhs = "T",
        rhs = function()
          require("plugins.keymap.demicolon").flash_jump { key = "T", forward = false }
        end,
        desc = "Flash T",
        conflict = { builtin = builtin.get("n", "T"), note = "Replaces builtin T character motion with Flash" },
      },
    },
  },
  {
    plugin = "Treewalker.nvim",
    family = "plain",
    maps = {
      {
        mode = "n",
        lhs = "<C-j>",
        rhs = function()
          require("plugins.keymap.demicolon").treewalker_jump("vertical", true)
        end,
        opts = default_opts,
        conflict = { builtin = builtin.get("n", "<C-j>") },
      },
      {
        mode = "n",
        lhs = "<C-k>",
        rhs = function()
          require("plugins.keymap.demicolon").treewalker_jump("vertical", false)
        end,
        opts = default_opts,
        conflict = { note = "Reviewed normal-mode Ctrl-letter slot before reusing it for treewalker up" },
      },
      {
        mode = "n",
        lhs = "<C-h>",
        rhs = function()
          require("plugins.keymap.demicolon").treewalker_jump("horizontal", false)
        end,
        opts = default_opts,
        conflict = { builtin = builtin.get("n", "<C-h>") },
      },
      {
        mode = "n",
        lhs = "<C-l>",
        rhs = function()
          require("plugins.keymap.demicolon").treewalker_jump("horizontal", true)
        end,
        opts = default_opts,
        conflict = { builtin = builtin.get("n", "<C-l>") },
      },
    },
  },
  {
    plugin = "profile.nvim",
    family = "plain",
    maps = {
      {
        mode = "n",
        lhs = "<F1>",
        rhs = toggle_profile,
        desc = "Toggle profiling",
        opts = default_opts,
      },
    },
  },
  {
    plugin = "live-rename.nvim",
    family = "plain",
    maps = {
      {
        mode = "n",
        lhs = "<F2>",
        rhs = function()
          require("live-rename").rename { cursorpos = -1 }
          vim.schedule(function()
            vim.api.nvim_feedkeys("A", "n", false)
          end)
        end,
        opts = default_opts,
      },
    },
  },
  {
    plugin = "vim-easy-align",
    family = "g",
    maps = {
      {
        mode = "n",
        lhs = "ga",
        rhs = "<Plug>(EasyAlign)",
        opts = default_opts,
        conflict = { builtin = builtin.get("n", "ga") },
      },
      { mode = "x", lhs = "ga", rhs = "<Plug>(EasyAlign)", opts = default_opts },
    },
  },
  {
    plugin = "dial.nvim",
    family = "plain",
    maps = {
      {
        mode = "n",
        lhs = "<C-a>",
        rhs = function()
          require("dial.map").manipulate("increment", "normal")
        end,
        conflict = { builtin = builtin.get("n", "<C-a>") },
      },
      {
        mode = "n",
        lhs = "<C-x>",
        rhs = function()
          require("dial.map").manipulate("decrement", "normal")
        end,
        conflict = { builtin = builtin.get("n", "<C-x>") },
      },
      {
        mode = "n",
        lhs = "g<C-a>",
        rhs = function()
          require("dial.map").manipulate("increment", "gnormal")
        end,
        conflict = { builtin = builtin.get("n", "g<C-a>") },
      },
      {
        mode = "n",
        lhs = "g<C-x>",
        rhs = function()
          require("dial.map").manipulate("decrement", "gnormal")
        end,
        conflict = { builtin = builtin.get("n", "g<C-x>") },
      },
      {
        mode = "v",
        lhs = "<C-a>",
        rhs = function()
          require("dial.map").manipulate("increment", "visual")
        end,
        conflict = { builtin = builtin.get("v", "<C-a>") },
      },
      {
        mode = "v",
        lhs = "<C-x>",
        rhs = function()
          require("dial.map").manipulate("decrement", "visual")
        end,
        conflict = { builtin = builtin.get("v", "<C-x>") },
      },
      {
        mode = "v",
        lhs = "g<C-a>",
        rhs = function()
          require("dial.map").manipulate("increment", "gvisual")
        end,
        conflict = { builtin = builtin.get("v", "g<C-a>") },
      },
      {
        mode = "v",
        lhs = "g<C-x>",
        rhs = function()
          require("dial.map").manipulate("decrement", "gvisual")
        end,
        conflict = { builtin = builtin.get("v", "g<C-x>") },
      },
    },
  },
  {
    plugin = "move.nvim",
    family = "plain",
    maps = {
      { mode = "n", lhs = "<M-j>", rhs = ":MoveLine(1)<CR>", desc = "Move line down", opts = default_opts },
      { mode = "n", lhs = "<M-k>", rhs = ":MoveLine(-1)<CR>", desc = "Move line up", opts = default_opts },
      { mode = "n", lhs = "<M-h>", rhs = ":MoveHChar(-1)<CR>", desc = "Move char left", opts = default_opts },
      { mode = "n", lhs = "<M-l>", rhs = ":MoveHChar(1)<CR>", desc = "Move char right", opts = default_opts },
      { mode = "n", lhs = "<M-L>", rhs = ":MoveWord(1)<CR>", desc = "Move word right", opts = default_opts },
      { mode = "n", lhs = "<M-H>", rhs = ":MoveWord(-1)<CR>", desc = "Move word left", opts = default_opts },
      { mode = "v", lhs = "<M-j>", rhs = ":MoveBlock(1)<CR>", desc = "Move block down", opts = default_opts },
      { mode = "v", lhs = "<M-k>", rhs = ":MoveBlock(-1)<CR>", desc = "Move block up", opts = default_opts },
      { mode = "v", lhs = "<M-h>", rhs = ":MoveHBlock(-1)<CR>", desc = "Move block left", opts = default_opts },
      { mode = "v", lhs = "<M-l>", rhs = ":MoveHBlock(1)<CR>", desc = "Move block right", opts = default_opts },
    },
  },
  {
    plugin = "oil.nvim",
    family = "plain",
    maps = {
      {
        mode = "n",
        lhs = "-",
        rhs = function()
          require("oil").toggle_float()
        end,
        conflict = { builtin = builtin.get("n", "-") },
      },
    },
  },
  {
    plugin = "fold-cycle.nvim",
    family = "z",
    maps = {
      {
        mode = "n",
        lhs = "<tab>",
        rhs = function()
          return require("fold-cycle").open()
        end,
        opts = { silent = true },
        desc = "Fold-cycle: open folds",
        conflict = { builtin = builtin.get("n", "<tab>") },
      },
      {
        mode = "n",
        lhs = "<s-tab>",
        rhs = function()
          return require("fold-cycle").close()
        end,
        opts = { silent = true },
        desc = "Fold-cycle: close folds",
      },
      {
        mode = "n",
        lhs = "zC",
        rhs = function()
          return require("fold-cycle").close_all()
        end,
        opts = { remap = true, silent = true },
        desc = "Fold-cycle: close all folds",
        conflict = { builtin = builtin.get("n", "zC") },
      },
    },
  },
  {
    plugin = "gx.nvim",
    family = "g",
    maps = {
      {
        mode = "n",
        lhs = "gx",
        rhs = "<cmd>Browse<CR>",
        opts = default_opts,
        conflict = { builtin = builtin.get("n", "gx") },
      },
      {
        mode = "x",
        lhs = "gx",
        rhs = "<cmd>Browse<CR>",
        opts = default_opts,
        conflict = { builtin = builtin.get("x", "gx") },
      },
    },
  },
  {
    plugin = "LuaSnip",
    family = "plain",
    maps = {
      {
        mode = { "i", "s" },
        lhs = "<C-n>",
        rhs = luasnip_change_choice(1, "<C-n>"),
        desc = "LuaSnip next choice",
        opts = { silent = true },
        conflict = { builtin = builtin.get("i", "<C-n>") },
      },
      {
        mode = { "i", "s" },
        lhs = "<C-p>",
        rhs = luasnip_change_choice(-1, "<C-p>"),
        desc = "LuaSnip previous choice",
        opts = { silent = true },
        conflict = { builtin = builtin.get("i", "<C-p>") },
      },
    },
  },
  {
    plugin = "marks.nvim",
    family = "plain",
    maps = marks_maps(),
  },
  {
    plugin = "mini.splitjoin",
    family = "g",
    maps = {
      {
        mode = "n",
        lhs = "gS",
        rhs = function()
          require("mini.splitjoin").toggle()
        end,
        desc = "Toggle split/join arguments",
        opts = default_opts,
        conflict = { note = "Reviewed normal-mode g-family slot for mini.splitjoin" },
      },
      {
        mode = "x",
        lhs = "gS",
        rhs = ":<C-u>lua local sj = require('mini.splitjoin'); sj.toggle({ region = sj.get_visual_region() })<CR>",
        desc = "Toggle split/join arguments",
        opts = default_opts,
      },
    },
  },
  {
    plugin = "mini.operators",
    family = "g",
    maps = {
      {
        mode = "n",
        lhs = "g=",
        rhs = function()
          return require("mini.operators").evaluate()
        end,
        desc = "Evaluate text and replace with output",
        opts = { expr = true, replace_keycodes = false },
        conflict = { note = "Reviewed normal-mode g-family slot for mini.operators evaluate" },
      },
      {
        mode = "n",
        lhs = "g==",
        rhs = "g=_",
        desc = "Evaluate text and replace with output line",
        opts = { remap = true, silent = true },
        conflict = { note = "Reviewed normal-mode g-family slot for mini.operators evaluate line" },
      },
      {
        mode = "x",
        lhs = "g=",
        rhs = "<Cmd>lua require('mini.operators').evaluate('visual')<CR>",
        desc = "Evaluate text and replace with output selection",
        opts = default_opts,
      },
      {
        mode = "n",
        lhs = "gm",
        rhs = function()
          return require("mini.operators").multiply()
        end,
        desc = "Multiply text",
        opts = { expr = true, replace_keycodes = false },
        conflict = { builtin = builtin.get("n", "gm") },
      },
      {
        mode = "n",
        lhs = "gmm",
        rhs = "gm_",
        desc = "Multiply text line",
        opts = { remap = true, silent = true },
        conflict = { note = "Reviewed normal-mode g-family slot for mini.operators multiply line" },
      },
      {
        mode = "x",
        lhs = "gm",
        rhs = "<Cmd>lua require('mini.operators').multiply('visual')<CR>",
        desc = "Multiply text selection",
        opts = default_opts,
      },
      {
        mode = "n",
        lhs = "gs",
        rhs = function()
          return require("mini.operators").sort()
        end,
        desc = "Sort text",
        opts = { expr = true, replace_keycodes = false },
        conflict = { builtin = builtin.get("n", "gs") },
      },
      {
        mode = "n",
        lhs = "gss",
        rhs = "^gsg_",
        desc = "Sort text line",
        opts = { remap = true, silent = true },
        conflict = { note = "Reviewed normal-mode g-family slot for mini.operators sort line" },
      },
      {
        mode = "x",
        lhs = "gs",
        rhs = "<Cmd>lua require('mini.operators').sort('visual')<CR>",
        desc = "Sort text selection",
        opts = default_opts,
      },
    },
  },
  {
    plugin = "Comment.nvim",
    family = "g",
    maps = {
      {
        mode = "n",
        lhs = "gc",
        rhs = "<Plug>(comment_toggle_linewise)",
        desc = "Comment toggle linewise",
        opts = yanky_plug_opts,
        conflict = { builtin = builtin.get("n", "gc") },
      },
      {
        mode = "n",
        lhs = "gb",
        rhs = "<Plug>(comment_toggle_blockwise)",
        desc = "Comment toggle blockwise",
        opts = yanky_plug_opts,
        conflict = { note = "Reviewed normal-mode g-family slot for Comment.nvim blockwise operator" },
      },
      {
        mode = "n",
        lhs = "gcc",
        rhs = function()
          return vim.api.nvim_get_vvar "count" == 0 and "<Plug>(comment_toggle_linewise_current)"
            or "<Plug>(comment_toggle_linewise_count)"
        end,
        desc = "Comment toggle current line",
        opts = { expr = true, remap = true, silent = true },
        conflict = { builtin = builtin.get("n", "gcc") },
      },
      {
        mode = "n",
        lhs = "gbc",
        rhs = function()
          return vim.api.nvim_get_vvar "count" == 0 and "<Plug>(comment_toggle_blockwise_current)"
            or "<Plug>(comment_toggle_blockwise_count)"
        end,
        desc = "Comment toggle current block",
        opts = { expr = true, remap = true, silent = true },
        conflict = { note = "Reviewed normal-mode g-family slot for Comment.nvim blockwise toggler" },
      },
      {
        mode = "x",
        lhs = "gc",
        rhs = "<Plug>(comment_toggle_linewise_visual)",
        desc = "Comment toggle linewise (visual)",
        opts = yanky_plug_opts,
        conflict = { builtin = builtin.get("x", "gc") },
      },
      {
        mode = "x",
        lhs = "gb",
        rhs = "<Plug>(comment_toggle_blockwise_visual)",
        desc = "Comment toggle blockwise (visual)",
        opts = yanky_plug_opts,
      },
      {
        mode = "n",
        lhs = "gco",
        rhs = function()
          require("Comment.api").insert.linewise.below()
        end,
        desc = "Comment insert below",
        opts = default_opts,
        conflict = { note = "Reviewed normal-mode g-family slot for Comment.nvim insert below" },
      },
      {
        mode = "n",
        lhs = "gcO",
        rhs = function()
          require("Comment.api").insert.linewise.above()
        end,
        desc = "Comment insert above",
        opts = default_opts,
        conflict = { note = "Reviewed normal-mode g-family slot for Comment.nvim insert above" },
      },
      {
        mode = "n",
        lhs = "gcA",
        rhs = function()
          require("Comment.api").locked "insert.linewise.eol"()
        end,
        desc = "Comment insert end of line",
        opts = default_opts,
        conflict = { note = "Reviewed normal-mode g-family slot for Comment.nvim insert eol" },
      },
    },
  },
  {
    plugin = "coerce.nvim",
    family = "plain",
    maps = {
      {
        mode = "n",
        lhs = "cr",
        rhs = coerce_show_or_fallback("cr", "n", "normal_mode"),
        desc = "Coerce word",
      },
      {
        mode = "n",
        lhs = "gCr",
        rhs = coerce_show_or_fallback("gCr", "n", "motion_mode"),
        desc = "Coerce motion",
        conflict = { note = "Reviewed normal-mode g-family slot for coerce motion" },
      },
      {
        mode = "x",
        lhs = "gCr",
        rhs = coerce_show_or_fallback("gCr", "x", "visual_mode"),
        desc = "Coerce visual",
      },
    },
  },
  {
    plugin = "nvim-surround",
    family = "plain",
    maps = {
      {
        mode = "i",
        lhs = "<C-g>s",
        rhs = "<Plug>(nvim-surround-insert)",
        desc = "Surround: Add pair (insert)",
        opts = yanky_plug_opts,
      },
      {
        mode = "i",
        lhs = "<C-g>S",
        rhs = "<Plug>(nvim-surround-insert-line)",
        desc = "Surround: Add pair on new lines (insert)",
        opts = yanky_plug_opts,
      },
      {
        mode = "n",
        lhs = "ys",
        rhs = "<Plug>(nvim-surround-normal)",
        desc = "Surround: Add pair around motion",
        opts = yanky_plug_opts,
      },
      {
        mode = "n",
        lhs = "yss",
        rhs = "<Plug>(nvim-surround-normal-cur)",
        desc = "Surround: Add pair around current line",
        opts = yanky_plug_opts,
      },
      {
        mode = "n",
        lhs = "yS",
        rhs = "<Plug>(nvim-surround-normal-line)",
        desc = "Surround: Add pair around motion on new lines",
        opts = yanky_plug_opts,
      },
      {
        mode = "n",
        lhs = "ySS",
        rhs = "<Plug>(nvim-surround-normal-cur-line)",
        desc = "Surround: Add pair around current line on new lines",
        opts = yanky_plug_opts,
      },
      {
        mode = "n",
        lhs = "ds",
        rhs = "<Plug>(nvim-surround-delete)",
        desc = "Surround: Delete pair",
        opts = yanky_plug_opts,
      },
      {
        mode = "n",
        lhs = "cs",
        rhs = "<Plug>(nvim-surround-change)",
        desc = "Surround: Change pair",
        opts = yanky_plug_opts,
      },
      {
        mode = "n",
        lhs = "cS",
        rhs = "<Plug>(nvim-surround-change-line)",
        desc = "Surround: Change pair on new lines",
        opts = yanky_plug_opts,
      },
      {
        mode = "x",
        lhs = "S",
        rhs = "<Plug>(nvim-surround-visual)",
        desc = "Surround: Add pair around visual selection",
        opts = yanky_plug_opts,
        conflict = { builtin = builtin.get("x", "S") },
      },
    },
  },
}
