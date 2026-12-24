local _, ns = ...

local BAR = "Unitframe\\UI-HUD-UnitFrame-TargetofTarget-PortraitOn-Bar-"
local SHEET = "Unitframe2x\\ui-hud-unitframe-targetoftarget-portraiton-"

-- Target-of-target, focus-target and pet share one small layout; `n` maps the
-- frame's region names, which differ between ToT and pet frames.
local function smallSkin(key, f, n, point, hooks, placeHooks)
  local health, mana = f .. "HealthBar", f .. "ManaBar"
  local skin = {
    key = key,
    frame = f,
    hooks = hooks,
    placeHooks = placeHooks,
    guardDefault = n.guardDefault,
    hide = n.hide,
    defaults = {
      scale = 1,
      size = { 120, 49 },
      point = point,
      pieces = {
        background = {
          layer = "BACKGROUND", sublevel = 1, texture = SHEET .. "2x",
          texcoord = { 0, 240 / 256, 0, 98 / 128 }, size = { 120, 49 },
          point = { "CENTER", "$parent", "CENTER", 0, 0 },
        },
      },
      regions = {
        [n.portrait] = {
          size = { 37, 37 }, layer = "BACKGROUND", sublevel = 0,
          point = { "TOPLEFT", "$parent", "TOPLEFT", 5, -5 },
        },
      },
      bars = {
        [health] = {
          texture = BAR .. "Health", colorTexture = BAR .. "Health-Status", color = { 1, 1, 1 }, size = { 70, 10.5 },
          point = { "BOTTOMLEFT", "$parent", "BOTTOMLEFT", 44, 22 },
        },
        [mana] = {
          powerUnit = n.unit, color = { 1, 1, 1 }, size = { 74, 7.5 },
          point = { "TOPLEFT", health, "BOTTOMLEFT", -4, -0.5 },
          powerTextures = {
            MANA = BAR .. "Mana", RAGE = BAR .. "Rage", FOCUS = BAR .. "Focus",
            ENERGY = BAR .. "Energy", RUNIC_POWER = BAR .. "RunicPower",
          },
        },
      },
      texts = {
        [n.name] = { point = { "BOTTOMLEFT", health, "TOPLEFT", 0, 1 } },
      },
    },
  }
  for region, text in pairs(n.texts or {}) do skin.defaults.texts[region] = text end
  for region, def in pairs(n.regions or {}) do skin.defaults.regions[region] = def end
  return skin
end

local function totNames(f, unit)
  return {
    unit = unit, portrait = f .. "Portrait", name = f .. "TextureFrameName",
    hide = { f .. "TextureFrameTexture", f .. "Background" },
    texts = { [f .. "TextureFrameDeadText"] = { point = { "CENTER", f .. "HealthBar", "CENTER", 0, 0 } } },
  }
end

local totHooks = { "TargetofTarget_Update", "UnitFrameManaBar_UpdateType" }

ns.Settings:RegisterMovable(smallSkin("targettarget", "TargetFrameToT", totNames("TargetFrameToT", "targettarget"),
  { "BOTTOMRIGHT", "TargetFrame", "BOTTOMRIGHT", -8, -15 }, totHooks, { "TargetFrame_SetLocked" }), "screen", "Target of target")

ns.Settings:RegisterMovable(smallSkin("focustarget", "FocusFrameToT", totNames("FocusFrameToT", "focustarget"),
  { "BOTTOMRIGHT", "FocusFrame", "BOTTOMRIGHT", -8, -15 }, totHooks, { "FocusFrame_SetSmallSize" }), "screen", "Focus target")

-- Runes and the warlock bars hang where the pet frame sits, so those pets go lower, as in stock
-- PetFrame_OnLoad. guardDefault: TotemFrame_AdjustPetFrame re-anchors a warlock's pet on totem updates.
local _, class = UnitClass("player")
local petY = ({ DEATHKNIGHT = -92, WARLOCK = -102 })[class] or -70

ns.Settings:RegisterMovable(smallSkin("pet", "PetFrame", {
  guardDefault = true, unit = "pet", portrait = "PetPortrait", name = "PetName", hide = { "PetFrameTexture" },
  texts = {
    PetFrameHealthBarText = { format = "short", point = { "CENTER", "PetFrameHealthBar", "CENTER", 0, 0 } },
    PetFrameManaBarText = { format = "short", point = { "CENTER", "PetFrameManaBar", "CENTER", 2, 0 } },
  },
  regions = {
    PetAttackModeTexture = {
      texture = SHEET .. "status-2x", texcoord = { 0, 240 / 256, 0, 98 / 128 }, size = { 120, 49 },
      point = { "CENTER", "$parent", "CENTER", 0, 0 },
    },
  },
}, { "TOPLEFT", "PlayerFrame", "TOPLEFT", 100, petY },
  { "PetFrame_Update", "UnitFrameManaBar_UpdateType" },
  { "PlayerFrame_ToVehicleArt", "PlayerFrame_ToPlayerArt" }), "screen", "Pet")

ns.Settings:RegisterText("targettarget", { name = "TargetFrameToTTextureFrameName" })
ns.Settings:RegisterText("focustarget", { name = "FocusFrameToTTextureFrameName" })
ns.Settings:RegisterText("pet", { health = "PetFrameHealthBarText", power = "PetFrameManaBarText", name = "PetName" })
ns.Settings:RegisterNames("targettarget", { name = "TargetFrameToTTextureFrameName" })
ns.Settings:RegisterNames("focustarget", { name = "FocusFrameToTTextureFrameName" })
ns.Settings:RegisterColor("targettarget", "TargetFrameToTHealthBar", "TargetFrameToTTextureFrameName")
ns.Settings:RegisterColor("focustarget", "FocusFrameToTHealthBar", "FocusFrameToTTextureFrameName")
ns.Settings:RegisterColor("pet", "PetFrameHealthBar", "PetName", true)
ns.Settings:RegisterVisibility("targettarget", { debuffs = { "TargetFrameToTDebuff1", "TargetFrameToTDebuff2",
  "TargetFrameToTDebuff3", "TargetFrameToTDebuff4" }, hideAlways = true })
ns.Settings:RegisterVisibility("focustarget", { debuffs = { "FocusFrameToTDebuff1", "FocusFrameToTDebuff2",
  "FocusFrameToTDebuff3", "FocusFrameToTDebuff4" }, hideAlways = true })
ns.Settings:RegisterVisibility("pet", {})
