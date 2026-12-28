local function is_blocking_edit_target(path)
  local base = vim.fn.fnamemodify(path, ":t")
  return base == "COMMIT_EDITMSG"
    or base == "MERGE_MSG"
    or base == "TAG_EDITMSG"
    or base == "SQUASH_MSG"
    or base == "git-rebase-todo"
    or path:match "%.jjdescription$" ~= nil
end

---@type LazyPluginSpec
local M = {
  "samjwill/nvim-unception",
  lazy = false,
  init = function()
    vim.g.unception_enable_flavor_text = false

    -- Only block the nested client for single-file git/jj editor invocations so
    -- normal `nvim file1 file2` inside a terminal opens immediately without errors.
    local argv = vim.fn.argv()
    if type(argv) == "table" and #argv == 1 and type(argv[1]) == "string" and is_blocking_edit_target(argv[1]) then
      vim.g.unception_block_while_host_edits = true
    end

    -- Close floating toggleterm windows before unception opens the requested file
    -- so it lands in a normal editor window rather than inside the float.
    vim.api.nvim_create_autocmd("User", {
      group = vim.api.nvim_create_augroup("UserUnceptionToggleterm", { clear = true }),
      pattern = "UnceptionEditRequestReceived",
      callback = function()
        if not package.loaded["toggleterm.terminal"] then
          return
        end
        for _, term in pairs(require("toggleterm.terminal").get_all()) do
          if term:is_open() and term:is_float() then
            term:close()
          end
        end
      end,
    })
  end,
}

return M
