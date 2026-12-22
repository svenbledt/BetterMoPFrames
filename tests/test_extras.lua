-- DragonUI's small on-screen features (Extras/), each its own module with one options page.
local T = {}

local function boot(load, before)
  local a = load()
  a.G.RAID_CLASS_COLORS = { MAGE = { r = 0.41, g = 0.8, b = 0.94 }, WARRIOR = { r = 0.78, g = 0.61, b = 0.43 } }
  a.G.GameTooltip = a.world:MakeFrame("GameTooltip")
  if before then before(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

-- StaticPopup.lua 18414: PARTY_INVITE's OnAccept calls AcceptGroup; its OnHide declines unless accepted.
local function inviteWorld(a)
  a.friends, a.guild = { "Jaina" }, { "Thrall-Whitemane" }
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
  a.world:Fire("PARTY_INVITE_REQUEST", "jaina-Whitemane")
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

-- Each extra has a switch on the General page and its own page under one "Extras" header.
local function listed(a, key)
  for _, b in ipairs(a.ns.Options.window.list.buttons) do
    if b.key == key then return b end
  end
end

function T.extras_get_switches_and_pages(load)
  local a = boot(load)
  a.ns.Options:Toggle()
  local general = a.ns.Options.window.pages.general
  for _, field in ipairs({ "partyInvites", "auraTimers", "altMoney", "lowHealth", "camera" }) do
    assert(general[field], "no General-page switch for " .. field)
  end
  for _, key in ipairs({ "partyInvites", "altMoney", "lowHealth", "camera" }) do
    assert(listed(a, key), "no options page for " .. key)
  end
  local headers = a.ns.Options.window.list.headers
  a.ns.PartyInvites.db.enabled = false
  a.ns.Options.window = nil
  a.ns.Options:Toggle()
  assert(not listed(a, "partyInvites"), "page listed for a switched-off extra")
  assert(a.ns.Options.window.list.headers <= headers, "a switched-off extra added a header")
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
    a.G.BetterMoPFramesDB = { characterMoney = { ["Whitemane|Alt"] = { copper = 500, class = "MAGE" },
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
  local saved = a.ns.db.characterMoney["Whitemane|Tester"]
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
  local a = boot(load, auraWorld)
  a.ns.AuraTimers.db.enabled = true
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

return T
