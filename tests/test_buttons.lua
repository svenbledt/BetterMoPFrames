local T = {}

local BARS = {
  { watch = "MainMenuBar", pattern = "ActionButton%d", count = 12 },
  { watch = "MultiBarBottomLeft", pattern = "MultiBarBottomLeftButton%d", count = 12 },
  { watch = "MultiBarBottomRight", pattern = "MultiBarBottomRightButton%d", count = 12 },
  { watch = "MultiBarRight", pattern = "MultiBarRightButton%d", count = 12 },
  { watch = "MultiBarLeft", pattern = "MultiBarLeftButton%d", count = 12 },
  { watch = "PetActionBarFrame", pattern = "PetActionButton%d", count = 10 },
  { watch = "StanceBarFrame", pattern = "StanceButton%d", count = 10 },
}

-- Blizzard's action buttons with the named regions ActionButtonTemplate gives them.
local function bootButtons(load, before, afterLoad)
  local a = load()
  a.world:MakeFrame("MainMenuBarArtFrame"):Show()
  for _, bar in ipairs(BARS) do
    local watch = a.world:MakeFrame(bar.watch)
    watch:Show()
    for i = 1, bar.count do
      local name = bar.pattern:format(i)
      local b = a.world:MakeFrame(name, true)
      b:SetParent(watch)
      b:Show()
      b.action = i
      b:CreateTexture(name .. "Icon", "BACKGROUND")
      b:CreateTexture(name .. "Flash", "ARTWORK")
      b:CreateTexture(name .. "Border", "OVERLAY")
      -- Probe 2026-12-21: pet and stance buttons have no texture named <name>NormalTexture.
      local plain = bar.pattern:find("^Pet") or bar.pattern:find("^Stance")
      b:SetNormalTexture(b:CreateTexture(not plain and name .. "NormalTexture" or nil))
      b:CreateFontString(name .. "HotKey")
      b:CreateFontString(name .. "Count")
      b:CreateFontString(name .. "Name")
      a.world:MakeFrame(name .. "Cooldown"):SetParent(b)
    end
  end
  if before then before(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  if afterLoad then afterLoad(a) end
  a.world:Fire("PLAYER_LOGIN")
  return a
end

local function hasArt(tex, sheet)
  return tex and (tex:GetTexture() or ""):find(sheet, 1, true) ~= nil
end

local function frameArt(a, name)
  return a.ns.Buttons.art[a.G[name]]
end

function T.buttons_get_retail_frame(load)
  local a = bootButtons(load)
  for _, name in ipairs({ "ActionButton1", "MultiBarLeftButton12", "PetActionButton3", "StanceButton1" }) do
    local art = frameArt(a, name)
    assert(art and hasArt(art.frame, "uiactionbar2x_new"), name .. " has no retail frame")
    assert(a.G[name]:GetNormalTexture():GetAlpha() == 0, name .. " keeps the stock square")
    assert(hasArt(a.G[name]:GetPushedTexture(), "uiactionbar2x_new2"), name .. " stock pushed art")
  end
  assert(hasArt(a.G.ActionButton1Border, "uiactionbar2x_new2"), "equipped border stock")
  assert(select(1, a.G.ActionButton1Icon:GetTexCoord()) == 0.05, "icon not cropped")
end

function T.masque_keeps_stock_art(load)
  local a = bootButtons(load, function(a)
    a.G.IsAddOnLoaded = function(name) return name == "Masque" end
  end)
  assert(frameArt(a, "ActionButton1") == nil, "art drawn under Masque")
  assert(a.G.ActionButton1NormalTexture:GetAlpha() ~= 0, "stock square hidden under Masque")
  assert(a.ns.Buttons:SkinBlocked() == "Masque")
end

function T.restyle_in_combat_waits(load)
  local a = bootButtons(load, nil, function(a) a.world.inCombat = true end)
  assert(frameArt(a, "ActionButton1") == nil, "protected buttons restyled in combat")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(frameArt(a, "ActionButton1"), "restyle not applied after combat")
end

function T.buttons_skip_when_module_off(load)
  local a = bootButtons(load, nil, function(a) a.ns.ActionBars.db.enabled = false end)
  assert(frameArt(a, "ActionButton1") == nil, "art drawn with the module off")
end

-- Text -------------------------------------------------------------------------------

function T.hotkey_short_forms(load)
  local a = bootButtons(load)
  local short = a.ns.Buttons.ShortKey
  local cases = { ["SHIFT-1"] = "s1", ["c-2"] = "c2", ["Mouse Button 4"] = "M4", ["Middle Mouse"] = "M3",
    ["Num Pad 5"] = "N5", ["ALT-CTRL-Q"] = "acQ", ["E"] = "E", ["Mouse Wheel Up"] = "MU", ["Spacebar"] = "BAR" }
  for input, want in pairs(cases) do
    assert(short(input) == want, input .. " -> " .. tostring(short(input)))
  end
end

local function withHotkeyUpdate(a)
  a.G.ActionButton_UpdateHotkeys = function() end
end

function T.addon_font_and_bar_texture_reach_plain_elements(load)
  local a = bootButtons(load)
  local G = a.G
  local hotkey = G.ActionButton1HotKey
  assert(hotkey:GetFont() == "Fonts\\ARIALN.TTF", "hotkey font default changed")
  a.ns.UF:Set("media", "options.font", "Morpheus", "look")
  assert(hotkey:GetFont() == G.LibStub("LibSharedMedia-3.0"):Fetch("font", "Morpheus"), "addon-wide font not on the hotkeys")
  assert(G.BetterMoPFramesGCD.statusBarTexture == "Interface\\TargetingFrame\\UI-StatusBar", "GCD default changed")
  a.ns.UF:Set("media", "options.barTexture", "Blizzard Raid Bar", "look")
  assert(G.BetterMoPFramesGCD.statusBarTexture == "Interface\\RaidFrame\\Raid-Bar-Hp-Fill", "GCD bar ignores the addon texture")
  a.ns.UF:Set("media", "options.font", "", "look")
  assert(hotkey:GetFont() == "Fonts\\ARIALN.TTF", "hotkey font not back")
end

function T.hotkey_text_follows_settings(load)
  local a = bootButtons(load, withHotkeyUpdate)
  local hotkey = a.G.ActionButton1HotKey
  hotkey:SetText("c-2")
  a.G.ActionButton_UpdateHotkeys(a.G.ActionButton1)
  assert(hotkey:GetText() == "c2", "not shortened: " .. tostring(hotkey:GetText()))
  a.ns.UF:Set("buttons", "text.hotkey", false, "look")
  assert(hotkey:GetAlpha() == 0, "hotkey still shown")
  a.ns.UF:Set("buttons", "text.hotkey", true, "look")
  assert(hotkey:GetAlpha() == 1, "hotkey not back")
end

function T.macro_name_hides(load)
  local a = bootButtons(load)
  a.ns.UF:Set("buttons", "text.macro", false, "look")
  assert(a.G.ActionButton1Name:GetAlpha() == 0, "macro name shown")
end

function T.text_settings_listed(load)
  local a = bootButtons(load)
  local keys = {}
  for _, e in ipairs(a.ns.Settings:For("buttons")) do keys[e.key] = true end
  for _, k in ipairs({ "text.hotkey", "text.short", "text.hotkeySize", "text.macro", "text.countSize" }) do
    assert(keys[k], "missing setting " .. k)
  end
end

-- Range and mana tint ------------------------------------------------------------------

local function actionState(usable, noMana, inRange)
  return function(a)
    a.G.IsUsableAction = function() return usable, noMana end
    a.G.IsActionInRange = function() return inRange end
    a.G.ActionButton_UpdateUsable = function() end
  end
end

local function iconColor(a, name)
  return a.G[name .. "Icon"]:GetVertexColor()
end

function T.out_of_range_tints_red(load)
  local a = bootButtons(load, actionState(true, false, 0))
  a.G.ActionButton_UpdateUsable(a.G.ActionButton1)
  local r, g = iconColor(a, "ActionButton1")
  assert(r == 0.8 and g == 0.2, "not red out of range")
end

function T.out_of_mana_tints_blue(load)
  local a = bootButtons(load, actionState(false, true, 1))
  local ticker = a.ns.Buttons.ticker
  ticker:GetScript("OnUpdate")(ticker, 0.3)
  local r, g, b = iconColor(a, "MultiBarRightButton4")
  assert(r == 0.5 and b == 1, "not blue without mana")
end

function T.tint_off_leaves_icons(load)
  local a = bootButtons(load, actionState(true, false, 0))
  a.ns.UF:Set("buttons", "tint", false, "look")
  a.G.ActionButton1Icon:SetVertexColor(1, 1, 1)
  local ticker = a.ns.Buttons.ticker
  ticker:GetScript("OnUpdate")(ticker, 0.3)
  assert(iconColor(a, "ActionButton1") == 1, "tinted with the setting off")
end

-- Cooldown numbers ----------------------------------------------------------------------

local function cdText(a, name)
  local cd = a.G[name .. "Cooldown"]
  return a.ns.CooldownText.texts[cd]
end

local function tick(a, now)
  a.world.time = now
  local t = a.ns.CooldownText.ticker
  t:GetScript("OnUpdate")(t, 0.2)
end

function T.cooldown_text_bands(load)
  local a = bootButtons(load)
  local fmt = a.ns.CooldownText.Format
  local cases = { { 4.3, "4.3" }, { 42.2, "43" }, { 125, "3m" }, { 7300, "3h" } }
  for _, c in ipairs(cases) do
    assert(fmt(c[1]) == c[2], c[1] .. " -> " .. tostring(fmt(c[1])))
  end
end

function T.cooldown_counts_down(load)
  local a = bootButtons(load)
  a.world.time = 100
  a.G.ActionButton3Cooldown:SetCooldown(100, 30)
  local text = cdText(a, "ActionButton3")
  assert(text and text:IsShown() and text:GetText() == "30", "no cooldown number")
  tick(a, 110)
  assert(text:GetText() == "20", "not counting: " .. tostring(text:GetText()))
  tick(a, 131)
  assert(not text:IsShown(), "number left after the cooldown")
end

function T.cooldown_under_min_hidden(load)
  local a = bootButtons(load)
  a.world.time = 100
  a.G.ActionButton3Cooldown:SetCooldown(100, 1.5)
  local text = cdText(a, "ActionButton3")
  assert(not (text and text:IsShown()), "GCD got a number")
end

function T.cooldown_text_only_on_action_buttons(load)
  local a = bootButtons(load)
  local aura = a.world:MakeFrame("TargetFrameBuff1Cooldown")
  aura:SetCooldown(0, 60)
  assert(a.ns.CooldownText.texts[aura] == nil, "aura cooldown got a number")
end

function T.cooldown_text_off(load)
  local a = bootButtons(load)
  a.ns.UF:Set("buttons", "cooldown.text", false, "look")
  a.world.time = 100
  a.G.ActionButton3Cooldown:SetCooldown(100, 30)
  local text = cdText(a, "ActionButton3")
  assert(not (text and text:IsShown()), "number shown with the setting off")
end

-- GCD bar ---------------------------------------------------------------------------------

local function gcdRunning(a)
  a.world:MakeFrame("CastingBarFrame")
  a.G.GetSpellCooldown = function(id)
    if id == 61304 then return 100, 1.5, 1 end
    return 0, 0, 1
  end
end

function T.gcd_bar_follows_spell_cooldown(load)
  local a = bootButtons(load, gcdRunning)
  local bar = a.G.BetterMoPFramesGCD
  a.world.time = 100.5
  a.world:Fire("SPELL_UPDATE_COOLDOWN")
  assert(bar:IsShown(), "GCD bar hidden during the GCD")
  a.world.time = 101.6
  bar:GetScript("OnUpdate")(bar, 0.1)
  assert(not bar:IsShown(), "GCD bar left after the GCD")
end

function T.gcd_off_stays_hidden(load)
  local a = bootButtons(load, gcdRunning)
  a.ns.UF:Set("gcd", "enabled", false, "look")
  a.world.time = 100.5
  a.world:Fire("SPELL_UPDATE_COOLDOWN")
  assert(not a.G.BetterMoPFramesGCD:IsShown(), "GCD bar shown while off")
end

function T.gcd_is_movable(load)
  local a = bootButtons(load, gcdRunning)
  local skin = a.ns.UF.byKey.gcd
  assert(skin and skin.movable == "attached" and skin.label, "GCD bar not in the editor")
end

function T.gcd_previewed_in_editor(load)
  local a = bootButtons(load, gcdRunning)
  local bar = a.G.BetterMoPFramesGCD
  a.ns.Editor:Open()
  assert(bar:IsShown(), "GCD bar not previewed")
  bar:GetScript("OnUpdate")(bar, 0.1)
  a.ns.Editor:Close()
  assert(not bar:IsShown(), "GCD preview left shown")
end

-- Options ------------------------------------------------------------------------------------

local function openPage(a, key)
  a.ns.Options:Toggle()
  for _, b in ipairs(a.ns.Options.window.list.buttons) do
    if b.key == key then b:GetScript("OnClick")(b) end
  end
  return a.ns.Options.window.pages[key]
end

function T.buttons_page_says_why_skin_is_off(load)
  local a = bootButtons(load, function(a)
    a.G.IsAddOnLoaded = function(name) return name == "Masque" end
  end)
  local page = openPage(a, "buttons")
  assert(page and page.note and page.note:GetText():find("Masque", 1, true), "no Masque note")
end

function T.buttons_page_listed(load)
  local a = bootButtons(load)
  local page = openPage(a, "buttons")
  assert(page and page.rows and #page.rows > 0, "Buttons page has no rows")
  assert(page.note == nil, "note without Masque")
end

function T.pet_and_stance_stock_square_hidden(load)
  local a = bootButtons(load)
  for _, name in ipairs({ "PetActionButton1", "StanceButton1" }) do
    assert(a.G[name]:GetNormalTexture():GetAlpha() == 0, name .. " keeps the stock square")
  end
end

function T.profile_switch_restyles_text(load)
  local a = bootButtons(load)
  a.ns.UF:Set("buttons", "text.macro", false, "look")
  assert(a.G.ActionButton1Name:GetAlpha() == 0)
  assert(a.ns:SetProfile("B"))
  assert(a.G.ActionButton1Name:GetAlpha() == 1, "macro names stay hidden after switching to a default profile")
end

-- Key-down casting (5.4.8's ActionButtonUseKeyDown CVar) ---------------------------------

local function keyDown(a) return a.world.cvars.ActionButtonUseKeyDown end

function T.key_down_follows_setting(load)
  local a = bootButtons(load)
  assert(keyDown(a) == "0", "default is not key-up: " .. tostring(keyDown(a)))
  a.ns.UF:Set("buttons", "keys.down", true, "look")
  assert(keyDown(a) == "1", "setting did not turn key-down on")
  a.ns.UF:Reset("buttons")
  assert(keyDown(a) == "0", "reset left key-down on")
end

function T.key_down_waits_for_combat(load)
  local a = bootButtons(load)
  a.world.inCombat = true
  a.ns.UF:Set("buttons", "keys.down", true, "look")
  assert(keyDown(a) == "0", "CVar written in combat")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(keyDown(a) == "1", "CVar not written after combat")
end

function T.profile_switch_sets_key_down(load)
  local a = bootButtons(load)
  a.ns.UF:Set("buttons", "keys.down", true, "look")
  assert(a.ns:SetProfile("B"))
  assert(keyDown(a) == "0", "default profile kept key-down on")
end

function T.key_down_untouched_when_module_off(load)
  local a = bootButtons(load, function(a) a.world.cvars.ActionButtonUseKeyDown = "1" end,
    function(a) a.ns.ActionBars.db.enabled = false end)
  assert(keyDown(a) == "1", "module off still wrote the CVar")
end

function T.key_down_on_buttons_page(load)
  local a = bootButtons(load)
  local page = openPage(a, "buttons")
  local found = false
  for _, r in ipairs(page.rows) do if r.entry.key == "keys.down" then found = true end end
  assert(found, "no Cast on key down row")
end

-- Review 2026-12-21: a "1" we wrote must not outlive the module.
function T.key_down_released_when_module_goes_off(load)
  local a = bootButtons(load)
  assert(a.ns:SetProfile("B"))
  a.ns.ActionBars.db.enabled = false
  assert(a.ns:SetProfile("Default"))
  a.ns.UF:Set("buttons", "keys.down", true, "look")
  assert(keyDown(a) == "1")
  assert(a.ns:SetProfile("B"))
  assert(keyDown(a) == "0", "key-down left on after the module went off")
  a.world.cvars.ActionButtonUseKeyDown = "1"
  a.ns.UF:OnProfileChanged()
  assert(keyDown(a) == "1", "kept rewriting the CVar while off")
end

-- Owner 2026-12-23: empty main-bar slots vanished on page 2 (DragonUI keeps them, buttons.lua RefreshButtonGrid).
local function emptyGrid(a)
  a.G.HasAction = function() return nil end
  for i = 1, 12 do
    a.G["ActionButton" .. i]:SetAttribute("showgrid", 0)
    a.G["MultiBarLeftButton" .. i]:SetAttribute("showgrid", 0)
  end
end

function T.empty_main_slots_stay_shown(load)
  local a = bootButtons(load, emptyGrid)
  for i = 1, 12 do
    local b = a.G["ActionButton" .. i]
    assert(b:GetAttribute("showgrid") == 1, "main slot " .. i .. " has no grid share")
  end
  assert(a.G.MultiBarLeftButton1:GetAttribute("showgrid") == 0, "side bar grid forced")
  a.ns.UF:OnProfileChanged()
  assert(a.G.ActionButton1:GetAttribute("showgrid") == 1, "grid share taken twice")
end

function T.main_grid_waits_for_combat_and_leaves_with_module(load)
  local a = bootButtons(load, emptyGrid, function(a) a.world.inCombat = true end)
  assert(a.G.ActionButton1:GetAttribute("showgrid") == 0, "grid changed in combat")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(a.G.ActionButton1:GetAttribute("showgrid") == 1, "grid not applied after combat")
  assert(a.ns:SetProfile("B"))
  a.ns.ActionBars.db.enabled = false
  a.ns.UF:OnProfileChanged()
  assert(a.G.ActionButton1:GetAttribute("showgrid") == 0, "grid share kept with the module off")
  assert(not a.G.ActionButton1:IsShown(), "empty slot left shown with the module off")
end

-- BetterBlizzFrames options (package E) ------------------------------------------------------

function T.range_desaturate_style(load)
  local a = bootButtons(load, actionState(true, false, 0))
  a.ns.UF:Set("buttons", "rangeStyle", "desaturate", "look")
  a.G.ActionButton_UpdateUsable(a.G.ActionButton1)
  assert(a.G.ActionButton1Icon.desaturated, "not grey out of range")
  a.G.IsActionInRange = function() return 1 end
  a.G.ActionButton_UpdateUsable(a.G.ActionButton1)
  assert(not a.G.ActionButton1Icon.desaturated, "stays grey back in range")
end

function T.range_overlay_style(load)
  local a = bootButtons(load, actionState(true, false, 0))
  a.ns.UF:Set("buttons", "rangeStyle", "overlay", "look")
  a.G.ActionButton_UpdateUsable(a.G.ActionButton1)
  local overlay = a.ns.Buttons.overlays[a.G.ActionButton1]
  assert(overlay and overlay:IsShown(), "no red overlay out of range")
  assert(iconColor(a, "ActionButton1") == 1, "icon tinted under the overlay")
  a.ns.UF:Set("buttons", "tint", false, "look")
  assert(not overlay:IsShown(), "overlay left with range colour off")
end

function T.icon_zoom(load)
  local a = bootButtons(load)
  a.ns.UF:Set("buttons", "zoom", true, "look")
  assert(select(1, a.G.ActionButton1Icon:GetTexCoord()) > 0.05, "icon not zoomed")
  a.ns.UF:Set("buttons", "zoom", false, "look")
  assert(select(1, a.G.ActionButton1Icon:GetTexCoord()) == 0.05, "zoom not undone")
end

function T.equipped_overlay_hides(load)
  local a = bootButtons(load)
  a.ns.UF:Set("buttons", "hideEquipped", true, "look")
  assert(a.G.ActionButton1Border:GetAlpha() == 0, "equipped border shown")
  a.ns.UF:Set("buttons", "hideEquipped", false, "look")
  assert(a.G.ActionButton1Border:GetAlpha() == 1, "equipped border not back")
end

function T.cooldown_colour_thresholds(load)
  local a = bootButtons(load)
  local fmt = a.ns.CooldownText.Format
  local s, r, g = fmt(8, 10, true)
  assert(s == "8.0" and r == 1 and g == 0, "under the low threshold not red tenths: " .. s)
  s = fmt(4.3, 5, false)
  assert(s == "5", "tenths shown with tenths off: " .. s)
  a.ns.UF:Set("buttons", "cooldown.low", 10, "look")
  a.world.time = 100
  a.G.ActionButton3Cooldown:SetCooldown(100, 8)
  assert(cdText(a, "ActionButton3"):GetText() == "8.0", "low threshold setting ignored")
end

local function hideBar(a, key)
  a.ns.UF:Set(key, "options.hideBar", true, "look")
end

function T.pet_and_stance_bars_hide(load)
  local a = bootButtons(load)
  hideBar(a, "petbar")
  hideBar(a, "stancebar")
  assert(not a.G.PetActionButton1:GetParent():IsShown(), "pet bar still visible")
  assert(not a.G.StanceButton3:GetParent():IsShown(), "stance bar still visible")
  a.ns.UF:Set("petbar", "options.hideBar", false, "look")
  assert(a.G.PetActionButton1:GetParent() == a.G.PetActionBarFrame, "pet buttons not handed back")
end

function T.bar_hide_waits_for_combat(load)
  local a = bootButtons(load)
  a.world.inCombat = true
  hideBar(a, "stancebar")
  assert(a.G.StanceButton1:GetParent() == a.G.StanceBarFrame, "secure buttons moved in combat")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(a.G.StanceButton1:GetParent() ~= a.G.StanceBarFrame, "hide not applied after combat")
end

function T.hidden_bar_leaves_the_stack(load)
  local a = bootButtons(load)
  hideBar(a, "stancebar")
  local p = { a.G.PetActionButton1:GetPoint(1) }
  assert(p[2] ~= a.G.StanceButton1, "pet bar still stacked on the hidden stance bar")
end

return T
