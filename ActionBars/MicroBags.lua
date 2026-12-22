local _, ns = ...

-- Micro menu and bags leave the stock wide bar for the bottom right; MicroArt.lua draws them.

-- Vehicles and pet battles move the micro menu on purpose; Blizzard keeps that spot.
local function ownSpot()
  if UnitHasVehicleUI("player") then return false end
  return not (C_PetBattles and C_PetBattles.IsInBattle())
end
ns.ActionBars.MicroOwnSpot = ownSpot

ns.Settings:RegisterMovable({
  key = "micromenu",
  module = "ActionBars",
  frame = "CharacterMicroButton",
  span = { "CharacterMicroButton", "HelpMicroButton" },
  placeHooks = { "MoveMicroButtons", "UpdateMicroButtons" },
  placeWhen = ownSpot,
  defaults = { point = { "BOTTOMLEFT", "UIParent", "BOTTOMRIGHT", -361, 4 }, options = { hide = false } },
}, "screen", "Micro menu")
ns.Settings:Register("micromenu", {
  { key = "options.hide", kind = "check", label = "Hide the micro menu", group = "visibility", scope = "look" },
})

ns.Settings:RegisterMovable({
  key = "bags",
  module = "ActionBars",
  frame = "MainMenuBarBackpackButton",
  span = { "CharacterBag3Slot", "MainMenuBarBackpackButton" },
  defaults = { point = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -10, 48 }, options = { collapsed = false, hide = false } },
}, "screen", "Bags")
ns.Settings:Register("bags", {
  { key = "options.hide", kind = "check", label = "Hide the bag bar", group = "visibility", scope = "look" },
})
