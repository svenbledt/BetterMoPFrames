-- DragonUI's small on-screen features (Extras/), each its own module with one options page.
local T = {}

local function boot(load, before)
  local a = load()
  a.G.RAID_CLASS_COLORS = { MAGE = { r = 0.41, g = 0.8, b = 0.94 }, WARRIOR = { r = 0.78, g = 0.61, b = 0.43 } }
  local tt = a.world:MakeFrame("GameTooltip")
  function tt:SetOwner(owner) self.owner = owner end
  function tt:AddLine() end
  function tt:IsOwned(f) return self.owner == f end
  a.G.GameTooltip = tt
  if before then before(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

-- StaticPopup.lua 18414: PARTY_INVITE's OnAccept calls AcceptGroup; its OnHide declines unless accepted.
local function inviteWorld(a)
  a.friends, a.guild = { "Jaina" }, { "Thrall-TestRealm" }
  a.G.GetNumFriends = function() return #a.friends end
  a.G.GetFriendInfo = function(i) return a.friends[i] end
  a.G.IsInGuild = function() return true end
  a.G.GetNumGuildMembers = function() return #a.guild end
  a.G.GetGuildRosterInfo = function(i) return a.guild[i] end
  a.G.ShowFriends = function() a.askedFriends = true end
  a.G.GuildRoster = function() a.askedGuild = true end
  a.popup = a.world:MakeFrame("StaticPopup1")
  a.G.StaticPopupDialogs.PARTY_INVITE = { OnAccept = function(popup) a.accepted = popup end }
  a.G.StaticPopup_FindVisible = function(which)
    if which == "PARTY_INVITE" and a.popup:IsShown() then return a.popup end
  end
end

local function invite(a, name)
  a.accepted = nil
  a.popup:Show()
  a.world:Fire("PARTY_INVITE_REQUEST", name)
end

function T.invites_not_accepted_by_default(load)
  local a = boot(load, inviteWorld)
  invite(a, "Jaina")
  assert(not a.accepted, "accepted with both options off (DragonUI's default)")
end

function T.invites_from_friends_and_guild_accepted_through_the_popup(load)
  local a = boot(load, inviteWorld)
  a.ns.UF:Set("partyInvites", "options.friends", true, "look")
  invite(a, "Jaina")
  assert(a.accepted == a.popup and not a.popup:IsShown(), "friend's invite not accepted through the popup")
  invite(a, "Thrall")
  assert(not a.accepted, "guild invite accepted with the guild option off")
  a.ns.UF:Set("partyInvites", "options.guild", true, "look")
  invite(a, "Thrall")
  assert(a.accepted, "guild member's invite not accepted")
  invite(a, "Stranger")
  assert(not a.accepted and a.popup:IsShown(), "stranger's invite accepted")
end

function T.invite_popup_shown_late_still_accepted(load)
  local a = boot(load, inviteWorld)
  a.ns.UF:Set("partyInvites", "options.friends", true, "look")
  a.popup:Hide()
  a.world:Fire("PARTY_INVITE_REQUEST", "jaina-TestRealm")
  a.popup:Show()
  local later = a.ns.PartyInvites.later
  later:GetScript("OnUpdate")(later, 0)
  assert(a.accepted, "popup shown after the event was not accepted")
end

function T.invite_caches_filled_at_login(load)
  local a = boot(load, function(a)
    inviteWorld(a)
  end)
  assert(not a.askedFriends, "asked for friends with the option off")
  a.ns.UF:Set("partyInvites", "options.guild", true, "look")
  assert(a.askedGuild, "guild roster not requested when the option came on")
end

-- Each utility has a switch on the General page and its own page under one "Utilities" header.
local function listed(a, key)
  for _, b in ipairs(a.ns.Options.window.list.buttons) do
    if b.key == key then return b end
  end
end

local function headerCount(a)
  local n = 0
  for _, tab in ipairs(a.ns.Options.window.tabs) do n = n + (tab.list.headers or 0) end
  return n
end

function T.extras_get_switches_and_pages(load)
  local a = boot(load)
  a.ns.Options:Toggle()
  local general = a.ns.Options.window.pages.general
  for _, field in ipairs({ "partyInvites", "keyBind", "swingTimer", "personalResource", "auraTimers", "altMoney", "lowHealth", "camera" }) do
    assert(general[field], "no General-page switch for " .. field)
  end
  for _, key in ipairs({ "partyInvites", "altMoney", "lowHealth", "camera" }) do
    assert(listed(a, key), "no options page for " .. key)
  end
  local headers = headerCount(a)
  a.ns.PartyInvites.db.enabled = false
  a.ns.Options.window = nil
  a.ns.Options:Toggle()
  assert(not listed(a, "partyInvites"), "page listed for a switched-off extra")
  assert(headerCount(a) <= headers, "a switched-off extra added a header")
end

-- DragonUI camera.lua: cameraDistanceMaxFactor past the 2 the Interface slider allows; the player's own
-- value comes back when the option goes off.
local function cameraWorld(a)
  a.world.cvars.cameraDistanceMaxFactor = "1.5"
  a.slider = a.world:MakeFrame("InterfaceOptionsCameraPanelMaxDistanceSlider")
end

function T.camera_untouched_by_default(load)
  local a = boot(load, cameraWorld)
  assert(a.world.cvars.cameraDistanceMaxFactor == "1.5", "camera changed with the option off")
end

function T.camera_factor_applied_and_given_back(load)
  local a = boot(load, cameraWorld)
  a.ns.UF:Set("camera", "options.maxDistance", true, "look")
  assert(a.world.cvars.cameraDistanceMaxFactor == "3.4", "factor not applied")
  a.ns.UF:Set("camera", "options.factor", 2.5, "look")
  assert(a.world.cvars.cameraDistanceMaxFactor == "2.5", "factor change not applied")
  a.world.cvars.cameraDistanceMaxFactor = "2"
  a.slider:GetScript("OnValueChanged")(a.slider, 2)
  assert(a.world.cvars.cameraDistanceMaxFactor == "2.5", "Blizzard's slider won")
  a.ns.UF:Set("camera", "options.maxDistance", false, "look")
  assert(a.world.cvars.cameraDistanceMaxFactor == "1.5", "player's own value not given back")
end

-- DragonUI hp_low_alert.lua: screen edges pulse red while health is at or under the threshold.
local function healthWorld(a)
  a.hp, a.hpMax = 100, 100
  a.G.UnitHealth = function() return a.hp end
  a.G.UnitHealthMax = function() return a.hpMax end
  a.sounds = 0
  a.G.PlaySound = function() a.sounds = a.sounds + 1 end
end

local function setHealth(a, hp)
  a.hp = hp
  a.world:Fire("UNIT_HEALTH", "player")
end

function T.low_health_flashes_screen_edges(load)
  local a = boot(load, healthWorld)
  local flash = a.ns.LowHealth.flash
  assert(flash and not flash:IsShown(), "flash shown at full health")
  setHealth(a, 30)
  assert(flash:IsShown(), "no flash at the 30% threshold")
  local tick = flash:GetScript("OnUpdate")
  tick(flash, 0.3)
  assert(flash:GetAlpha() > 0 and flash:GetAlpha() <= 0.35, "pulse outside the 35% opacity")
  assert(a.sounds == 0, "sound played with the sound option off")
  setHealth(a, 31)
  assert(not flash:IsShown(), "flash kept above the threshold")
end

function T.low_health_quiet_when_dead_or_off(load)
  local a = boot(load, healthWorld)
  local flash = a.ns.LowHealth.flash
  a.G.UnitIsDeadOrGhost = function() return true end
  setHealth(a, 0)
  assert(not flash:IsShown(), "flash while dead")
  a.G.UnitIsDeadOrGhost = function() return false end
  setHealth(a, 10)
  assert(flash:IsShown(), "no flash after release")
  a.ns.LowHealth.db.enabled = false
  setHealth(a, 5)
  assert(not flash:IsShown(), "flash with the alert off")
end

function T.low_health_sound_repeats_every_three_seconds(load)
  local a = boot(load, healthWorld)
  a.ns.UF:Set("lowHealth", "options.sound", true, "look")
  setHealth(a, 10)
  local flash = a.ns.LowHealth.flash
  flash:GetScript("OnUpdate")(flash, 0.1)
  assert(a.sounds == 1, "no warning sound at once")
  flash:GetScript("OnUpdate")(flash, 2)
  assert(a.sounds == 1, "sound repeated too soon")
  flash:GetScript("OnUpdate")(flash, 1)
  assert(a.sounds == 2, "sound not repeated after 3 s")
end

-- DragonUI altmoney.lua: the gold of every character, account-wide, on the bag money tooltip.
local function moneyWorld(a)
  a.money = 123456
  a.G.GetMoney = function() return a.money end
  a.G.GetCoinTextureString = function(c) return "coins" .. c end
  for _, part in ipairs({ "Gold", "Silver", "Copper" }) do
    a.world:MakeFrame("ContainerFrame1MoneyFrame" .. part .. "Button")
  end
  local tt = a.G.GameTooltip
  tt.lines = {}
  function tt:SetOwner(owner) self.owner, self.lines = owner, {} end
  function tt:AddLine(text) self.lines[#self.lines + 1] = text end
  function tt:AddDoubleLine(l, r) self.lines[#self.lines + 1] = l .. "=" .. r end
  function tt:IsOwned(f) return self.owner == f end
end

local function hoverGold(a)
  local button = a.G.ContainerFrame1MoneyFrameGoldButton
  button:GetScript("OnEnter")(button)
  return a.G.GameTooltip.lines
end

local function has(lines, text)
  for _, l in ipairs(lines) do if l == text then return true end end
  return false
end

function T.alt_money_lists_every_character(load)
  local a = boot(load, function(a)
    moneyWorld(a)
    a.G.BetterMoPFramesDB = { characterMoney = { ["TestRealm|Alt"] = { copper = 500, class = "MAGE" },
      ["Other|Far"] = { copper = 7, class = "MAGE" } } }
  end)
  a.world:Fire("PLAYER_ENTERING_WORLD")
  local lines = hoverGold(a)
  assert(has(lines, "Tester |cff808080(current)|r=coins123456"), "current character missing")
  assert(has(lines, "Alt=coins500"), "alt on the realm missing")
  assert(has(lines, "Far=coins7") and has(lines, "Other"), "other realm missing with all realms on")
  assert(has(lines, "Total=coins" .. (123456 + 500 + 7)), "no total")
  a.ns.UF:Set("altMoney", "options.allRealms", false, "look")
  lines = hoverGold(a)
  assert(not has(lines, "Far=coins7"), "other realm listed with all realms off")
end

function T.alt_money_follows_money_changes(load)
  local a = boot(load, moneyWorld)
  a.money = 99
  a.world:Fire("PLAYER_MONEY")
  local saved = a.ns.db.characterMoney["TestRealm|Tester"]
  assert(saved and saved.copper == 99 and saved.class == "WARRIOR", "money not saved")
  local lines = hoverGold(a)
  assert(has(lines, "No other characters recorded yet"), "no hint for a lone character")
end

-- DragonUI auracooldowns.lua: time left on target and focus aura icons. TargetFrame.lua 18414 times each
-- aura button's "<frame>Buff<n>Cooldown" through CooldownFrame_SetTimer.
local function auraWorld(a)
  a.G.CooldownFrame_SetTimer = function(cd, start, duration, enable)
    if enable and enable ~= 0 then cd:SetCooldown(start, duration) else cd:SetCooldown(0, 0) end
  end
  for _, unit in ipairs({ "Target", "Focus" }) do
    local frame = a.world:MakeFrame(unit .. "Frame")
    local button = a.G.CreateFrame("Button", unit .. "FrameBuff1", frame)
    a.G.CreateFrame("Cooldown", unit .. "FrameBuff1Cooldown", button)
  end
  a.G.CreateFrame("Cooldown", "ActionButton1Cooldown", a.G.UIParent)
  a.world.time = 100
end

local function timerText(a, name)
  local driver = a.ns.AuraTimers.driver
  driver:GetScript("OnUpdate")(driver, 1)
  local text = a.G[name].bmfTimer
  return text and text:IsShown() and text:GetText()
end

function T.aura_timers_off_by_default(load)
  local a = boot(load, auraWorld)
  a.G.CooldownFrame_SetTimer(a.G.TargetFrameBuff1Cooldown, 90, 30, 1)
  assert(not a.G.TargetFrameBuff1Cooldown.bmfTimer, "timer text with the module off (DragonUI's default)")
end

function T.aura_timers_show_time_left(load)
  local a = boot(load, function(a)
    auraWorld(a)
    a.G.BetterMoPFramesDB = { schemaVersion = 1, profiles = { Default = { modules = { AuraTimers = { enabled = true } } } } }
  end)
  a.G.CooldownFrame_SetTimer(a.G.TargetFrameBuff1Cooldown, 90, 30, 1)
  assert(timerText(a, "TargetFrameBuff1Cooldown") == "20", "20 s left not shown")
  a.world.time = 117
  assert(timerText(a, "TargetFrameBuff1Cooldown") == "3.0", "last seconds not in tenths")
  a.G.CooldownFrame_SetTimer(a.G.FocusFrameBuff1Cooldown, 0, 600, 1)
  assert(timerText(a, "FocusFrameBuff1Cooldown") == "9m", "minutes not shown")
  a.G.CooldownFrame_SetTimer(a.G.ActionButton1Cooldown, 90, 30, 1)
  assert(not a.G.ActionButton1Cooldown.bmfTimer, "an action button got an aura timer")
  a.ns.UF:Set("auraTimers", "options.focus", false, "look")
  assert(not timerText(a, "FocusFrameBuff1Cooldown"), "focus timer with focus off")
  a.G.CooldownFrame_SetTimer(a.G.TargetFrameBuff1Cooldown, 0, 0, 0)
  assert(not timerText(a, "TargetFrameBuff1Cooldown"), "timer kept on an aura with no duration")
end

-- DragonUI personalresource.lua: small health and power bars under the character.
local function resourceWorld(a, class)
  a.hp, a.hpMax, a.power, a.powerMax, a.mana, a.manaMax, a.powerType = 600, 1000, 30, 100, 500, 2000, 1
  a.G.UnitHealth = function() return a.hp end
  a.G.UnitHealthMax = function() return a.hpMax end
  a.G.UnitPower = function(_, kind)
    if kind == 0 then return a.mana end
    return a.power
  end
  a.G.UnitPowerMax = function(_, kind)
    if kind == 0 then return a.manaMax end
    return a.powerMax
  end
  a.G.UnitPowerType = function() return a.powerType, a.powerType == 0 and "MANA" or "RAGE" end
  a.G.PowerBarColor = { MANA = { r = 0, g = 0, b = 1 }, RAGE = { r = 1, g = 0, b = 0 } }
  a.G.UnitGetIncomingHeals = function() return a.incoming end
  a.G.UnitGetTotalAbsorbs = function() return a.absorb end
  a.G.UnitClass = function() return class or "Warrior", class or "WARRIOR" end
  a.G.RAID_CLASS_COLORS.DRUID = { r = 1, g = 0.49, b = 0.04 }
  a.G.SPELL_POWER_MANA = 0
end

local function resourceOn(load, class, before)
  local a = boot(load, function(a)
    resourceWorld(a, class)
    if before then before(a) end
  end)
  a.ns.PersonalResource.db.enabled = true
  a.ns.PersonalResource:Watch()
  a.ns.PersonalResource:Refresh()
  return a, a.ns.PersonalResource
end

function T.personal_resource_off_by_default(load)
  local a = boot(load, resourceWorld)
  assert(not a.G.BetterMoPFramesPersonalResource:IsShown(), "shown with the module off (DragonUI's default)")
end

function T.personal_resource_tracks_health_and_power(load)
  local a, prd = resourceOn(load)
  local frame = a.G.BetterMoPFramesPersonalResource
  assert(frame:IsShown(), "not shown when on")
  assert(prd.health.bar:GetValue() == 600 and select(2, prd.health.bar:GetMinMaxValues()) == 1000, "health wrong")
  assert(prd.power.bar:GetValue() == 30, "power wrong")
  local r, g, b = prd.power.bar:GetStatusBarColor()
  assert(r == 1 and g == 0 and b == 0, "rage not coloured")
  a.hp = 250
  a.world:Fire("UNIT_HEALTH", "player")
  assert(prd.health.bar:GetValue() == 250, "health not updated")
  a.power = 80
  a.world:Fire("UNIT_POWER", "player", "RAGE")
  assert(prd.power.bar:GetValue() == 80, "power not updated")
  assert(not prd.alt:IsShown(), "alternate mana on a warrior")
  assert(frame:GetHeight() == 15 + 4 + 15, "two bars do not stack: " .. tostring(frame:GetHeight()))
end

function T.personal_resource_druid_mana_while_shifted(load)
  local a, prd = resourceOn(load, "DRUID")
  assert(prd.alt:IsShown() and prd.alt.bar:GetValue() == 500, "no druid mana in a form")
  a.powerType = 0
  a.world:Fire("UNIT_DISPLAYPOWER", "player")
  assert(not prd.alt:IsShown(), "druid mana twice in caster form")
end

function T.personal_resource_options(load)
  local a, prd = resourceOn(load)
  local frame = a.G.BetterMoPFramesPersonalResource
  a.ns.UF:Set("personalResource", "options.classColor", true, "look")
  local r, g, b = prd.health.bar:GetStatusBarColor()
  assert(r == 0.78 and g == 0.61 and b == 0.43, "health not in class colour")
  a.ns.UF:Set("personalResource", "options.text", true, "look")
  assert(prd.health.left:GetText() == "60%" and prd.health.right:GetText() == "600", "no bar text")
  a.ns.UF:Set("personalResource", "options.hidePower", true, "look")
  assert(not prd.power:IsShown() and frame:GetHeight() == 15, "power bar not hidden")
  a.ns.UF:Set("personalResource", "options.visibility", "combat", "look")
  assert(not frame:IsShown(), "shown out of combat in combat mode")
  a.world:Fire("PLAYER_REGEN_DISABLED")
  assert(frame:IsShown(), "not shown in combat")
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(not frame:IsShown(), "kept after combat")
  assert(a.ns.Editor:Open(), "editor did not open")
  assert(frame:IsShown(), "hidden in the editor")
end

function T.personal_resource_heal_prediction(load)
  local a, prd = resourceOn(load, nil, function(a) a.incoming = 200 end)
  a.world:Fire("UNIT_HEAL_PREDICTION", "player")
  assert(prd.health.heal:IsShown() and prd.health.heal:GetWidth() == 200 * 200 / 1000, "incoming heal not drawn")
end

-- DragonUI swingtimer.lua: main hand, off hand and ranged swing bars. 5.4.8 has no swing library, so
-- melee swings come from the combat log (SWING_DAMAGE/SWING_MISSED) and ranged from Auto Shot casts.
local function swingWorld(a, class)
  a.G.UnitGUID = function(unit) if unit == "player" then return "0xP" end end
  a.G.UnitClass = function() return "x", class or "ROGUE" end
  a.G.UnitAttackSpeed = function() return 2.5, a.offSpeed end
  a.G.UnitRangedDamage = function() return a.rangedSpeed or 0 end
  a.G.GetInventoryItemID = function(_, slot) if slot == 16 then return 1234 end end
  a.G.OffhandHasWeapon = function() return a.offSpeed ~= nil end
  a.world.time = 50
end

local function swingOn(load, class, before)
  local a = boot(load, function(a)
    swingWorld(a, class)
    if before then before(a) end
  end)
  a.ns.SwingTimer.db.enabled = true
  a.ns.SwingTimer:Watch()
  a.world.inCombat = true
  a.world:Fire("PLAYER_REGEN_DISABLED")
  return a, a.ns.SwingTimer
end

local function swing(a, kind, source)
  a.world:Fire("COMBAT_LOG_EVENT_UNFILTERED", a.world.time, kind or "SWING_DAMAGE", false, source or "0xP")
end

local function tick(a, bar)
  local f = a.G[bar]
  f:GetScript("OnUpdate")(f, 0.1)
  return f
end

function T.swing_timer_off_by_default(load)
  local a = boot(load, swingWorld)
  a.world:Fire("PLAYER_REGEN_DISABLED")
  swing(a)
  assert(not a.G.BetterMoPFramesSwingMainHand:IsShown(), "swing bar with the module off (DragonUI's default)")
end

function T.swing_timer_runs_main_hand_from_the_combat_log(load)
  local a = swingOn(load)
  local bar = a.G.BetterMoPFramesSwingMainHand
  assert(bar:IsShown(), "main hand bar not shown in combat")
  assert(not a.G.BetterMoPFramesSwingOffHand:IsShown(), "off hand bar without an off hand")
  assert(not a.G.BetterMoPFramesSwingRanged:IsShown(), "ranged bar for a rogue")
  swing(a, "SWING_DAMAGE", "0xOther")
  assert(not bar.start, "someone else's swing counted")
  swing(a, "SWING_MISSED")
  a.world.time = 51
  tick(a, "BetterMoPFramesSwingMainHand")
  assert(bar:GetValue() == 0.4, "bar not 40% in after 1 of 2.5 s: " .. tostring(bar:GetValue()))
  assert(bar.time:GetText() == "1.5", "time left not shown")
  a.world.time = 53
  tick(a, "BetterMoPFramesSwingMainHand")
  assert(not bar.start and bar:GetValue() == 0, "bar kept running after the swing")
end

function T.swing_timer_splits_dual_wield_swings(load)
  local a = swingOn(load, nil, function(a) a.offSpeed = 1.8 end)
  local main, off = a.G.BetterMoPFramesSwingMainHand, a.G.BetterMoPFramesSwingOffHand
  assert(off:IsShown(), "off hand bar not shown when dual wielding")
  swing(a)
  assert(main.start == 50 and not off.start, "first swing not on the main hand")
  a.world.time = 50.4
  swing(a)
  assert(off.start == 50.4 and off.duration == 1.8, "second swing not on the off hand")
  a.world.time = 52.6
  swing(a)
  assert(main.start == 52.6, "main hand swing at its due time not on the main hand")
end

function T.swing_timer_ranged_from_auto_shot(load)
  local a = swingOn(load, "HUNTER", function(a) a.rangedSpeed = 3 end)
  local ranged = a.G.BetterMoPFramesSwingRanged
  assert(ranged:IsShown() and not a.G.BetterMoPFramesSwingMainHand:IsShown(), "hunter bars wrong")
  a.world:Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Auto Shot", "", 1, 75)
  assert(ranged.start == 50 and ranged.duration == 3, "auto shot did not start the ranged bar")
end

function T.swing_timer_visibility(load)
  local a = swingOn(load)
  local bar = a.G.BetterMoPFramesSwingMainHand
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(not bar:IsShown(), "shown out of combat in combat mode")
  a.ns.UF:Set("swingMain", "options.visibility", "always", "look")
  assert(bar:IsShown(), "not shown in always mode")
  a.ns.UF:Set("swingMain", "options.showTitle", false, "look")
  assert(not bar.title:IsShown(), "title shown with the option off")
end

-- DragonUI keybinding.lua (LibKeyBound): hover a bar button and press a key. Here on 5.4.8's own
-- SetBinding/SaveBindings; /bmf kb toggles the mode.
local function bindWorld(a)
  a.bindings, a.saved = { Q = "ACTIONBUTTON1", E = "ACTIONBUTTON1" }, nil
  a.G.SetBinding = function(key, command) a.bindings[key] = command end
  a.G.GetBindingKey = function(command)
    local keys = {}
    for k, c in pairs(a.bindings) do if c == command then keys[#keys + 1] = k end end
    table.sort(keys)
    return unpack(keys)
  end
  a.G.GetCurrentBindingSet = function() return 2 end
  a.G.SaveBindings = function(set) a.saved = set end
  a.G.IsAltKeyDown = function() return false end
  a.G.IsControlKeyDown = function() return a.ctrl end
  a.world:MakeFrame("ActionButton1")
  a.world:MakeFrame("MultiBarRightButton3")
end

local function hover(a, name)
  local b = a.G[name]
  b:GetScript("OnEnter")(b)
  return a.ns.KeyBind.catcher
end

function T.keybind_mode_binds_hovered_button(load)
  local a = boot(load, bindWorld)
  a.G.SlashCmdList.BETTERMOPFRAMES("kb")
  assert(a.ns.KeyBind.active and a.ns.KeyBind.banner:IsShown(), "/bmf kb did not start the mode")
  local catcher = hover(a, "MultiBarRightButton3")
  assert(catcher:IsShown() and catcher.command == "MULTIACTIONBAR3BUTTON3", "hover did not pick the button")
  a.ctrl = true
  catcher:GetScript("OnKeyDown")(catcher, "F")
  assert(a.bindings["CTRL-F"] == "MULTIACTIONBAR3BUTTON3", "key not bound with its modifier")
  catcher:GetScript("OnKeyDown")(catcher, "LCTRL")
  assert(a.bindings.LCTRL == nil, "a bare modifier was bound")
  catcher = hover(a, "ActionButton1")
  catcher:GetScript("OnKeyDown")(catcher, "ESCAPE")
  assert(a.bindings.Q == nil and a.bindings.E == nil, "escape did not clear the button's keys")
  a.G.SlashCmdList.BETTERMOPFRAMES("kb")
  assert(not a.ns.KeyBind.active and not catcher:IsShown(), "second /bmf kb did not stop")
  assert(a.saved == 2, "bindings not saved to the current set")
end

function T.keybind_mode_not_in_combat(load)
  local a = boot(load, bindWorld)
  a.ns.KeyBind:Start()
  a.world.inCombat = true
  a.world:Fire("PLAYER_REGEN_DISABLED")
  assert(not a.ns.KeyBind.active, "mode kept in combat")
  a.ns.KeyBind:Start()
  assert(not a.ns.KeyBind.active, "mode started in combat")
  local catcher = a.ns.KeyBind.catcher
  hover(a, "ActionButton1")
  assert(not catcher:IsShown(), "hover caught keys with the mode off")
end

-- BetterBlizzFrames: hide the red UI error text, keeping the few that matter (package E).
local function errorsWorld(a)
  local f = a.world:MakeFrame("UIErrorsFrame")
  f:RegisterEvent("UI_ERROR_MESSAGE")
  f:RegisterEvent("UI_INFO_MESSAGE")
  f.lines = {}
  function f:AddMessage(text) self.lines[#self.lines + 1] = text end
  a.G.ERR_INV_FULL = "Inventory is full."
  a.G.ERR_QUEST_LOG_FULL = "Your quest log is full."
end

function T.ui_errors_hidden_but_bag_full_kept(load)
  local a = boot(load, errorsWorld)
  local frame = a.G.UIErrorsFrame
  assert(frame:IsEventRegistered("UI_ERROR_MESSAGE"), "touched while off")
  a.ns.HideErrors.db.enabled = true
  a.ns.HideErrors:Apply()
  assert(not frame:IsEventRegistered("UI_ERROR_MESSAGE"), "red errors still shown")
  assert(frame:IsEventRegistered("UI_INFO_MESSAGE"), "yellow info text dropped")
  a.world:Fire("UI_ERROR_MESSAGE", "Not enough mana")
  a.world:Fire("UI_ERROR_MESSAGE", "Inventory is full.")
  assert(#frame.lines == 1 and frame.lines[1] == "Inventory is full.", "kept list wrong")
  a.ns.HideErrors.db.enabled = false
  a.ns.HideErrors:Apply()
  assert(frame:IsEventRegistered("UI_ERROR_MESSAGE"), "errors not handed back")
end

return T
