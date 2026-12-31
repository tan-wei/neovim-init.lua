---@type LazyPluginSpec
local M = {
  "stevearc/profile.nvim",
  -- Only load eagerly when startup profiling is requested via NVIM_PROFILE;
  -- manual `<F1>` toggles still lazy-load on demand via `require("profile")`.
  lazy = os.getenv "NVIM_PROFILE" == nil,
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
