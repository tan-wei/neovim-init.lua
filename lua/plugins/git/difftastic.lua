---@type LazyPluginSpec
local M = {
  "clabby/difftastic.nvim",
  dependencies = {
    "MunifTanjim/nui.nvim",
  },
  cmd = {
    "Difft",
    "DifftClose",
    "DifftPick",
  },
}

---@param path? string
---@return "jj"|"git"
local function detect_vcs(path)
  local dir = (type(path) == "string" and path ~= "" and not path:match "^%w+://") and vim.fs.dirname(path)
    or vim.fn.getcwd()
  local root = vim.fs.root(dir, function(marker)
    return marker == ".jj" or marker == ".git"
  end)
  if root and vim.uv.fs_stat(vim.fs.joinpath(root, ".jj")) ~= nil then
    return "jj"
  end
  return "git"
end

M.config = function()
  local difftastic = require "difftastic-nvim"

  difftastic.setup {
    download = true,
    vcs = detect_vcs(vim.api.nvim_buf_get_name(0)),
    highlight_mode = "treesitter",
    snacks_picker = {
      enabled = true,
    },
    keymaps = {
      -- next_file = "]f",
      -- prev_file = "[f",
      -- next_hunk = "]c",
      -- prev_hunk = "[c",
      -- close = "q",
      -- focus_tree = "<Tab>",
      -- focus_diff = "<Tab>",
      -- select = "<CR>",
      -- goto_file = "gf",
    },
  }

  -- Keep difftastic's active VCS aligned when switching between JJ and Git repos
  -- within the same Neovim session.
  local group = vim.api.nvim_create_augroup("user_difftastic_vcs", { clear = true })
  vim.api.nvim_create_autocmd({ "BufEnter", "DirChanged" }, {
    group = group,
    callback = function()
      difftastic.config.vcs = detect_vcs(vim.api.nvim_buf_get_name(0))
    end,
  })
end

return M
