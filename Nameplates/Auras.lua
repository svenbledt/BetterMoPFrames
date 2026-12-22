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
local GAP = 3

ns.UF:RegisterSkin({ key = "plateAuras", module = "Nameplates", label = "Auras",
  defaults = { size = { icon = 20 }, layout = { perRow = 5 }, text = { time = 10 },
    options = { show = true, cc = true, offsetY = 4 } } })
ns.Settings:Register("plateAuras", {
  { key = "options.show", kind = "check", label = "Show your debuffs", group = "visibility", scope = "look" },
  { key = "options.cc", kind = "check", label = "Show crowd control from anyone", group = "visibility", scope = "look" },
  { key = "size.icon", kind = "slider", label = "Icon size", min = 12, max = 40, step = 1, group = "size", scope = "look" },
  { key = "layout.perRow", kind = "slider", label = "Icons per row", min = 1, max = 10, step = 1, group = "size", scope = "look" },
  { key = "options.offsetY", kind = "slider", label = "Height above the name", min = -20, max = 40, step = 1,
    group = "position", scope = "look" },
  { key = "text.time", kind = "slider", label = "Time text size", min = 6, max = 16, step = 1, group = "text", scope = "look" },
})
local function get(path) return ns.UF:Get("plateAuras", path) end

local function timeText(left)
  if left >= 3600 then return format("%dh", math.ceil(left / 3600)) end
  if left >= 60 then return format("%dm", math.ceil(left / 60)) end
  return format("%d", math.ceil(left))
end

local function shade(icon, aura, now)
  if aura.duration <= 0 then
    icon.swipe:Hide()
    return
  end
  local progress = (now - (aura.expires - aura.duration)) / aura.duration
  icon.swipe:SetHeight(math.max(0.00001, icon.size * math.max(0, math.min(1, progress))))
  icon.swipe:Show()
end

local function newIcon(plate)
  local icon = CreateFrame("Frame", nil, plate)
  icon.tex = icon:CreateTexture(nil, "ARTWORK")
  icon.tex:SetAllPoints(icon)
  icon.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  icon.border = icon:CreateTexture(nil, "BACKGROUND")
  icon.border:SetTexture("Interface\\Buttons\\WHITE8X8")
  icon.border:SetVertexColor(0, 0, 0, 1)
  icon.border:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
  icon.border:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
  -- A plain shade growing down instead of a Cooldown swirl, which goes stale on moving plates (DragonUI, MIT).
  icon.swipe = icon:CreateTexture(nil, "OVERLAY")
  icon.swipe:SetTexture("Interface\\Buttons\\WHITE8X8")
  icon.swipe:SetVertexColor(0, 0, 0, 0.65)
  icon.swipe:SetPoint("TOPLEFT", icon, "TOPLEFT", 0, 0)
  icon.swipe:SetPoint("TOPRIGHT", icon, "TOPRIGHT", 0, 0)
  icon.top = CreateFrame("Frame", nil, icon)
  icon.top:SetAllPoints(icon)
  icon.top:SetFrameLevel(icon:GetFrameLevel() + 1)
  icon.time = icon.top:CreateFontString(nil, "OVERLAY")
  icon.time:SetPoint("CENTER", icon, "CENTER", 0, 0)
  icon.count = icon.top:CreateFontString(nil, "OVERLAY")
  icon.count:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, 0)
  icon.count:SetFont(ns.Media.Font("Fonts\\FRIZQT__.TTF"), 9, "OUTLINE")
  return icon
end

