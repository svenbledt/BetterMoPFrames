-- BetterBlizzFrames' castbar options, written fresh for 5.4.8 as options on our castbar skins:
-- interrupt cooldown colour/icon/range, edge highlight, cast target text, casts-on-me highlight,
-- detach, raised strata, tradeskill casts, pet casts and the party castbar switch.
-- Reasoning and rulings: docs/2026-12-23-bbf-castbars.md.
local _, ns = ...

local UF = ns.UF
local F = {}
ns.CastbarFeatures = F

local BARS = { castbar = "CastingBarFrame", petcastbar = "PetCastingBarFrame",
  targetcastbar = "TargetFrameSpellBar", focuscastbar = "FocusFrameSpellBar" }
local ENEMY = { targetcastbar = true, focuscastbar = true }
local PARTY = "BetterMoPFramesPartyCastbar"

-- Player interrupts proven in spellwork-548; names and the warlock-pet exclusion in the docs page.
F.INTERRUPTS = { 1766, 2139, 6552, 47528, 57994, 96231, 106839, 116705, 147362, 34490, 78675, 132409 }
local GCD_MAX = 1.5

local NO_KICK, LATE_KICK = { 1, 0, 0.016 }, { 1, 0.478, 0.957 }
local EDGE, MIDDLE = { 0, 1, 0 }, { 1, 0, 0 }
local READY, COOLING, OUT_OF_RANGE = { 0, 1, 0 }, { 1, 0, 0 }, { 0.9, 0.25, 0.25 }

local function opt(key, name) return UF:Get(key, "options." .. name) end

local function add(key, defaults, entries)
  local d = UF.byKey[key].defaults
  d.options = d.options or {}
  for name, value in pairs(defaults) do
    if d.options[name] == nil then d.options[name] = value end
  end
  for _, e in ipairs(entries) do
    e.key, e.group, e.scope = "options." .. e.key, "castbar", e.scope or "look"
    e.kind = e.kind or "check"
  end
  ns.Settings:Register(key, entries)
end

for key in pairs(ENEMY) do
  add(key, {
    interruptColor = false, interruptIcon = false, interruptRange = false, edgeHighlight = false,
    edgeMiddle = false, edgeStart = 0.8, edgeEnd = 0.6, targetText = false, castOnMe = false,
    detach = false, raiseStrata = true, tradeskills = true,
  }, {
    { key = "interruptColor", label = "Interrupt cooldown colour" },
    { key = "interruptIcon", label = "Interrupt cooldown icon" },
    { key = "interruptRange", label = "Interrupt range colour" },
    { key = "edgeHighlight", label = "Edge highlight" },
    { key = "edgeMiddle", label = "Recolour between edges" },
    { key = "edgeStart", label = "Edge start (s)", kind = "slider", min = 0, max = 3, step = 0.1 },
    { key = "edgeEnd", label = "Edge end (s)", kind = "slider", min = 0, max = 3, step = 0.1 },
    { key = "targetText", label = "Cast target text" },
    { key = "castOnMe", label = "Highlight casts on me" },
    { key = "detach", label = "Detach from frame" },
    { key = "raiseStrata", label = "Raise strata" },
    { key = "tradeskills", label = "Show tradeskill casts" },
  })
end
add("castbar", { targetText = false }, { { key = "targetText", label = "Cast target text" } })
add("petcastbar", { petCasts = false }, { { key = "petCasts", label = "Show pet casts" } })
add("partycastbar", { enabled = false, targetText = false, castOnMe = false }, {
  { key = "enabled", label = "Show party castbars" },
  { key = "targetText", label = "Cast target text" },
  { key = "castOnMe", label = "Highlight casts on me" },
})

-- Interrupts ------------------------------------------------------------------------

local known = {}

