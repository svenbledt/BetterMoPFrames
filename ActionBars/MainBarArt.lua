local _, ns = ...

-- Main bar end caps, page arrows, XP and reputation bars. Atlas coordinates from
-- DragonUI's utils/atlas.lua (MIT, (c) NeticSoul); the art is Blizzard's.
local SHEET, FOREVER = "ActionBars\\uiactionbar2x_", "ActionBars\\uiactionbar2x_forever"
local BAR_WIDTH = 458

local function cap(texture, coords, w, h, side)
  local left = side == "left"
  return {
    texture = texture, texcoord = coords, size = { w, h }, layer = "OVERLAY",
    point = left and { "BOTTOMRIGHT", "ActionButton1", "BOTTOMLEFT", 22, -10 }
      or { "BOTTOMLEFT", "ActionButton12", "BOTTOMRIGHT", -22, -10 },
  }
end

local GRYPHON_L = cap(SHEET, { 1 / 512, 357 / 512, 209 / 1024, 543 / 1024 }, 92, 92, "left")
local GRYPHON_R = cap(SHEET, { 1 / 512, 357 / 512, 545 / 1024, 879 / 1024 }, 92, 92, "right")
local WYVERN_L = cap(FOREVER, { 1 / 1024, 481 / 1024, 283 / 1024, 563 / 1024 }, 123, 76, "left")
local WYVERN_R = cap(FOREVER, { 483 / 1024, 963 / 1024, 283 / 1024, 563 / 1024 }, 123, 76, "right")
local NO_CAPS = { capLeft = { hidden = true }, capRight = { hidden = true } }

local main = ns.UF.byKey.mainbar
main.defaults.options = main.defaults.options or {}
main.defaults.options.endCaps = "gryphon"
ns.Settings:Register("mainbar", {
  { key = "options.endCaps", kind = "select", label = "End caps", group = "visibility", scope = "look",
    choices = { { value = "gryphon", label = "Gryphons" }, { value = "wyvern", label = "Wyverns" },
      { value = "none", label = "None" } } },
})

-- Caps only frame one row of twelve; beside any other layout they would float.
local function capState()
  if ns.UF:Get("mainbar", "layout.columns") ~= 12 then return "off" end
  return ns.UF:Get("mainbar", "options.endCaps")
end

local STOCK = {}
for i = 0, 3 do
  STOCK[#STOCK + 1] = "MainMenuBarTexture" .. i
  STOCK[#STOCK + 1] = "MainMenuMaxLevelBar" .. i
end
STOCK[#STOCK + 1] = "MainMenuBarLeftEndCap"
STOCK[#STOCK + 1] = "MainMenuBarRightEndCap"

ns.UF:RegisterSkin({
  key = "mainbarart",
  module = "ActionBars",
  frame = "MainMenuBarArtFrame",
  select = capState,
  hide = STOCK,
  defaults = {
    pieces = { capLeft = GRYPHON_L, capRight = GRYPHON_R },
    variants = {
      gryphon = { pieces = {} },
      wyvern = { pieces = { capLeft = WYVERN_L, capRight = WYVERN_R } },
      none = { pieces = NO_CAPS },
      off = { pieces = NO_CAPS },
    },
    regions = {
      ActionBarUpButton = { point = { "TOPLEFT", "ActionButton12", "TOPRIGHT", 6, 4 } },
      ActionBarDownButton = { point = { "TOP", "ActionBarUpButton", "BOTTOM", 0, 2 } },
      MainMenuBarPageNumber = { point = { "LEFT", "ActionBarUpButton", "RIGHT", 2, -9 } },
    },
  },
})

-- The caps read the main bar's settings, so its changes repaint them.
for _, method in ipairs({ "Set", "Reset" }) do
  hooksecurefunc(ns.UF, method, function(_, key)
    if key == "mainbar" and ns.UF.enabled then ns.UF:Restyle("mainbarart") end
  end)
end

local XP_TEX, REP_TEX = {}, {}
for i = 0, 3 do
  XP_TEX[#XP_TEX + 1] = "MainMenuXPBarTexture" .. i
  REP_TEX[#REP_TEX + 1] = "ReputationWatchBarTexture" .. i
  REP_TEX[#REP_TEX + 1] = "ReputationXPBarTexture" .. i
end

local UNDER_MAIN = { "TOPLEFT", "ActionButton1", "BOTTOMLEFT", 0, -4 }

ns.Settings:RegisterMovable({
  key = "xpbar",
  module = "ActionBars",
  frame = "MainMenuExpBar",
  watch = "MainMenuExpBar",
  hide = XP_TEX,
  placeHooks = { "MainMenuBar_UpdateExperienceBars" },
  defaults = {
    point = UNDER_MAIN, size = { BAR_WIDTH, 10 },
    bars = { MainMenuExpBar = { texture = "XP\\Main" } },
  },
}, "attached", "XP bar")

ns.Settings:RegisterMovable({
  key = "repbar",
  module = "ActionBars",
  frame = "ReputationWatchBar",
  stack = { on = { "xpbar" }, point = { "TOPLEFT", "BOTTOMLEFT", 0, -2 } },
  hide = REP_TEX,
  placeHooks = { "ReputationWatchBar_Update" },
  defaults = {
    point = UNDER_MAIN, size = { BAR_WIDTH, 10 },
    bars = { ReputationWatchStatusBar = { texture = "Reputation\\Rep", size = { BAR_WIDTH, 10 } } },
  },
}, "attached", "Reputation bar")
