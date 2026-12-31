---@type LazyPluginSpec
local M = {
  "mawkler/demicolon.nvim",
  event = "BufReadPost",
  dependencies = require("user.profile").at_least "medium" and {
    "nvim-treesitter/nvim-treesitter",
    "nvim-treesitter/nvim-treesitter-textobjects",
  } or {},
}

function M.treewalker_jump(axis, forward)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    local treewalker = require "treewalker"
    local motion = axis == "vertical" and (repeat_opts.forward and "move_down" or "move_up")
      or (repeat_opts.forward and "move_in" or "move_out")
    treewalker[motion]()
  end, { forward = forward })
end

function M.neotest_jump(forward, jump_opts)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    local direction = repeat_opts.forward and "next" or "prev"
    require("neotest").jump[direction](jump_opts)
  end, { forward = forward })
end

function M.portal_jump(builtin_name, forward)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    local direction = repeat_opts.forward and "forward" or "backward"
    vim.cmd(("Portal %s %s"):format(builtin_name, direction))
  end, { forward = forward })
end

function M.gitsigns_hunk_jump(forward)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    require("gitsigns").nav_hunk(repeat_opts.forward and "next" or "prev")
  end, { forward = forward })
end

function M.jj_hunk_jump(forward)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    require("util.jj_status").nav_hunk(repeat_opts.forward and "next" or "prev", { count = vim.v.count1 })
  end, { forward = forward })
end

function M.diagnostic_jump(forward)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    vim.diagnostic.jump { count = repeat_opts.forward and vim.v.count1 or -vim.v.count1 }
  end, { forward = forward })
end

function M.highlighter_jump(next_cmd, prev_cmd, forward)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    local count = vim.v.count
    require("lazy").load { plugins = { "vim-highlighter" } }
    local cmd = repeat_opts.forward and next_cmd or prev_cmd
    if vim.fn["highlighter#Command"](cmd, count) ~= 0 then
      vim.cmd.nohlsearch()
    end
  end, { forward = forward })
end

function M.tunnelvision_jump(forward)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    local tv = require "tunnelvision"
    if repeat_opts.forward then
      tv.next()
    else
      tv.prev()
    end
  end, { forward = forward })
end

function M.dap_breakpoint_jump(forward)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    local api = require "dap-breakpoints.api"
    if repeat_opts.forward then
      api.go_to_next()
    else
      api.go_to_previous()
    end
  end, { forward = forward })
end

function M.marks_jump(next_method, prev_method, forward)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    require("marks")[repeat_opts.forward and next_method or prev_method]()
  end, { forward = forward })
end

function M.harpoon_jump(forward)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    local ok, harpoon = pcall(require, "harpoon")
    if not ok then
      return
    end
    local list = harpoon:list()
    if repeat_opts.forward then
      list:next { ui_nav_wrap = true }
    else
      list:prev { ui_nav_wrap = true }
    end
  end, { forward = forward })
end

function M.visits_jump(forward)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    require("mini.visits").iterate_paths(repeat_opts.forward and "forward" or "backward")
  end, { forward = forward })
end

function M.bufferline_jump(forward)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    vim.cmd(repeat_opts.forward and "BufferLineCycleNext" or "BufferLineCyclePrev")
  end, { forward = forward })
end

function M.genghis_file_jump(forward)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    require("genghis").navigateToFileInFolder(repeat_opts.forward and "next" or "prev")
  end, { forward = forward })
end

function M.cybu_jump(forward)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    require("cybu").cycle(repeat_opts.forward and "next" or "prev")
  end, { forward = forward })
end

function M.scrollview_jump(forward)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    require("scrollview")[repeat_opts.forward and "next" or "prev"](nil, vim.v.count1)
  end, { forward = forward })
end

