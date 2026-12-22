-- Big debuffs (from BetterBlizzFrames, bigDebuffs.lua): the most important immunity, crowd control, silence,
-- defensive or root on a unit, drawn round over its portrait with a timer. BBF reads retail's loss-of-control
-- data; 5.4.8 has none for other units, so this keeps its own list of 5.4.8 spell IDs, scanned with UnitAura.
local _, ns = ...

local UF = ns.UF
local Big = {}
ns.BigDebuffs = Big

local IMMUNE, CC, SILENCE, DEFENSIVE, ROOT = 5, 4, 3, 2, 1
local PRIORITY = {}
local function list(prio, ids)
  for _, id in ipairs(ids) do PRIORITY[id] = prio end
end
list(IMMUNE, { 642, 45438, 19263, 31224, 48707, 46924, 1022, 47585 })
list(CC, { 118, 28272, 28271, 61305, 61721, 61780, 51514, 5782, 118699, 6770, 2094, 33786, 853, 3355, 20066, 9484,
  8122, 710, 1776, 408, 1833, 2637, 605, 115078, 132169, 44572, 6358, 5484, 6789, 5211, 22570, 19503, 19386, 10326,
  107079, 64044, 105421, 31661, 82691, 99, 115268, 113801, 118905, 30283, 89766, 115001, 91800, 105593, 119381, 1513,
  113506 })
list(SILENCE, { 15487, 47476, 1330, 34490, 81261, 102051 })
list(DEFENSIVE, { 871, 33206, 47788, 61336, 50322, 498, 6940 })
list(ROOT, { 339, 122, 64695, 33395, 116706 })
Big.PRIORITY = PRIORITY

-- skin key -> portrait name ("%d" for party).
local PORTRAITS = { player = "PlayerPortrait", target = "TargetFramePortrait", focus = "FocusFramePortrait",
  party = "PartyMemberFrame%dPortrait" }
local slots = setmetatable({}, { __mode = "k" })
local owners = {}

function Big.Slot(frame) return slots[frame] end

local function enabled(key) return UF:Get(key, "options.bigDebuffs") == true end

local function best(unit)
  local top, topPrio, topEnd
  for _, scan in ipairs({ UnitBuff, UnitDebuff }) do
    for i = 1, 40 do
      local name, _, icon, _, _, duration, expires, _, _, _, id = scan(unit, i)
      if not name then break end
      local prio = PRIORITY[id]
      if prio and (not topPrio or prio > topPrio or (prio == topPrio and (expires or 0) > (topEnd or 0))) then
        top, topPrio, topEnd = { icon = icon, duration = duration, expires = expires }, prio, expires
      end
    end
  end
  return top
end

local function tick(holder, elapsed)
  holder.wait = (holder.wait or 0) - elapsed
  if holder.wait > 0 then return end
  holder.wait = 0.1
  local left = (holder.expires or 0) - GetTime()
  if left <= 0 or not holder.expires or holder.expires == 0 then return holder.timer:SetText("") end
  holder.timer:SetText(left < 3 and string.format("%.1f", left) or tostring(math.floor(left + 0.5)))
  if left < 3 then holder.timer:SetTextColor(1, 0.2, 0.2) else holder.timer:SetTextColor(1, 1, 1) end
end

local function slotFor(frame, portrait)
  local slot = slots[frame]
  if slot then return slot end
  local layer, sub = portrait:GetDrawLayer()
  slot = CreateFrame("Frame", nil, frame)
  slot:SetAllPoints(portrait)
  slot.icon = frame:CreateTexture(nil, layer or "BACKGROUND", nil, math.min((sub or 0) + 1, 7))
  slot.icon:SetAllPoints(portrait)
  slot.icon:Hide()
  slot.timer = slot:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
  slot.timer:SetPoint("CENTER", portrait, "CENTER", 0, 0)
  slot.timer:SetFont(ns.Media.Font((slot.timer:GetFont())), 16, "OUTLINE")
  slot:SetScript("OnUpdate", tick)
  slot:Hide()
  slots[frame] = slot
  return slot
end

local function apply(key, frame, index)
  local name = PORTRAITS[key]
  local portrait = name and _G[name:format(index or 1)]
  if not portrait then return end
  local slot = slots[frame]
  if not enabled(key) then
    if slot then
      slot.icon:Hide()
      slot:Hide()
    end
    return
  end
  slot = slotFor(frame, portrait)
  local unit = frame.unit
  local aura = unit and UnitExists(unit) and best(unit)
  if not aura then
    slot.icon:Hide()
    return slot:Hide()
  end
  SetPortraitToTexture(slot.icon, aura.icon)
  slot.icon:Show()
  slot.expires, slot.wait = aura.expires, 0
  if UF:Get(key, "options.bigDebuffsTimer") ~= false then slot.timer:Show() else slot.timer:Hide() end
  slot:Show()
  tick(slot, 0)
end

UF.restylers[#UF.restylers + 1] = function(skin, frame, index)
  if not PORTRAITS[skin.key] then return end
  owners[frame] = { skin.key, index }
  apply(skin.key, frame, index)
end

function Big.Update(unit)
  for frame, o in pairs(owners) do
    if unit == nil or frame.unit == unit then apply(o[1], frame, o[2]) end
  end
end

-- UNIT_AURA stays off the shared bus (raid floods); this frame listens only while a frame asks for it.
local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, unit)
  if event == "UNIT_AURA" then return Big.Update(unit) end
  Big.Update(nil)
end)
local function listen()
  local any = false
  for key in pairs(PORTRAITS) do
    if UF.byKey[key] and enabled(key) then any = true end
  end
  for _, e in ipairs({ "UNIT_AURA", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "GROUP_ROSTER_UPDATE" }) do
    if any then events:RegisterEvent(e) else events:UnregisterEvent(e) end
  end
end
for _, method in ipairs({ "Set", "Reset" }) do
  hooksecurefunc(UF, method, function(_, key) if PORTRAITS[key] then listen() end end)
end
hooksecurefunc(UF, "OnProfileChanged", listen)
ns:RegisterEvent("PLAYER_LOGIN", listen)

for key in pairs(PORTRAITS) do
  local skin = UF.byKey[key]
  if skin then
    local d = skin.defaults
    d.options = d.options or {}
    d.options.bigDebuffs, d.options.bigDebuffsTimer = false, true
    ns.Settings:Register(key, {
      { key = "options.bigDebuffs", kind = "check", label = "Big debuffs on the portrait", group = "bigdebuffs", scope = "look" },
      { key = "options.bigDebuffsTimer", kind = "check", label = "Big debuff timer", group = "bigdebuffs", scope = "look" },
    })
  end
end
