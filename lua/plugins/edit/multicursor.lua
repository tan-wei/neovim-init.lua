---@type LazyPluginSpec
local M = {
  "jake-stewart/multicursor.nvim",
  event = { "BufReadPost", "BufNewFile" },
}

M.config = function()
  local mc = require "multicursor-nvim"
  local highlight = require "util.highlight"
  mc.setup()

  local set = vim.keymap.set

  local function refresh_lualine()
    local ok, lualine = pcall(require, "lualine")
    if ok then
      lualine.refresh { place = { "statusline" } }
    end
  end

  -- Add or skip cursor above/below the main cursor.
  set({ "n", "x" }, "<up>", function()
    mc.lineAddCursor(-1)
  end)
  set({ "n", "x" }, "<down>", function()
    mc.lineAddCursor(1)
  end)
  set({ "n", "x" }, "<leader><up>", function()
    mc.lineSkipCursor(-1)
  end)
  set({ "n", "x" }, "<leader><down>", function()
    mc.lineSkipCursor(1)
  end)

  -- Add or skip adding a new cursor by matching word/selection
  set({ "n", "x" }, "]m", function()
    mc.matchAddCursor(1)
  end)
  set({ "n", "x" }, "]M", function()
    mc.matchSkipCursor(1)
  end)
  set({ "n", "x" }, "[m", function()
    mc.matchAddCursor(-1)
  end)
  set({ "n", "x" }, "[M", function()
    mc.matchSkipCursor(-1)
  end)

  -- Add and remove cursors with control + left click.
  set("n", "<c-leftmouse>", mc.handleMouse)
  set("n", "<c-leftdrag>", mc.handleMouseDrag)
  set("n", "<c-leftrelease>", mc.handleMouseRelease)

  -- Disable and enable cursors.
  set({ "n", "x" }, "<M-q>", mc.toggleCursor)

  -- Mappings defined in a keymap layer only apply when there are
  -- multiple cursors. This lets you have overlapping mappings.
  mc.addKeymapLayer(function(layerSet)
    -- Select a different cursor as the main one.
    layerSet({ "n", "x" }, "<left>", mc.prevCursor)
    layerSet({ "n", "x" }, "<right>", mc.nextCursor)

    -- Delete the main cursor.
    layerSet({ "n", "x" }, "<leader>x", mc.deleteCursor)

    -- Enable and clear cursors using escape.
    layerSet("n", "<esc>", function()
      if not mc.cursorsEnabled() then
        mc.enableCursors()
      else
        mc.clearCursors()
      end
    end)
  end)

  -- Customize how cursors look.
  local function set_multicursor_highlights()
    local hl = vim.api.nvim_set_hl
    local normal = highlight.get("Normal", { link = false }) or {}
    local cursor_bg = highlight.first(
      { "CurSearch", "IncSearch", "Search", "Visual" },
      "bg",
      0xFFAF5F,
      { link = false }
    )
    local cursor_fg = highlight.first({ "CurSearch", "IncSearch", "Search" }, "fg", normal.bg, { link = false })
    local visual_bg = highlight.first({ "Visual", "CursorLine", "Search" }, "bg", 0x3A3F58, { link = false })
    local disabled_bg = highlight.first(
      { "PmenuSel", "StatusLine", "CursorLine", "Visual" },
      "bg",
      0x6C7086,
      { link = false }
    )
    local disabled_fg = highlight.first({ "PmenuSel", "StatusLine", "Visual" }, "fg", normal.bg, { link = false })
    local preview_bg = highlight.first({ "Search", "IncSearch", "CurSearch" }, "bg", cursor_bg, { link = false })
    local preview_fg = highlight.first({ "Search", "IncSearch", "CurSearch" }, "fg", normal.bg, { link = false })

    local cursor_hl = {
      fg = cursor_fg,
      bg = cursor_bg,
      bold = true,
      nocombine = true,
    }
    local visual_hl = {
      bg = visual_bg,
      nocombine = true,
    }

    hl(0, "MultiCursorCursor", cursor_hl)
    hl(0, "MultiCursorVisual", visual_hl)
    -- Neovim 0.13+ native multicursor highlight groups (also read by vim/_core/mcursor.lua
    -- for Kitty/Ghostty multi-cursor protocol coloring).
    hl(0, "MCursor", cursor_hl)
    hl(0, "MCursorVisual", visual_hl)
    hl(0, "MultiCursorSign", {
      fg = cursor_bg,
      nocombine = true,
    })
    hl(0, "MultiCursorMatchPreview", {
      fg = preview_fg,
      bg = preview_bg,
      bold = true,
      nocombine = true,
    })
    hl(0, "MultiCursorDisabledCursor", {
      fg = disabled_fg,
      bg = disabled_bg,
      nocombine = true,
    })
    hl(0, "MultiCursorDisabledVisual", {
      bg = disabled_bg,
      nocombine = true,
    })
    hl(0, "MultiCursorDisabledSign", {
      fg = disabled_bg,
      nocombine = true,
    })
  end

  set_multicursor_highlights()

  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("UserMultiCursorHighlights", { clear = true }),
    callback = set_multicursor_highlights,
  })

  -- NOTE: Ensure refresh lualine
  mc.onSafeState(refresh_lualine)
end

return M
