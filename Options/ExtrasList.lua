-- Which options came from BetterBlizzFrames: they list on the options window's Extras tab, the rest stay
-- on their own pages. Pages in WHOLE are BetterBlizzFrames' throughout.
local _, ns = ...

local WHOLE = { auras = true, classres_Maelstrom = true, lossOfControl = true, queueTimer = true }

local KEYS = {
  buffs = {
    "options.durationFont", "options.durationOutline", "options.durationSize",
  },
  buttons = {
    "cooldown.low", "cooldown.tenths", "hideEquipped", "rangeStyle", "zoom",
  },
  castbar = {
    "options.targetText",
  },
  chat = {
    "filters.arenaNpc", "filters.durability", "filters.emote", "filters.gladius", "filters.system",
    "filters.talent", "options.darnassian", "options.hideButtons",
  },
  classres_EclipseBarFrame = {
    "options.hideText",
  },
  classres_MonkHarmonyBar = {
    "options.hideBackground",
  },
  darkmode = {
    "options.auras", "options.nameplates", "options.tooltip",
  },
  focuscastbar = {
    "options.castOnMe", "options.detach", "options.edgeEnd", "options.edgeHighlight", "options.edgeMiddle",
    "options.edgeStart", "options.interruptColor", "options.interruptIcon", "options.interruptRange",
    "options.raiseStrata", "options.targetText", "options.tradeskills",
  },
  focus = {
    "options.bigDebuffs", "options.bigDebuffsTimer", "options.combatSwords", "options.healerIndicator",
    "options.pixelEdge", "options.pixelHealth", "options.pixelPower", "options.pixelWidth", "options.smoothBars",
    "options.style", "tweaks.Leader.scale", "tweaks.Leader.x", "tweaks.Leader.y", "tweaks.Level.scale",
    "tweaks.Level.x", "tweaks.Level.y", "tweaks.PetBattle.scale", "tweaks.PetBattle.x", "tweaks.PetBattle.y",
    "tweaks.Pvp.scale", "tweaks.Pvp.x", "tweaks.Pvp.y", "tweaks.Quest.scale", "tweaks.Quest.x", "tweaks.Quest.y",
    "tweaks.RaidTarget.scale", "tweaks.RaidTarget.x", "tweaks.RaidTarget.y",
  },
  lootWindow = {
    "options.fastLoot",
  },
  media = {
    "options.classColor", "options.customReaction", "options.npcBoss", "options.npcColors", "options.npcElite",
    "options.npcMinus", "options.npcRare", "options.oneClassColor", "options.onePowerColor", "options.powerColor",
    "options.raidBackground", "options.raidBackgroundColor", "options.reactionFriendly", "options.reactionHostile",
    "options.reactionNeutral",
  },
  minimap = {
    "options.hide", "options.hideInArena", "options.unclamp", "options.zoneText",
  },
  partycastbar = {
    "options.castOnMe", "options.enabled", "options.targetText",
  },
  party = {
    "options.bigDebuffs", "options.bigDebuffsTimer", "options.showLevel", "tweaks.Leader.scale", "tweaks.Leader.x",
    "tweaks.Leader.y", "tweaks.NotPresent.scale", "tweaks.NotPresent.x", "tweaks.NotPresent.y", "tweaks.Pvp.scale",
    "tweaks.Pvp.x", "tweaks.Pvp.y", "tweaks.ReadyCheck.scale", "tweaks.ReadyCheck.x", "tweaks.ReadyCheck.y",
    "tweaks.Role.scale", "tweaks.Role.x", "tweaks.Role.y",
  },
  petbar = {
    "options.hideBar",
  },
  petcastbar = {
    "options.petCasts",
  },
  player = {
    "options.bigDebuffs", "options.bigDebuffsTimer", "options.dispelGlow", "options.healerIndicator",
    "options.pixelEdge", "options.pixelHealth", "options.pixelPower", "options.pixelWidth", "options.smoothBars",
    "options.style", "options.totemScale", "options.totemSwipe", "options.totemTimer", "tweaks.Combat.scale",
    "tweaks.Combat.x", "tweaks.Combat.y", "tweaks.Leader.scale", "tweaks.Leader.x", "tweaks.Leader.y",
    "tweaks.Level.scale", "tweaks.Level.x", "tweaks.Level.y", "tweaks.Pvp.scale", "tweaks.Pvp.x", "tweaks.Pvp.y",
    "tweaks.Role.scale", "tweaks.Role.x", "tweaks.Role.y",
  },
  raid = {
    "options.highlightColor", "options.highlightStyle", "options.nameAlign", "options.nameY", "options.pixelBorder",
    "options.pixelBorderSize",
  },
  stancebar = {
    "options.hideBar",
  },
  targetcastbar = {
    "options.castOnMe", "options.detach", "options.edgeEnd", "options.edgeHighlight", "options.edgeMiddle",
    "options.edgeStart", "options.interruptColor", "options.interruptIcon", "options.interruptRange",
    "options.raiseStrata", "options.targetText", "options.tradeskills",
  },
  target = {
    "combo.always", "combo.anticipation", "combo.classColor", "combo.instant", "options.bigDebuffs",
    "options.bigDebuffsTimer", "options.combatSwords", "options.healerIndicator", "options.pixelEdge",
    "options.pixelHealth", "options.pixelPower", "options.pixelWidth", "options.smoothBars", "options.style",
    "tweaks.Leader.scale", "tweaks.Leader.x", "tweaks.Leader.y", "tweaks.Level.scale", "tweaks.Level.x",
    "tweaks.Level.y", "tweaks.PetBattle.scale", "tweaks.PetBattle.x", "tweaks.PetBattle.y", "tweaks.Pvp.scale",
    "tweaks.Pvp.x", "tweaks.Pvp.y", "tweaks.Quest.scale", "tweaks.Quest.x", "tweaks.Quest.y",
    "tweaks.RaidTarget.scale", "tweaks.RaidTarget.x", "tweaks.RaidTarget.y",
  },
  tooltip = {
    "options.guildColor", "options.hideFaction", "options.hideHealth", "options.hideInArena",
    "options.hideInCombat", "options.hidePvp", "options.levelColor", "options.reaction",
  },
  tracker = {
    "options.hideInArena",
  },
  xpbar = {
    "options.questXP", "options.texture",
  },
}

local set = {}
for skin, keys in pairs(KEYS) do
  set[skin] = {}
  for _, k in ipairs(keys) do set[skin][k] = true end
end

ns.Extras = {
  KEYS = KEYS,
  WHOLE = WHOLE,
}

function ns.Extras.Is(skinKey, entryKey)
  return WHOLE[skinKey] == true or (set[skinKey] ~= nil and set[skinKey][entryKey] == true)
end
