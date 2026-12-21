--[[ Checks README.md and docs/*.md: the links (the file exists, and for a #anchor the heading
exists in that file, GitHub's anchor rules), and that no review note is left. Usage: luajit tests/check_docs.lua <tool dir> ]]

local root = arg[1] or "."

local function read(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local text = f:read("*a")
  f:close()
  return text
end

local function slug(heading)
  heading = heading:gsub("`", ""):lower()
  heading = heading:gsub("[^%w_%- ]", "")   -- drops punctuation and non-ASCII symbols
  return (heading:gsub(" ", "-"))
end

-- text without code blocks
local function prose(text)
  local out, incode = {}, false
  for line in (text .. "\n"):gmatch("(.-)\n") do
    if line:match("^```") then incode = not incode
    elseif not incode then out[#out + 1] = line end
  end
  return out
end

local function anchors(path)
  local text = read(path)
  if not text then return nil end
  local set = {}
  for _, line in ipairs(prose(text)) do
    local heading = line:match("^#+ (.*)$")
    if heading then set[slug(heading)] = true end
  end
  return set
end

local files = { "README.md" }
local list = io.popen('ls "' .. root .. '/docs"/*.md 2>/dev/null')
for path in list:lines() do files[#files + 1] = "docs/" .. path:match("([^/]+)$") end
list:close()

local errors, checked = 0, 0
for _, file in ipairs(files) do
  local text = read(root .. "/" .. file)
  local dir = file:match("^(.*)/[^/]*$") or ""
  for lineno, line in ipairs(prose(text)) do
    -- a review note (<!-- REVIEW: ... -->, also the mistyped <!REVIEW ...>) must not reach main
    if line:match("<!%-%-%s*REVIEW") or line:match("<!%s*REVIEW") then
      print(("  %s:%d: review note left in the docs: %s"):format(file, lineno, line:sub(1, 70)))
      errors = errors + 1
    end
    for target in line:gmatch("%]%(([^)]*)%)") do
      if not target:match("^%a+://") and not target:match("^mailto:") then
        checked = checked + 1
        local path, anchor = target:match("^([^#]*)#?(.*)$")
        local full = path == "" and file or ((dir ~= "" and dir .. "/" or "") .. path)
        full = full:gsub("/%./", "/")
        if not read(root .. "/" .. full) and not io.open(root .. "/" .. full) then
          print(("  %s:%d: no such file: %s"):format(file, lineno, target)); errors = errors + 1
        elseif anchor ~= "" then
          local set = anchors(root .. "/" .. full)
          if not set or not set[anchor] then
            print(("  %s:%d: no such heading: %s"):format(file, lineno, target)); errors = errors + 1
          end
        end
      end
    end
  end
end
print(("   %d links checked in %d files"):format(checked, #files))
os.exit(errors == 0 and 0 or 1)