function M.sort_delimiter_jump(forward)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    local motions = require "sort.motions"
    local step = repeat_opts.forward and motions.next_delimiter or motions.prev_delimiter
    for _ = 1, vim.v.count1 do
      local move = step()
      if type(move) ~= "string" or move == "" then
        break
      end
      -- sort.motions returns `<row>G<byte_col>|`. Move the cursor directly so
      -- both Normal and Visual modes work (extending selections cleanly and
      -- matching byte columns accurately on multi-byte lines).
      local row, col = move:match "^(%d+)G(%d+)|$"
      if row and col then
        vim.api.nvim_win_set_cursor(0, { tonumber(row), math.max(0, tonumber(col) - 1) })
      else
        vim.cmd("normal! " .. move)
      end
    end
  end, { forward = forward })
end

local function run_list_jump(cmd_name)
  local ok, err = pcall(vim.cmd, string.format("%d%s", vim.v.count1, cmd_name))
  if not ok then
    -- Echo only the Vim error (e.g. E42 / E553) instead of a full Lua traceback.
    local message = tostring(err):match "E%d+:.*" or tostring(err)
    vim.api.nvim_echo({ { message, "ErrorMsg" } }, true, {})
  end
end

function M.quickfix_jump(forward)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    run_list_jump(repeat_opts.forward and "cnext" or "cprevious")
  end, { forward = forward })
end

function M.loclist_jump(forward)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    run_list_jump(repeat_opts.forward and "lnext" or "lprevious")
  end, { forward = forward })
end

---@param query string|string[]
---@param query_group string
---@param edge "start"|"end"|"either"
---@param forward boolean
function M.ts_textobject_jump(query, query_group, edge, forward)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    local move = require "nvim-treesitter-textobjects.move"
    local method
    if edge == "start" then
      method = repeat_opts.forward and "goto_next_start" or "goto_previous_start"
    elseif edge == "end" then
      method = repeat_opts.forward and "goto_next_end" or "goto_previous_end"
    else
      method = repeat_opts.forward and "goto_next" or "goto_previous"
    end
    move[method](query, query_group)
  end, { forward = forward })
end

-- Credit: https://github.com/mawkler/demicolon.nvim/issues/11#issuecomment-2821882735
function M.flash_jump(options)
  require("demicolon.jump").repeatably_do(function(repeat_opts)
    local flash_char = require "flash.plugins.char"
    local key = repeat_opts.forward and repeat_opts.key:lower() or repeat_opts.key:upper()

    flash_char.jumping = true
    local autohide = require("flash.config").get("char").autohide

    if repeat_opts.repeated then
      flash_char.jump_labels = false
      if repeat_opts.forward then
        flash_char.right()
      else
        flash_char.left()
      end
      flash_char.state:show()
    else
      flash_char.jump(key)
    end

    vim.schedule(function()
      flash_char.jumping = false
      if flash_char.state and autohide then
        flash_char.state:hide()
      end
    end)
  end, options)
end

M.opts = {
  keymaps = {
    horizontal_motions = false,
    repeat_motions = "stateful",
    disabled_keys = { "p", "I", "A", "f", "i", "[", "]" },
  },
}

M.config = function(_, opts)
  require("demicolon").setup(opts)

  vim.api.nvim_create_autocmd({ "BufLeave", "CursorMoved", "InsertEnter" }, {
    group = vim.api.nvim_create_augroup("flash_char", { clear = true }),
    callback = function(event)
      local flash_char = package.loaded["flash.plugins.char"]
      if not flash_char then
        return
      end
      local hide = event.event == "InsertEnter" or not flash_char.jumping
      if hide and flash_char.state then
        flash_char.state:hide()
      end
    end,
  })

  vim.on_key(function(key)
    local flash_char = package.loaded["flash.plugins.char"]
    if
      flash_char
      and flash_char.state
      and key == require("flash.util").ESC
      and (vim.fn.mode() == "n" or vim.fn.mode() == "v")
    then
      flash_char.state:hide()
    end
  end)
end

return M
