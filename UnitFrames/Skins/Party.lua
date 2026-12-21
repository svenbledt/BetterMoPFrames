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

-- Party pets: the target-of-target art at 60%; the health bar is stretched over
-- the art's power slot because party pet frames have no power bar.
local P = F .. "PetFrame"
ns.UF:RegisterSkin({
  key = "partypet",
  instances = { pattern = "PartyMemberFrame%dPetFrame", count = 4 },
  hooks = { "PartyMemberFrame_UpdatePet" },
  hide = { P .. "Texture" },
  defaults = {
    scale = 0.6,
    size = { 120, 49 },
    -- Offsets are in the pet's 0.6 scale; members below anchor to this pet frame.
    point = { "TOPLEFT", "PartyMemberFrame$i", "BOTTOMLEFT", 42, 5 },
    pieces = {
      background = {
        layer = "BACKGROUND", sublevel = 1,
        texture = "Unitframe2x\\ui-hud-unitframe-targetoftarget-portraiton-2x",
        texcoord = { 0, 240 / 256, 0, 98 / 128 }, size = { 120, 49 },
        point = { "CENTER", "$parent", "CENTER", 0, 0 },
      },
    },
    regions = {
      [P .. "Portrait"] = {
        size = { 37, 37 }, layer = "BACKGROUND", sublevel = 0,
        point = { "TOPLEFT", "$parent", "TOPLEFT", 5, -5 },
      },
    },
    bars = {
      [P .. "HealthBar"] = {
        texture = BAR .. "Health-Status", size = { 74, 18.5 },
        point = { "BOTTOMLEFT", "$parent", "BOTTOMLEFT", 40, 14 },
      },
    },
  },
})
