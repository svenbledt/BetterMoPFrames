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

-- UnitFrame_Update writes the unit's name the way UnitFrame.lua (build 18414) does.
local function namesWorld(a)
  local w, G = a.world, a.G
  w.specs = { [1] = 72, [2] = 105 }
  G.GetArenaOpponentSpec = function(i) return w.specs[i] end
  G.GetSpecializationInfoByID = function(id)
    if id == 72 then return 72, "Fury" elseif id == 105 then return 105, "Restoration" end
  end
  G.GetUnitName = function(unit) return "Real " .. unit end
  w.same = {}
  G.UnitIsUnit = function(u1, u2) return w.same[u1] == u2 end
  G.UnitFrame_Update = function(self) self.name:SetText(G.GetUnitName(self.unit)) end
  G.UnitFrame_OnEvent = function(self, event)
    if event == "UNIT_NAME_UPDATE" then self.name:SetText(G.GetUnitName(self.unit)) end
  end
  for _, n in ipairs({ "TargetFrame", "FocusFrame" }) do
    local f = w:MakeFrame(n, true)
    f.name, f.unit = w:MakeFontString(n .. "TextureFrameName"), n == "TargetFrame" and "target" or "focus"
  end
end

local function nameOf(a, frame)
  a.G.UnitFrame_Update(a.G[frame])
  return a.G[frame].name:GetText()
end

function T.arena_names_are_blizzards_by_default_and_outside_arenas(load)
  local a = boot(load, namesWorld)
  assert(nameOf(a, "ArenaEnemyFrame1") == "Real arena1")
  set(a, "arena", "options.specName", true, "look")
  assert(nameOf(a, "ArenaEnemyFrame1") == "Real arena1", "renamed outside an arena")
end

function T.arena_names_show_spec_and_number(load)
  local a = boot(load, namesWorld)
  a.world.instance = "arena"
  set(a, "arena", "options.specName", true, "look")
  assert(nameOf(a, "ArenaEnemyFrame1") == "Fury")
  set(a, "arena", "options.arenaId", true, "look")
  assert(nameOf(a, "ArenaEnemyFrame1") == "Fury 1")
  set(a, "arena", "options.shortSpec", true, "look")
  assert(nameOf(a, "ArenaEnemyFrame2") == "Resto 2")
  assert(nameOf(a, "ArenaEnemyFrame3") == "3", "unknown spec should leave the number")
  set(a, "arena", "options.arenaId", false, "look")
  assert(nameOf(a, "ArenaEnemyFrame3") == "Real arena3", "unknown spec and no number should keep the name")
  a.G.UnitFrame_OnEvent(a.G.ArenaEnemyFrame2, "UNIT_NAME_UPDATE")
  assert(a.G.ArenaEnemyFrame2.name:GetText() == "Resto", "name update undid the label")
  set(a, "arena", "options.specName", false, "look")
  assert(a.G.ArenaEnemyFrame2.name:GetText() == "Real arena2", "name not given back when the option went off")
end

function T.target_and_focus_names_follow_arena_units(load)
  local a = boot(load, namesWorld)
  a.world.instance = "arena"
  a.world.same.target = "arena2"
  set(a, "arena", "options.specName", true, "look")
  assert(nameOf(a, "TargetFrame") == "Real target", "target renamed without its option")
  set(a, "arena", "options.targetFocus", true, "look")
  assert(nameOf(a, "TargetFrame") == "Restoration")
  assert(nameOf(a, "FocusFrame") == "Real focus", "focus is no arena unit")
end

function T.party_number_in_arena(load)
  local a = boot(load, namesWorld)
  set(a, "party", "options.arenaId", true, "look")
  assert(nameOf(a, "PartyMemberFrame3") == "Real party3", "renamed outside an arena")
  a.world.instance = "arena"
  a.world:Fire("ZONE_CHANGED_NEW_AREA")
  assert(a.G.PartyMemberFrame3.name:GetText() == "3", "zone change did not relabel")
end

