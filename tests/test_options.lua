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

return T