-- The bound GUID's auras, soonest to expire first (no timer last).
function Auras:For(plate)
  local store = self.Store[self.guid[plate]]
  local list = {}
  for _, aura in pairs(store or {}) do list[#list + 1] = aura end
  table.sort(list, function(x, y) return (x.expires > 0 and x.expires or math.huge) < (y.expires > 0 and y.expires or math.huge) end)
  return list
end

function Auras:Render(plate)
  local p = ns.Nameplates.plates[plate]
  if not p or not p.bg then return end
  local kind = ns.PlateStyle.Kind(p)
  local list = (get("options.show") and kind ~= "friendly" and kind ~= "friendlyPlayer") and self:For(plate) or {}
  p.auraIcons = p.auraIcons or {}
  local size, perRow, now = get("size.icon"), get("layout.perRow"), GetTime()
  for i, aura in ipairs(list) do
    local icon = p.auraIcons[i] or newIcon(plate)
    p.auraIcons[i] = icon
    local row, col = math.floor((i - 1) / perRow), (i - 1) % perRow
    local inRow = math.min(perRow, #list - row * perRow)
    -- Rescans come many times a second (mouseover); touching only what changed keeps icons from flashing.
    local x, y = (col - (inRow - 1) / 2) * (size + GAP), get("options.offsetY") + row * (size + GAP)
    if icon.size ~= size or icon.x ~= x or icon.y ~= y then
      icon.size, icon.x, icon.y = size, x, y
      icon:SetSize(size, size)
      icon:ClearAllPoints()
      icon:SetPoint("BOTTOM", p.name, "TOP", x, y)
    end
    if icon.path ~= aura.icon then
      icon.path = aura.icon
      icon.tex:SetTexture(aura.icon)
    end
    icon.count:SetText(aura.count > 1 and tostring(aura.count) or "")
    local font, face = get("text.time"), ns.Media.Font("Fonts\\FRIZQT__.TTF")
    if icon.font ~= font or icon.face ~= face then
      icon.font, icon.face = font, face
      icon.time:SetFont(face, font, "OUTLINE")
      icon.count:SetFont(face, 9, "OUTLINE")
    end
    icon.aura = aura
    shade(icon, aura, now)
    icon.time:SetText(aura.duration > 0 and timeText(aura.expires - now) or "")
    icon:Show()
  end
  for i = #list + 1, #p.auraIcons do p.auraIcons[i]:Hide() end
end

function Auras:Changed(guid)
  local plate = guid and self.plateOf[guid]
  if plate then self:Render(plate) end
end

-- Time text and expiry for shown icons only.
function Auras:Tick()
  local now = GetTime()
  for plate, p in pairs(ns.Nameplates.plates) do
    local expired = false
    for _, icon in ipairs(p.auraIcons or {}) do
      local aura = icon.aura
      if icon:IsShown() and aura.duration > 0 then
        if aura.expires <= now then
          expired = true
        else
          icon.time:SetText(timeText(aura.expires - now))
          shade(icon, aura, now)
        end
      end
    end
    if expired then
      local guid = self.guid[plate]
      local store = self.Store[guid]
      for id, aura in pairs(store or {}) do
        if aura.duration > 0 and aura.expires <= now then store[id] = nil end
      end
      if store and not next(store) then self.Store[guid] = nil end
      self:Render(plate)
    end
  end
end

function Auras:Bind(plate, guid)
  local old = self.guid[plate]
  if old == guid then return end
  if old and self.plateOf[old] == plate then self.plateOf[old] = nil end
  if guid then
    local other = self.plateOf[guid]
    if other then
      self.guid[other] = nil
      self:Render(other)
    end
    self.plateOf[guid] = plate
  end
  self.guid[plate] = guid
  self:Render(plate)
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
    if mine or (CC[spellId] and get("options.cc")) then
      found[spellId] = { icon = icon, count = count or 0, duration = duration or 0, expires = expires or 0 }
    end
  end
  self.Store[guid] = next(found) and found or nil
  self:Changed(guid)
end

-- Names seen in the combat log: a guid, or SHARED once two mobs carry it (owner's call: strict).
local SHARED, seen = {}, {}
local function note(guid, name)
  if not name or guid == Auras.player then return end
  local had = seen[name]
  if had == nil then seen[name] = guid elseif had ~= guid then seen[name] = SHARED end
end

-- A combat-log target is bound to a plate only when exactly one shown plate can carry its name.
local function bindByName(guid, name)
  if not name or Auras.plateOf[guid] or seen[name] == SHARED then return end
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

function Auras:Combat(_, sub, _, src, srcName, _, _, dst, dstName, _, _, spellId, _, _, auraType)
  note(src, srcName)
  note(dst, dstName)
  if sub == "UNIT_DIED" or sub == "UNIT_DESTROYED" then
    if self.Store[dst] then
      self.Store[dst] = nil
      self:Changed(dst)
    end
    return
  end
  if src ~= self.player or auraType ~= "DEBUFF" then return end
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
  local target = ns.PlateStyle.target
  for plate, p in pairs(ns.Nameplates.plates) do
    if plate:IsShown() then
      if plate == target then self:Bind(plate, UnitGUID("target")) end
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
-- Raid-sized floods: their own frame, registered only while the module runs (the shared bus allocates per event).
local SCANNED = { target = true, focus = true, mouseover = true }
local flood = CreateFrame("Frame")
flood:SetScript("OnEvent", function(_, event, a1, ...)
  if event == "UNIT_AURA" then
    if SCANNED[a1] then Auras:ScanUnit(a1) end
  else
    Auras:Combat(a1, ...)
  end
end)
ns:RegisterEvent("PLAYER_REGEN_ENABLED", function() wipe(seen) end)
ns:RegisterEvent("PLAYER_LOGIN", function()
  Auras.player = UnitGUID("player")
  if not ns.Nameplates.active then return end
  flood:RegisterEvent("UNIT_AURA")
  flood:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
end)

ns.Nameplates:OnPlate(function(plate)
  plate:HookScript("OnHide", function() Auras:Bind(plate, nil) end)
end)

local ticker, elapsed = CreateFrame("Frame"), 0
ticker:SetScript("OnUpdate", function(_, dt)
  elapsed = elapsed + dt
  if elapsed < 0.2 then return end
  elapsed = 0
  if ns.Nameplates.active then Auras:Tick() end
end)

local function renderAll()
  for plate in pairs(ns.Nameplates.plates) do Auras:Render(plate) end
end
hooksecurefunc(ns.UF, "Restyle", function(_, key)
  if key == "plateAuras" then renderAll() end
end)
hooksecurefunc(ns.UF, "OnProfileChanged", renderAll)
