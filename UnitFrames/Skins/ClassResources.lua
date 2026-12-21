local _, ns = ...

-- Stock 5.4.8 resource frames keep their art; they only move under the restyled
-- player frame. Offsets are TOP of each frame from a point under the player bars.
local X, Y = -69.5, 35
local RESOURCES = {
  PaladinPowerBar = { 5, "PALADIN", "Holy power" }, MonkHarmonyBar = { 18, "MONK", "Chi" },
  WarlockPowerFrame = { -7, "WARLOCK", "Warlock resource" }, EclipseBarFrame = { -1, "DRUID", "Eclipse" },
  PriestBarFrame = { 0.5, "PRIEST", "Shadow orbs" }, RuneFrame = { -6, "DEATHKNIGHT", "Runes" },
}

for frame, info in pairs(RESOURCES) do
  local dy = info[1]
  ns.Settings:RegisterMovable({
    key = "classres_" .. frame,
    frame = frame,
    placeHooks = { "PlayerFrame_ToPlayerArt", "PlayerFrame_ToVehicleArt" },
    defaults = { point = { "TOP", "PlayerFrame", "BOTTOMRIGHT", X, Y + dy } },
    class = info[2],
  }, "attached", info[3])
end
