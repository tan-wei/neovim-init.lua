---@type LazyPluginSpec
local M = {
  "stevearc/profile.nvim",
}

M.config = function()
  local should_profile = os.getenv "NVIM_PROFILE"
  if should_profile then
    require("profile").instrument_autocmds()
    if should_profile:lower():match "^start" then
      require("profile").start "*"
    else
      require("profile").instrument "*"
    end
  end
end

return M
