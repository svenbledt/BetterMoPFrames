-- BBF retail-only features rebuilt for 5.4.8 (docs/2026-12-23-bbf-retail-parity.md, step 3).
local T = {}

local function boot(load, before)
  local a = load()
  local w = a.world
  for _, spec in ipairs({ { "PlayerFrame", "player", "Player" }, { "TargetFrame", "target", "TargetFrame" } }) do
    local f = w:MakeFrame(spec[1], true)
    f.unit = spec[2]
    w:MakeFrame(spec[1] .. "HealthBar")
    w:MakeFrame(spec[1] .. "ManaBar")
    f:CreateTexture(spec[3] .. "Portrait")
  end
  a.G.PlayerFrame:CreateTexture("PlayerFrameFlash")
  w:MakeFontString("TargetFrameTextureFrameLevelText")
  local party = w:MakeFrame("PartyMemberFrame1", true)
  party.unit = "party1"
  party:CreateTexture("PartyMemberFrame1Portrait")
  a.G.UnitPowerType = function() return 0, "MANA" end
  a.G.UnitExists = function() return true end
  a.G.UnitClassification = function() return "normal" end
  a.G.UnitLevel = function(unit) return unit == "party1" and 87 or 90 end
  a.combat, a.debuffs = false, {}
  a.G.UnitAffectingCombat = function() return a.combat end
  a.G.UnitDebuff = function(_, i, filter)
    local d = a.debuffs[i]
    if not d or (filter == "RAID" and not d.mine) then
      if filter == "RAID" then
        local n = 0
        for _, x in ipairs(a.debuffs) do
          if x.mine then n = n + 1 if n == i then return "Debuff", nil, "icon", 0, x.type end end
        end
      end
      return nil
    end
    return "Debuff", nil, "icon", 0, d.type
  end
  a.G.BuffFrame_Update = function() end
  a.G.DebuffTypeColor = { Magic = { r = 0.2, g = 0.6, b = 1 }, Poison = { r = 0, g = 0.6, b = 0 } }
  if before then before(a) end
  w:Fire("ADDON_LOADED", "BetterMoPFrames")
  w:Fire("PLAYER_LOGIN")
  return a
end

-- BBF shared/targetCombatSwords.lua: the player's combat swords over the target's level while it fights.
function T.target_combat_swords_cover_the_level(load)
  local a = boot(load)
  local UF, G = a.ns.UF, a.G
  UF:Set("target", "options.combatSwords", true, "look")
  local level = G.TargetFrameTextureFrameLevelText
  a.combat = true
  a.world:Fire("UNIT_FLAGS", "target")
  local swords = UF.IndicatorParts(G.TargetFrame).swords
  assert(swords and swords:IsShown() and swords.texture:find("UI-StateIcon", 1, true), "no swords in combat")
  assert(level:GetAlpha() == 0, "level text still under the swords")
  a.combat = false
  a.world:Fire("UNIT_FLAGS", "target")
  assert(not swords:IsShown() and level:GetAlpha() == 1, "swords left after combat")
end

-- BBF shared/playerDispelGlow.lua: the player frame glows in the debuff's colour.
function T.player_glows_for_a_dispellable_debuff(load)
  local a = boot(load)
  local UF, G = a.ns.UF, a.G
  UF:Set("player", "options.dispelGlow", "mine", "look")
  local glow = UF.IndicatorParts(G.PlayerFrame).dispel
  a.debuffs = { { type = "Poison", mine = false } }
  a.G.BuffFrame_Update()
  assert(not glow:IsShown(), "glows for a debuff the player cannot dispel")
  a.debuffs = { { type = "Poison", mine = false }, { type = "Magic", mine = true } }
  a.G.BuffFrame_Update()
  assert(glow:IsShown(), "no glow for a dispellable debuff")
  local c = glow.vertex
  assert(c and c[1] == 0.2 and c[3] == 1, "glow not in the Magic colour")
  UF:Set("player", "options.dispelGlow", "any", "look")
  a.debuffs = { { type = "Poison", mine = false } }
  a.G.BuffFrame_Update()
  assert(glow:IsShown(), "'any' ignores debuffs others can dispel")
  UF:Set("player", "options.dispelGlow", "off", "look")
  assert(not glow:IsShown(), "glow left on when off")
end

-- BBF retail/modules/partyLevel.lua: party frames show the member's level.
function T.party_frames_show_level(load)
  local a = boot(load)
  local UF, G = a.ns.UF, a.G
  UF:Set("party", "options.showLevel", true, "look")
  local text = UF.PartyLevelText(G.PartyMemberFrame1)
  assert(text and text:IsShown() and text:GetText() == "87", "party level not shown")
  UF:Set("party", "options.showLevel", false, "look")
  assert(not text:IsShown(), "level left on")