function F.RefreshInterrupts()
  for i = #known, 1, -1 do known[i] = nil end
  for _, id in ipairs(F.INTERRUPTS) do
    if IsSpellKnown(id) then known[#known + 1] = id end
  end
end

-- The known interrupt that is ready soonest: id, seconds left (0 = ready), start, duration.
-- A cooldown no longer than the global cooldown counts as ready.
function F.Interrupt(now)
  local bestId, bestLeft, bestStart, bestDuration
  for _, id in ipairs(known) do
    local start, duration = GetSpellCooldown(id)
    local left = 0
    if start and start > 0 and duration and duration > GCD_MAX then
      left = math.max(0, start + duration - now)
    end
    if not bestId or left < bestLeft then
      bestId, bestLeft, bestStart, bestDuration = id, left, start, duration
    end
  end
  return bestId, bestLeft, bestStart, bestDuration
end

-- 5.4.8 UnitCastingInfo has notInterruptible 9th, UnitChannelInfo 8th; times are in ms.
local function castInfo(unit)
  local name, _, _, _, startMs, endMs, _, _, noInterrupt = UnitCastingInfo(unit)
  if name then return startMs / 1000, endMs / 1000, noInterrupt, false end
  local _, _, _, _, cStart, cEnd, _, cNoInterrupt
  name, _, _, _, cStart, cEnd, _, cNoInterrupt = UnitChannelInfo(unit)
  if name then return cStart / 1000, cEnd / 1000, cNoInterrupt, true end
end

local function kickable(unit)
  local s, e, noInterrupt, channel = castInfo(unit)
  if not s or noInterrupt or not UnitCanAttack("player", unit) then return nil end
  return s, e, channel
end

-- The bar colour for an enemy cast, or nil for the skin's own; second value: where (0-1) the
-- interrupt comes back, for the mark. Channels drain right to left.
function F.BarColor(key, unit, now)
  local s, e, channel = kickable(unit)
  if not s then return nil end
  if opt(key, "interruptColor") then
    local id, left = F.Interrupt(now)
    if id and left > e - now then return NO_KICK end
    if id and left > 0 then
      local at = channel and (e - now - left) / (e - s) or (now + left - s) / (e - s)
      return LATE_KICK, at
    end
  end
  if opt(key, "edgeHighlight") then
    if now - s <= opt(key, "edgeStart") or e - now <= opt(key, "edgeEnd") then return EDGE end
    if opt(key, "edgeMiddle") then return MIDDLE end
  end
  return nil
end

-- Per-bar pieces -----------------------------------------------------------------------

local tinted, marks, icons, glows = {}, {}, {}, {}

function F.Tick(bar) return marks[bar] end
function F.Icon(bar) return icons[bar] end
function F.Highlight(bar) return glows[bar] end

local function skinColor(key, bar)
  local c = UF:Get(key, "bars." .. (BARS[key] or PARTY .. "$i") .. ".color") or { 1, 1, 1 }
  bar:SetStatusBarColor(c[1], c[2], c[3])
end

local function paint(key, bar, now)
  local color, at
  if bar.casting or bar.channeling then color, at = F.BarColor(key, bar.unit, now) end
  local fill = bar:GetStatusBarTexture()
  if color then
    fill:SetDesaturated(true)
    bar:SetStatusBarColor(color[1], color[2], color[3])
    tinted[bar] = true
  elseif tinted[bar] then
    tinted[bar] = nil
    fill:SetDesaturated(false)
    skinColor(key, bar)
  end
  local mark = marks[bar]
  if at and at > 0 and at < 1 then
    if not mark then
      mark = bar:CreateTexture(nil, "OVERLAY")
      mark:SetTexture(0, 1, 0, 1)
      marks[bar] = mark
    end
    mark:SetSize(2, bar:GetHeight())
    mark:ClearAllPoints()
    mark:SetPoint("CENTER", bar, "LEFT", bar:GetWidth() * at, 0)
    mark:Show()
  elseif mark then
    mark:Hide()
  end
end

local function makeIcon(bar)
  local b = CreateFrame("Frame", nil, bar)
  b:SetSize(20, 20)
  b:SetPoint("LEFT", bar, "RIGHT", 6, 0)
  b.border = b:CreateTexture(nil, "BACKGROUND")
  b.border:SetPoint("TOPLEFT", b, "TOPLEFT", -1, 1)
  b.border:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 1, -1)
  b.border:SetTexture(1, 1, 1, 1)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetAllPoints(b)
  b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
  b.cd:SetAllPoints(b)
  b:Hide()
  icons[bar] = b
  return b
