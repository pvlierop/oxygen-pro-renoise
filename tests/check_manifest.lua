--[[ Checks manifest.xml against what Renoise and the Renoise tools site expect.
Usage: luajit tests/check_manifest.lua <tool dir> ]]

local root = arg[1] or "."
local function read(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local text = f:read("*a")
  f:close()
  return text
end

local xml = read(root .. "/manifest.xml")
if not xml then print("  no manifest.xml"); os.exit(1) end
xml = xml:gsub("<!%-%-.-%-%->", "")   -- comments

local function tag(name) return xml:match("<" .. name .. ">%s*(.-)%s*</" .. name .. ">") end

local errors = 0
local function fail(msg) print("  " .. msg); errors = errors + 1 end

for _, name in ipairs({ "Id", "ApiVersion", "Version", "Author", "Name" }) do
  if not tag(name) then fail("missing required tag <" .. name .. ">") end
end

local version = tag("Version")
if version and not tonumber(version) then fail("<Version> must be a number such as 0.80, not " .. version) end
if tag("ApiVersion") ~= "6.2" then fail("<ApiVersion> is " .. tostring(tag("ApiVersion")) .. ", expected 6.2 (Renoise 3.5)") end

local valid = {}
for name in ("Analysis Automation Bridge Coding Control Development DSP Editing Export Game Generator " ..
             "Hardware Import Instrument Integration Live MIDI Mixing Modulation Networking OSC Pattern " ..
             "Phrase Plugin Recording Rendering Sample Sequencer Slicing Tuning Workflow"):gmatch("%S+") do
  valid[name] = true
end
for category in (tag("Category") or ""):gmatch("[^,]+") do
  category = category:match("^%s*(.-)%s*$")
  if not valid[category] then fail("invalid <Category> name: " .. category) end
end

local platform = tag("Platform")
if platform then
  for p in platform:gmatch("[^,]+") do
    p = p:match("^%s*(.-)%s*$")
    if p ~= "Windows" and p ~= "Mac" and p ~= "Linux" then fail("unknown <Platform>: " .. p) end
  end
end

-- files named in the manifest must exist in the package
for _, name in ipairs({ "LicensePath", "ThumbnailPath", "CoverPath", "DocumentationPath" }) do
  local path = tag(name)
  if path and not read(root .. "/" .. path) then fail("<" .. name .. "> points to a missing file: " .. path) end
end

-- the images for the tools page: PNG, and the sizes the site expects
local function png_size(path)
  local data = read(root .. "/" .. path)
  if not data or data:sub(2, 4) ~= "PNG" then return nil end
  local function be(s) return s:byte(1) * 16777216 + s:byte(2) * 65536 + s:byte(3) * 256 + s:byte(4) end
  return be(data:sub(17, 20)), be(data:sub(21, 24))
end
for _, spec in ipairs({ { "CoverPath", 600, 350 }, { "ThumbnailPath", 120, 45 } }) do
  local path = tag(spec[1])
  if path then
    local w, h = png_size(path)
    if not w then fail(spec[1] .. " must be a PNG: " .. path)
    elseif w ~= spec[2] or h ~= spec[3] then
      fail(("%s should be %dx%d, is %dx%d"):format(spec[1], spec[2], spec[3], w, h))
    end
  end
end

print(("   manifest: %s %s, API %s"):format(tag("Id") or "?", version or "?", tag("ApiVersion") or "?"))
os.exit(errors == 0 and 0 or 1)
