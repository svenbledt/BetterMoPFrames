local _, ns = ...

local BAR = "Unitframe\\UI-HUD-UnitFrame-Player-PortraitOn-Bar-"
local SHEET = "Unitframe2x\\"

ns.UF:RegisterSkin({
  key = "player",
  frame = "PlayerFrame",
  hooks = {
    "PlayerFrame_ToPlayerArt", "PlayerFrame_ToVehicleArt", "PlayerFrame_UpdateStatus",
    "UnitFrameManaBar_UpdateType",
  },
  placeHooks = { "PlayerFrame_SetLocked", "PlayerFrame_ResetUserPlacedPosition" },
  hide = { "PlayerFrameTexture", "PlayerFrameBackground", "PlayerFrameVehicleTexture" },
  defaults = {
    scale = 1,
    point = { "TOPLEFT", "UIParent", "TOPLEFT", -19, -4 },
    pieces = {
      background = {
        layer = "ARTWORK", texture = SHEET .. "ui-hud-unitframe-player-portraiton-2x",
        texcoord = { 0, 396 / 512, 0, 142 / 256 }, size = { 198, 71 },
        point = { "CENTER", "$parent", "CENTER", 16, 6.05 },
      },
      corner = {
        layer = "OVERLAY", sublevel = 5,
        texture = SHEET .. "ui-hud-unitframe-player-portraiton-cornerembellishment-2x",
        texcoord = { 0, 44 / 64, 0, 44 / 64 }, size = { 22, 22 },
        point = { "CENTER", "$parent", "CENTER", -30.5, -9.5 },
      },
    },
    regions = {
      PlayerPortrait = {
        size = { 57, 57 }, layer = "BACKGROUND", sublevel = -1,
        point = { "TOPLEFT", "$parent", "TOPLEFT", 42, -15 },
      },
      PlayerStatusTexture = {
        texture = SHEET .. "UI-HUD-UnitFrame-Player-PortraitOn-Status",
        texcoord = { 0, 392 / 512, 0, 142 / 256 }, size = { 196, 71 },
        point = { "CENTER", "$parent", "CENTER", 15, 7.05 },
      },
    },
    bars = {
      PlayerFrameHealthBar = {
        texture = BAR .. "Health", color = { 1, 1, 1 }, size = { 124, 20 },
        point = { "CENTER", "$parent", "CENTER", 46.95, 5.5 },
      },
      PlayerFrameManaBar = {
        powerUnit = "player", color = { 1, 1, 1 }, size = { 124, 10.5 },
        point = { "CENTER", "$parent", "CENTER", 46.95, -10 },
        powerTextures = {
          MANA = BAR .. "Mana", RAGE = BAR .. "Rage", FOCUS = BAR .. "Focus",
          ENERGY = BAR .. "Energy", RUNIC_POWER = BAR .. "RunicPower",
        },
      },
    },
    texts = {
      PlayerName = { point = { "BOTTOMLEFT", "PlayerFrameHealthBar", "TOPLEFT", 0, 1 } },
      PlayerLevelText = { point = { "BOTTOMRIGHT", "PlayerFrameHealthBar", "TOPRIGHT", -5, 1 } },
      PlayerFrameHealthBarText = {
        format = "short", point = { "CENTER", "PlayerFrameHealthBar", "CENTER", 0, 0 },
      },
      PlayerFrameManaBarText = {
        format = "short", point = { "CENTER", "PlayerFrameManaBar", "CENTER", 0, -0.75 },
      },
    },
  },
})