end

local function updateIcon(key, bar, now)
  local icon = icons[bar]
  local id, left, start, duration
  if opt(key, "interruptIcon") and (bar.casting or bar.channeling) and kickable(bar.unit) then
    id, left, start, duration = F.Interrupt(now)
  end
  if not id then
    if icon then icon:Hide() end
    return
  end
  icon = icon or makeIcon(bar)
  icon.icon:SetTexture(GetSpellTexture(id))
  local border = left > 0 and COOLING or READY
  icon.border:SetVertexColor(border[1], border[2], border[3])
  if left > 0 then
    if icon.start ~= start then icon.cd:SetCooldown(start, duration) end
    icon.cd:Show()
  else
    icon.cd:Hide()
  end
  icon.start = left > 0 and start or nil
  local spell = GetSpellInfo(id)
  local far = spell and opt(key, "interruptRange") and IsSpellInRange(spell, bar.unit) == 0
  local tint = far and OUT_OF_RANGE or { 1, 1, 1 }
  icon.icon:SetVertexColor(tint[1], tint[2], tint[3])
  icon:Show()
end

-- No 5.4.8 API names a spell's target; the caster's own target stands in (docs page).
local function castTarget(unit)
  if unit == "player" then return "target" end
  return unit .. "target"
end

-- Retail's cast-on-me art is not in Media/: the skin's own flash glow, tinted red.
local function makeGlow(bar)
  local g = bar:CreateTexture(nil, "OVERLAY")
  g:SetTexture(UF.Media("Castbar\\uicastingbar2x"))
  g:SetTexCoord(0.0009765625, 0.4169921875, 0.2421875, 0.30078125)
  g:SetDesaturated(true)
  g:SetVertexColor(1, 0.15, 0.15)
  g:SetPoint("TOPLEFT", bar, "TOPLEFT", -2, 2)
  g:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 2, -2)
  g:SetAlpha(0)
  glows[bar] = g
  return g
end

local function updateGlow(key, bar)
  local on = opt(key, "castOnMe") and (bar.casting or bar.channeling)
    and UnitIsUnit(castTarget(bar.unit), "player")
  local glow = glows[bar] or (on and makeGlow(bar))
  if glow then glow:SetAlpha(on and 1 or 0) end
end

local function onUpdate(key)
  return function(bar)
    if ENEMY[key] then
      local now = GetTime()
      if opt(key, "interruptColor") or opt(key, "edgeHighlight") or tinted[bar] then paint(key, bar, now) end
      if opt(key, "interruptIcon") or icons[bar] then updateIcon(key, bar, now) end
    end
    if UF:Default(key, "options.castOnMe") ~= nil then updateGlow(key, bar) end
  end
end

local START = { UNIT_SPELLCAST_START = true, UNIT_SPELLCAST_CHANNEL_START = true }

local function hex(c)
  return string.format("%02x%02x%02x", math.floor(c.r * 255 + 0.5), math.floor(c.g * 255 + 0.5),
    math.floor(c.b * 255 + 0.5))
end

local function onEvent(key)
  return function(bar, event, unit)
    if not (START[event] or event == bar.updateEvent) or not opt(key, "targetText") then return end
    if START[event] and unit ~= bar.unit then return end
    if not (bar.casting or bar.channeling) then return end
    local text = _G[bar:GetName() .. "Text"]
    unit = castTarget(bar.unit)
    local name = UnitName(unit)
    if not text or not name or not text:GetText() then return end
    local _, class = UnitClass(unit)
    local color = UnitIsPlayer(unit) and class and RAID_CLASS_COLORS[class]
    if color then name = "|cff" .. hex(color) .. name .. "|r" end
    text:SetText(text:GetText() .. ": " .. name)
  end
