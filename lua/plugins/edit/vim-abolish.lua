local save_file = vim.fs.joinpath(vim.fn.stdpath "config", "abbrev", "abolish.vim")

local function load_saved()
  if vim.uv.fs_stat(save_file) then
    vim.cmd.source(vim.fn.fnameescape(save_file))
  end
end

---@type LazyPluginSpec
local M = {
  "tpope/vim-abolish",
  event = "InsertEnter",
  cmd = { "Abolish", "Subvert", "AbolishEdit" },
}

M.init = function()
  vim.g.abolish_no_mappings = true
  vim.g.abolish_save_file = save_file
end

M.config = function()
  load_saved()

  vim.api.nvim_create_user_command("AbolishEdit", function()
    vim.fn.mkdir(vim.fs.dirname(save_file), "p")
    vim.cmd.edit(vim.fn.fnameescape(save_file))
  end, { desc = "Open persisted vim-abolish abbreviations file" })

  vim.api.nvim_create_autocmd("BufWritePost", {
    group = vim.api.nvim_create_augroup("UserAbolishReload", { clear = true }),
    pattern = save_file,
    callback = load_saved,
  })
end

return M
