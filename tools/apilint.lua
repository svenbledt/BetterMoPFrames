-- 5.4.8 API gate. Lists every global each addon file reads or writes (via
-- `luac -l`) and fails on globals not proven to exist in the 5.4.8 client.
-- Usage, from the addon root: lua tools\apilint.lua [file.lua ...]

local ALLOWLIST = "tools/api548.txt"
local DENYLIST = "tools/retail_only.txt"
local TOC = "BetterMoPFrames.toc"
local LUAC = os.getenv("LUAC") or "luac"

local function readLines(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local lines = {}
  for line in f:lines() do lines[#lines + 1] = line end
  f:close()
  return lines
end

local function run(cmd)
  local p = io.popen(cmd .. " 2>&1")
  local out = p:read("*a")
  p:close()
  return out
end

local function shellQuote(s)
  return '"' .. s .. '"'
end

local function luacCommand(file)
  local cmd = shellQuote(LUAC) .. " -p -l " .. shellQuote(file)
  -- cmd.exe strips one outer quote pair when the line starts with a quote.
  if package.config:sub(1, 1) == "\\" then cmd = '"' .. cmd .. '"' end
  return cmd
end

local function loadAllowlist()
  local set = {}
  for _, line in ipairs(readLines(ALLOWLIST) or {}) do
    line = line:gsub("#.*$", "")
    for name in line:gmatch("[%a_][%w_]*") do set[name] = true end
  end
  return set
end

local function loadDenylist()
  local map = {}
  for _, line in ipairs(readLines(DENYLIST) or {}) do
    local name, reason = line:match("^%s*([%a_][%w_]*)%s+(.-)%s*$")
    if name and not line:match("^%s*#") then map[name] = reason end
  end
  return map
end

local function savedVariables()
  local set = {}
  for _, line in ipairs(readLines(TOC) or {}) do
    local list = line:match("^##%s*SavedVariables%w*:%s*(.-)%s*$")
    if list then
      for name in list:gmatch("[%a_][%w_]*") do set[name] = true end
    end
  end
  return set
end

local function addonFiles()
  local out = run('git ls-files --cached --others --exclude-standard -- "*.lua"')
  local files = {}
  for f in out:gmatch("[^\r\n]+") do
    if not f:match("^Libs/") and not f:match("^tests/") and not f:match("^tools/") then
      files[#files + 1] = f
    end
  end
  return files
end

local function globalsOf(file)
  local out = run(luacCommand(file))
  local refs, syntaxError = {}, nil
  for line in out:gmatch("[^\r\n]+") do
    local lineNo, op, name = line:match("%[(%d+)%]%s+([GS]ETGLOBAL)%s+[^;]*;%s*([%a_][%w_]*)")
    if op then
      refs[#refs + 1] = { line = tonumber(lineNo), op = op, name = name }
    elseif line:match("^luac:") or line:match(":%d+:") then
      syntaxError = syntaxError or line
    end
  end
  return refs, syntaxError
end

local function ownGlobal(name, saved)
  return saved[name] or name:match("^BetterMoPFrames") or name:match("^SLASH_")
    or name:match("^BINDING_")
end

local allow, deny, saved = loadAllowlist(), loadDenylist(), savedVariables()
local all = addonFiles()
local targets = { ... }
if #targets == 0 then targets = all end

local defined = {}
for _, f in ipairs(all) do
  for _, r in ipairs((globalsOf(f))) do
    if r.op == "SETGLOBAL" and ownGlobal(r.name, saved) then defined[r.name] = true end
  end
end

local problems = 0
local function report(file, line, msg)
  problems = problems + 1
  print(string.format("%s:%d: %s", file, line, msg))
end

for _, f in ipairs(targets) do
  local refs, err = globalsOf(f)
  if err then report(f, 0, "luac: " .. err) end
  for _, r in ipairs(refs) do
    if r.op == "SETGLOBAL" then
      if not ownGlobal(r.name, saved) then
        report(f, r.line, "writes global '" .. r.name .. "'; make it local or prefix it BetterMoPFrames")
      end
    elseif deny[r.name] then
      report(f, r.line, "'" .. r.name .. "' does not exist in 5.4.8: " .. deny[r.name])
    elseif not (allow[r.name] or defined[r.name] or ownGlobal(r.name, saved)) then
      report(f, r.line, "'" .. r.name .. "' is not in " .. ALLOWLIST
        .. "; verify it exists in the 5.4.8 client, then add it there")
    end
  end
end

if problems > 0 then
  print(string.format("\napilint: %d problem(s) in %d file(s) checked", problems, #targets))
  os.exit(1)
end
print(string.format("apilint: clean (%d file(s))", #targets))
