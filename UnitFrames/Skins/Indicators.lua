-- Icons and overlays drawn on the player, target and focus skins: combat, class, racial and
-- absorb indicators, overshields, heal-prediction colour, stealth border, player elite ring.
local _, ns = ...

local UF = ns.UF
local STATE_ICON = "Interface\\CharacterFrame\\UI-StateIcon"
local CIRCLES = "Interface\\TargetingFrame\\UI-Classes-Circles"
local SHIELD = "Interface\\RaidFrame\\Shield-Overlay"
local RING = UF.Media("Shared\\uiunitframeboss2x")
local SAP = 6770
-- Racial abilities that matter in PvP, by UnitRace token (spell IDs checked in the 5.4.8 spell data).
local RACIALS = { Human = 59752, Scourge = 7744, NightElf = 58984, Orc = 20572 }
-- Elite/rare rings mirrored for the player's portrait; silver is DragonflightUI's player cut (Player.mixin.lua),
-- the target's own sits it a few pixels higher than gold there.
local ELITE = { elite = { 0.314453125, 0.001953125, 0.322265625, 0.630859375 },
  rare = { 0.31640625, 0.00390625, 0.634765625, 0.943359375 } }

-- side: where the portrait's outer edge is; indicators sit beyond it.
local FRAMES = {
  player = { portrait = "PlayerPortrait", outer = "LEFT", health = "PlayerFrameHealthBar", mana = "PlayerFrameManaBar" },
  target = { portrait = "TargetFramePortrait", outer = "RIGHT", health = "TargetFrameHealthBar", mana = "TargetFrameManaBar" },
  focus = { portrait = "FocusFramePortrait", outer = "RIGHT", health = "FocusFrameHealthBar", mana = "FocusFrameManaBar" },
}
local OTHER = { LEFT = "RIGHT", RIGHT = "LEFT" }

local parts = setmetatable({}, { __mode = "k" })
local owners = setmetatable({}, { __mode = "k" })
UF.IndicatorParts = function(frame) return parts[frame] or {} end
local LEVEL = { target = "TargetFrameTextureFrameLevelText", focus = "FocusFrameTextureFrameLevelText" }
local covered = setmetatable({}, { __mode = "k" })

local function on(skin, option) return UF:Get(skin.key, "options." .. option) == true end

local function texture(frame, key, layer, size)
  local p = parts[frame] or {}
  parts[frame] = p
  if not p[key] then
    p[key] = frame:CreateTexture(nil, layer or "OVERLAY")
    if size then p[key]:SetSize(size, size) end
  end
  return p[key]
end

-- Beyond the portrait's outer edge, `row` icons down from its middle.
local function besidePortrait(tex, skin, row)
  local spec = FRAMES[skin.key]
  local x = spec.outer == "RIGHT" and 2 or -2
  tex:ClearAllPoints()
  tex:SetPoint(OTHER[spec.outer], _G[spec.portrait], spec.outer, x, 12 - row * 22)
end

local function combat(skin, frame, unit)
  local tex = texture(frame, "combat", "OVERLAY", 20)
  if not (on(skin, "combatIndicator") and UnitExists(unit)) then return tex:Hide() end
  besidePortrait(tex, skin, 0)
  if UnitAffectingCombat(unit) then
    tex:SetTexture(STATE_ICON)
    tex:SetTexCoord(0.5, 1, 0, 0.5)
  else
    tex:SetTexture(GetSpellTexture(SAP))
    tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  end
  tex:Show()
end

-- BBF targetCombatSwords.lua: the player's combat swords over the target's level while that unit fights.
local function combatSwords(skin, frame, unit)
  local level = LEVEL[skin.key] and _G[LEVEL[skin.key]]
  if not level then return end
  local tex = texture(frame, "swords", "OVERLAY", 20)
  local show = on(skin, "combatSwords") and UnitExists(unit) and UnitAffectingCombat(unit)
  if show then
    tex:SetTexture(STATE_ICON)
    tex:SetTexCoord(1, 0.5, 0, 0.484375)
    tex:ClearAllPoints()
    tex:SetPoint("CENTER", level, "CENTER", 0, 0)
    tex:Show()
    if covered[level] == nil then covered[level] = level:GetAlpha() end
    level:SetAlpha(0)
  else
    tex:Hide()
    if covered[level] ~= nil then
      level:SetAlpha(covered[level])
      covered[level] = nil
    end
  end
