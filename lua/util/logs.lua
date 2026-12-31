local M = {}

---@param bytes integer
---@return string
local function format_bytes(bytes)
  if bytes >= 1024 * 1024 * 1024 then
    return ("%.2f GB"):format(bytes / (1024 * 1024 * 1024))
  end
  if bytes >= 1024 * 1024 then
    return ("%.2f MB"):format(bytes / (1024 * 1024))
  end
  if bytes >= 1024 then
    return ("%.1f KB"):format(bytes / 1024)
  end
  return ("%d B"):format(bytes)
end

---@return string[]
local function collect_log_files()
  local dirs = {}
  local seen_dirs = {}
  for _, kind in ipairs { "log", "state" } do
    local dir = vim.fn.stdpath(kind)
    if type(dir) == "string" and dir ~= "" then
      local norm = vim.fs.normalize(dir)
      if not seen_dirs[norm] then
        seen_dirs[norm] = true
        table.insert(dirs, norm)
      end
    end
  end

  local files = {}
  local seen_files = {}
  for _, dir in ipairs(dirs) do
    local handle = vim.uv.fs_scandir(dir)
    if handle then
      while true do
        local name, ftype = vim.uv.fs_scandir_next(handle)
        if not name then
          break
        end
        local is_log = name == "log" or vim.endswith(name, ".log")
        if is_log and (ftype == "file" or ftype == nil) then
          local full = vim.fs.normalize(vim.fs.joinpath(dir, name))
          if not seen_files[full] then
            local stat = vim.uv.fs_stat(full)
            if stat and stat.type == "file" then
              seen_files[full] = true
              table.insert(files, full)
            end
          end
        end
      end
    end
  end

  table.sort(files)
  return files
end

---@param opts? { delete?: boolean, notify?: boolean }
---@return { files: integer, bytes: integer, action: "deleted"|"truncated", message: string }
function M.clean(opts)
  opts = opts or {}
  local delete = opts.delete == true
  local action = delete and "deleted" or "truncated"
  local cleaned = 0
  local total_bytes = 0

  for _, path in ipairs(collect_log_files()) do
    local stat = vim.uv.fs_stat(path)
    if stat and stat.type == "file" then
      if delete then
        if vim.uv.fs_unlink(path) then
          cleaned = cleaned + 1
          total_bytes = total_bytes + (stat.size or 0)
        end
      elseif (stat.size or 0) > 0 then
        local fd = vim.uv.fs_open(path, "w", 420)
        if fd then
          vim.uv.fs_close(fd)
          cleaned = cleaned + 1
          total_bytes = total_bytes + stat.size
        end
      end
    end
  end

  local message
  if cleaned == 0 then
    message = "No Neovim log files needed cleaning."
  else
    message = ("CleanLogs: %s %d log file(s), reclaimed %s."):format(action, cleaned, format_bytes(total_bytes))
  end

  if opts.notify ~= false then
    vim.notify(message, vim.log.levels.INFO, { title = "Logs" })
  end

  return {
    files = cleaned,
    bytes = total_bytes,
    action = action,
    message = message,
  }
end

return M
