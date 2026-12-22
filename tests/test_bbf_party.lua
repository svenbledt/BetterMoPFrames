local T = {}

-- Party, boss and arena frames as FrameXML-18414 builds them (secure buttons), with the regions the
-- BetterBlizzFrames package D options touch.
local function boot(load, before)
  local a = load()
  local w, G = a.world, a.G
  w.raid, w.instance = false, "none"
  G.IsInRaid = function() return w.raid end
  G.IsInInstance = function() return w.instance ~= "none", w.instance end
  for i = 1, 4 do
    w:MakeFrame("PartyMemberFrame" .. i, true)
    w:MakeTexture("PartyMemberFrame" .. i .. "RoleIcon")
    w:MakeTexture("PartyMemberFrame" .. i .. "Flash")
    local name = w:MakeFontString("PartyMemberFrame" .. i .. "Name")
    G["PartyMemberFrame" .. i].name, G["PartyMemberFrame" .. i].unit = name, "party" .. i
  end
  for i = 1, 5 do w:MakeFrame("Boss" .. i .. "TargetFrame", true) end
  w:MakeFrame("ArenaEnemyFrames")
  w:MakeFrame("ArenaPrepFrames")
  for i = 1, 5 do
    local f = w:MakeFrame("ArenaEnemyFrame" .. i, true)
    f.name, f.unit = w:MakeFontString("ArenaEnemyFrame" .. i .. "Name"), "arena" .. i
  end
  if before then before(a) end
  w:Fire("ADDON_LOADED", "BetterMoPFrames")
  w:Fire("PLAYER_LOGIN")
  return a
end

local function set(a, key, path, value, scope) a.ns.UF:Set(key, path, value, scope or "place") end

function T.party_role_icons_and_aggro_flash_hide(load)
  local a = boot(load)
  local role, flash = a.G.PartyMemberFrame2RoleIcon, a.G.PartyMemberFrame2Flash
  assert(role:GetAlpha() == 1 and flash:GetAlpha() == 1, "hidden by default")
  set(a, "party", "options.hideRoles", true, "look")
  set(a, "party", "options.hideAggro", true, "look")
  role:Show()
  flash:SetAlpha(1)
  assert(role:GetAlpha() == 0 and flash:GetAlpha() == 0, "role icon or aggro flash came back")
  set(a, "party", "options.hideAggro", false, "look")
  assert(flash:GetAlpha() == 1, "flash stuck hidden")
end

function T.party_hidden_in_arena_only(load)
  local a = boot(load)
  local f = a.G.PartyMemberFrame1
  set(a, "party", "options.hideInArena", true)
  assert(f:GetAlpha() == 1, "hidden outside arena")
  a.world.instance = "arena"
  a.world:Fire("ZONE_CHANGED_NEW_AREA")
  assert(f:GetAlpha() == 0 and f.mouse == false, "not hidden in arena")
  f:SetAlpha(0.6)
  assert(f:GetAlpha() == 0, "Blizzard's not-present alpha showed the hidden frame")
  a.world.instance = "none"
  a.world:Fire("PLAYER_ENTERING_WORLD")
  assert(f:GetAlpha() == 1 and f.mouse == true, "still hidden after leaving the arena")
end

function T.boss_frames_hide_waits_for_combat_for_the_mouse(load)
  local a = boot(load)
  local f = a.G.Boss3TargetFrame
  a.world.inCombat = true
  set(a, "boss", "options.hideAlways", true)
  assert(f.mouse == nil, "mouse changed in combat")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(f:GetAlpha() == 0 and f.mouse == false, "boss frame not hidden")
end

function T.arena_hide_takes_the_containers_too(load)
  local a = boot(load)
  set(a, "arena", "options.hideAlways", true)
  assert(a.G.ArenaEnemyFrames:GetAlpha() == 0 and a.G.ArenaPrepFrames:GetAlpha() == 0, "containers shown")
  a.G.ArenaPrepFrames:Show()
  assert(a.G.ArenaPrepFrames:GetAlpha() == 0, "prep frames came back")
  set(a, "arena", "options.hideAlways", false)
  assert(a.G.ArenaEnemyFrames:GetAlpha() == 1 and a.G.ArenaEnemyFrame1:GetAlpha() == 1, "not given back")
end

return T