end

-- BBF playerDispelGlow.lua: the frame-shaped glow in the debuff's colour. "mine" uses 5.4.8's RAID filter,
-- which lists only debuffs the player can dispel.
local function dispelType(mode)
  local filter = mode == "mine" and "RAID" or nil
  for i = 1, 40 do
    local name, _, _, _, kind = UnitDebuff("player", i, filter)
    if not name then return nil end
    if kind and DebuffTypeColor and DebuffTypeColor[kind] then return kind end
  end
end

local function dispelGlow(skin, frame)
  if skin.key ~= "player" then return end
  local mode = UF:Get("player", "options.dispelGlow")
  local tex = texture(frame, "dispel", "OVERLAY")
  local kind = mode ~= "off" and dispelType(mode)
  if not kind then return tex:Hide() end
  local flash = _G.PlayerFrameFlash
  tex:SetTexture(UF.Media(UF:Get("player", "regions.PlayerFrameFlash.texture")))
  tex:SetTexCoord(unpack(UF:Get("player", "regions.PlayerFrameFlash.texcoord")))
  local size = UF:Get("player", "regions.PlayerFrameFlash.size")
  tex:SetSize(size[1], size[2])
  tex:ClearAllPoints()
  tex:SetPoint("CENTER", flash or frame, "CENTER", 0, 0)
  tex:SetBlendMode("ADD")
  local c = DebuffTypeColor[kind]
  tex:SetVertexColor(c.r, c.g, c.b)
  tex:Show()
end

-- BBF healer.lua: a healer cross on the portrait's top corner. 5.4.8 knows the role of group members and
-- the spec of arena opponents; anyone else stays unmarked.
local ROLES = "Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES"
local function isHealer(unit)
  if UnitGroupRolesAssigned(unit) == "HEALER" then return true end
  for i = 1, 5 do
    if UnitIsUnit(unit, "arena" .. i) then
      local spec = GetArenaOpponentSpec(i)
      local role = spec and select(6, GetSpecializationInfoByID(spec))
      return role == "HEALER"
    end
  end
  if unit == "player" then
    local spec = GetSpecialization()
    return spec ~= nil and GetSpecializationRole(spec) == "HEALER"
  end
end

local function healer(skin, frame, unit)
  local tex = texture(frame, "healer", "OVERLAY", 16)
  if not (on(skin, "healerIndicator") and UnitExists(unit) and UnitIsPlayer(unit) and isHealer(unit)) then
    return tex:Hide()
  end
  tex:SetTexture(ROLES)
  tex:SetTexCoord(20 / 64, 39 / 64, 1 / 64, 20 / 64)
  local spec = FRAMES[skin.key]
  tex:ClearAllPoints()
  tex:SetPoint("CENTER", _G[spec.portrait], "TOP" .. spec.outer, spec.outer == "RIGHT" and -6 or 6, -6)
  tex:Show()
end

local function classIcon(skin, frame, unit)
  local tex = texture(frame, "class", "OVERLAY", 20)
  if not (on(skin, "classIndicator") and UnitIsPlayer(unit)) then return tex:Hide() end
  local _, class = UnitClass(unit)
  local c = class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
  if not c then return tex:Hide() end
  besidePortrait(tex, skin, 1)
  tex:SetTexture(CIRCLES)
  tex:SetTexCoord(c[1], c[2], c[3], c[4])
  tex:Show()
end

local function racial(skin, frame, unit)
  local tex = texture(frame, "racial", "OVERLAY", 20)
  if not (on(skin, "racialIndicator") and UnitIsPlayer(unit)) then return tex:Hide() end
  local _, race = UnitRace(unit)
  local icon = race and RACIALS[race] and GetSpellTexture(RACIALS[race])
  if not icon then return tex:Hide() end
  besidePortrait(tex, skin, 2)
  tex:SetTexture(icon)
  tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  tex:Show()
end

