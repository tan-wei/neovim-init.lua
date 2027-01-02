vim.bo.expandtab = true
vim.bo.shiftwidth = 4
vim.bo.tabstop = 4
vim.bo.softtabstop = 4
vim.opt_local.colorcolumn = "100"

-- Route Neovim's built-in `:Cargo` / `:Cbuild` / `:Crun` / `:Ctest` commands
-- (`$VIMRUNTIME/autoload/cargo.vim`) through Overseer when enabled instead of
-- opening a bottom terminal split.
if vim.fn.exists ":OverseerShell" == 2 then
  vim.g.cargo_shell_command_runner = "OverseerShell"
end
