local T = {}

local BARS = {
  { key = "mainbar", watch = "MainMenuBar", pattern = "ActionButton%d", count = 12 },
  { key = "bottomleft", watch = "MultiBarBottomLeft", pattern = "MultiBarBottomLeftButton%d", count = 12 },
  { key = "bottomright", watch = "MultiBarBottomRight", pattern = "MultiBarBottomRightButton%d", count = 12 },
  { key = "right", watch = "MultiBarRight", pattern = "MultiBarRightButton%d", count = 12 },
  { key = "right2", watch = "MultiBarLeft", pattern = "MultiBarLeftButton%d", count = 12 },
  { key = "petbar", watch = "PetActionBarFrame", pattern = "PetActionButton%d", count = 10 },
  { key = "stancebar", watch = "StanceBarFrame", pattern = "StanceButton%d", count = 10 },
}

-- Every bar frame and button the skins use, shown, buttons protected as in game.
local function bootBars(load, before, afterLoad)
  local a = load()
  for _, bar in ipairs(BARS) do
    local watch = a.world:MakeFrame(bar.watch)
    watch:Show()
    for i = 1, bar.count do
      local b = a.world:MakeFrame(bar.pattern:format(i), true)
      b:SetParent(watch)
      b:SetPoint("CENTER", watch, "CENTER", 0, 0)
    end
  end
  a.world:MakeFrame("MainMenuBarArtFrame"):Show()
  for _, n in ipairs({ "ActionBarUpButton", "ActionBarDownButton" }) do a.world:MakeFrame(n) end
  a.world:MakeFontString("MainMenuBarPageNumber")
  a.world:MakeFrame("MainMenuExpBar"):Show()
  a.world:MakeFrame("ReputationWatchBar"):Show()
  a.world:MakeFrame("ReputationWatchStatusBar")
  if before then before(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  if afterLoad then afterLoad(a) end
  a.world:Fire("PLAYER_LOGIN")
  return a
end

local function anchoredTo(frame)
  local _, rel = frame:GetPoint(1)
  return rel
end

function T.bars_registered_as_groups(load)
  local a = bootBars(load)
  for _, bar in ipairs(BARS) do
    local skin = a.ns.UF.byKey[bar.key]
    assert(skin and skin.movable == "group", bar.key .. " not a movable group")
    local keys = {}
    for _, e in ipairs(a.ns.Settings:For(bar.key)) do keys[e.key] = true end
    assert(keys["layout.columns"] and keys["layout.spacing"], bar.key .. " has no layout settings")
  end
end

function T.default_stack(load)
  local a = bootBars(load)
  local G = a.G
  assert(anchoredTo(G.MultiBarBottomLeftButton1) == G.ActionButton1, "bottom left not on the main bar")
  assert(anchoredTo(G.MultiBarBottomRightButton1) == G.MultiBarBottomLeftButton1, "bottom right not on bottom left")
  G.MultiBarBottomLeft:Hide()
  assert(anchoredTo(G.MultiBarBottomRightButton1) == G.ActionButton1, "gap not closed")
  assert(anchoredTo(G.MultiBarLeftButton1) == G.MultiBarRightButton1, "right 2 not beside right")
  assert(anchoredTo(G.ActionButton2) == G.ActionButton1, "main bar not laid out")
end

function T.main_bar_drag_carries_stack(load)
  local a = bootBars(load)
  a.ns.UF:Set("mainbar", "groupPoint", { "BOTTOM", "UIParent", "BOTTOM", 0, 200 }, "place")
  assert(anchoredTo(a.G.MultiBarBottomLeftButton1) == a.G.ActionButton1, "stack left behind")
end

function T.only_changes_saved(load)
  local a = bootBars(load)
  assert(next(a.ns.UF.db.overrides) == nil, "defaults written to the profile")
end

-- Main bar art ----------------------------------------------------------------------

local function caps(a)
  local built = a.ns.UF.byKey.mainbarart.built[a.G.MainMenuBarArtFrame]
  return built.capLeft, built.capRight
end

function T.art_follows_end_caps_setting(load)
  local a = bootBars(load)
  local left, right = caps(a)
  assert(left:IsShown() and left:GetTexture():find("uiactionbar2x_", 1, true), "gryphon not drawn")
  a.ns.UF:Set("mainbar", "options.endCaps", "wyvern", "look")
  assert(left:GetTexture():find("forever", 1, true), "wyvern not drawn: " .. left:GetTexture())
  a.ns.UF:Set("mainbar", "options.endCaps", "none", "look")
  assert(not left:IsShown() and not right:IsShown(), "caps shown with none")
end

function T.art_hides_unless_one_row_of_twelve(load)
  local a = bootBars(load)
  a.ns.UF:Set("mainbar", "layout.columns", 6, "place")
  local left = caps(a)
  assert(not left:IsShown(), "gryphon floats beside a grid")
  a.ns.UF:Set("mainbar", "layout.columns", 12, "place")
  assert(left:IsShown(), "gryphon not back for one row")
end

function T.xp_and_rep_under_main_bar(load)
  local a = bootBars(load)
  local _, rel = a.G.MainMenuExpBar:GetPoint(1)
  assert(rel == a.G.ActionButton1, "xp bar not under the main bar")
  _, rel = a.G.ReputationWatchBar:GetPoint(1)
  assert(rel == a.G.MainMenuExpBar, "rep bar not under the xp bar")
  a.G.MainMenuExpBar:Hide()
  _, rel = a.G.ReputationWatchBar:GetPoint(1)
  assert(rel == a.G.ActionButton1, "rep bar did not take the xp bar's place")
end

function T.page_arrows_follow_main_bar(load)
  local a = bootBars(load)
  local _, rel = a.G.ActionBarUpButton:GetPoint(1)
  assert(rel == a.G.ActionButton12, "page arrows not beside the main bar")
end

function T.end_caps_choices_well_formed(load)
  local a = bootBars(load)
  for _, e in ipairs(a.ns.Settings:For("mainbar")) do
    if e.key == "options.endCaps" then
      for _, c in ipairs(e.choices) do assert(c.value and c.label, "choice without value/label") end
      return
    end
  end
  error("no end caps setting")
end

-- Micro menu and bags ---------------------------------------------------------------

local MICRO = { "CharacterMicroButton", "SpellbookMicroButton", "HelpMicroButton" }

local function bootMicro(load, vehicle)
  return bootBars(load, function(a)
    for _, n in ipairs(MICRO) do a.world:MakeFrame(n) end
    for _, n in ipairs({ "MainMenuBarBackpackButton", "CharacterBag3Slot" }) do a.world:MakeFrame(n) end
    a.G.UnitHasVehicleUI = function() return vehicle and vehicle() or false end
    a.G.MoveMicroButtons = function(anchor, x, y)
      a.G.CharacterMicroButton:ClearAllPoints()
      a.G.CharacterMicroButton:SetPoint("BOTTOMLEFT", a.G.UIParent, anchor, x, y)
    end
  end)
end

function T.micro_menu_bottom_right(load)
  local a = bootMicro(load)
  local p, rel, rp = a.G.CharacterMicroButton:GetPoint(1)
  assert(rel == a.G.UIParent and rp == "BOTTOMRIGHT", "micro menu not bottom right: " .. tostring(rp))
  local _, brel, brp = a.G.MainMenuBarBackpackButton:GetPoint(1)
  assert(brel == a.G.UIParent and brp == "BOTTOMRIGHT", "bags not bottom right")
end

function T.micro_menu_left_alone_in_vehicle(load)
  local inVehicle = false
  local a = bootMicro(load, function() return inVehicle end)
  inVehicle = true
  a.G.MoveMicroButtons("TOPLEFT", 40, -40)
  local _, _, rp, x = a.G.CharacterMicroButton:GetPoint(1)
  assert(rp == "TOPLEFT" and x == 40, "our spot fought Blizzard's vehicle spot")
  inVehicle = false
  a.G.MoveMicroButtons("BOTTOMLEFT", 0, 0)
  _, _, rp = a.G.CharacterMicroButton:GetPoint(1)
  assert(rp == "BOTTOMRIGHT", "micro menu not back after the vehicle")
end

function T.span_frames_cover_row(load)
  local a = bootMicro(load)
  local frames = a.ns.UF:Frames("micromenu")
  assert(frames[1] == a.G.CharacterMicroButton and frames[2] == a.G.HelpMicroButton, "span not first..last")
end

-- Module switch, blockers, editor ------------------------------------------------------

function T.bar_skins_skip_when_module_off(load)
  local a = bootBars(load, nil, function(a) a.ns.ActionBars.db.enabled = false end)
  local _, rel = a.G.ActionButton2:GetPoint(1)
  assert(rel == a.G.MainMenuBar, "bar moved with the module off")
  assert(not a.ns.ActionBars:Active())
end

function T.bartender_blocks_module(load)
  local a = bootBars(load, function(a)
    a.G.IsAddOnLoaded = function(name) return name == "Bartender4" end
  end)
  local _, rel = a.G.ActionButton2:GetPoint(1)
  assert(rel == a.G.MainMenuBar, "bar moved next to Bartender")
  assert(a.ns.ActionBars:Blocker() == "Bartender4")
end

function T.hidden_bar_has_no_box(load)
  local a = bootBars(load)
  a.G.MultiBarRight:Hide()
  a.ns.Editor:Open()
  local box = a.ns.Editor.boxes.right
  assert(not (box and box:IsShown()), "box for a bar turned off")
  assert(a.ns.Editor.boxes.mainbar and a.ns.Editor.boxes.mainbar:IsShown(), "main bar has no box")
  a.ns.Editor:Close()
end

function T.bars_listed_in_their_own_section(load)
  local a = bootBars(load)
  a.ns.Options:Toggle()
  local seen = {}
  for _, b in ipairs(a.ns.Options.window.list.buttons) do if b.key then seen[b.key] = true end end
  assert(seen.mainbar and seen.micromenu, "bars missing from the options list")
end

-- In-game fixes 2026-12-21 (screenshot: caps over the bar, arrows off it, XP dividers) --------

function T.caps_sit_outside_the_bar(load)
  local a = bootBars(load)
  local left, right = caps(a)
  local p, rel, _, x = left:GetPoint(1)
  assert(p == "BOTTOMRIGHT" and rel == a.G.ActionButton1 and x <= 0, "left cap over the bar: " .. tostring(x))
  local lx = x
  p, rel, _, x = right:GetPoint(1)
  assert(p == "BOTTOMLEFT" and rel == a.G.ActionButton12 and x == -lx, "right cap not mirrored: " .. tostring(x))
end

-- Owner screenshot 2026-12-21: the right gryphon sat far out; arrows now go past it.
local function arrowX(a)
  local _, _, _, x = a.G.ActionBarUpButton:GetPoint(1)
  return x
end

function T.page_arrows_sit_past_the_right_cap(load)
  local a = bootBars(load)
  assert(arrowX(a) >= 83, "arrows over the gryphon: " .. tostring(arrowX(a)))
  a.ns.UF:Set("mainbar", "options.endCaps", "wyvern", "look")
  assert(arrowX(a) >= 111, "arrows over the wyvern: " .. tostring(arrowX(a)))
  a.ns.UF:Set("mainbar", "options.endCaps", "none", "look")
  assert(arrowX(a) <= 16, "arrows float with no caps: " .. tostring(arrowX(a)))
end

function T.page_controls_fit_beside_the_bar(load)
  local a = bootBars(load)
  for _, name in ipairs({ "ActionBarUpButton", "ActionBarDownButton", "MainMenuBarPageNumber" }) do
    local _, rel, _, _, y = a.G[name]:GetPoint(1)
    assert(rel == a.G.ActionButton12 and math.abs(y) <= 12, name .. " off the bar row")
  end
  local art = a.G.ActionBarUpButton:GetNormalTexture():GetTexture()
  assert(art and art:find("uiactionbar2x_", 1, true), "page arrow keeps stock art")
end

function T.xp_bar_drops_stock_art_keeps_fill(load)
  local div, rested
  local a = bootBars(load, function(a)
    a.G.MainMenuExpBar:GetStatusBarTexture()
    div = a.G.MainMenuExpBar:CreateTexture(nil, "OVERLAY")
    rested = a.G.MainMenuExpBar:CreateTexture("ExhaustionLevelFillBar", "BORDER")
  end)
  local bar = a.G.MainMenuExpBar
  assert(div:GetAlpha() == 0, "stock divider still drawn")
  assert(bar:GetStatusBarTexture():GetAlpha() ~= 0 and rested:GetAlpha() ~= 0, "fill hidden")
  assert(bar.statusBarTexture == nil, "Blizzard's fill replaced")
  local framed = false
  for _, r in ipairs({ bar:GetRegions() }) do
    if (r:GetTexture() or ""):find("uiexperiencebar", 1, true) and r:GetAlpha() ~= 0 then framed = true end
  end
  assert(framed, "no retail track art")
end

-- Final review fixes ------------------------------------------------------------------

function T.module_off_never_restyles(load)
  local a = bootBars(load, nil, function(a) a.ns.ActionBars.db.enabled = false end)
  a.ns.UF:Set("mainbar", "options.endCaps", "none", "look")
  a.ns.UF:Set("mainbar", "layout.columns", 6, "place")
  assert(a.ns.UF.byKey.mainbarart.built[a.G.MainMenuBarArtFrame] == nil, "art drawn on the stock bar")
  local _, rel = a.G.ActionBarUpButton:GetPoint(1)
  assert(rel ~= a.G.ActionButton12, "page arrows moved with the module off")
  a.ns.Options:Toggle()
  for _, b in ipairs(a.ns.Options.window.list.buttons) do
    assert(b.key ~= "mainbar", "Action bars section listed while off")
  end
end

function T.dragged_micro_menu_steps_aside_in_vehicle(load)
  local inVehicle = false
  local a = bootMicro(load, function() return inVehicle end)
  a.ns.UF:Set("micromenu", "point", { "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", 300, 10 }, "place")
  inVehicle = true
  a.G.MoveMicroButtons("TOPLEFT", 40, -40)
  local _, _, rp, x = a.G.CharacterMicroButton:GetPoint(1)
  assert(rp == "TOPLEFT" and x == 40, "dragged menu fought Blizzard's vehicle spot")
end

-- Owner 2026-12-22: page arrows stopped taking clicks. 5.4.8's 32x32 arrows carry hit-rect insets that
-- leave no clickable area at the retail 14x12, so the insets go to zero.
function T.page_arrows_stay_clickable(load)
  local a = bootBars(load, function(a)
    for _, n in ipairs({ "ActionBarUpButton", "ActionBarDownButton" }) do
      local b = a.G[n]
      b.insets = { 6, 6, 7, 7 }
      function b:SetHitRectInsets(l, r, t, bt) self.insets = { l, r, t, bt } end
    end
  end)
  for _, n in ipairs({ "ActionBarUpButton", "ActionBarDownButton" }) do
    local i = a.G[n].insets
    assert(i[1] == 0 and i[2] == 0 and i[3] == 0 and i[4] == 0, n .. " keeps Blizzard's hit insets")
  end
end

-- Owner 2026-12-22: the talent alert flash sat beside the button (Blizzard's 64px glow, offset for 58px buttons).
function T.micro_flash_covers_its_button(load)
  local a = bootBars(load, function(a)
    for _, n in ipairs(MICRO) do a.world:MakeFrame(n) end
    a.world:MakeFrame("TalentMicroButton")
    a.world:MakeTexture("TalentMicroButtonFlash")
    a.G.TalentMicroButtonFlash:SetPoint("TOPLEFT", a.G.TalentMicroButton, "TOPLEFT", -2, -18)
    a.G.TalentMicroButtonFlash:SetSize(64, 64)
  end)
  local flash, button = a.G.TalentMicroButtonFlash, a.G.TalentMicroButton
  local p1, rel1, rp1, x1, y1 = flash:GetPoint(1)
  local p2, rel2, rp2 = flash:GetPoint(2)
  assert(p1 == "TOPLEFT" and rel1 == button and rp1 == "TOPLEFT" and x1 == 0 and y1 == 0, "flash not on the button")
  assert(p2 == "BOTTOMRIGHT" and rel2 == button and rp2 == "BOTTOMRIGHT", "flash not sized to the button")
  assert(tostring(flash:GetTexture()):find("uimicromenu2x", 1, true), "flash not retail art")
end

-- BetterBlizzFrames quest XP and bar texture on the XP/rep bar skins (package E) --------------------

-- QuestLogFrame.lua 18414: GetQuestLogTitle(i) -> title, level, tag, group, isHeader, collapsed, isComplete;
-- GetQuestLogRewardXP() reads the selected entry.
local function questWorld(a)
  a.quests = { { "Header", true }, { "Done", false, 1, 3000 }, { "Open", false, nil, 5000 }, { "Done2", false, 1, 1000 } }
  a.selected = 3
  a.G.GetNumQuestLogEntries = function() return #a.quests end
  a.G.GetQuestLogTitle = function(i)
    local q = a.quests[i]
    return q[1], 90, nil, nil, q[2], false, q[3]
  end
  a.G.GetQuestLogSelection = function() return a.selected end
  a.G.SelectQuestLogEntry = function(i) a.selected = i end
  a.G.GetQuestLogRewardXP = function() return a.quests[a.selected][4] or 0 end
  a.G.UnitXP = function() return 10000 end
  a.G.UnitXPMax = function() return 20000 end
end

function T.quest_xp_bar(load)
  local a = bootBars(load, questWorld)
  a.ns.UF:Set("xpbar", "options.questXP", true, "look")
  local q = a.ns.QuestXP
  assert(q.Total() == 4000, "completed quest XP wrong: " .. tostring(q.Total()))
  assert(a.selected == 3, "quest log selection not handed back")
  a.ns.QuestXP:Update()
  local tex = q.texture
  local want = a.G.MainMenuExpBar:GetWidth() * 0.7
  assert(tex and tex:IsShown() and math.abs(tex:GetWidth() - want) < 0.01, "overlay width wrong: " .. tex:GetWidth())
  a.ns.UF:Set("xpbar", "options.questXP", false, "look")
  assert(not tex:IsShown(), "overlay left with the option off")
end

-- 5.4.8 fires QUEST_LOG_UPDATE inside SelectQuestLogEntry: our own pass must not schedule another.
function T.quest_xp_pass_does_not_rearm_itself(load)
  local a = bootBars(load, questWorld)
  a.G.SelectQuestLogEntry = function(i)
    a.selected = i
    a.world:Fire("QUEST_LOG_UPDATE")
  end
  a.ns.UF:Set("xpbar", "options.questXP", true, "look")
  a.world.time = 100
  a.world:Fire("PLAYER_XP_UPDATE")
  local pending = a.ns.QuestXP.pending
  assert(pending:IsShown(), "no pass scheduled after an XP change")
  pending:GetScript("OnUpdate")(pending, 1)
  assert(not pending:IsShown(), "the pass re-armed itself from its own quest-log selections")
end

function T.xp_bar_texture_choice(load)
  local a = bootBars(load)
  assert(a.G.MainMenuExpBar.statusBarTexture == nil, "texture changed by default")
  a.ns.UF:Set("xpbar", "options.texture", "flat", "look")
  assert(a.G.MainMenuExpBar.statusBarTexture == "Interface\\Buttons\\WHITE8X8", "xp texture not set")
  assert(a.G.ReputationWatchStatusBar.statusBarTexture == "Interface\\Buttons\\WHITE8X8", "rep texture not set")
end

return T
