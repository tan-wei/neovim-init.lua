local all = require "user.snippets.all"
local c = require "user.snippets.c"
local cpp = require "user.snippets.cpp"
local gitcommit = require "user.snippets.gitcommit"
local lua = require "user.snippets.lua"
local markdown = require "user.snippets.markdown"
local rust = require "user.snippets.rust"
local tex = require "user.snippets.tex"
local typst = require "user.snippets.typst"

---@type { all: any[], c: any[], cpp: any[], gitcommit: any[], lua: any[], markdown: any[], rust: any[], tex: any[], typst: any[] }
local M = {
  all = all,
  c = c,
  cpp = cpp,
  gitcommit = gitcommit,
  lua = lua,
  markdown = markdown,
  rust = rust,
  tex = tex,
  typst = typst,
}

return M
