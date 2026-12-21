local _, ns = ...

local LibSerialize = LibStub("LibSerialize")
local LibDeflate = LibStub("LibDeflate")

local SCHEMA_VERSION = 1
local DEFAULT_PROFILE = "Default"
local EXPORT_PREFIX = "!BMF1!"
local MAX_IMPORT_DEPTH = 16

local function applyDefaults(target, defaults)
  for k, v in pairs(defaults) do
    if type(v) == "table" then
      if type(target[k]) ~= "table" then target[k] = {} end
      applyDefaults(target[k], v)
    elseif target[k] == nil then
      target[k] = v
    end
  end
end
ns.applyDefaults = applyDefaults

local function deepCopy(value)
  if type(value) ~= "table" then return value end
  local out = {}
  for k, v in pairs(value) do out[k] = deepCopy(v) end
  return out
end

-- Exports carry only what differs from defaults, so strings stay short and
-- players pick up new defaults for settings they never touched.
local function withoutDefaults(values, defaults)
  local out = {}
  for k, v in pairs(values) do
    local d = defaults and defaults[k]
    if type(v) == "table" then
      local sub = withoutDefaults(v, type(d) == "table" and d or nil)
      if next(sub) ~= nil then out[k] = sub end
    elseif v ~= d then
      out[k] = v
    end
  end
  return out
end

local function characterKey()
  return UnitName("player") .. " - " .. GetRealmName()
end

local function bindModules()
  local profile = ns.db.profiles[ns.profileName]
  profile.modules = profile.modules or {}
  for _, name in ipairs(ns.moduleOrder) do
    local mod = ns.modules[name]
    profile.modules[name] = profile.modules[name] or {}
    applyDefaults(profile.modules[name], mod.defaults)
    mod.db = profile.modules[name]
  end
end

function ns:LoadDB()
  BetterMoPFramesDB = BetterMoPFramesDB or {}
  local db = BetterMoPFramesDB
  db.schemaVersion = db.schemaVersion or SCHEMA_VERSION
  db.profiles = db.profiles or {}
  db.profileKeys = db.profileKeys or {}
  self.db = db

  local key = characterKey()
  local name = db.profileKeys[key]
  if not name or not db.profiles[name] then name = DEFAULT_PROFILE end
  db.profiles[name] = db.profiles[name] or {}
  db.profileKeys[key] = name
  self.profileName = name
  bindModules()
end

function ns:GetProfileName()
  return self.profileName
end

function ns:GetProfileNames()
  local names = {}
  for name in pairs(self.db.profiles) do names[#names + 1] = name end
  table.sort(names)
  return names
end

local function switchTo(name)
  ns.db.profileKeys[characterKey()] = name
  ns.profileName = name
  bindModules()
  ns:EachModule("OnProfileChanged")
end

-- Modules re-layout secure frames on a profile change, which combat forbids.
function ns:SetProfile(name)
  if InCombatLockdown() then return false, "in combat" end
  if type(name) ~= "string" or name == "" then return false, "invalid name" end
  self.db.profiles[name] = self.db.profiles[name] or {}
  switchTo(name)
  return true
end

function ns:CopyProfile(from)
  if InCombatLockdown() then return false, "in combat" end
  local source = self.db.profiles[from]
  if not source then return false, "no such profile" end
  if from == self.profileName then return false, "same profile" end
  self.db.profiles[self.profileName] = deepCopy(source)
  switchTo(self.profileName)
  return true
end

function ns:ResetProfile()
  if InCombatLockdown() then return false, "in combat" end
  self.db.profiles[self.profileName] = {}
  switchTo(self.profileName)
  return true
end

function ns:DeleteProfile(name)
  if name == self.profileName then return false, "profile in use" end
  if not self.db.profiles[name] then return false, "no such profile" end
  self.db.profiles[name] = nil
  for key, used in pairs(self.db.profileKeys) do
    if used == name then self.db.profileKeys[key] = nil end
  end
  return true
end

function ns:ExportProfile(name)
  name = name or self.profileName
  local profile = self.db.profiles[name]
  if not profile then return nil, "no such profile" end
  local modules = {}
  for modName, values in pairs(profile.modules or {}) do
    local mod = self.modules[modName]
    local stripped = withoutDefaults(values, mod and mod.defaults)
    if next(stripped) ~= nil then modules[modName] = stripped end
  end
  local payload = { schemaVersion = self.db.schemaVersion, modules = modules }
  local packed = LibDeflate:CompressDeflate(LibSerialize:Serialize(payload))
  return EXPORT_PREFIX .. LibDeflate:EncodeForPrint(packed)
end

-- Imports are untrusted text from other players: only plain data survives.
local function sanitize(value, depth)
  local t = type(value)
  if t == "string" or t == "number" or t == "boolean" then return value end
  if t ~= "table" or depth > MAX_IMPORT_DEPTH then return nil end
  local out = {}
  for k, v in pairs(value) do
    local kt = type(k)
    if kt == "string" or kt == "number" then
      out[k] = sanitize(v, depth + 1)
    end
  end
  return out
end

function ns:DecodeProfile(text)
  if type(text) ~= "string" then return nil, "not a string" end
  text = text:gsub("^%s+", ""):gsub("%s+$", "")
  if text:sub(1, #EXPORT_PREFIX) ~= EXPORT_PREFIX then return nil, "not a BetterMoPFrames profile" end
  local packed = LibDeflate:DecodeForPrint(text:sub(#EXPORT_PREFIX + 1))
  local serialized = packed and LibDeflate:DecompressDeflate(packed)
  if not serialized then return nil, "corrupt profile string" end
  local ok, payload = LibSerialize:Deserialize(serialized)
  if not ok or type(payload) ~= "table" or type(payload.modules) ~= "table" then
    return nil, "corrupt profile string"
  end
  if type(payload.schemaVersion) ~= "number" or payload.schemaVersion > SCHEMA_VERSION then
    return nil, "profile is from a newer BetterMoPFrames"
  end
  return { modules = sanitize(payload.modules, 1) }
end

function ns:ImportProfile(text, name)
  if type(name) ~= "string" or name == "" then return false, "invalid name" end
  if self.db.profiles[name] then return false, "profile already exists" end
  local profile, err = self:DecodeProfile(text)
  if not profile then return false, err end
  self.db.profiles[name] = profile
  return true
end
