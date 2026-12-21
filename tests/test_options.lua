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

return T
