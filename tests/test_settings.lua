local T = {}

local function engineOnly(load) return function() return load({ skins = false }) end end

local function playerSkin()
  return {
    key = "player", frame = "PlayerFrame", movable = "screen", label = "Player",
    defaults = {
      scale = 1,
      point = { "TOPLEFT", "UIParent", "TOPLEFT", 20, -20 },
      options = { fadeOutOfCombat = false },
    },
  }
end

local function groupSkin(key, pattern, count, point)
  return {
    key = key, instances = { pattern = pattern, count = count }, movable = "group", label = key,
    defaults = { scale = 1, point = point, groupPoint = false },
  }
end

local function boot(load, skins, before)
  local a = load()
  a.world:MakeFrame("PlayerFrame", true):SetMovable(true)
  if before then before(a) end
  for _, skin in ipairs(skins) do a.ns.UF:RegisterSkin(skin) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

local function makeParty(a)
  for i = 1, 4 do a.world:MakeFrame("PartyMemberFrame" .. i, true) end
end

local function raises(fn)
  local ok = pcall(fn)
  return not ok
end

function T.register_rejects_key_without_default(load)
  load = engineOnly(load)
  local a = boot(load, { playerSkin() })
  assert(raises(function()
    a.ns.Settings:Register("player", { { key = "options.nope", kind = "check", label = "x", scope = "look" } })
  end), "entry without a default accepted")
  a.ns.Settings:Register("player", { { key = "options.fadeOutOfCombat", kind = "check", label = "Fade", scope = "look" } })
  assert(#a.ns.Settings:For("player") == 1)
  local keys = a.ns.Settings:Keys()
  assert(keys[#keys] == "player")
end

function T.set_scope_look_does_not_place(load)
  load = engineOnly(load)
  local a = boot(load, { playerSkin() })
  a.world.inCombat = true
  a.ns.UF:Set("player", "options.fadeOutOfCombat", true, "look")
  assert(a.ns.Secure:Pending() == 0, "look change queued a placement")
  a.ns.UF:Set("player", "scale", 1.2, "place")
  assert(a.ns.Secure:Pending() == 1, "place change not queued in combat")
end

function T.reset_clears_only_that_skin(load)
  load = engineOnly(load)
  local a = boot(load, { playerSkin(), groupSkin("party", "PartyMemberFrame%d", 4,
    { "TOPLEFT", "PartyMemberFrame$prev", "BOTTOMLEFT", 0, -10 }) }, makeParty)
  local UF = a.ns.UF
  UF:Set("player", "scale", 1.5)
  UF:Set("party", "scale", 0.8)
  assert(UF:IsChanged("player") and UF:IsChanged("party"))
  UF:Reset("player")
  assert(not UF:IsChanged("player"), "player still changed")
  assert(UF:Get("player", "scale") == 1)
  assert(UF:Get("party", "scale") == 0.8, "reset touched another skin")
  assert(a.G.PlayerFrame:GetScale() == 1, "reset not applied")
end

function T.group_point_moves_first_instance_only(load)
  load = engineOnly(load)
  local a = boot(load, { groupSkin("party", "PartyMemberFrame%d", 4,
    { "TOPLEFT", "PartyMemberFrame$prev", "BOTTOMLEFT", 0, -10 }) }, makeParty)
  a.ns.UF:Set("party", "groupPoint", { "TOPLEFT", "UIParent", "TOPLEFT", 30, -200 })
  local p, rel, rp, x, y = a.G.PartyMemberFrame1:GetPoint()
  assert(p == "TOPLEFT" and rel == a.G.UIParent and rp == "TOPLEFT" and x == 30 and y == -200, "first not moved")
  local _, rel2 = a.G.PartyMemberFrame2:GetPoint()
  assert(rel2 == a.G.PartyMemberFrame1, "second lost its chain")
end

function T.group_point_false_leaves_blizzard_position(load)
  load = engineOnly(load)
  local a = boot(load, { groupSkin("party", "PartyMemberFrame%d", 4,
    { "TOPLEFT", "PartyMemberFrame$prev", "BOTTOMLEFT", 0, -10 }) }, function(a)
    makeParty(a)
    a.G.PartyMemberFrame1:SetPoint("TOPLEFT", a.G.UIParent, "TOPLEFT", 10, -160)
  end)
  local _, _, _, x, y = a.G.PartyMemberFrame1:GetPoint()
  assert(x == 10 and y == -160, "blizzard position replaced")
  assert(#a.G.PartyMemberFrame1.points == 1)
  a.ns.UF:Set("party", "groupPoint", { "TOPLEFT", "UIParent", "TOPLEFT", 30, -200 })
  a.ns.UF:Reset("party")
  _, _, _, x, y = a.G.PartyMemberFrame1:GetPoint()
  assert(x == 10 and y == -160, "reset did not hand back blizzard's position: " .. tostring(x))
end

function T.bad_group_point_falls_back(load)
  load = engineOnly(load)
  local a = boot(load, { groupSkin("party", "PartyMemberFrame%d", 4,
    { "TOPLEFT", "PartyMemberFrame$prev", "BOTTOMLEFT", 0, -10 }) }, makeParty)
  a.ns.UF.db.overrides["party.groupPoint"] = { "TOP" }
  assert(a.ns.UF:Get("party", "groupPoint") == false, "bad group point accepted")
end

function T.setting_before_frame_exists(load)
  load = engineOnly(load)
  local a = boot(load, { groupSkin("arena", "ArenaEnemyFrame%d", 3) })
  a.ns.UF:Set("arena", "scale", 0.9)
  for i = 1, 3 do a.world:MakeFrame("ArenaEnemyFrame" .. i, true) end
  a.ns.UF:Apply("arena")
  assert(a.G.ArenaEnemyFrame2:GetScale() == 0.9)
end

function T.blizzard_unlock_is_relocked(load)
  load = engineOnly(load)
  local locked = {}
  local a = boot(load, { playerSkin() }, function(a)
    for _, fn in ipairs({ "PlayerFrame_SetLocked", "TargetFrame_SetLocked", "FocusFrame_SetLock" }) do
      a.G[fn] = function(state) locked[fn] = state end
    end
  end)
  a.G.PlayerFrame_SetLocked(false)
  assert(locked.PlayerFrame_SetLocked == true, "player frame left unlocked")
  a.world.inCombat = true
  a.G.FocusFrame_SetLock(false)
  assert(locked.FocusFrame_SetLock == false, "relocked in combat")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(locked.FocusFrame_SetLock == true, "focus not relocked after combat")
end

local function textSkin()
  local skin = playerSkin()
  skin.defaults.texts = {
    PlayerName = {},
    PlayerFrameHealthBarText = { format = "short" },
  }
  return skin
end

local function makeTexts(a)
  a.world:MakeFontString("PlayerName"):SetFont("Fonts\\FRIZQT__.TTF", 12, "OUTLINE")
  a.world:MakeFontString("PlayerLevelText")
  a.world:MakeFontString("PlayerFrameHealthBarText"):SetFont("Fonts\\ARIALN.TTF", 10, "")
end

function T.hidden_name_text_alpha_zero(load)
  load = engineOnly(load)
  local a = boot(load, { textSkin() }, makeTexts)
  a.ns.Settings:RegisterText("player", { health = "PlayerFrameHealthBarText", name = "PlayerName", level = "PlayerLevelText" })
  a.ns.UF:Set("player", "texts.PlayerName.hidden", true, "look")
  assert(a.G.PlayerName:GetAlpha() == 0, "name not hidden")
  a.ns.UF:Set("player", "texts.PlayerName.hidden", false, "look")
  assert(a.G.PlayerName:GetAlpha() == 1, "name not shown again")
  local keys = {}
  for _, e in ipairs(a.ns.Settings:For("player")) do keys[e.key] = e end
  assert(keys["texts.PlayerFrameHealthBarText.format"].kind == "select")
  assert(keys["texts.PlayerLevelText.hidden"], "level entry missing")
  assert(keys["options.fontSize"], "font size entry missing")
end

function T.font_size_applies(load)
  load = engineOnly(load)
  local a = boot(load, { textSkin() }, makeTexts)
  a.ns.Settings:RegisterText("player", { health = "PlayerFrameHealthBarText", name = "PlayerName" })
  a.ns.UF:Set("player", "options.fontSize", 14, "look")
  local path, size, flags = a.G.PlayerFrameHealthBarText:GetFont()
  assert(size == 14 and path == "Fonts\\ARIALN.TTF", "health text size " .. tostring(size))
  assert(select(2, a.G.PlayerName:GetFont()) == 14, "name size")
  a.ns.UF:Set("player", "options.fontSize", 0, "look")
  assert(select(2, a.G.PlayerName:GetFont()) == 12, "original size not restored")
  assert(select(3, a.G.PlayerName:GetFont()) == "OUTLINE")
end

local function colorSkin()
  local skin = playerSkin()
  skin.defaults.bars = {
    PlayerFrameHealthBar = { texture = "Unitframe\\Health", color = { 1, 1, 1 }, colorTexture = "Unitframe\\Status" },
  }
  skin.defaults.texts = { PlayerName = {} }
  return skin
end

local function colorWorld(a)
  local bar = a.world:MakeFrame("PlayerFrameHealthBar")
  bar.unit = "target"
  a.G.PlayerFrame.unit = "target"
  a.world:MakeFontString("PlayerName")
  a.G.PlayerName:SetTextColor(1, 0.82, 0)
  a.world.unitClass, a.world.isPlayer, a.world.reaction = "PALADIN", true, 2
  a.G.UnitClass = function() return "Paladin", a.world.unitClass end
  a.G.UnitIsPlayer = function() return a.world.isPlayer end
  a.G.UnitReaction = function() return a.world.reaction end
  a.G.RAID_CLASS_COLORS = { PALADIN = { r = 0.96, g = 0.55, b = 0.73 } }
  a.G.FACTION_BAR_COLORS = { [2] = { r = 1, g = 0, b = 0 }, [5] = { r = 0, g = 1, b = 0 } }
  a.G.HealthBar_OnValueChanged = function(b) b:SetStatusBarColor(0, 1, 0) end
end

local function barColor(a)
  local c = a.G.PlayerFrameHealthBar.statusBarColor
  return c[1], c[2], c[3]
end

function T.class_color_mode_uses_class(load)
  load = engineOnly(load)
  local a = boot(load, { colorSkin() }, colorWorld)
  a.ns.Settings:RegisterColor("player", "PlayerFrameHealthBar", "PlayerName")
  a.ns.UF:Set("player", "bars.PlayerFrameHealthBar.colorMode", "class", "look")
  local r, g, b = barColor(a)
  assert(r == 0.96 and g == 0.55 and b == 0.73, "not class coloured")
  assert(a.G.PlayerFrameHealthBar.statusBarTexture:find("Status"), "neutral texture not used")
  a.G.HealthBar_OnValueChanged(a.G.PlayerFrameHealthBar)
  assert(barColor(a) == 0.96, "blizzard recolour stuck")
end

function T.reaction_mode_for_npc(load)
  load = engineOnly(load)
  local a = boot(load, { colorSkin() }, colorWorld)
  a.world.isPlayer = false
  a.ns.Settings:RegisterColor("player", "PlayerFrameHealthBar")
  a.ns.UF:Set("player", "bars.PlayerFrameHealthBar.colorMode", "class", "look")
  local r, g = barColor(a)
  assert(r == 1 and g == 0, "npc in class mode should use reaction")
  a.world.reaction = 5
  a.G.HealthBar_OnValueChanged(a.G.PlayerFrameHealthBar)
  r, g = barColor(a)
  assert(r == 0 and g == 1, "colour not re-resolved for a new unit")
end

function T.unknown_color_mode_falls_back(load)
  load = engineOnly(load)
  local a = boot(load, { colorSkin() }, colorWorld)
  a.ns.Settings:RegisterColor("player", "PlayerFrameHealthBar")
  a.ns.UF.db.overrides["player.bars.PlayerFrameHealthBar.colorMode"] = "rainbow"
  a.ns.UF:Apply("player")
  local r, g, b = barColor(a)
  assert(r == 1 and g == 1 and b == 1, "unknown mode did not fall back to the fixed colour")
  assert(a.G.PlayerFrameHealthBar.statusBarTexture:find("Health"), "texture changed")
end

function T.class_colored_name(load)
  load = engineOnly(load)
  local a = boot(load, { colorSkin() }, colorWorld)
  a.ns.Settings:RegisterColor("player", "PlayerFrameHealthBar", "PlayerName")
  a.ns.UF:Set("player", "texts.PlayerName.classColor", true, "look")
  local r = a.G.PlayerName:GetTextColor()
  assert(r == 0.96, "name not class coloured")
  a.ns.UF:Set("player", "texts.PlayerName.classColor", false, "look")
  local r2, g2 = a.G.PlayerName:GetTextColor()
  assert(r2 == 1 and g2 == 0.82, "original name colour not restored")
end

local function visSkin()
  local skin = playerSkin()
  skin.defaults.regions = { PlayerPVPIcon = {} }
  return skin
end

local function visWorld(a)
  a.world:MakeTexture("PlayerPVPIcon")
  a.world:MakeTexture("PlayerStatusTexture")
  a.G.PlayerFrame.EnableMouse = function(self, on) self.mouse = on end
  a.world.raid = false
  a.G.IsInRaid = function() return a.world.raid end
end

function T.hide_pvp_icon(load)
  load = engineOnly(load)
  local a = boot(load, { visSkin() }, visWorld)
  a.ns.Settings:RegisterVisibility("player", { pvp = { "PlayerPVPIcon" }, statusGlow = { "PlayerStatusTexture" } })
  a.ns.UF:Set("player", "options.hidePvP", true, "look")
  assert(a.G.PlayerPVPIcon:GetAlpha() == 0, "pvp icon shown")
  a.G.PlayerPVPIcon:Show()
  a.G.PlayerPVPIcon:SetAlpha(1)
  assert(a.G.PlayerPVPIcon:GetAlpha() == 0, "blizzard brought the icon back")
  a.ns.UF:Set("player", "options.hidePvP", false, "look")
  a.G.PlayerPVPIcon:SetAlpha(1)
  assert(a.G.PlayerPVPIcon:GetAlpha() == 1, "icon stuck hidden after turning the option off")
end

function T.hide_in_raid_waits_for_combat_end(load)
  load = engineOnly(load)
  local a = boot(load, { visSkin() }, visWorld)
  a.ns.Settings:RegisterVisibility("player", { hideInRaid = true })
  a.world.raid = true
  a.world.inCombat = true
  a.ns.UF:Set("player", "options.hideInRaid", true, "place")
  assert(a.G.PlayerFrame.mouse ~= false, "mouse changed in combat")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(a.G.PlayerFrame:GetAlpha() == 0 and a.G.PlayerFrame.mouse == false, "not hidden after combat")
  a.world.raid = false
  a.world:Fire("GROUP_ROSTER_UPDATE")
  assert(a.G.PlayerFrame:GetAlpha() == 1 and a.G.PlayerFrame.mouse == true, "not shown after leaving raid")
end

function T.fade_out_of_combat_switches_alpha(load)
  load = engineOnly(load)
  local a = boot(load, { visSkin() }, visWorld)
  a.ns.Settings:RegisterVisibility("player", {})
  a.G.PlayerFrame:SetAlpha(0.55)
  a.ns.UF:Apply("player")
  assert(a.G.PlayerFrame:GetAlpha() == 0.55, "alpha touched while fade is off")
  a.ns.UF:Set("player", "options.fadeOutOfCombat", true, "look")
  assert(a.G.PlayerFrame:GetAlpha() == 0.35, "not faded out of combat")
  a.world.inCombat = true
  a.world:Fire("PLAYER_REGEN_DISABLED")
  assert(a.G.PlayerFrame:GetAlpha() == 1, "still faded in combat")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(a.G.PlayerFrame:GetAlpha() == 0.35)
end

function T.fade_uses_alpha_not_hide(load)
  load = engineOnly(load)
  local a = boot(load, { visSkin() }, visWorld)
  a.ns.Settings:RegisterVisibility("player", {})
  a.ns.UF:Set("player", "options.fadeOutOfCombat", true, "look")
  a.world.inCombat = true
  a.world:Fire("PLAYER_REGEN_DISABLED")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(a.G.PlayerFrame:IsShown() ~= false, "frame was hidden")
end

return T