end

-- Settings that write Blizzard's own castbar fields --------------------------------------

local strata = {}

local function applyFlags(key)
  if ENEMY[key] then
    local bar = _G[BARS[key]]
    if not bar then return end
    bar.showTradeSkills = opt(key, "tradeskills") and true or false
    if opt(key, "raiseStrata") then
      strata[bar] = strata[bar] or bar:GetFrameStrata()
      bar:SetFrameStrata("HIGH")
    elseif strata[bar] then
      bar:SetFrameStrata(strata[bar])
      strata[bar] = nil
    end
  elseif key == "petcastbar" then
    local bar = _G.PetCastingBarFrame
    if not bar then return end
    local on = opt(key, "petCasts") or (UnitIsPossessed("pet") and true) or false
    bar.showCastbar = on
    if not on then bar:Hide() end
  elseif key == "partycastbar" then
    local on = opt(key, "enabled") and true or false
    for i = 1, 4 do
      local bar = _G[PARTY .. i]
      if bar and bar.showCastbar ~= on then
        bar.showCastbar = on
        if on then CastingBarFrame_OnEvent(bar, "PLAYER_ENTERING_WORLD") else bar:Hide() end
      end
    end
  end
end

-- Detach: the bar keeps its screen spot, anchored to UIParent instead of its unit frame.
hooksecurefunc(UF, "Set", function(_, key, path, value)
  if not ENEMY[key] or path ~= "options.detach" then return end
  local bar = _G[BARS[key]]
  if value and bar then
    UF:Set(key, "point", { "BOTTOMLEFT", "UIParent", "BOTTOMLEFT",
      math.floor(bar:GetLeft() + 0.5), math.floor(bar:GetBottom() + 0.5) }, "place")
  elseif not value then
    UF:Set(key, "point", nil, "place")
  end
end)

local FLAG_KEYS = { targetcastbar = true, focuscastbar = true, petcastbar = true, partycastbar = true }
hooksecurefunc(UF, "Restyle", function(_, key, only)
  if FLAG_KEYS[key] and only == nil and UF.enabled then applyFlags(key) end
end)
hooksecurefunc(UF, "OnProfileChanged", function()
  for key in pairs(FLAG_KEYS) do applyFlags(key) end
end)

local function hookBar(key, bar)
  bar:HookScript("OnUpdate", onUpdate(key))
  if UF:Default(key, "options.targetText") ~= nil then bar:HookScript("OnEvent", onEvent(key)) end
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  F.RefreshInterrupts()
  for key, name in pairs(BARS) do
    if _G[name] then hookBar(key, _G[name]) end
  end
  for i = 1, 4 do
    if _G[PARTY .. i] then hookBar("partycastbar", _G[PARTY .. i]) end
  end
  local pet = _G.PetCastingBarFrame
  if pet then
    pet:HookScript("OnEvent", function(_, event, unit)
      if event == "UNIT_PET" and unit == "player" then applyFlags("petcastbar") end
    end)
  end
  for key in pairs(FLAG_KEYS) do applyFlags(key) end
end)

for _, event in ipairs({ "SPELLS_CHANGED", "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED" }) do
  ns:RegisterEvent(event, F.RefreshInterrupts)
end

-- A new member in a slot: re-read what that unit is casting.
ns:RegisterEvent("GROUP_ROSTER_UPDATE", function()
  if not opt("partycastbar", "enabled") then return end
  for i = 1, 4 do
    local bar = _G[PARTY .. i]
    if bar then CastingBarFrame_OnEvent(bar, "PLAYER_ENTERING_WORLD") end
  end
end)
