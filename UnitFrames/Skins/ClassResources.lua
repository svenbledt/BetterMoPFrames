local _, ns = ...

-- Stock 5.4.8 resource frames keep their art; they only move under the restyled
-- player frame. Offsets are TOP of each frame from a point under the player bars.
local X, Y = -69.5, 35
local RESOURCES = {
  PaladinPowerBar = 5, MonkHarmonyBar = 18, WarlockPowerFrame = -7,
  EclipseBarFrame = -1, PriestBarFrame = 0.5, RuneFrame = -6,
}

for frame, dy in pairs(RESOURCES) do
  ns.Settings:RegisterMovable({
    key = "classres_" .. frame,
    frame = frame,
    placeHooks = { "PlayerFrame_ToPlayerArt", "PlayerFrame_ToVehicleArt" },
    defaults = { point = { "TOP", "PlayerFrame", "BOTTOMRIGHT", X, Y + dy } },
  }, "attached", "Class resource")
end