local function absorb(skin, frame, unit)
  local icon = texture(frame, "absorbIcon", "OVERLAY", 14)
  local p = parts[frame]
  if not p.absorbText then
    p.absorbText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    p.absorbText:SetPoint("LEFT", icon, "RIGHT", 1, 0)
  end
  local amount = on(skin, "absorbIndicator") and UnitGetTotalAbsorbs(unit) or 0
  if amount <= 0 then
    icon:Hide()
    return p.absorbText:Hide()
  end
  icon:SetTexture(SHIELD)
  icon:ClearAllPoints()
  icon:SetPoint("BOTTOMLEFT", _G[FRAMES[skin.key].health], "TOPLEFT", 0, 14)
  local face = ns.Media.Path("font", UF:Get(skin.key, "options.font")) or ns.Media.Font("Fonts\\FRIZQT__.TTF")
  p.absorbText:SetFont(face, UF:Get(skin.key, "options.fontSize") or 10, "OUTLINE")
  p.absorbText:SetText(UF.FormatShort(amount))
  icon:Show()
  p.absorbText:Show()
end

-- Blizzard draws only the absorb that fits; the rest shows from the bar's right end inward.
local function overshield(skin, frame, unit)
  local bar = frame.healthbar
  if not bar then return end
  local tex = texture(bar, "over", "OVERLAY")
  if not on(skin, "overshield") then return tex:Hide() end
  local max = UnitHealthMax(unit) or 0
  local extra = max > 0 and UnitHealth(unit) + (UnitGetTotalAbsorbs(unit) or 0) - max or 0
  if extra <= 0 then return tex:Hide() end
  local width = bar:GetWidth() * math.min(extra / max, 1)
  tex:SetTexture(SHIELD, true, true)
  tex:SetTexCoord(0, width / 32, 0, bar:GetHeight() / 32)
  tex:ClearAllPoints()
  tex:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
  tex:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
  tex:SetWidth(width)
  tex:Show()
end

local GREEN = { mine = { 0, 1, 0 }, other = { 0, 0.7, 0 } }
local stockColors = setmetatable({}, { __mode = "k" })

local function healPrediction(skin, frame)
  local mode = UF:Get(skin.key, "options.healPrediction")
  if mode == "default" and not stockColors[frame.myHealPredictionBar] then return end
  for which, tex in pairs({ mine = frame.myHealPredictionBar, other = frame.otherHealPredictionBar }) do
    if not stockColors[tex] then stockColors[tex] = { tex:GetVertexColor() } end
    local c = mode == "green" and GREEN[which] or stockColors[tex]
    tex:SetVertexColor(c[1], c[2], c[3])
    tex:SetAlpha(mode == "hide" and 0 or 1)
  end
end

local function playerOnly(skin, frame)
  if skin.key ~= "player" then return end
  local stealth = texture(frame, "stealth", "OVERLAY")
  if on(skin, "stealthIndicator") and IsStealthed() then
    stealth:SetTexture(UF.Media("Unitframe2x\\UI-HUD-UnitFrame-Player-PortraitOn-Status"))
    stealth:SetTexCoord(0, 392 / 512, 0, 142 / 256)
    stealth:SetSize(196, 71)
    stealth:ClearAllPoints()
    stealth:SetPoint("CENTER", frame, "CENTER", 15, 7.05)
    stealth:SetVertexColor(0.3, 0.6, 1)
    stealth:Show()
  else
    stealth:Hide()
  end
  local ring = texture(frame, "elite", "ARTWORK")
  local coords = ELITE[UF:Get(skin.key, "options.eliteFrame")]
  if not coords then return ring:Hide() end
  ring:SetDrawLayer("ARTWORK", 3)
  ring:SetTexture(RING)
  ring:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
  ring:SetSize(80, 79)
  ring:ClearAllPoints()
  ring:SetPoint("CENTER", _G.PlayerPortrait, "CENTER", -4, 1)
  ring:Show()
end

local function barBackground(skin, frame)
  local spec = FRAMES[skin.key]
  local bg = texture(frame, "barBg", "BACKGROUND")
  if not on(skin, "barBackground") then return bg:Hide() end
  bg:SetTexture(0, 0, 0, 0.5)
  bg:ClearAllPoints()
  bg:SetPoint("TOPLEFT", _G[spec.health], "TOPLEFT", 0, 0)
  bg:SetPoint("BOTTOMRIGHT", _G[spec.mana], "BOTTOMRIGHT", 0, 0)
  bg:Show()
end

local function update(skin, frame)
  local unit = frame.unit
  if not unit then return end
  combat(skin, frame, unit)
  combatSwords(skin, frame, unit)
  healer(skin, frame, unit)
  dispelGlow(skin, frame)
  classIcon(skin, frame, unit)
  racial(skin, frame, unit)
  absorb(skin, frame, unit)
  overshield(skin, frame, unit)
  if frame.myHealPredictionBar and frame.otherHealPredictionBar then healPrediction(skin, frame) end
  playerOnly(skin, frame)
  barBackground(skin, frame)
