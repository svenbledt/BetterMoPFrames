local T = {}

local function skin()
  return {
    key = "player", frame = "PlayerFrame", label = "Player",
    defaults = { scale = 1, point = { "TOPLEFT", "UIParent", "TOPLEFT", 20, -20 }, options = { fadeOutOfCombat = false } },
  }
end

local function boot(load)
  local a = load({ skins = false })
  a.world:MakeFrame("PlayerFrame", true):SetMovable(true)
  a.ns.Settings:RegisterMovable(skin(), "screen", "Player")
  a.ns.Settings:Register("player", {
    { key = "options.fadeOutOfCombat", kind = "check", label = "Fade", group = "visibility", scope = "look" },
  })
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

local function rowFor(rows, key)
  for _, r in ipairs(rows) do
    if r.entry.key == key then return r end
  end
end

function T.row_shows_current_value(load)
  local a = boot(load)
  a.ns.UF:Set("player", "scale", 1.3)
  local rows = a.ns.Rows.Build(a.G.UIParent, "player")
  assert(#rows == 2, "rows " .. #rows)
  assert(rowFor(rows, "scale"):GetValue() == 1.3)
  assert(rowFor(rows, "options.fadeOutOfCombat"):GetChecked() == false)
end

function T.rows_filter_by_group(load)
  local a = boot(load)
  local rows = a.ns.Rows.Build(a.G.UIParent, "player", { visibility = true })
  assert(#rows == 1 and rows[1].entry.key == "options.fadeOutOfCombat")
end

function T.row_change_sets_override(load)
  local a = boot(load)
  local rows = a.ns.Rows.Build(a.G.UIParent, "player")
  local scale = rowFor(rows, "scale")
  scale.slider.scripts.OnValueChanged(scale.slider, 1.5)
  assert(a.ns.UF:Get("player", "scale") == 1.5, "override not set")
  assert(a.G.PlayerFrame:GetScale() == 1.5, "not applied")
end

function T.two_rows_same_key_stay_in_sync(load)
  local a = boot(load)
  local window = a.ns.Rows.Build(a.G.UIParent, "player")
  local panel = a.ns.Rows.Build(a.G.UIParent, "player")
  local check = rowFor(window, "options.fadeOutOfCombat")
  check.box:Click()
  assert(rowFor(panel, "options.fadeOutOfCombat"):GetChecked() == true, "panel row not refreshed")
end

function T.rows_refresh_on_profile_switch(load)
  local a = boot(load)
  local rows = a.ns.Rows.Build(a.G.UIParent, "player")
  a.ns.UF:Set("player", "scale", 1.8)
  assert(a.ns:SetProfile("Other"))
  assert(rowFor(rows, "scale"):GetValue() == 1, "row kept the old profile's value")
end

local function bootFull(load, class)
  local a = load()
  a.G.UnitClass = function() return "x", class or "PALADIN" end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

local function labels(win)
  local out = {}
  for _, b in ipairs(win.list.buttons) do out[b:GetText()] = b end
  return out
end

function T.slash_toggles_window(load)
  local a = bootFull(load)
  assert(a.G.SLASH_BETTERMOPFRAMES1 == "/bmf")
  a.G.SlashCmdList.BETTERMOPFRAMES("")
  assert(a.G.BetterMoPFramesOptions and a.G.BetterMoPFramesOptions:IsShown(), "window not shown")
  a.G.SlashCmdList.BETTERMOPFRAMES("")
  assert(not a.G.BetterMoPFramesOptions:IsShown(), "window not toggled off")
end

function T.slash_edit_calls_editor(load)
  local a = bootFull(load)
  local called = false
  a.ns.Editor = { Toggle = function() called = true end }
  a.G.SlashCmdList.BETTERMOPFRAMES("edit")
  assert(called, "editor not toggled")
end

function T.category_list_shows_every_frame(load)
  local a = bootFull(load, "PALADIN")
  a.ns.Options:Toggle()
  local win = a.G.BetterMoPFramesOptions
  local items = labels(win)
  for _, l in ipairs({ "General", "Profiles", "Player", "Target", "Focus", "Party", "Boss", "Arena", "Pet",
    "Holy power", "Player castbar", "Target castbar" }) do
    assert(items[l], "list misses " .. l)
  end
  assert(not items["Chi"], "other class's resource listed")
  a.ns.Options:Select("player")
  assert(#win.page.rows > 0, "no rows for the player frame")
  for _, row in ipairs(win.page.rows) do
    assert(row.entry.group ~= "castbar", "castbar row on a unit frame page")
  end
end

-- Owner 2026-12-23: frame pages grew past 30 options; each page splits into sub-tabs by section.
function T.frame_page_splits_into_tabs(load)
  local a = bootFull(load)
  a.ns.Options:Select("player")
  local page = a.G.BetterMoPFramesOptions.page
  local labels = {}
  for _, t in ipairs(page.tabs) do labels[#labels + 1] = t.label end
  assert(table.concat(labels, ",") == "Look,Text,Indicators,Visibility", table.concat(labels, ","))
  local seen = 0
  for _, t in ipairs(page.tabs) do seen = seen + #t.rows end
  assert(seen == #page.rows and seen > 0, "a row is in no tab or in two")
  page:SelectTab("text")
  for _, t in ipairs(page.tabs) do
    assert(t.holder:IsShown() == (t.key == "text"), "tab " .. t.key .. " shown wrongly")
  end
  for _, row in ipairs(page.tabsByKey.text.rows) do assert(row.entry.group == "text", "non-text row on Text") end
  a.ns.Options:Select("castbar")
  local cast = a.G.BetterMoPFramesOptions.page
  assert(#cast.tabs <= 1, "a short page got tabs")
end

-- Owner 2026-12-23: a search box finds any option by name and jumps to it.
function T.search_finds_an_option_and_jumps_to_it(load)
  local a = bootFull(load)
  a.ns.Options:Toggle()
  local win = a.G.BetterMoPFramesOptions
  win.search:SetText("flip portrait")
  win.search.scripts.OnTextChanged(win.search, true)
  local hit
  for _, r in ipairs(win.results) do
    if r:IsShown() and r.skinKey == "target" then hit = r end
  end
  assert(hit and hit.text:find("Target", 1, true) and hit.text:find("Flip portrait", 1, true), "target's option not found")
  hit.scripts.OnClick(hit)
  assert(win.page == win.pages.target, "did not open the target page")
  assert(win.page.current == "features", "did not open the option's tab")
  win.search:SetText("")
  win.search.scripts.OnTextChanged(win.search, true)
  for _, r in ipairs(win.results) do assert(not r:IsShown(), "results left after clearing") end
end

function T.interface_options_panel_registered(load)
  local a = bootFull(load)
  assert(#a.world.optionPanels == 1 and a.world.optionPanels[1].name == "BetterMoPFrames")
end

local function profilesTab(load)
  local a = bootFull(load)
  a.ns.Options:Select("profiles")
  return a, a.G.BetterMoPFramesOptions.profiles
end

function T.profile_select_switches(load)
  local a, P = profilesTab(load)
  a.ns:SetProfile("Raid")
  a.ns:SetProfile("Default")
  local offered = false
  for _, item in ipairs(P.profile.dropdown.builder()) do offered = offered or item.value == "Raid" end
  assert(offered, "Raid not offered")
  P.profile.dropdown:Choose("Raid")
  assert(a.ns:GetProfileName() == "Raid")
  assert(P.profile:GetValue() == "Raid")
end

function T.delete_asks_first(load)
  local a, P = profilesTab(load)
  a.ns:SetProfile("Old")
  a.ns:SetProfile("Default")
  local shown
  a.G.StaticPopup_Show = function(which, text, _, data) shown = { which = which, data = data } end
  P.deleteTarget:SetValue("Old")
  P.delete.scripts.OnClick(P.delete)
  assert(shown and shown.which == "BETTERMOPFRAMES_DELETE", "no confirmation")
  assert(a.ns.db.profiles.Old, "deleted before accept")
  a.G.StaticPopupDialogs.BETTERMOPFRAMES_DELETE.OnAccept(nil, shown.data)
  assert(not a.ns.db.profiles.Old, "accept did not delete")
end

function T.export_fills_box(load)
  local a, P = profilesTab(load)
  a.ns.UF:Set("player", "scale", 1.2)
  P.export.scripts.OnClick(P.export)
  assert(P.box:GetText():sub(1, 6) == "!BMF1!", tostring(P.box:GetText()))
end

function T.import_bad_string_shows_error(load)
  local a, P = profilesTab(load)
  P.box:SetText("garbage")
  P.importName:SetText("New")
  P.import.scripts.OnClick(P.import)
  assert(P.status:GetText() and P.status:GetText() ~= "", "no error shown")
  assert(not a.ns.db.profiles.New)
end

function T.profile_change_in_combat_shows_reason(load)
  local a, P = profilesTab(load)
  a.ns:SetProfile("Raid")
  a.ns:SetProfile("Default")
  a.world.inCombat = true
  P.onProfile("Raid")
  assert(a.ns:GetProfileName() == "Default")
  assert(P.status:GetText() == "in combat", tostring(P.status:GetText()))
  assert(P.profile:GetValue() == "Default", "select kept the refused choice")
end

-- Owner screenshot 2026-12-21: list ran past the window; the action bar switch never drew.

function T.category_list_scrolls(load)
  local a = bootFull(load)
  a.ns.Options:Toggle()
  local list = a.ns.Options.window.tabs[2].list
  local child = list.GetScrollChild and list:GetScrollChild()
  assert(child, "category list is not a scroll frame")
  assert(list.buttons[1]:GetParent() == child, "rows not inside the scrolling child")
  assert(child:GetHeight() > 0, "scroll child has no height to scroll")
end

function T.general_action_bar_switch_has_width(load)
  local a = bootFull(load)
  a.ns.Options:Toggle()
  local check = a.ns.Options.window.pages.general.actionBars
  assert(check and check:GetNumPoints() >= 2, "switch row has no width, so it never draws")
end

function T.category_scroll_bar_has_its_own_gutter(load)
  local a = bootFull(load)
  a.ns.Options:Toggle()
  local list = a.ns.Options.window.tabs[2].list
  local room = list.contentWidth
  assert(room and room <= 197 - 19, "no gutter left for the scroll bar")
  for _, h in ipairs(list.headerFrames) do
    assert(h.Background:GetWidth() <= room, "header banner runs under the scroll bar")
  end
  for _, b in ipairs(list.buttons) do
    assert(7 + b:GetWidth() <= room, "row runs under the scroll bar")
  end
end

-- Owner 2026-12-22: one long list "gets stacked"; sections sit under tabs.
function T.sections_sit_under_tabs(load)
  local a = bootFull(load)
  a.ns.Options:Toggle()
  local win = a.G.BetterMoPFramesOptions
  local names = {}
  for _, tab in ipairs(win.tabs) do names[#names + 1] = tab.Text:GetText() end
  local want = { "General", "Unit frames", "Action bars", "Interface", "Nameplates" }
  for i, label in ipairs(want) do assert(names[i] == label, "tab " .. i .. " is " .. tostring(names[i])) end
  a.ns.Options:Select("minimap")
  local shown = 0
  for _, tab in ipairs(win.tabs) do
    if tab.holder:IsShown() then shown = shown + 1 end
    assert(tab:IsSelected() == (tab.Text:GetText() == "Interface"), "wrong tab selected")
  end
  assert(shown == 1 and win.tabs[4].holder:IsShown(), "minimap page not under the Interface tab")
  a.ns.Options:Select("player")
  assert(win.tabs[2].holder:IsShown() and not win.tabs[4].holder:IsShown(), "tab did not follow the page")
end

-- A module without settings (gear comparison) keeps its General-page switch but gets no empty header.
function T.no_header_for_modules_without_pages(load)
  local a = bootFull(load)
  a.ns.Options:Toggle()
  for _, tab in ipairs(a.G.BetterMoPFramesOptions.tabs) do
    for _, h in ipairs(tab.list.headerFrames) do
      local text = h.Label:GetText()
      assert(text ~= "Gear comparison" and text ~= "Item counts", "empty section header: " .. tostring(text))
    end
  end
end

-- Owner 2026-12-22: BetterBlizzFrames' options sit on their own Extras tab, apart from the DragonUI/DFUI ones.
local function rowKeys(page)
  local out = {}
  for _, r in ipairs(page.rows) do out[r.entry.key] = true end
  return out
end

function T.bbf_options_sit_on_the_extras_tab(load)
  local a = bootFull(load)
  a.ns.Options:Toggle()
  local win = a.G.BetterMoPFramesOptions
  local last = win.tabs[#win.tabs]
  assert(last.Text:GetText() == "Extras", "last tab is " .. tostring(last.Text:GetText()))
  a.ns.Options:Select("player")
  local normal = rowKeys(win.page)
  assert(normal.scale and not normal["options.healerIndicator"], "BBF option on the normal player page")
  a.ns.Options:Select("extras:player")
  assert(last.holder:IsShown(), "extras page not under the Extras tab")
  local extra = rowKeys(win.page)
  assert(extra["options.healerIndicator"] and not extra.scale, "extras page holds the wrong options")
  local items = {}
  for _, b in ipairs(last.list.buttons) do items[b.key] = true end
  assert(items["extras:auras"] and not items["extras:mirror"], "extras list wrong")
  for _, tab in ipairs(win.tabs) do
    if tab ~= last then
      for _, b in ipairs(tab.list.buttons) do
        assert(b.key ~= "auras" and b.key ~= "queueTimer", "whole-BBF page " .. b.key .. " left on " .. tab.Text:GetText())
      end
    end
  end
  for _, h in ipairs(win.tabs[4].list.headerFrames) do
    assert(h.Label:GetText() ~= "Extras", "Interface tab still has an Extras header")
  end
end

function T.search_opens_the_extras_page(load)
  local a = bootFull(load)
  a.ns.Options:Toggle()
  local win = a.G.BetterMoPFramesOptions
  win.search:SetText("healer icon")
  win.search.scripts.OnTextChanged(win.search, true)
  local hit
  for _, r in ipairs(win.results) do
    if r:IsShown() and r.skinKey == "player" then hit = r end
  end
  assert(hit and hit.text:find("Extras", 1, true), "result does not say Extras: " .. tostring(hit and hit.text))
  hit.scripts.OnClick(hit)
  assert(win.page == win.pages["extras:player"], "did not open the player's extras page")
end

function T.extras_list_names_only_registered_options(load)
  local a = bootFull(load)
  for skin, keys in pairs(a.ns.Extras.KEYS) do
    local have = {}
    for _, e in ipairs(a.ns.Settings:For(skin)) do have[e.key] = true end
    for _, k in ipairs(keys) do assert(have[k], "stale extras entry " .. skin .. " " .. k) end
  end
end

-- 5.4.8's SearchBoxTemplate writes SEARCH into the box as its placeholder; that is no query.
function T.search_placeholder_is_not_a_query(load)
  local a = bootFull(load)
  a.ns.Options:Toggle()
  local win = a.G.BetterMoPFramesOptions
  a.ns.Options:Select("general")
  win.search:SetText(a.G.SEARCH)
  win.search.scripts.OnTextChanged(win.search, false)
  assert(win.page == win.pages.general, "the placeholder ran a search")
end

return T
