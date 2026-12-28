---@type LazyPluginSpec
local M = {
  "jbyuki/venn.nvim",
  cmd = { "VennToggle", "VBox", "VBoxD", "VBoxH", "VBoxO", "VBoxDO", "VBoxHO", "VFill" },
}

local DRAW_MAPS = {
  { "n", "J", "<C-v>j:VBox<CR>", "Venn draw down" },
  { "n", "K", "<C-v>k:VBox<CR>", "Venn draw up" },
  { "n", "L", "<C-v>l:VBox<CR>", "Venn draw right" },
  { "n", "H", "<C-v>h:VBox<CR>", "Venn draw left" },
  { "x", "f", ":VBox<CR>", "Venn single-line box" },
  { "x", "F", ":VBoxH<CR>", "Venn heavy-line box" },
  { "x", "d", ":VBoxD<CR>", "Venn double-line box" },
  { "x", "o", ":VBoxO<CR>", "Venn overlaid single-line box" },
}

local function toggle_venn()
  local buf = vim.api.nvim_get_current_buf()
  if vim.b[buf].venn_enabled then
    vim.wo.virtualedit = vim.b[buf].venn_prev_virtualedit or ""
    for _, spec in ipairs(DRAW_MAPS) do
      pcall(vim.keymap.del, spec[1], spec[2], { buffer = buf })
    end
    vim.b[buf].venn_enabled = nil
    vim.b[buf].venn_prev_virtualedit = nil
    vim.notify("Venn diagram mode OFF", vim.log.levels.INFO, { title = "Venn" })
    return
  end

  vim.b[buf].venn_prev_virtualedit = vim.wo.virtualedit
  vim.wo.virtualedit = "all"
  vim.b[buf].venn_enabled = true
  for _, spec in ipairs(DRAW_MAPS) do
    vim.keymap.set(spec[1], spec[2], spec[3], { buffer = buf, silent = true, desc = spec[4] })
  end
  vim.notify("Venn diagram mode ON (H/J/K/L: line, Visual f/F/d/o: box)", vim.log.levels.INFO, { title = "Venn" })
end

M.config = function()
  vim.api.nvim_create_user_command("VennToggle", toggle_venn, {
    desc = "Toggle Venn ASCII/Unicode diagram drawing mode in the current buffer",
  })
end

return M
