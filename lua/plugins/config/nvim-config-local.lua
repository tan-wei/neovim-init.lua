---@type LazyPluginSpec
local M = {
  "klen/nvim-config-local",
  lazy = false,
  priority = 1000,
  config = function()
    local config_local = require "config-local"
    local hash_map = require "config-local.hashmap"
    local project_config = require "util.project_config"
    local config_files = {
      ".nvim/nvim.lua",
      ".nvim.lua",
      ".nvimrc",
      ".exrc",
    }
    local hashfile = vim.fn.stdpath "data" .. "/config-local"

    local function config_path(filename)
      return vim.fs.joinpath(vim.fn.getcwd(), filename)
    end

    local function refresh_project_config_status()
      local filename = config_local.lookup and config_local.lookup() or nil
      if not filename then
        vim.g.project_config_local_active = false
        vim.g.project_config_local_file = nil
        vim.g.project_config_local_state = nil
      else
        local state = hash_map:init(hashfile):verify(filename)
        vim.g.project_config_local_active = state == "t"
        vim.g.project_config_local_file = filename
        vim.g.project_config_local_state = state
      end

      if package.loaded["lualine"] then
        pcall(function()
          require("lualine").refresh { place = { "statusline" } }
        end)
      end
    end

    local function create_project_config()
      local filename = config_local.lookup and config_local.lookup() or nil
      if filename then
        vim.notify("Project config already exists: " .. vim.fn.fnamemodify(filename, ":~:."), vim.log.levels.INFO)
        vim.cmd.edit(vim.fn.fnameescape(filename))
        return
      end

      filename = config_path(config_files[1])
      vim.fn.mkdir(vim.fn.fnamemodify(filename, ":h"), "p")

      vim.cmd.edit(vim.fn.fnameescape(filename))
      vim.api.nvim_buf_set_lines(0, 0, -1, false, vim.split(project_config.render_template(), "\n", { plain = true }))
      vim.bo.modified = true
      vim.notify(
        "Prepared unsaved project config: "
          .. vim.fn.fnamemodify(filename, ":~:.")
          .. " (update TODO fields, then :write)",
        vim.log.levels.INFO
      )
      refresh_project_config_status()
    end

    config_local.setup {
      config_files = config_files,
      hashfile = hashfile,
      autocommands_create = false,
      commands_create = true,
      silent = true,
      lookup_parents = true,
    }

    pcall(vim.api.nvim_del_user_command, "ConfigLocalCreate")
    vim.api.nvim_create_user_command("ConfigLocalCreate", create_project_config, {
      desc = "Prepare an unsaved project-local Neovim config",
    })

    local augroup = vim.api.nvim_create_augroup("config-local-local", { clear = true })
    local handled_config_local_finished = false

    local function notify_project_config_changed()
      vim.api.nvim_exec_autocmds("User", {
        pattern = "ProjectConfigChanged",
        modeline = false,
      })
    end

    vim.api.nvim_create_autocmd("User", {
      group = augroup,
      pattern = "ConfigLocalFinished",
      callback = function()
        handled_config_local_finished = true
        refresh_project_config_status()
        notify_project_config_changed()
      end,
    })

    vim.api.nvim_create_autocmd("DirChangedPre", {
      group = augroup,
      desc = "Reset project-local globals before changing directory",
      callback = function()
        project_config.reset_all()
      end,
    })

    vim.api.nvim_create_autocmd("DirChanged", {
      group = augroup,
      desc = "Source local configs",
      callback = function()
        handled_config_local_finished = false
        config_local.source()
        if not handled_config_local_finished then
          refresh_project_config_status()
          notify_project_config_changed()
        end
      end,
    })

    vim.api.nvim_create_autocmd("BufWritePost", {
      group = augroup,
      desc = "Confirm local configs",
      pattern = vim.tbl_map(function(file)
        return "**/" .. file
      end, config_files),
      nested = true,
      callback = function()
        handled_config_local_finished = false
        config_local.confirm()
        if not handled_config_local_finished then
          refresh_project_config_status()
          notify_project_config_changed()
        end
      end,
    })

    config_local.source()
  end,
}

return M