-- Blizzard_CompactRaidFrames and CompactUnitFrame.lua (build 18414): the container is parented to the
-- manager, groups are made on demand, the Update* functions run per compact unit frame.
local function raidWorld(a)
  local w, G = a.world, a.G
  local unit = w:MakeFrame("CompactRaidFrame1", true)
  unit.name, unit.roleIcon, unit.aggroHighlight = w:MakeFontString(), w:MakeTexture(), w:MakeTexture()
  unit.selectionHighlight, unit.background = w:MakeTexture(), w:MakeTexture()
  unit.healthBar, unit.powerBar = w:MakeFrame(nil), w:MakeFrame(nil)
  w.unit = unit
  for _, fn in ipairs({ "CompactUnitFrame_UpdateName", "CompactUnitFrame_UpdateRoleIcon",
    "CompactUnitFrame_UpdateAggroHighlight", "CompactRaidFrameContainer_LayoutFrames",
    "CompactUnitFrame_UpdateSelectionHighlight", "DefaultCompactUnitFrameSetup",
    "CompactRaidFrameManager_Expand", "CompactRaidFrameManager_Collapse" }) do
    G[fn] = function(f) if f and f.collapsed ~= nil then f.collapsed = fn:find("Collapse") ~= nil end end
  end
  local manager = w:MakeFrame("CompactRaidFrameManager")
  manager.collapsed = true
  manager.bg = manager:CreateTexture("CompactRaidFrameManagerBg")
  manager.toggleButton = w:MakeFrame("CompactRaidFrameManagerToggleButton")
  manager.displayFrame = w:MakeFrame("CompactRaidFrameManagerDisplayFrame")
  local container = w:MakeFrame("CompactRaidFrameContainer")
  container.borderFrame = w:MakeFrame("CompactRaidFrameContainerBorderFrame")
  manager.container = container
end

local function makeParty(a)
  local party = a.world:MakeFrame("CompactPartyFrame")
  party.title = a.world:MakeFrame("CompactPartyFrameTitle")
  party.borderFrame = a.world:MakeFrame("CompactPartyFrameBorderFrame")
  return party
end

function T.raid_frames_untouched_by_default(load)
  local a = boot(load, raidWorld)
  a.G.CompactUnitFrame_UpdateName(a.world.unit)
  a.G.CompactRaidFrameContainer_LayoutFrames(a.G.CompactRaidFrameContainer)
  assert(a.world.unit.name:GetAlpha() == 1 and a.G.CompactRaidFrameManagerBg:GetAlpha() == 1)
  assert(a.G.CompactRaidFrameContainerBorderFrame:GetAlpha() == 1)
end

function T.raid_frames_hide_names_roles_and_aggro(load)
  local a = boot(load, raidWorld)
  local u = a.world.unit
  set(a, "raid", "options.hideNames", true, "look")
  set(a, "raid", "options.hideRoles", true, "look")
  set(a, "raid", "options.hideAggro", true, "look")
  assert(u.name:GetAlpha() == 0 and u.roleIcon:GetAlpha() == 0 and u.aggroHighlight:GetAlpha() == 0,
    "regions of a known frame not hidden at once")
  local late = a.world:MakeFrame("CompactRaidFrame2", true)
  late.name, late.roleIcon, late.aggroHighlight = a.world:MakeFontString(), a.world:MakeTexture(), a.world:MakeTexture()
  a.G.CompactUnitFrame_UpdateRoleIcon(late)
  assert(late.roleIcon:GetAlpha() == 0, "role icon of a frame made later shown")
  set(a, "raid", "options.hideNames", false, "look")
  assert(u.name:GetAlpha() == 1, "name not given back")
end

function T.raid_party_title_and_borders_hide(load)
  local a = boot(load, raidWorld)
  set(a, "raid", "options.hideTitle", true, "look")
  set(a, "raid", "options.hideBorder", true, "look")
  assert(a.G.CompactRaidFrameContainerBorderFrame:GetAlpha() == 0, "container border shown")
  local party = makeParty(a)
  a.G.CompactRaidFrameContainer_LayoutFrames(a.G.CompactRaidFrameContainer)
  assert(party.title:GetAlpha() == 0 and party.borderFrame:GetAlpha() == 0, "party frame title or border shown")
  set(a, "raid", "options.hideTitle", false, "look")
  assert(party.title:GetAlpha() == 1, "title not given back")
end

function T.raid_manager_fades_until_moused_over(load)
  local a = boot(load, raidWorld)
  local m = a.G.CompactRaidFrameManager
  set(a, "raid", "options.hideManager", true, "look")
  assert(m.bg:GetAlpha() == 0 and m.toggleButton:GetAlpha() == 0 and m.displayFrame:GetAlpha() == 0, "not faded")
  assert(m:GetAlpha() == 1, "manager alpha would fade the raid frames parented to it")
  m.toggleButton.scripts.OnEnter(m.toggleButton)
  assert(m.toggleButton:GetAlpha() == 1, "not shown on mouse-over")
  m.toggleButton.scripts.OnLeave(m.toggleButton)
  assert(m.toggleButton:GetAlpha() == 0, "not faded after the mouse left")
  a.G.CompactRaidFrameManager_Expand(m)
  m.scripts.OnLeave(m)
  assert(m.bg:GetAlpha() == 1, "faded while expanded")
  a.G.CompactRaidFrameManager_Collapse(m)
  assert(m.bg:GetAlpha() == 0, "not faded on collapse")
  set(a, "raid", "options.hideManager", false, "look")
  assert(m.bg:GetAlpha() == 1, "manager not given back")