end

-- BBF retail absorb.lua: the absorb number uses the frame's own font choice, outlined.
function T.absorb_text_uses_the_frame_font(load)
  local a = boot(load, function(a) a.G.UnitGetTotalAbsorbs = function() return 5000 end end)
  local UF = a.ns.UF
  UF:Set("player", "options.absorbIndicator", true, "look")
  UF:Set("player", "options.font", "Morpheus", "look")
  local text = UF.IndicatorParts(a.G.PlayerFrame).absorbText
  local path, _, flags = text:GetFont()
  assert(path == a.G.LibStub("LibSharedMedia-3.0"):Fetch("font", "Morpheus"), "absorb text ignores the frame font")
  assert(flags == "OUTLINE", "absorb text not outlined")
end

-- BBF healthbarColor.lua: own reaction colours, NPC rank colours, one class colour.
function T.custom_health_colours(load)
  local a = boot(load, function(a)
    a.G.UnitReaction = function() return a.reaction or 2 end
    a.G.UnitIsPlayer = function() return a.isPlayer == true end
    a.G.UnitClass = function() return "Mage", "MAGE" end
    a.G.RAID_CLASS_COLORS = { MAGE = { r = 0.4, g = 0.8, b = 0.9 } }
    a.G.FACTION_BAR_COLORS = { [2] = { r = 1, g = 0, b = 0 }, [4] = { r = 1, g = 1, b = 0 }, [5] = { r = 0, g = 1, b = 0 } }
  end)
  local UF, G = a.ns.UF, a.G
  local bar = G.TargetFrameHealthBar
  local function color() return bar.statusBarColor[1], bar.statusBarColor[2], bar.statusBarColor[3] end
  UF:Set("target", "bars.TargetFrameHealthBar.colorMode", "class", "look")
  assert(color() == 1, "stock hostile red expected first")
  UF:Set("media", "options.customReaction", true, "look")
  UF:Set("media", "options.reactionHostile", { 0.5, 0, 0.5 }, "look")
  UF:Set("target", "bars.TargetFrameHealthBar.colorMode", "reaction", "look")
  local r, g, b = color()
  assert(r == 0.5 and b == 0.5, "own hostile colour not used")
  a.G.UnitClassification = function() return "worldboss" end
  UF:Set("media", "options.npcColors", true, "look")
  UF:Set("media", "options.npcBoss", { 1, 0.5, 0 }, "look")
  r, g = color()
  assert(r == 1 and g == 0.5, "boss colour not used")
  a.isPlayer = true
  UF:Set("target", "bars.TargetFrameHealthBar.colorMode", "class", "look")
  UF:Set("media", "options.oneClassColor", true, "look")
  UF:Set("media", "options.classColor", { 0.1, 0.2, 0.3 }, "look")
  r, g, b = color()
  assert(r == 0.1 and b == 0.3, "single class colour not used")
end

-- BBF healer.lua: a healer cross on the portrait of a healer (group role, or arena spec in arenas).
function T.healer_indicator_on_target(load)
  local a = boot(load, function(a)
    a.G.UnitIsPlayer = function() return true end
    a.G.UnitGroupRolesAssigned = function() return a.role or "NONE" end
    a.G.UnitIsUnit = function(x, y) return a.arenaUnit ~= nil and x == "target" and y == a.arenaUnit end
    a.G.GetArenaOpponentSpec = function(i) return i == 2 and 105 or nil end
    a.G.GetSpecializationInfoByID = function(id) if id == 105 then return 105, "Restoration", "", "", "", "HEALER" end end
  end)
  local UF, G = a.ns.UF, a.G
  UF:Set("target", "options.healerIndicator", true, "look")
  local icon = UF.IndicatorParts(G.TargetFrame).healer
  assert(icon and not icon:IsShown(), "healer icon on a non-healer")
  a.role = "HEALER"
  a.world:Fire("UNIT_FLAGS", "target")
  assert(icon:IsShown() and icon.texture:find("PORTRAITROLES", 1, true), "no healer icon for a healer in the group")
  a.role, a.arenaUnit = nil, "arena2"
  a.world:Fire("UNIT_FLAGS", "target")
  assert(icon:IsShown(), "no healer icon for an arena healer")
  UF:Set("target", "options.healerIndicator", false, "look")
  assert(not icon:IsShown(), "icon left on")
end

return T
