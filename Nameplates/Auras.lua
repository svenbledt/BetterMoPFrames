local _, ns = ...

-- Your debuffs and anyone's crowd control on enemy plates, keyed by GUID (plates have no unit): exact from
-- UnitAura, else from your combat log with durations learnt by UnitAura (DragonUI's method, MIT).
local Auras = {}
ns.PlateAuras = Auras
Auras.Store, Auras.guid, Auras.plateOf, Auras.durations = {}, {}, {}, {}

-- Crowd control shown whoever cast it (MoP spell IDs).
local CC = {
  [118] = true, [28272] = true, [28271] = true, [61305] = true, [61721] = true, [61780] = true, -- Polymorph
  [51514] = true, [5782] = true, [118699] = true, [6770] = true, [2094] = true, [33786] = true, [853] = true,
  [3355] = true, [20066] = true, [9484] = true, [8122] = true, [710] = true, [1776] = true, [408] = true,
  [1833] = true, [339] = true, [122] = true, [2637] = true, [605] = true, [115078] = true, [132169] = true,
  [44572] = true, [6358] = true, [5484] = true, [6789] = true, [5211] = true, [22570] = true, [19503] = true,
  [19386] = true, [15487] = true, [47476] = true, [108194] = true, [10326] = true, [107079] = true,
}
Auras.CC = CC
local MINE = { player = true, pet = true, vehicle = true }

function Auras:Changed(guid) end

function Auras:Bind(plate, guid)
  local old = self.guid[plate]
  if old == guid then return end
  if old and self.plateOf[old] == plate then self.plateOf[old] = nil end
  if guid then
    local other = self.plateOf[guid]
    if other then self.guid[other] = nil end
    self.plateOf[guid] = plate
  end
  self.guid[plate] = guid
  self:Changed(old)
  self:Changed(guid)
end

function Auras:ScanUnit(unit)
  local guid = UnitGUID(unit)
  if not guid then return end
  local found = {}
  for i = 1, 40 do
    local name, _, icon, count, _, duration, expires, caster, _, _, spellId = UnitAura(unit, i, "HARMFUL")
    if not name then break end
    local mine = MINE[caster]
    if mine then self.durations[spellId] = duration end
    if mine or CC[spellId] then
      found[spellId] = { icon = icon, count = count or 0, duration = duration or 0, expires = expires or 0 }
    end
  end
  self.Store[guid] = next(found) and found or nil
  self:Changed(guid)
end

-- A combat-log target is bound to a plate only when exactly one shown plate can carry its name.
local function bindByName(guid, name)
  if not name or Auras.plateOf[guid] then return end
  local match
  for plate, p in pairs(ns.Nameplates.plates) do
    local bound = Auras.guid[plate]
    if plate:IsShown() and p.name:GetText() == name and (bound == nil or bound == guid) then
      if match then return end
      match = plate
    end
  end
  if match then Auras:Bind(match, guid) end
end

function Auras:Combat(_, sub, _, src, _, _, _, dst, dstName, _, _, spellId, _, _, auraType)
  if sub == "UNIT_DIED" or sub == "UNIT_DESTROYED" then
    if self.Store[dst] then
      self.Store[dst] = nil
      self:Changed(dst)
    end
    return
  end
  if src ~= UnitGUID("player") or auraType ~= "DEBUFF" then return end
  if sub == "SPELL_AURA_APPLIED" or sub == "SPELL_AURA_REFRESH" then
    local duration = self.durations[spellId] or 0
    local store = self.Store[dst] or {}
    self.Store[dst] = store
    store[spellId] = { icon = GetSpellTexture(spellId), count = 0, duration = duration,
      expires = duration > 0 and GetTime() + duration or 0 }
    bindByName(dst, dstName)
    self:Changed(dst)
  elseif sub == "SPELL_AURA_REMOVED" then
    local store = self.Store[dst]
    if store and store[spellId] then
      store[spellId] = nil
      if not next(store) then self.Store[dst] = nil end
      self:Changed(dst)
    end
  end
end

-- Target and mouseover plates, read in the same pass as the target border.
function Auras:Sync()
  local hasTarget = UnitExists("target")
  for plate, p in pairs(ns.Nameplates.plates) do
    if plate:IsShown() then
      if hasTarget and plate:GetAlpha() > 0.99 then self:Bind(plate, UnitGUID("target")) end
      if p.highlight:IsShown() and UnitExists("mouseover") then self:Bind(plate, UnitGUID("mouseover")) end
    end
  end
end
hooksecurefunc(ns.PlateStyle, "Sync", function() Auras:Sync() end)

local function on(event, fn)
  ns:RegisterEvent(event, function(...)
    if ns.Nameplates.active then fn(...) end
  end)
end
on("PLAYER_TARGET_CHANGED", function() Auras:ScanUnit("target") end)
on("PLAYER_FOCUS_CHANGED", function() Auras:ScanUnit("focus") end)
on("UPDATE_MOUSEOVER_UNIT", function() Auras:ScanUnit("mouseover") end)
on("UNIT_AURA", function(_, unit)
  if unit == "target" or unit == "focus" or unit == "mouseover" then Auras:ScanUnit(unit) end
end)
on("COMBAT_LOG_EVENT_UNFILTERED", function(_, ...) Auras:Combat(...) end)

ns.Nameplates:OnPlate(function(plate)
  plate:HookScript("OnHide", function() Auras:Bind(plate, nil) end)
end)
