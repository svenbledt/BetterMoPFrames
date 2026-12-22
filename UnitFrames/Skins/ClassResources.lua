local _, ns = ...

-- Stock 5.4.8 resource frames keep their art; they only move under the restyled
-- player frame. Offsets are TOP of each frame from a point under the player bars.
local X, Y = -69.5, 35
local RESOURCES = {
  PaladinPowerBar = { 5, "PALADIN", "Holy power" }, MonkHarmonyBar = { 18, "MONK", "Chi" },
  WarlockPowerFrame = { -7, "WARLOCK", "Warlock resource" }, EclipseBarFrame = { -1, "DRUID", "Eclipse" },
  PriestBarFrame = { 0.5, "PRIEST", "Shadow orbs" }, RuneFrame = { -6, "DEATHKNIGHT", "Runes" },
}

for frame, info in pairs(RESOURCES) do
  local dy = info[1]
  ns.Settings:RegisterMovable({
    key = "classres_" .. frame,
    frame = frame,
    placeHooks = { "PlayerFrame_ToPlayerArt", "PlayerFrame_ToVehicleArt" },
    defaults = { point = { "TOP", "PlayerFrame", "BOTTOMRIGHT", X, Y + dy } },
    class = info[2],
  }, "attached", info[3])
end

-- BetterBlizzFrames' combo point, totem, eclipse and chi options, written fresh for 5.4.8. The stock
-- ComboFrame already sits on the target frame here (BBF's "legacy" look), so its options go on that page.
local UF = ns.UF
local COMBO, ANTICIPATION, BLUE = 5, 115189, { 0.25, 0.55, 1 }

local function addOptions(key, path, defaults, entries)
  local d = UF.byKey[key].defaults
  d[path] = d[path] or {}
  for name, value in pairs(defaults) do
    if d[path][name] == nil then d[path][name] = value end
  end
  for _, e in ipairs(entries) do
    e.key, e.group, e.scope, e.kind = path .. "." .. e.key, "features", "look", e.kind or "check"
  end
  ns.Settings:Register(key, entries)
end

addOptions("target", "combo", { instant = false, classColor = false, anticipation = false, always = false }, {
  { key = "instant", label = "Combo points light at once" },
  { key = "classColor", label = "Combo points in class colour" },
  { key = "anticipation", label = "Anticipation stacks in blue" },
  { key = "always", label = "Show empty combo points" },
})
addOptions("player", "options", { totemTimer = true, totemSwipe = true, totemScale = 1 }, {
  { key = "totemTimer", label = "Totem timers" },
  { key = "totemSwipe", label = "Totem cooldown swipe" },
  { key = "totemScale", label = "Totem size", kind = "slider", min = 0.5, max = 2, step = 0.05 },
})
addOptions("classres_EclipseBarFrame", "options", { hideText = false }, { { key = "hideText", label = "Hide the text" } })
addOptions("classres_MonkHarmonyBar", "options", { hideBackground = false },
  { { key = "hideBackground", label = "Hide the background" } })

local function combo(name) return UF:Get("target", "combo." .. name) == true end
local tinted = false

local function anticipationStacks()
  if not combo("anticipation") then return 0 end
  local name = GetSpellInfo(ANTICIPATION)
  local _, _, _, count = UnitBuff("player", name or "")
  return count or 0
end

local function comboColor(i, stacks)
  if i <= stacks then return BLUE end
  if combo("classColor") then
    local _, class = UnitClass("player")
    local c = class and _G["RAID_CLASS_COLORS"][class]
    if c then return { c.r, c.g, c.b } end
  end
end

local function hasComboClass()
  local _, class = UnitClass("player")
  return class == "ROGUE" or class == "DRUID"
end

local function afterComboUpdate()
  local frame = _G["ComboFrame"]
  if not frame then return end
  local points, stacks = GetComboPoints("player", "target"), anticipationStacks()
  local instant = combo("instant")
  if points == 0 and combo("always") and UnitExists("target") and UnitCanAttack("player", "target")
    and hasComboClass() then
    frame:Show()
    instant = true
  end
  if instant and frame:IsShown() then
    _G["UIFrameFadeRemoveFrame"](frame)
    frame:SetAlpha(1)
  end
  local recolour = tinted or stacks > 0 or combo("classColor")
  tinted = false
  for i = 1, COMBO do
    local point = _G["ComboPoint" .. i]
    local light, shine = _G["ComboPoint" .. i .. "Highlight"], _G["ComboPoint" .. i .. "Shine"]
    if instant and light then
      if points == 0 and point then point:Show() end
      _G["UIFrameFadeRemoveFrame"](light)
      if shine then _G["UIFrameFadeRemoveFrame"](shine) shine:SetAlpha(0) end
      light:SetAlpha(i <= points and 1 or 0)
    end
    if recolour and light then
      local c = comboColor(i, stacks)
      if c then tinted = true end
      c = c or { 1, 1, 1 }
      light:SetVertexColor(c[1], c[2], c[3])
    end
  end
end

local function each(fn)
  for i = 1, 4 do fn("TotemFrameTotem" .. i) end
end

local function applyTotems()
  local timer, swipe = UF:Get("player", "options.totemTimer"), UF:Get("player", "options.totemSwipe")
  each(function(name)
    local duration, cd = _G[name .. "Duration"], _G[name .. "IconCooldown"]
    if duration then duration:SetAlpha(timer and 1 or 0) end
    if cd then cd:SetAlpha(swipe and 1 or 0) end
  end)
  local frame, scale = _G["TotemFrame"], UF:Get("player", "options.totemScale")
  if frame and frame:GetScale() ~= scale then
    ns.Secure:Run("totems:scale", function() frame:SetScale(UF:Get("player", "options.totemScale")) end)
  end
end

local function applyEclipse()
  local text = _G["EclipseBarFramePowertext"]
  if text then text:SetAlpha(UF:Get("classres_EclipseBarFrame", "options.hideText") and 0 or 1) end
end

local function applyChi()
  local bar = _G["MonkHarmonyBar"]
  if not bar then return end
  local alpha = UF:Get("classres_MonkHarmonyBar", "options.hideBackground") and 0 or 1
  for _, region in ipairs({ bar:GetRegions() }) do
    if region:GetObjectType() == "Texture" then region:SetAlpha(alpha) end
  end
end

-- Anticipation stacks change on UNIT_AURA; kept off the shared bus (raid floods) and only while asked for.
local auras = CreateFrame("Frame")
auras:SetScript("OnEvent", function(_, _, unit) if unit == "player" then afterComboUpdate() end end)
local function applyCombo()
  if combo("anticipation") then auras:RegisterEvent("UNIT_AURA") else auras:UnregisterEvent("UNIT_AURA") end
  afterComboUpdate()
end

local APPLY = { target = applyCombo, player = applyTotems, classres_EclipseBarFrame = applyEclipse,
  classres_MonkHarmonyBar = applyChi }
local function applyAll()
  for _, fn in pairs(APPLY) do fn() end
end
for _, method in ipairs({ "Set", "Reset" }) do
  hooksecurefunc(UF, method, function(_, key) if APPLY[key] then APPLY[key]() end end)
end
hooksecurefunc(UF, "OnProfileChanged", applyAll)
ns:RegisterEvent("PLAYER_LOGIN", function()
  if type(_G["ComboFrame_Update"]) == "function" then hooksecurefunc("ComboFrame_Update", afterComboUpdate) end
  applyAll()
end)

-- BBF Maelstrom Weapon points (from BetterBlizzFrames): five pips in the stock combo point art
-- (ComboFrame.xml 18414) from the stacks of buff 53817; UNIT_AURA stays off the shared bus.
local MAELSTROM, PIP = 53817, "Interface\\ComboFrame\\ComboPoint"
local mw = CreateFrame("Frame", "BetterMoPFramesMaelstrom", UIParent)
mw:SetSize(5 * 13, 16)
mw.pips = {}
for i = 1, 5 do
  local pip = CreateFrame("Frame", nil, mw)
  pip:SetSize(12, 16)
  pip:SetPoint("LEFT", mw, "LEFT", (i - 1) * 13, 0)
  local back = pip:CreateTexture(nil, "BACKGROUND")
  back:SetAllPoints(pip)
  back:SetTexture(PIP)
  back:SetTexCoord(0, 0.375, 0, 1)
  pip.fill = pip:CreateTexture(nil, "ARTWORK")
  pip.fill:SetSize(8, 16)
  pip.fill:SetPoint("TOPLEFT", pip, "TOPLEFT", 2, 0)
  pip.fill:SetTexture(PIP)
  pip.fill:SetTexCoord(0.375, 0.5625, 0, 1)
  pip.fill:SetVertexColor(0.3, 0.6, 1)
  mw.pips[i] = pip
end
mw:Hide()

ns.Settings:RegisterMovable({
  key = "classres_Maelstrom",
  frame = "BetterMoPFramesMaelstrom",
  placeHooks = { "PlayerFrame_ToPlayerArt", "PlayerFrame_ToVehicleArt" },
  defaults = { point = { "TOP", "PlayerFrame", "BOTTOMRIGHT", X, Y }, options = { enabled = false } },
  class = "SHAMAN",
}, "attached", "Maelstrom Weapon")
ns.Settings:Register("classres_Maelstrom", {
  { key = "options.enabled", kind = "check", label = "Show Maelstrom Weapon points", group = "visibility", scope = "look" },
})

local Maelstrom = {}
ns.Maelstrom = Maelstrom
local function enabled()
  local _, class = UnitClass("player")
  return class == "SHAMAN" and UF:Get("classres_Maelstrom", "options.enabled") == true
end

function Maelstrom.Update()
  local name = enabled() and GetSpellInfo(MAELSTROM)
  local stacks = name and select(4, UnitBuff("player", name)) or 0
  if stacks <= 0 then return mw:Hide() end
  for i, pip in ipairs(mw.pips) do
    if i <= stacks then pip.fill:Show() else pip.fill:Hide() end
  end
  mw:Show()
end

local mwEvents = CreateFrame("Frame")
mwEvents:SetScript("OnEvent", function(_, _, unit) if unit == "player" then Maelstrom.Update() end end)
local function applyMaelstrom()
  if enabled() then mwEvents:RegisterEvent("UNIT_AURA") else mwEvents:UnregisterEvent("UNIT_AURA") end
  Maelstrom.Update()
end
APPLY.classres_Maelstrom = applyMaelstrom
