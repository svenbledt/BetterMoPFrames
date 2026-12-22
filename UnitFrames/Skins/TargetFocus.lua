local _, ns = ...

local BAR = "Unitframe\\UI-HUD-UnitFrame-Target-PortraitOn-Bar-"
local SHEET = "Unitframe2x\\"
local RING = "Shared\\uiunitframeboss2x"

local function ringVariant(portrait, texcoord, size, x)
  return { pieces = { ring = {
    hidden = false, texcoord = texcoord, size = size,
    point = { "CENTER", portrait, "CENTER", x, 1 },
  } } }
end

-- Shared with Skins/BossArena.lua: boss frames use the target frame template.
function ns.UF.TargetSkin(key, f, point, extra)
  local health, mana = f .. "HealthBar", f .. "ManaBar"
  local portrait = f .. "Portrait"
  local elite = ringVariant(portrait, { 0.001953125, 0.314453125, 0.322265625, 0.630859375 }, { 80, 79 }, 4)
  local rare = ringVariant(portrait, { 0.00390625, 0.31640625, 0.64453125, 0.953125 }, { 80, 79 }, 4)
  local boss = ringVariant(portrait, { 0.001953125, 0.388671875, 0.001953125, 0.31835937 }, { 99, 81 }, 13)
  local skin = {
    key = key,
    frame = f,
    hooks = {
      "TargetFrame_CheckClassification", "TargetFrame_Update", "TargetFrame_CheckFaction",
      "UnitFrameManaBar_UpdateType",
    },
    placeHooks = { "TargetFrame_SetLocked", "TargetFrame_ResetUserPlacedPosition" },
    hide = { f .. "TextureFrameTexture", f .. "Background" },
    select = function(frame) return frame.unit and UnitClassification(frame.unit) end,
    defaults = {
      scale = 1,
      point = point,
      pieces = {
        background = {
          layer = "BACKGROUND", sublevel = 1, texture = SHEET .. "ui-hud-unitframe-target-portraiton-2x",
          texcoord = { 0, 384 / 512, 0, 134 / 256 }, size = { 192, 67 },
          point = { "CENTER", "$parent", "CENTER", -20, 6 },
        },
        ring = {
          layer = "ARTWORK", sublevel = 3, texture = RING, hidden = true,
          texcoord = elite.pieces.ring.texcoord, size = { 80, 79 },
          point = { "CENTER", portrait, "CENTER", 4, 1 },
        },
      },
      variants = { elite = elite, rare = rare, rareelite = rare, worldboss = boss },
      regions = {
        [portrait] = {
          size = { 56, 56 }, layer = "BACKGROUND", sublevel = 0,
          point = { "CENTER", "$parent", "CENTER", 41, 8 },
        },
        [f .. "NameBackground"] = {
          texture = SHEET .. "ui-hud-unitframe-target-portraiton-type-2x",
          texcoord = { 0, 270 / 512, 0, 35 / 64 }, size = { 135, 17.5 },
          point = { "BOTTOMLEFT", health, "TOPLEFT", -0.5, -3 },
        },
        [f .. "Flash"] = {
          texture = SHEET .. "ui-hud-unitframe-target-portraiton-incombat-2x",
          texcoord = { 0, 376 / 512, 0, 134 / 256 }, size = { 188, 67 },
          point = { "CENTER", "$parent", "CENTER", -20.5, 7.5 },
        },
      },
      bars = {
        [health] = {
          texture = BAR .. "Health", colorTexture = BAR .. "Health-Status", color = { 1, 1, 1 }, size = { 126, 20 },
          point = { "CENTER", "$parent", "CENTER", -50.5, 6 },
        },
        [mana] = {
          powerUnit = extra.unit, color = { 1, 1, 1 }, size = { 134, 10 },
          point = { "TOPLEFT", health, "BOTTOMLEFT", 0, -1 },
          powerTextures = {
            MANA = BAR .. "Mana", RAGE = BAR .. "Rage", FOCUS = BAR .. "Focus",
            ENERGY = BAR .. "Energy", RUNIC_POWER = BAR .. "RunicPower",
          },
        },
      },
      texts = {
        [f .. "TextureFrameName"] = { point = { "BOTTOMRIGHT", health, "TOPRIGHT", -2, 1 } },
        [f .. "TextureFrameLevelText"] = { point = { "BOTTOMLEFT", health, "TOPLEFT", 5, 1 } },
        [f .. "TextureFrameDeadText"] = { point = { "CENTER", health, "CENTER", 0, 0 } },
        [f .. "TextureFrameHealthBarText"] = {
          format = "short", point = { "CENTER", health, "CENTER", 0, 0 },
        },
        [f .. "TextureFrameManaBarText"] = {
          format = "short", point = { "CENTER", mana, "CENTER", -4.5, 0 },
        },
      },
    },
  }
  for _, h in ipairs(extra.placeHooks or {}) do skin.placeHooks[#skin.placeHooks + 1] = h end
  return skin
end

ns.Settings:RegisterMovable(ns.UF.TargetSkin("target", "TargetFrame", { "TOPLEFT", "UIParent", "TOPLEFT", 250, -4 }, { unit = "target" }), "screen", "Target")
-- FocusFrame_SetSmallSize rescales the focus frame from the fullSizeFocusFrame option.
ns.Settings:RegisterMovable(ns.UF.TargetSkin("focus", "FocusFrame", { "TOPLEFT", "UIParent", "TOPLEFT", 250, -170 },
  { unit = "focus", placeHooks = { "FocusFrame_SetSmallSize" } }), "screen", "Focus")

function ns.UF.TargetTexts(f)
  return {
    health = f .. "TextureFrameHealthBarText", power = f .. "TextureFrameManaBarText",
    name = f .. "TextureFrameName", level = f .. "TextureFrameLevelText",
  }
end

ns.Settings:RegisterText("target", ns.UF.TargetTexts("TargetFrame"))
ns.Settings:RegisterText("focus", ns.UF.TargetTexts("FocusFrame"))
for key, f in pairs({ target = "TargetFrame", focus = "FocusFrame" }) do
  ns.Settings:RegisterNames(key, {
    name = f .. "TextureFrameName", level = f .. "TextureFrameLevelText", bar = f .. "HealthBar", outer = "LEFT",
  })
end
ns.Settings:RegisterColor("target", "TargetFrameHealthBar", "TargetFrameTextureFrameName")
ns.Settings:RegisterColor("focus", "FocusFrameHealthBar", "FocusFrameTextureFrameName")
for key, f in pairs({ target = "TargetFrame", focus = "FocusFrame" }) do
  ns.Settings:RegisterVisibility(key, {
    pvp = { f .. "TextureFramePVPIcon" }, leader = { f .. "TextureFrameLeaderIcon" },
    nameBackground = { f .. "NameBackground" }, combatGlow = { f .. "Flash" }, elite = { "ring" },
  })
end