end

-- LFGFrame.xml and PVPHelper.xml (build 18414): the dungeon and battleground ready dialogs.
local function queueWorld(a)
  local w, G = a.world, a.G
  w.time = 100
  w.sounds = {}
  G.PlaySound = function(name, channel) w.sounds[#w.sounds + 1] = name .. ":" .. tostring(channel) end
  w:MakeFrame("LFGDungeonReadyPopup"):Hide()
  w:MakeFrame("PVPReadyDialog"):Hide()
  G.PVPReadyDialog_Display = function(self, index) self.activeIndex = index end
  w.expires = 85
  G.GetBattlefieldPortExpiration = function() return w.expires end
end

local function tick(a, now)
  a.world.time = now
  local f = a.ns.QueueTimer.frame
  if f:IsShown() then f.scripts.OnUpdate(f, 0.1) end
  return f:IsShown() and f.text:GetText() or nil
end

local function enableQueue(a) a.ns.QueueTimer.db.enabled = true end

function T.queue_timer_off_by_default(load)
  local a = boot(load, queueWorld)
  a.G.LFGDungeonReadyPopup:Show()
  a.world:Fire("LFG_PROPOSAL_SHOW")
  assert(tick(a, 110) == nil and #a.world.sounds == 0, "queue timer ran while switched off")
end

function T.queue_timer_counts_down_a_dungeon_proposal(load)
  local a = boot(load, queueWorld)
  enableQueue(a)
  a.G.LFGDungeonReadyPopup:Show()
  a.world:Fire("LFG_PROPOSAL_SHOW")
  assert(a.world.sounds[1] == "ReadyCheck:Master", "no alarm on the master channel")
  assert(tick(a, 110):find("30"), "wrong time left")
  a.G.LFGDungeonReadyPopup:Hide()
  a.world:Fire("LFG_PROPOSAL_SUCCEEDED")
  assert(tick(a, 111) == nil, "timer stayed after the proposal")
end

function T.queue_timer_warns_once_when_time_runs_low(load)
  local a = boot(load, queueWorld)
  enableQueue(a)
  a.ns.UF:Set("queueTimer", "options.warning", true, "look")
  a.ns.UF:Set("queueTimer", "options.sound", false, "look")
  a.G.LFGDungeonReadyPopup:Show()
  a.world:Fire("LFG_PROPOSAL_SHOW")
  tick(a, 120)
  assert(#a.world.sounds == 0, "sound with the alarm off or warning too early")
  tick(a, 135)
  tick(a, 136)
  assert(#a.world.sounds == 1 and a.world.sounds[1] == "RaidWarning:Master", "warning not played exactly once")
end

function T.queue_timer_reads_the_battleground_expiry(load)
  local a = boot(load, queueWorld)
  enableQueue(a)
  a.G.PVPReadyDialog:Show()
  a.G.PVPReadyDialog_Display(a.G.PVPReadyDialog, 2)
  assert(tick(a, 101):find("85"), "seconds not shown")
  a.world.expires = 61000
  assert(tick(a, 102):find("61"), "milliseconds not turned into seconds")
  a.G.PVPReadyDialog:Hide()
  assert(tick(a, 103) == nil, "timer stayed after the dialog closed")
end

-- LossOfControlFrame.xml (build 18414): parentKeys blackBg, RedLineTop, RedLineBottom, AbilityName, TimeLeft.
local function locWorld(a)
  local w, G = a.world, a.G
  local f = w:MakeFrame("LossOfControlFrame")
  f.blackBg, f.RedLineTop, f.RedLineBottom = f:CreateTexture(), f:CreateTexture(), f:CreateTexture()
  f.AbilityName = f:CreateFontString()
  f.AbilityName:SetFont("Fonts\\FRIZQT__.TTF", 20, "OUTLINE")
  f.TimeLeft = w:MakeFrame()
  G.LossOfControlFrame_SetUpDisplay = function() end
end

local function enableLoc(a) a.ns.LossOfControl.db.enabled = true end

function T.loss_of_control_untouched_while_off(load)
  local a = boot(load, locWorld)
  a.ns.UF:Set("lossOfControl", "options.hideLines", true, "look")
  a.G.LossOfControlFrame_SetUpDisplay(a.G.LossOfControlFrame)
  local f = a.G.LossOfControlFrame
  assert(f.RedLineTop:GetAlpha() == 1 and f:GetNumPoints() == 0, "touched while the module is off")
end

function T.loss_of_control_hides_lines_and_background(load)
  local a = boot(load, locWorld)
  enableLoc(a)
  local f = a.G.LossOfControlFrame
  a.ns.UF:Set("lossOfControl", "options.hideLines", true, "look")
  a.G.LossOfControlFrame_SetUpDisplay(f)
  assert(f.RedLineTop:GetAlpha() == 0 and f.RedLineBottom:GetAlpha() == 0, "red lines shown")
  assert(f.blackBg:GetAlpha() == 1, "background hidden with its own option off")
  a.ns.UF:Set("lossOfControl", "options.hideBackground", true, "look")
  assert(f.blackBg:GetAlpha() == 0, "background shown")
  a.ns.UF:Set("lossOfControl", "options.hideLines", false, "look")
  assert(f.RedLineTop:GetAlpha() == 1, "lines not given back")
end

function T.loss_of_control_text_and_timer_scale(load)
  local a = boot(load, locWorld)
  enableLoc(a)
  local f = a.G.LossOfControlFrame
  a.ns.UF:Set("lossOfControl", "options.textScale", 1.5, "look")
  a.ns.UF:Set("lossOfControl", "options.timerScale", 0.8, "look")
  local _, size = f.AbilityName:GetFont()
  assert(size == 30 and f.TimeLeft:GetScale() == 0.8, "text or timer not scaled")
  a.ns.UF:Set("lossOfControl", "options.textScale", 1, "look")
  local _, back = f.AbilityName:GetFont()
  assert(back == 20, "text size not given back")
end

function T.loss_of_control_moves_and_scales(load)
  local a = boot(load, locWorld)
  enableLoc(a)
  a.ns.UF:Set("lossOfControl", "scale", 1.25, "place")
  assert(a.G.LossOfControlFrame:GetScale() == 1.25, "frame not scaled")
  assert(a.G.LossOfControlFrame:GetPoint() == "CENTER", "not placed at Blizzard's own spot")
end

-- BBF partyHighlight.lua: the target highlight in another 5.4.8 piece and colour.
function T.raid_target_highlight_style_and_colour(load)
  local a = boot(load, raidWorld)
  local u = a.world.unit
  set(a, "raid", "options.highlightStyle", "aggro", "look")
  set(a, "raid", "options.highlightColor", "green", "look")
  a.G.CompactUnitFrame_UpdateSelectionHighlight(u)
  local c = u.selectionHighlight.texcoord or {}
  assert(c[3] == 0.00781250, "highlight not the aggro piece")
  assert(u.selectionHighlight.vertex[2] == 1 and u.selectionHighlight.vertex[1] == 0, "highlight not green")
end

-- BBF raidFramePixelBorder.lua: a black 1-3 px box around health and power.
function T.raid_pixel_border(load)
  local a = boot(load, raidWorld)
  local u = a.world.unit
  set(a, "raid", "options.pixelBorder", true, "look")
  a.G.DefaultCompactUnitFrameSetup(u)
  local box = a.ns.RaidFrames.Border(u)
  assert(box and box:IsShown(), "no pixel border")
  set(a, "raid", "options.pixelBorder", false, "look")
  assert(not box:IsShown(), "pixel border left on")
end

-- BBF party name options: alignment and height of the name.
function T.raid_name_alignment_and_offset(load)
  local a = boot(load, raidWorld)
  local u = a.world.unit
  set(a, "raid", "options.nameAlign", "CENTER", "look")
  set(a, "raid", "options.nameY", -6, "look")
  a.G.DefaultCompactUnitFrameSetup(u)
  assert(u.name.justify == "CENTER", "name not centred")
  local _, _, _, _, y = u.name:GetPoint(1)
  assert(y == -7, "name not moved down: " .. tostring(y))
end

-- BBF changePartyRaidFrameBackgroundColor: the compact frames' background tint.
function T.raid_background_colour(load)
  local a = boot(load, raidWorld)
  local u = a.world.unit
  set(a, "media", "options.raidBackground", true, "look")
  set(a, "media", "options.raidBackgroundColor", { 0.2, 0, 0 }, "look")
  a.G.DefaultCompactUnitFrameSetup(u)
  assert(u.background.vertex[1] == 0.2, "raid background not tinted")
  set(a, "media", "options.raidBackground", false, "look")
  a.G.DefaultCompactUnitFrameSetup(u)
  assert(u.background.vertex[1] == 1, "tint not given back")
end

return T
