local _, ns = ...

local LibSerialize = LibStub("LibSerialize")
local LibDeflate = LibStub("LibDeflate")

local SCHEMA_VERSION = 2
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

-- Schema 2 (owner, 2026-12-23) turned merchant repair and junk selling on; data from before keeps them off.
local V2_KEPT_OFF = { "dialogs.options.autoRepair", "dialogs.options.autoSellJunk" }

local function migrate(modules, from)
  if from >= 2 then return end
  if type(modules.UnitFrames) ~= "table" then modules.UnitFrames = {} end
  local uf = modules.UnitFrames
  if type(uf.overrides) ~= "table" then uf.overrides = {} end
  for _, key in ipairs(V2_KEPT_OFF) do
    if uf.overrides[key] == nil then uf.overrides[key] = false end
  end
end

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

local function characterEntry()
  local key = characterKey()
  local entry = ns.db.characters[key]
  if type(entry) ~= "table" then
    entry = { profile = DEFAULT_PROFILE, bySpec = false }
    ns.db.characters[key] = entry
  end
  entry.specProfiles = entry.specProfiles or {}
  return entry
end

local function activeGroup()
  return GetActiveSpecGroup() or 1
end

local function resolveProfile()
  local entry = characterEntry()
  local name = entry.profile
  if entry.bySpec then name = entry.specProfiles[activeGroup()] or name end
  if type(name) ~= "string" or name == "" then name = DEFAULT_PROFILE end
  ns.db.profiles[name] = ns.db.profiles[name] or {}
  return name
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

local function switchTo(name, notify)
  ns.profileName = name
  bindModules()
  if notify then ns:EachModule("OnProfileChanged") end
end

function ns:LoadDB()
  BetterMoPFramesDB = BetterMoPFramesDB or {}
  local db = BetterMoPFramesDB
  db.profiles = db.profiles or {}
  local from = db.schemaVersion or SCHEMA_VERSION
  for _, profile in pairs(db.profiles) do
    if type(profile) == "table" then
      if type(profile.modules) ~= "table" then profile.modules = {} end
      migrate(profile.modules, from)
    end
  end
  db.schemaVersion = SCHEMA_VERSION
  db.characters = db.characters or {}
  self.db = db
  switchTo(resolveProfile(), false)
end

-- The active spec group is not trusted before PLAYER_LOGIN, so login settles
-- it again; modules are not enabled yet, so nothing is notified.
function ns:SettleProfile()
  local name = resolveProfile()
  if name ~= self.profileName then switchTo(name, false) end
end

local refreshPending = false

-- Modules re-layout secure frames on a profile change, which combat forbids,
-- so a spec-driven change waits for PLAYER_REGEN_ENABLED.
function ns:RefreshProfile()
  if InCombatLockdown() then
    refreshPending = true
    return false, "in combat"
  end
  refreshPending = false
  local name = resolveProfile()
  if name ~= self.profileName then switchTo(name, true) end
  return true
end

ns:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED", function() ns:RefreshProfile() end)
ns:RegisterEvent("PLAYER_REGEN_ENABLED", function()
  if refreshPending then ns:RefreshProfile() end
end)

function ns:GetProfileName()
  return self.profileName
end

function ns:GetProfileNames()
  local names = {}
  for name in pairs(self.db.profiles) do names[#names + 1] = name end
  table.sort(names)
  return names
end

local function validName(name)
  return type(name) == "string" and name ~= ""
end

-- With spec profiles on, choosing a profile assigns it to the active spec group.
function ns:SetProfile(name)
  if InCombatLockdown() then return false, "in combat" end
  if not validName(name) then return false, "invalid name" end
  self.db.profiles[name] = self.db.profiles[name] or {}
  local entry = characterEntry()
  if entry.bySpec then
    entry.specProfiles[activeGroup()] = name
  else
    entry.profile = name
  end
  switchTo(name, true)
  return true
end

function ns:GetSpecProfiles()
  local entry = characterEntry()
  return entry.bySpec, entry.specProfiles[1] or entry.profile, entry.specProfiles[2] or entry.profile
end

function ns:SetSpecProfilesEnabled(enabled)
  if InCombatLockdown() then return false, "in combat" end
  local entry = characterEntry()
  entry.bySpec = enabled and true or false
  return self:RefreshProfile()
end

function ns:SetSpecProfile(group, name)
  if InCombatLockdown() then return false, "in combat" end
  if group ~= 1 and group ~= 2 then return false, "invalid spec group" end
  if not validName(name) then return false, "invalid name" end
  self.db.profiles[name] = self.db.profiles[name] or {}
  characterEntry().specProfiles[group] = name
  return self:RefreshProfile()
end

function ns:CopyProfile(from)
  if InCombatLockdown() then return false, "in combat" end
  local source = self.db.profiles[from]
  if not source then return false, "no such profile" end
  if from == self.profileName then return false, "same profile" end
  self.db.profiles[self.profileName] = deepCopy(source)
  switchTo(self.profileName, true)
  return true
end

function ns:ResetProfile()
  if InCombatLockdown() then return false, "in combat" end
  self.db.profiles[self.profileName] = {}
  switchTo(self.profileName, true)
  return true
end

-- Characters pointing at a deleted profile fall back to Default on next resolve.
function ns:DeleteProfile(name)
  if name == self.profileName then return false, "profile in use" end
  if not self.db.profiles[name] then return false, "no such profile" end
  self.db.profiles[name] = nil
  for _, entry in pairs(self.db.characters) do
    if entry.profile == name then entry.profile = DEFAULT_PROFILE end
    for group, used in pairs(entry.specProfiles or {}) do
      if used == name then entry.specProfiles[group] = nil end
    end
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
  local modules = sanitize(payload.modules, 1)
  migrate(modules, payload.schemaVersion)
  return { modules = modules }
end

function ns:ImportProfile(text, name)
  if type(name) ~= "string" or name == "" then return false, "invalid name" end
  if self.db.profiles[name] then return false, "profile already exists" end
  local profile, err = self:DecodeProfile(text)
  if not profile then return false, err end
  self.db.profiles[name] = profile
  return true
end
