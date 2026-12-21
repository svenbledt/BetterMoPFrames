local T = {}

local function boot(load)
  local a = load({ skins = false })
  local player = a.world:MakeFrame("PlayerFrame", true)
  player:SetMovable(true)
  a.ns.Settings:RegisterMovable({
    key = "player", frame = "PlayerFrame",
    defaults = { scale = 1, point = { "TOPLEFT", "UIParent", "TOPLEFT", 20, -20 }, options = { fadeOutOfCombat = false } },
  }, "screen", "Player")
  a.ns.Settings:Register("player", {
    { key = "options.fadeOutOfCombat", kind = "check", label = "Fade", group = "visibility", scope = "look" },
  })
  a.printed = {}
  a.G.print = function(msg) a.printed[#a.printed + 1] = msg end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a, player
end

function T.open_refused_in_combat(load)
  local a = boot(load)
  a.world.inCombat = true
  assert(a.ns.Editor:Open() == false, "opened in combat")
  assert(not a.ns.Editor:IsOpen())
  assert(a.printed[1] == "BetterMoPFrames: editor mode is not available in combat.", tostring(a.printed[1]))
end

function T.open_close_toggle(load)
  local a = boot(load)
  a.ns.Editor:Toggle()
  assert(a.ns.Editor:IsOpen() and a.G.BetterMoPFramesEditor:IsShown())
  a.ns.Editor:Toggle()
  assert(not a.ns.Editor:IsOpen() and not a.G.BetterMoPFramesEditor:IsShown())
end

function T.closing_the_manager_leaves_editor_mode(load)
  local a = boot(load)
  a.ns.Editor:Open()
  a.G.BetterMoPFramesEditor:Hide()
  local onHide = a.G.BetterMoPFramesEditor.scripts.OnHide
  if onHide then onHide(a.G.BetterMoPFramesEditor) end
  assert(not a.ns.Editor:IsOpen(), "editor still open after its window closed")
end

function T.combat_during_drag_closes_and_defers(load)
  local a, player = boot(load)
  a.ns.Editor:Open()
  local box = { skinKey = "player", CurrentPoint = function() return { "CENTER", "UIParent", "CENTER", 0, 100 } end }
  a.ns.Editor:StartDrag(box)
  assert(a.ns.Editor.dragging == box)
  a.world.inCombat = true
  a.world:Fire("PLAYER_REGEN_DISABLED")
  assert(not a.ns.Editor:IsOpen(), "editor still open in combat")
  assert(a.ns.Editor.dragging == nil)
  local saved = a.ns.UF:Get("player", "point")
  assert(saved[1] == "CENTER" and saved[5] == 100, "drag position not saved")
  assert(a.ns.Secure:Pending() == 1, "placement not deferred")
  assert(a.printed[#a.printed] == "BetterMoPFrames: editor mode closed for combat.")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  local p, rel, _, _, y = player:GetPoint()
  assert(p == "CENTER" and rel == a.G.UIParent and y == 100, "frame not moved after combat")
end

function T.grid_follows_setting(load)
  local a = boot(load)
  a.ns.Editor:Open()
  assert(a.ns.Editor.grid:IsShown(), "grid hidden by default")
  a.ns.Editor:SetGrid(false)
  assert(not a.ns.Editor.grid:IsShown() and a.ns.Editor.db.grid == false)
end

function T.reset_all_asks_then_clears(load)
  local a, player = boot(load)
  a.ns.UF:Set("player", "point", { "CENTER", "UIParent", "CENTER", 0, 50 }, "place")
  a.ns.UF:Set("player", "options.fadeOutOfCombat", true, "look")
  local shown
  a.G.StaticPopup_Show = function(which) shown = which end
  a.ns.Editor:Open()
  local reset = a.ns.Editor.manager.reset
  reset.scripts.OnClick(reset)
  assert(shown == "BETTERMOPFRAMES_RESET_POSITIONS", "no confirmation")
  assert(a.ns.UF:Get("player", "point")[5] == 50, "reset before accept")
  a.G.StaticPopupDialogs.BETTERMOPFRAMES_RESET_POSITIONS.OnAccept()
  assert(a.ns.UF:Get("player", "point")[5] == -20, "position not reset")
  assert(a.ns.UF:Get("player", "options.fadeOutOfCombat") == true, "reset positions cleared other settings")
  local _, _, _, _, y = player:GetPoint()
  assert(y == -20, "frame not moved back")
end

return T
