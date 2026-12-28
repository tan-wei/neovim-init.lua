---@param path string
---@param patterns string[]
---@return string[]|nil
local function match_any(path, patterns)
  for _, pat in ipairs(patterns) do
    local captures = { path:match(pat) }
    if #captures > 0 then
      return captures
    end
  end
end

---@type LazyPluginSpec
local M = {
  "rgroli/other.nvim",
  main = "other-nvim",
  cmd = { "Other", "OtherSplit", "OtherVSplit", "OtherTabNew", "OtherClear" },
  opts = {
    mappings = {
      -- C++: tests/ or test/ -> source / header
      {
        pattern = function(path)
          return match_any(path, {
            "^(.*)/tests/(.*)_test%.cpp$",
            "^(.*)/test/(.*)_test%.cpp$",
            "^(.*)/tests/(.*)_test%.cc$",
            "^(.*)/test/(.*)_test%.cc$",
          })
        end,
        target = {
          { target = "%1/src/%2.cpp", context = "source" },
          { target = "%1/src/%2.cc", context = "source" },
          { target = "%1/include/%2.hpp", context = "header" },
          { target = "%1/include/%2.h", context = "header" },
          { target = "%1/%2.cpp", context = "source" },
          { target = "%1/%2.hpp", context = "header" },
        },
      },
      -- C++: same-directory *_test.{cpp,cc} -> source / header
      {
        pattern = function(path)
          if path:find("/tests/", 1, true) or path:find("/test/", 1, true) then
            return nil
          end
          return match_any(path, {
            "^(.*)/([^/]+)_test%.cpp$",
            "^(.*)/([^/]+)_test%.cc$",
          })
        end,
        target = {
          { target = "%1/%2.cpp", context = "source" },
          { target = "%1/%2.cc", context = "source" },
          { target = "%1/%2.hpp", context = "header" },
          { target = "%1/%2.h", context = "header" },
        },
      },
      -- C++: src/*.{cpp,cc} -> header / test
      {
        pattern = function(path)
          if path:match "_test%.cpp$" or path:match "_test%.cc$" then
            return nil
          end
          return match_any(path, {
            "^(.*)/src/(.*)%.cpp$",
            "^(.*)/src/(.*)%.cc$",
          })
        end,
        target = {
          { target = "%1/include/%2.hpp", context = "header" },
          { target = "%1/include/%2.h", context = "header" },
          { target = "%1/src/%2.hpp", context = "header" },
          { target = "%1/src/%2.h", context = "header" },
          { target = "%1/tests/%2_test.cpp", context = "test" },
          { target = "%1/test/%2_test.cpp", context = "test" },
          { target = "%1/src/%2_test.cpp", context = "test" },
        },
      },
      -- C++: flat *.{cpp,cc} -> header / test
      {
        pattern = function(path)
          if path:find("/src/", 1, true) or path:match "_test%.cpp$" or path:match "_test%.cc$" then
            return nil
          end
          return match_any(path, {
            "^(.*)/([^/]+)%.cpp$",
            "^(.*)/([^/]+)%.cc$",
          })
        end,
        target = {
          { target = "%1/%2.hpp", context = "header" },
          { target = "%1/%2.h", context = "header" },
          { target = "%1/%2_test.cpp", context = "test" },
          { target = "%1/tests/%2_test.cpp", context = "test" },
        },
      },
      -- C/C++: include/*.{hpp,h} -> source / test
      {
        pattern = function(path)
          return match_any(path, {
            "^(.*)/include/(.*)%.hpp$",
            "^(.*)/include/(.*)%.h$",
          })
        end,
        target = {
          { target = "%1/src/%2.cpp", context = "source" },
          { target = "%1/src/%2.cc", context = "source" },
          { target = "%1/src/%2.c", context = "source" },
          { target = "%1/tests/%2_test.cpp", context = "test" },
          { target = "%1/test/%2_test.cpp", context = "test" },
        },
      },
      -- C++: flat *.hpp -> source / test
      {
        pattern = function(path)
          if path:find("/include/", 1, true) then
            return nil
          end
          return match_any(path, { "^(.*)/([^/]+)%.hpp$" })
        end,
        target = {
          { target = "%1/%2.cpp", context = "source" },
          { target = "%1/%2.cc", context = "source" },
          { target = "%1/%2_test.cpp", context = "test" },
          { target = "%1/tests/%2_test.cpp", context = "test" },
        },
      },
      -- C: tests/ or test/ *_test.c -> source / header
      {
        pattern = function(path)
          return match_any(path, {
            "^(.*)/tests/(.*)_test%.c$",
            "^(.*)/test/(.*)_test%.c$",
          })
        end,
        target = {
          { target = "%1/src/%2.c", context = "source" },
          { target = "%1/include/%2.h", context = "header" },
          { target = "%1/%2.c", context = "source" },
          { target = "%1/%2.h", context = "header" },
        },
      },
      -- C: same-directory *_test.c -> source / header
      {
        pattern = function(path)
          if path:find("/tests/", 1, true) or path:find("/test/", 1, true) then
            return nil
          end
          return match_any(path, { "^(.*)/([^/]+)_test%.c$" })
        end,
        target = {
          { target = "%1/%2.c", context = "source" },
          { target = "%1/%2.h", context = "header" },
        },
      },
      -- C: src/*.c -> header / test
      {
        pattern = function(path)
          if path:match "_test%.c$" then
            return nil
          end
          return match_any(path, { "^(.*)/src/(.*)%.c$" })
        end,
        target = {
          { target = "%1/include/%2.h", context = "header" },
          { target = "%1/src/%2.h", context = "header" },
          { target = "%1/tests/%2_test.c", context = "test" },
          { target = "%1/src/%2_test.c", context = "test" },
        },
      },
      -- C: flat *.c -> header / test
      {
        pattern = function(path)
          if path:find("/src/", 1, true) or path:match "_test%.c$" then
            return nil
          end
          return match_any(path, { "^(.*)/([^/]+)%.c$" })
        end,
        target = {
          { target = "%1/%2.h", context = "header" },
          { target = "%1/%2_test.c", context = "test" },
          { target = "%1/tests/%2_test.c", context = "test" },
        },
      },
      -- C/C++: flat *.h -> source / test
      {
        pattern = function(path)
          if path:find("/include/", 1, true) then
            return nil
          end
          return match_any(path, { "^(.*)/([^/]+)%.h$" })
        end,
        target = {
          { target = "%1/%2.c", context = "source" },
          { target = "%1/%2.cpp", context = "source" },
          { target = "%1/%2.cc", context = "source" },
          { target = "%1/%2_test.c", context = "test" },
          { target = "%1/%2_test.cpp", context = "test" },
        },
      },
      -- Rust: nested src/<dir>/<name>.rs -> test / benchmark / example
      {
        pattern = "^(.*)/src/(.+)/([^/]+)%.rs$",
        target = {
          { target = "%1/tests/%2/test_%3.rs", context = "test" },
          { target = "%1/tests/%2/%3.rs", context = "test" },
          { target = "%1/benches/%2/bench_%3.rs", context = "benchmark" },
          { target = "%1/examples/%2/ex_%3.rs", context = "example" },
        },
      },
      -- Rust: top-level src/<name>.rs -> test / benchmark / example
      {
        pattern = "^(.*)/src/([^/]+)%.rs$",
        target = {
          { target = "%1/tests/test_%2.rs", context = "test" },
          { target = "%1/tests/%2.rs", context = "test" },
          { target = "%1/benches/bench_%2.rs", context = "benchmark" },
          { target = "%1/examples/ex_%2.rs", context = "example" },
        },
      },
      -- Rust: nested tests/benches/examples -> src
      {
        pattern = function(path)
          return match_any(path, {
            "^(.*)/tests/(.+)/test_([^/]+)%.rs$",
            "^(.*)/tests/(.+)/([^/]+)%.rs$",
            "^(.*)/benches/(.+)/bench_([^/]+)%.rs$",
            "^(.*)/examples/(.+)/ex_([^/]+)%.rs$",
          })
        end,
        target = "%1/src/%2/%3.rs",
        context = "source",
      },
      -- Rust: top-level tests/benches/examples -> src
      {
        pattern = function(path)
          return match_any(path, {
            "^(.*)/tests/test_([^/]+)%.rs$",
            "^(.*)/tests/([^/]+)%.rs$",
            "^(.*)/benches/bench_([^/]+)%.rs$",
            "^(.*)/examples/ex_([^/]+)%.rs$",
          })
        end,
        target = "%1/src/%2.rs",
        context = "source",
      },
      -- Python: nested tests/<dir>/test_<name>.py or <name>_test.py -> source
      {
        pattern = function(path)
          return match_any(path, {
            "^(.*)/tests/(.+)/test_([^/]+)%.py$",
            "^(.*)/tests/(.+)/([^/]+)_test%.py$",
          })
        end,
        target = {
          { target = "%1/src/%2/%3.py", context = "source" },
          { target = "%1/%2/%3.py", context = "source" },
        },
      },
      -- Python: top-level tests/test_<name>.py or <name>_test.py -> source
      {
        pattern = function(path)
          return match_any(path, {
            "^(.*)/tests/test_([^/]+)%.py$",
            "^(.*)/tests/([^/]+)_test%.py$",
          })
        end,
        target = {
          { target = "%1/src/%2.py", context = "source" },
          { target = "%1/%2.py", context = "source" },
        },
      },
      -- Python: same-directory test_<name>.py or <name>_test.py -> source
      {
        pattern = function(path)
          if path:find("/tests/", 1, true) then
            return nil
          end
          return match_any(path, {
            "^(.*)/test_([^/]+)%.py$",
            "^(.*)/([^/]+)_test%.py$",
          })
        end,
        target = "%1/%2.py",
        context = "source",
      },
      -- Python: nested src/<dir>/<name>.py -> test
      {
        pattern = function(path)
          if path:match "/test_[^/]+%.py$" or path:match "_test%.py$" then
            return nil
          end
          return match_any(path, { "^(.*)/src/(.+)/([^/]+)%.py$" })
        end,
        target = {
          { target = "%1/tests/%2/test_%3.py", context = "test" },
          { target = "%1/tests/test_%3.py", context = "test" },
        },
      },
      -- Python: top-level src/<name>.py -> test
      {
        pattern = function(path)
          if path:match "/test_[^/]+%.py$" or path:match "_test%.py$" then
            return nil
          end
          return match_any(path, { "^(.*)/src/([^/]+)%.py$" })
        end,
        target = {
          { target = "%1/tests/test_%2.py", context = "test" },
          { target = "%1/tests/%2_test.py", context = "test" },
        },
      },
      -- Python: non-src <dir>/<name>.py -> test
      {
        pattern = function(path)
          if
            path:find("/src/", 1, true)
            or path:find("/tests/", 1, true)
            or path:match "/test_[^/]+%.py$"
            or path:match "_test%.py$"
          then
            return nil
          end
          return match_any(path, { "^(.*)/([^/]+)%.py$" })
        end,
        target = {
          { target = "%1/tests/test_%2.py", context = "test" },
          { target = "%1/test_%2.py", context = "test" },
        },
      },
      -- Go: <name>.go <-> <name>_test.go
      {
        pattern = function(path)
          if path:match "_test%.go$" then
            return nil
          end
          return match_any(path, { "^(.*)%.go$" })
        end,
        target = "%1_test.go",
        context = "test",
      },
      {
        pattern = "^(.*)_test%.go$",
        target = "%1.go",
        context = "source",
      },
      -- Lua: lua/<rel>.lua <-> tests/<rel>_{spec,test}.lua / spec/<rel>_spec.lua
      {
        pattern = function(path)
          if path:match "_spec%.lua$" or path:match "_test%.lua$" then
            return nil
          end
          return match_any(path, { "^(.*)/lua/(.*)%.lua$" })
        end,
        target = {
          { target = "%1/tests/%2_spec.lua", context = "test" },
          { target = "%1/tests/%2_test.lua", context = "test" },
          { target = "%1/spec/%2_spec.lua", context = "test" },
        },
      },
      {
        pattern = function(path)
          return match_any(path, {
            "^(.*)/tests/(.*)_spec%.lua$",
            "^(.*)/tests/(.*)_test%.lua$",
            "^(.*)/spec/(.*)_spec%.lua$",
          })
        end,
        target = "%1/lua/%2.lua",
        context = "source",
      },
    },
    showMissingFiles = true,
    rememberBuffers = true,
    style = {
      border = "rounded",
    },
  },
}

return M
