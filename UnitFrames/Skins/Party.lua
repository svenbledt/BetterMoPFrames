local _, ns = ...

local BAR = "Partyframe\\UI-HUD-UnitFrame-Party-PortraitOn-Bar-"
local SHEET = "Partyframe\\uipartyframe"
local F = "PartyMemberFrame$i"

-- Members chain to the previous member, not to its pet frame as Blizzard does, so a
-- pet frame cannot push the list apart. Health art is tintable for offline grey.
ns.Settings:RegisterMovable({
  key = "party",
  instances = { pattern = "PartyMemberFrame%d", count = 4 },
  hooks = { "PartyMemberFrame_UpdateMember", "UnitFrameManaBar_UpdateType" },
  placeHooks = { "PartyMemberFrame_UpdateMember" },
  hide = { F .. "Texture" },
  defaults = {
    scale = 1,
    size = { 120, 53 },
    point = { "TOPLEFT", "PartyMemberFrame$prev", "BOTTOMLEFT", 0, -10 },
    pieces = {
      border = {
        layer = "ARTWORK", sublevel = 3, texture = SHEET,
        texcoord = { 0.480469, 0.949219, 0.222656, 0.414062 }, size = { 120, 49 },
        point = { "TOPLEFT", "$parent", "TOPLEFT", 1, -2 },
      },
    },
    regions = {
      [F .. "Portrait"] = { size = { 37, 37 }, point = { "TOPLEFT", "$parent", "TOPLEFT", 7, -6 } },
      [F .. "PVPIcon"] = { point = { "CENTER", "$parent", "TOPLEFT", 7, -24 } },
      [F .. "Flash"] = {
        texture = SHEET, texcoord = { 0.480469, 0.925781, 0.453125, 0.636719 }, size = { 114, 47 },
        layer = "ARTWORK", sublevel = 5, point = { "TOPLEFT", "$parent", "TOPLEFT", 2, -2 },
      },
    },
    bars = {
      [F .. "HealthBar"] = {
        texture = BAR .. "Health-Status", size = { 71, 10 },
        point = { "TOPLEFT", "$parent", "TOPLEFT", 44, -19 },
      },
      [F .. "ManaBar"] = {
        powerUnit = "party$i", color = { 1, 1, 1 }, size = { 74, 7 },
        point = { "TOPLEFT", "$parent", "TOPLEFT", 41, -30 },
        powerTextures = {
          MANA = BAR .. "Mana", RAGE = BAR .. "Rage", FOCUS = BAR .. "Focus",
          ENERGY = BAR .. "Energy", RUNIC_POWER = BAR .. "RunicPower",
        },
      },
    },
    texts = {
      [F .. "Name"] = { point = { "TOPLEFT", "$parent", "TOPLEFT", 46, -6 } },
      [F .. "HealthBarText"] = { format = "short", point = { "CENTER", F .. "HealthBar", "CENTER", 0, 0 } },
      [F .. "ManaBarText"] = { format = "short", point = { "CENTER", F .. "ManaBar", "CENTER", 0, 0 } },
    },
  },
}, "group", "Party")
ns.Settings:RegisterText("party", { health = F .. "HealthBarText", power = F .. "ManaBarText", name = F .. "Name" })
ns.Settings:RegisterNames("party", { name = F .. "Name" })
ns.Settings:RegisterColor("party", F .. "HealthBar", F .. "Name")
ns.Settings:RegisterVisibility("party", { pvp = { F .. "PVPIcon" }, role = { F .. "RoleIcon" }, aggro = { F .. "Flash" },
  hideAlways = true, hideInRaid = true, hideInArena = true })

-- Party pets: ToT art at 45%, drawn ART_X, ART_Y off the frame, which stays at Blizzard's
-- own anchor because Blizzard re-anchors it in combat (docs/2026-12-21-party-pet-anchor.md).
local P = F .. "PetFrame"
local ART_X, ART_Y = 75, -41
ns.UF:RegisterSkin({
  key = "partypet",
  instances = { pattern = "PartyMemberFrame%dPetFrame", count = 4 },
  hooks = { "PartyMemberFrame_UpdatePet" },
  placeHooks = { "PartyMemberFrame_ToPlayerArt", "PartyMemberFrame_ToVehicleArt", "PartyMemberFrame_UpdateMember" },
  pinned = true,
  hitRect = { ART_X, -ART_X, -ART_Y, ART_Y },
  hide = { P .. "Texture" },
  defaults = {
    scale = 0.45,
    size = { 120, 49 },
    point = { "TOPLEFT", "PartyMemberFrame$i", "TOPLEFT", 23, -43 },
    pieces = {
      background = {
        layer = "BACKGROUND", sublevel = 1,
        texture = "Unitframe2x\\ui-hud-unitframe-targetoftarget-portraiton-2x",
        texcoord = { 0, 240 / 256, 0, 98 / 128 }, size = { 120, 49 },
        point = { "CENTER", "$parent", "CENTER", ART_X, ART_Y },
      },
    },
    regions = {
      [P .. "Portrait"] = {
        size = { 37, 37 }, layer = "BACKGROUND", sublevel = 0,
        point = { "TOPLEFT", "$parent", "TOPLEFT", 5 + ART_X, -5 + ART_Y },
      },
      [P .. "Debuff1"] = { point = { "TOPLEFT", "$parent", "TOPLEFT", 24 + ART_X, -16 + ART_Y } },
    },
    bars = {
      [P .. "HealthBar"] = {
        texture = BAR .. "Health-Status", size = { 74, 18.5 },
        point = { "BOTTOMLEFT", "$parent", "BOTTOMLEFT", 40 + ART_X, 14 + ART_Y },
      },
    },
  },
})

-- BBF partyLevel.lua: the member's level under the portrait (5.4.8 party frames draw none).
local levels = setmetatable({}, { __mode = "k" })
function ns.UF.PartyLevelText(frame) return levels[frame] end

local function showLevel(frame, index)
  local text = levels[frame]
  local on = ns.UF:Get("party", "options.showLevel") == true
  if not text and not on then return end
  if not text then
    text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    levels[frame] = text
  end
  local unit = frame.unit or ("party" .. tostring(index))
  if not (on and UnitExists(unit)) then return text:Hide() end
  local level = UnitLevel(unit)
  text:ClearAllPoints()
  text:SetPoint("CENTER", _G["PartyMemberFrame" .. index .. "Portrait"] or frame, "BOTTOMLEFT", 4, 4)
  text:SetFont(ns.Media.Font((text:GetFont())), 10, "OUTLINE")
  text:SetText(level and level > 0 and tostring(level) or "??")
  text:Show()
end

ns.UF.restylers[#ns.UF.restylers + 1] = function(skin, frame, index)
  if skin.key == "party" then showLevel(frame, index) end
end
local function refreshLevels()
  for i = 1, 4 do
    local frame = _G["PartyMemberFrame" .. i]
    if frame and ns.UF.db then showLevel(frame, i) end
  end
end
for _, event in ipairs({ "UNIT_LEVEL", "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD" }) do
  ns:RegisterEvent(event, refreshLevels)
end
do
  local d = ns.UF.byKey.party.defaults
  d.options = d.options or {}
  d.options.showLevel = false
  ns.Settings:Register("party", { { key = "options.showLevel", kind = "check", label = "Show level",
    group = "features", scope = "look" } })
end
