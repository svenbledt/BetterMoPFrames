local _, ns = ...

local BAR = "Partyframe\\UI-HUD-UnitFrame-Party-PortraitOn-Bar-"
local SHEET = "Partyframe\\uipartyframe"
local F = "PartyMemberFrame$i"

-- No point: Blizzard stacks members, and one point cannot say "below the previous".
-- Health uses tintable Status art, uncoloured, so Blizzard's offline grey shows.
ns.UF:RegisterSkin({
  key = "party",
  instances = { pattern = "PartyMemberFrame%d", count = 4 },
  hooks = { "PartyMemberFrame_UpdateMember", "UnitFrameManaBar_UpdateType" },
  hide = { F .. "Texture" },
  defaults = {
    scale = 1,
    size = { 120, 53 },
    pieces = {
      border = {
        layer = "ARTWORK", sublevel = 3, texture = SHEET,
        texcoord = { 0.480469, 0.949219, 0.222656, 0.414062 }, size = { 120, 49 },
        point = { "TOPLEFT", "$parent", "TOPLEFT", 1, -2 },
      },
    },
    regions = {
      [F .. "Portrait"] = { size = { 37, 37 }, point = { "TOPLEFT", "$parent", "TOPLEFT", 7, -6 } },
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
})

-- Party pets: bar art only; there is no retail party-pet frame to copy the layout from.
ns.UF:RegisterSkin({
  key = "partypet",
  instances = { pattern = "PartyMemberFrame%dPetFrame", count = 4 },
  hooks = { "PartyMemberFrame_UpdatePet" },
  defaults = {
    bars = { [F .. "PetFrameHealthBar"] = { texture = BAR .. "Health-Status" } },
  },
})
