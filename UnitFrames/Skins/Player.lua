local _, ns = ...

local BAR = "Unitframe\\UI-HUD-UnitFrame-Player-PortraitOn-Bar-"
local ATLAS = "Shared\\uiunitframe"
local REST = "Shared\\uiunitframerestingflipbook"
local REST_FRAMES, REST_COLUMNS, REST_CELL, REST_SECONDS = 42, 6, 60 / 512, 1.5

-- Frame k of the retail resting "zzz" flipbook: 6 columns x 7 rows of 60px cells (measured).
function ns.UF.RestFlipbookCoords(k)
  k = k % REST_FRAMES
  local col, row = k % REST_COLUMNS, math.floor(k / REST_COLUMNS)
  return col * REST_CELL, (col + 1) * REST_CELL, row * REST_CELL, (row + 1) * REST_CELL
end
local SHEET = "Unitframe2x\\"

ns.Settings:RegisterMovable({
  key = "player",
  frame = "PlayerFrame",
  hooks = {
    "PlayerFrame_ToPlayerArt", "PlayerFrame_ToVehicleArt", "PlayerFrame_UpdateStatus",
    "UnitFrameManaBar_UpdateType",
  },
  placeHooks = { "PlayerFrame_SetLocked", "PlayerFrame_ResetUserPlacedPosition" },
  hide = {
    "PlayerFrameTexture", "PlayerFrameBackground", "PlayerFrameVehicleTexture",
    "PlayerRestGlow", "PlayerAttackGlow", "PlayerStatusGlow",
  },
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
      PlayerRestIcon = {
        texture = REST, texcoord = { ns.UF.RestFlipbookCoords(0) }, size = { 24, 24 },
        point = { "CENTER", "PlayerPortrait", "BOTTOMLEFT", 4, 4 },
      },
      PlayerAttackIcon = {
        texture = ATLAS, texcoord = { 0.9775390625, 0.9931640625, 0.259765625, 0.291015625 },
        size = { 16, 16 }, point = { "BOTTOMRIGHT", "PlayerPortrait", "BOTTOMRIGHT", -3, 0 },
      },
      PlayerAttackBackground = {
        texture = ATLAS, texcoord = { 0.1494140625, 0.1806640625, 0.8203125, 0.8828125 },
        size = { 32, 32 }, point = { "CENTER", "PlayerAttackIcon", "CENTER", 0, 0 },
      },
      PlayerPortrait = {
        size = { 57, 57 }, layer = "BACKGROUND", sublevel = -1,
        point = { "TOPLEFT", "$parent", "TOPLEFT", 42, -15 },
      },
      PlayerStatusTexture = {
        texture = SHEET .. "UI-HUD-UnitFrame-Player-PortraitOn-Status",
        texcoord = { 0, 392 / 512, 0, 142 / 256 }, size = { 196, 71 },
        point = { "CENTER", "$parent", "CENTER", 15, 7.05 },
      },
      -- Aggro: retail's frame-shaped glow; Blizzard still tints it by threat.
      PlayerFrameFlash = {
        texture = SHEET .. "UI-HUD-UnitFrame-Player-PortraitOn-Status",
        texcoord = { 0, 392 / 512, 0, 142 / 256 }, size = { 196, 71 },
        point = { "CENTER", "$parent", "CENTER", 15, 7.05 },
      },
      -- Shares a frame and ARTWORK 0 with PlayerStatusTexture (probe); one sublevel up wins.
      PlayerPVPIcon = { layer = "ARTWORK", sublevel = 1 },
      PlayerFrameRoleIcon = { size = { 12, 12 }, point = { "RIGHT", "PlayerLevelText", "LEFT", -2, 0 } },
    },
    bars = {
      PlayerFrameHealthBar = {
        texture = BAR .. "Health", colorTexture = BAR .. "Health-Status", color = { 1, 1, 1 }, size = { 124, 20 },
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
}, "screen", "Player")
ns.Settings:RegisterText("player", {
  health = "PlayerFrameHealthBarText", power = "PlayerFrameManaBarText", name = "PlayerName", level = "PlayerLevelText",
})
ns.Settings:RegisterNames("player", {
  name = "PlayerName", level = "PlayerLevelText", bar = "PlayerFrameHealthBar", outer = "RIGHT",
})
ns.Settings:RegisterColor("player", "PlayerFrameHealthBar", "PlayerName")
ns.Settings:RegisterVisibility("player", {
  pvp = { "PlayerPVPIcon", "PlayerPVPTimerText" }, statusGlow = { "PlayerStatusTexture" },
  group = { "PlayerFrameGroupIndicator" }, leader = { "PlayerLeaderIcon", "PlayerMasterIcon", "PlayerGuideIcon" },
  combatGlow = { "PlayerFrameFlash" },
  restCombat = { "PlayerRestIcon", "PlayerAttackIcon", "PlayerAttackBackground" },
})

-- 5.4.8 has no flipbook animation, so step the rest icon's texcoords while it shows.
local restFrame, restTime = 0, 0
local animator = CreateFrame("Frame")
animator:SetScript("OnUpdate", function(_, elapsed)
  local icon = _G.PlayerRestIcon
  if not icon or not icon:IsVisible() then return end
  restTime = restTime + elapsed
  local step = REST_SECONDS / REST_FRAMES
  if restTime < step then return end
  restFrame = restFrame + math.floor(restTime / step)
  restTime = restTime % step
  icon:SetTexCoord(ns.UF.RestFlipbookCoords(restFrame))
end)