end

local hooked = false
UF.restylers[#UF.restylers + 1] = function(skin, frame)
  if not FRAMES[skin.key] then return end
  owners[frame] = skin
  if not hooked and type(UnitFrameHealPredictionBars_Update) == "function" then
    hooked = true
    hooksecurefunc("UnitFrameHealPredictionBars_Update", function(f)
      if owners[f] then overshield(owners[f], f, f.unit) end
    end)
  end
  update(skin, frame)
end

local function refreshUnit(_, unit)
  for frame, skin in pairs(owners) do
    if unit == nil or frame.unit == unit then update(skin, frame) end
  end
end

for _, event in ipairs({ "UNIT_FLAGS", "UNIT_ABSORB_AMOUNT_CHANGED" }) do ns:RegisterEvent(event, refreshUnit) end
-- BuffFrame_Update runs on each UNIT_AURA for the player (BuffFrame.lua 18414); UNIT_AURA stays off our bus.
local function refreshDispel()
  for frame, skin in pairs(owners) do
    if skin.key == "player" then dispelGlow(skin, frame) end
  end
end
ns:RegisterEvent("PLAYER_LOGIN", function()
  if type(BuffFrame_Update) == "function" then hooksecurefunc("BuffFrame_Update", refreshDispel) end
end)
for _, event in ipairs({ "UPDATE_STEALTH", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE",
  "PLAYER_ROLES_ASSIGNED", "ARENA_OPPONENT_UPDATE", "ARENA_PREP_OPPONENT_SPECIALIZATIONS" }) do
  ns:RegisterEvent(event, function() refreshUnit(nil, nil) end)
end

local PREDICTION = {
  { value = "default", label = "Default" }, { value = "green", label = "Green" }, { value = "hide", label = "Hidden" },
}
local DISPEL_CHOICES = {
  { value = "off", label = "Off" }, { value = "mine", label = "Debuffs I can dispel" }, { value = "any", label = "Any dispellable debuff" },
}
local ELITE_CHOICES = {
  { value = "none", label = "None" }, { value = "elite", label = "Elite (gold)" }, { value = "rare", label = "Rare (silver)" },
}
local CHECKS = {
  { "combatIndicator", "Combat indicator" }, { "classIndicator", "Class indicator", true },
  { "racialIndicator", "Racial indicator", true }, { "absorbIndicator", "Absorb amount" },
  { "overshield", "Overshields" }, { "barBackground", "Dark bar background" },
}

for key in pairs(FRAMES) do
  local d = UF.byKey[key].defaults
  d.options = d.options or {}
  local entries = {}
  for _, c in ipairs(CHECKS) do
    if not (c[3] and key == "player") then
      d.options[c[1]] = false
      entries[#entries + 1] = { key = "options." .. c[1], kind = "check", label = c[2], group = "features", scope = "look" }
    end
  end
  d.options.healPrediction = "default"
  entries[#entries + 1] = { key = "options.healPrediction", kind = "select", label = "Heal prediction",
    choices = PREDICTION, group = "features", scope = "look" }
  d.options.healerIndicator = false
  entries[#entries + 1] = { key = "options.healerIndicator", kind = "check", label = "Healer icon on the portrait",
    group = "features", scope = "look" }
  if LEVEL[key] then
    d.options.combatSwords = false
    entries[#entries + 1] = { key = "options.combatSwords", kind = "check", label = "Combat swords over the level",
      group = "features", scope = "look" }
  end
  if key == "player" then
    d.options.dispelGlow = "off"
    entries[#entries + 1] = { key = "options.dispelGlow", kind = "select", label = "Dispel glow",
      choices = DISPEL_CHOICES, group = "features", scope = "look" }
    d.options.stealthIndicator, d.options.eliteFrame = false, "none"
    entries[#entries + 1] = { key = "options.stealthIndicator", kind = "check", label = "Stealth border",
      group = "features", scope = "look" }
    entries[#entries + 1] = { key = "options.eliteFrame", kind = "select", label = "Elite frame",
      choices = ELITE_CHOICES, group = "features", scope = "look" }
  end
  ns.Settings:Register(key, entries)
end
