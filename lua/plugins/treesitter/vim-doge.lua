---@type LazyPluginSpec
local M = {
  "kkoomen/vim-doge",
  build = ":call doge#install({ 'headless': 1 })",
  ft = { "c", "cpp" },
  cmd = {
    "DogeGenerate",
  },
}

M.init = function()
  -- Keep global mappings disabled; doge_buffer_mappings = 1 dynamically attaches
  -- <M-n>/<M-p> only during active interactive docblock editing and unmaps them
  -- automatically when leaving the docblock, avoiding permanent C/C++ shadowing.
  vim.g.doge_enable_mappings = 0
  vim.g.doge_buffer_mappings = 1
  vim.g.doge_mapping_comment_jump_forward = "<M-n>"
  vim.g.doge_mapping_comment_jump_backward = "<M-p>"
  vim.g.doge_comment_jump_modes = { "n", "s" }
  vim.g.doge_doc_standard_c = "doxygen_javadoc"
  vim.g.doge_doc_standard_cpp = "doxygen_javadoc"
end

return M
