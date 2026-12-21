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
  check.box.scripts.OnClick(check.box)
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

local function labels(list)
  local out = {}
  for _, b in ipairs(list.buttons) do out[b.text:GetText()] = true end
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

function T.unit_frames_tab_lists_every_skin(load)
  local a = bootFull(load, "PALADIN")
  a.ns.Options:Toggle()
  local win = a.G.BetterMoPFramesOptions
  local units, casts = labels(win.lists.units), labels(win.lists.castbars)
  for _, l in ipairs({ "Player", "Target", "Focus", "Party", "Boss", "Arena", "Pet", "Holy power" }) do
    assert(units[l], "unit list misses " .. l)
  end
  assert(not units["Chi"], "other class's resource listed")
  assert(not units["Player castbar"] and casts["Player castbar"] and casts["Target castbar"], "castbars misfiled")
  win.lists.units.buttons[1].scripts.OnClick(win.lists.units.buttons[1])
  assert(#win.lists.units.rows > 0, "no rows for the selected frame")
end

function T.interface_options_panel_registered(load)
  local a = bootFull(load)
  assert(#a.world.optionPanels == 1 and a.world.optionPanels[1].name == "BetterMoPFrames")
end

local function profilesTab(load)
  local a = bootFull(load)
  a.ns.Options:Toggle()
  return a, a.G.BetterMoPFramesOptions.profiles
end

function T.profile_select_switches(load)
  local a, P = profilesTab(load)
  a.ns:SetProfile("Raid")
  a.ns:SetProfile("Default")
  P.profile.button.scripts.OnClick(P.profile.button)
  local chosen
  for _, c in ipairs(P.profile.choices) do if c.value == "Raid" then chosen = c end end
  assert(chosen, "Raid not offered")
  P.profile:SetValue("Raid")
  P.onProfile("Raid")
  assert(a.ns:GetProfileName() == "Raid")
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

return T
