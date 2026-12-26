---@class ColorschemeRegistry
local M = {}

local colorschemes = {}

---@param names string|string[]
function M.register(names)
  if type(names) == "table" then
    for index = 1, #names do
      colorschemes[#colorschemes + 1] = names[index]
    end
  elseif type(names) == "string" then
    colorschemes[#colorschemes + 1] = names
  end
end

---@return string[]
function M.all()
  return colorschemes
end

---@return string[]
function M.sync_global()
  vim.g.available_colorschemes = colorschemes
  return colorschemes
end

--- Open a fuzzy-filterable live-preview colorscheme picker limited strictly
--- to colorschemes registered via `M.register()`.
function M.pick()
  local ok_snacks, snacks = pcall(require, "snacks")
  if not ok_snacks or not snacks.picker then
    vim.notify("snacks.picker is not available", vim.log.levels.WARN, { title = "Colorschemes" })
    return
  end

  local current = vim.g.colors_name
  local seen = {}
  local items = {}

  for _, name in ipairs(colorschemes) do
    if type(name) == "string" and name ~= "" and not seen[name] then
      seen[name] = true
      local item = { text = name }
      if name == current then
        table.insert(items, 1, item)
      else
        table.insert(items, item)
      end
    end
  end

  if #items == 0 then
    vim.notify("No registered colorschemes found", vim.log.levels.WARN, { title = "Colorschemes" })
    return
  end

  local orig_scheme = current or "default"
  local orig_bg = vim.o.background
  local last_applied = orig_scheme
  local confirmed = false

  local function apply(name)
    local ok = pcall(vim.cmd.colorscheme, name)
    if ok then
      last_applied = name
    end
    return ok
  end

  snacks.picker.pick {
    title = ("Colorschemes (%d)"):format(#items),
    items = items,
    format = "text",
    layout = {
      preset = "vscode",
    },
    on_change = function(_, item)
      if not item or not item.text or item.text == last_applied then
        return
      end
      local target = item.text
      vim.schedule(function()
        if not confirmed then
          apply(target)
        end
      end)
    end,
    confirm = function(picker, item)
      confirmed = true
      picker:close()
      if item and item.text then
        local target = item.text
        vim.schedule(function()
          if apply(target) and package.loaded["colorscheme-randomizer"] then
            local ok_rand, randomizer = pcall(require, "colorscheme-randomizer")
            if ok_rand and type(randomizer.result) == "table" then
              randomizer.result.curr_colorscheme = target
            end
          end
        end)
      end
    end,
    on_close = function()
      if confirmed then
        return
      end
      vim.schedule(function()
        if vim.g.colors_name ~= orig_scheme then
          pcall(vim.cmd.colorscheme, orig_scheme)
        end
        if vim.o.background ~= orig_bg then
          vim.o.background = orig_bg
        end
      end)
    end,
  }
end

return M
