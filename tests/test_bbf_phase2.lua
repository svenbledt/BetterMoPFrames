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

return T
