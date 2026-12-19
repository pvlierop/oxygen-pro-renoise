--[[============================================================================
Test runner for the Oxygen Pro 49 tool.

  cd <tool folder> && luajit tests/run.lua            (all tests)
  luajit tests/run.lua pattern                        (only files matching "pattern")

Each tests/test_*.lua file returns a list of { "name", function(env) ... end }.
Every test gets a fresh mock Renoise with main.lua loaded (see mock.lua).
============================================================================]]--

local TESTS_DIR = (debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$")) or "."
package.path = TESTS_DIR .. "/?.lua;" .. package.path

local mock = require("mock")
local filter = arg[1]

local write = io.write
local real_print, real_time = print, os.time

local function test_files()
  local files = {}
  local pipe = io.popen('ls "' .. TESTS_DIR .. '"')
  for name in pipe:lines() do
    if name:match("^test_.*%.lua$") and (not filter or name:find(filter, 1, true)) then
      files[#files + 1] = name
    end
  end
  pipe:close()
  table.sort(files)
  return files
end

local passed, failed, failures = 0, 0, {}

for _, file in ipairs(test_files()) do
  local tests = dofile(TESTS_DIR .. "/" .. file)
  write(file, "\n")
  for _, test in ipairs(tests) do
    local name, fn = test[1], test[2]
    local ok, err = pcall(function() fn(mock.new(), mock) end)
    -- mock.new() replaces print and os.time: put them back for the report
    print, os.time = real_print, real_time
    if ok then
      passed = passed + 1
      write("  ok    ", name, "\n")
    else
      failed = failed + 1
      failures[#failures + 1] = file .. ": " .. name
      write("  FAIL  ", name, "\n        ", tostring(err), "\n")
    end
  end
end

write(("\n%d passed, %d failed\n"):format(passed, failed))
if failed > 0 then
  for _, f in ipairs(failures) do write("  - ", f, "\n") end
  os.exit(1)
end
os.exit(0)
