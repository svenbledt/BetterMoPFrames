local _, ns = ...

-- Boss frames: the target layout per instance. No point or placeHooks, because
-- Blizzard stacks Boss2..5 under Boss1 and moves Boss1 with the objective tracker.
local boss = ns.UF.TargetSkin("boss", "Boss$iTargetFrame", nil, { unit = "boss$i" })
boss.frame = nil
boss.instances = { pattern = "Boss%dTargetFrame", count = 5 }
boss.placeHooks = nil
boss.defaults.scale = 0.75
ns.Settings:RegisterMovable(boss, "group", "Boss")
ns.Settings:RegisterText("boss", ns.UF.TargetTexts("Boss$iTargetFrame"))
ns.Settings:RegisterColor("boss", "Boss$iTargetFrameHealthBar", "Boss$iTargetFrameTextureFrameName")

local BAR = "Partyframe\\UI-HUD-UnitFrame-Party-PortraitOn-Bar-"
local F = "ArenaEnemyFrame$i"

-- Arena: bar art only; Blizzard_ArenaUI's compact layout has no reference restyle.
ns.Settings:RegisterMovable({
  key = "arena",
  instances = { pattern = "ArenaEnemyFrame%d", count = 5 },
  loadOnDemand = "Blizzard_ArenaUI",
  hideWith = { "ArenaEnemyFrames", "ArenaPrepFrames" },
  hooks = { "UnitFrameManaBar_UpdateType" },
  defaults = {
    bars = {
      [F .. "HealthBar"] = { texture = BAR .. "Health-Status" },
      [F .. "ManaBar"] = {
        powerUnit = "arena$i", color = { 1, 1, 1 },
        powerTextures = {
          MANA = BAR .. "Mana", RAGE = BAR .. "Rage", FOCUS = BAR .. "Focus",
          ENERGY = BAR .. "Energy", RUNIC_POWER = BAR .. "RunicPower",
        },
      },
    },
  },
}, "group", "Arena")
ns.Settings:RegisterColor("arena", F .. "HealthBar")
ns.Settings:RegisterVisibility("boss", { hideAlways = true })
ns.Settings:RegisterVisibility("arena", { hideAlways = true })
