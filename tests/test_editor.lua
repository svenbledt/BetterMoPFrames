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

-- Boxes and dragging ---------------------------------------------------------------

local function sized(frame, l, b, w, h)
  frame.rect = { l, b, w, h }
  frame.width, frame.height = w, h
  return frame
end

local function bootBoxes(load)
  local a = load({ skins = false })
  sized(a.G.UIParent, 0, 0, 1920, 1080)
  local player = sized(a.world:MakeFrame("PlayerFrame", true), 100, 900, 232, 100)
  player:SetMovable(true)
  local p1 = sized(a.world:MakeFrame("PartyMemberFrame1", true), 20, 600, 120, 53)
  local p2 = sized(a.world:MakeFrame("PartyMemberFrame2", true), 20, 537, 120, 53)
  local target = sized(a.world:MakeFrame("TargetFrame", true), 500, 900, 232, 100)
  local bar = sized(a.world:MakeFrame("TargetFrameSpellBar"), 520, 860, 150, 10)
  local S = a.ns.Settings
  S:RegisterMovable({ key = "player", frame = "PlayerFrame",
    defaults = { point = { "TOPLEFT", "UIParent", "TOPLEFT", 100, -80 } } }, "screen", "Player")
  S:RegisterMovable({ key = "party", instances = { pattern = "PartyMemberFrame%d", count = 2 },
    defaults = { point = { "TOPLEFT", "PartyMemberFrame$prev", "BOTTOMLEFT", 0, -10 } } }, "group", "Party")
  S:RegisterMovable({ key = "targetcastbar", frame = "TargetFrameSpellBar",
    defaults = { point = { "TOPLEFT", "TargetFrame", "BOTTOMLEFT", 25, -10 } } }, "attached", "Target castbar")
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  a.ns.Editor:Open()
  return a, { player = player, p1 = p1, target = target, bar = bar }
end

-- Moves a box by dx, dy the way a mouse drag does, then releases it.
local function drag(a, key, dx, dy)
  local box = a.ns.Editor.boxes[key]
  assert(box, "no box for " .. key)
  box.scripts.OnDragStart(box)
  local r = box.rect or { box:GetLeft(), box:GetBottom(), box:GetWidth(), box:GetHeight() }
  box.rect = { r[1] + dx, r[2] + dy, r[3], r[4] }
  box.scripts.OnDragStop(box)
  return box
end

function T.point_for_corners_and_center(load)
  local a = load({ skins = false })
  local P = a.ns.Editor.PointFor
  local function eq(got, want)
    for i = 1, 5 do assert(got[i] == want[i], ("[%d] %s ~= %s"):format(i, tostring(got[i]), tostring(want[i]))) end
  end
  eq(P(910, 515, 100, 50, 1920, 1080), { "CENTER", "UIParent", "CENTER", 0, 0 })
  eq(P(10, 1020, 100, 50, 1920, 1080), { "TOPLEFT", "UIParent", "TOPLEFT", 10, -10 })
  eq(P(1810, 1020, 100, 50, 1920, 1080), { "TOPRIGHT", "UIParent", "TOPRIGHT", -10, -10 })
  eq(P(10, 10, 100, 50, 1920, 1080), { "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", 10, 10 })
  eq(P(1810, 10, 100, 50, 1920, 1080), { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -10, 10 })
  eq(P(910, 1020, 100, 50, 1920, 1080), { "TOP", "UIParent", "TOP", 0, -10 })
  eq(P(910, 10, 100, 50, 1920, 1080), { "BOTTOM", "UIParent", "BOTTOM", 0, 10 })
  eq(P(10, 515, 100, 50, 1920, 1080), { "LEFT", "UIParent", "LEFT", 10, 0 })
  eq(P(1810, 515.4, 100, 50, 1920, 1080), { "RIGHT", "UIParent", "RIGHT", -10, 0 })
end

function T.boxes_cover_movable_frames(load)
  local a = bootBoxes(load)
  for _, key in ipairs({ "player", "party", "targetcastbar" }) do
    local box = a.ns.Editor.boxes[key]
    assert(box and box:IsShown(), "no box for " .. key)
    assert(box:GetFrameStrata() == "FULLSCREEN_DIALOG")
    assert(not box:GetParent():IsProtected(), "box parented to a protected frame")
  end
  assert(a.ns.Editor.boxes.player.label:GetText() == "Player")
end

function T.drag_screen_frame_writes_point(load)
  local a = bootBoxes(load)
  drag(a, "player", 50, -20)
  local p = a.ns.UF:Get("player", "point")
  assert(p[1] == "TOPLEFT" and p[2] == "UIParent" and p[4] == 150 and p[5] == -100,
    ("got %s %s %s"):format(tostring(p[1]), tostring(p[4]), tostring(p[5])))
end

function T.drag_group_writes_group_point(load)
  local a = bootBoxes(load)
  drag(a, "party", 30, 0)
  local g = a.ns.UF:Get("party", "groupPoint")
  assert(g and g[1] == "LEFT" and g[4] == 50, "group point " .. tostring(g and g[1]) .. " " .. tostring(g and g[4]))
  assert(a.ns.UF:Get("party", "point")[2] == "PartyMemberFrame$prev", "member chain changed")
end

function T.drag_attached_keeps_anchor(load)
  local a = bootBoxes(load)
  drag(a, "targetcastbar", 5, -3)
  local p = a.ns.UF:Get("targetcastbar", "point")
  assert(p[1] == "TOPLEFT" and p[2] == "TargetFrame" and p[3] == "BOTTOMLEFT")
  assert(p[4] == 30 and p[5] == -13, ("offset %s,%s"):format(tostring(p[4]), tostring(p[5])))
end

function T.shift_snaps_to_grid(load)
  local a = bootBoxes(load)
  a.world.shift = true
  drag(a, "player", 37, -5)
  local p = a.ns.UF:Get("player", "point")
  assert(p[4] % 32 == 0, "x not on the grid: " .. tostring(p[4]))
  assert((1080 + p[5] - 540) % 32 == 0, "y not on the grid: " .. tostring(p[5]))
end

function T.arrow_nudges_one_pixel(load)
  local a = bootBoxes(load)
  local box = a.ns.Editor.boxes.player
  box.scripts.OnMouseDown(box, "LeftButton")
  assert(a.ns.Editor.selected == box, "click did not select")
  local passed
  box.SetPropagateKeyboardInput = function(_, on) passed = on end
  box.scripts.OnKeyDown(box, "RIGHT")
  assert(passed == false, "arrow key leaked to the game")
  local p = a.ns.UF:Get("player", "point")
  assert(p[4] == 101 and p[5] == -80, ("nudge gave %s,%s"):format(tostring(p[4]), tostring(p[5])))
  box.scripts.OnKeyDown(box, "W")
  assert(passed == true, "other keys must pass through")
end

function T.clicking_empty_space_deselects(load)
  local a = bootBoxes(load)
  local box = a.ns.Editor.boxes.player
  box.scripts.OnMouseDown(box, "LeftButton")
  local screen = a.ns.Editor.screen
  screen.scripts.OnMouseDown(screen, "LeftButton")
  assert(a.ns.Editor.selected == nil)
end

function T.editor_follows_profile_switch(load)
  local a = bootBoxes(load)
  drag(a, "player", 50, -20)
  assert(a.ns:SetProfile("Other"))
  local box = a.ns.Editor.boxes.player
  local p, rel = box:GetPoint()
  assert(rel == a.G.PlayerFrame, "box not re-attached to its frame after the switch")
  assert(a.ns.UF:Get("player", "point")[4] == 100, "new profile carries the dragged point")
end

-- Per-frame panel ------------------------------------------------------------------

local function selectBox(a, key)
  local box = a.ns.Editor.boxes[key]
  box.scripts.OnMouseDown(box, "LeftButton")
  return a.ns.Editor.panel
end

function T.panel_shows_rows_for_selected(load)
  local a = bootBoxes(load)
  local panel = selectBox(a, "player")
  assert(panel and panel:IsShown(), "no panel for the selected box")
  assert(panel.TitleText:GetText() == "Player", tostring(panel.TitleText:GetText()))
  local keys = {}
  for _, row in ipairs(panel.rows) do keys[row.entry.key] = true end
  assert(keys.scale, "scale row missing")
  assert(panel.x:GetText() == "100" and panel.y:GetText() == "-80",
    ("x/y show %s,%s"):format(tostring(panel.x:GetText()), tostring(panel.y:GetText())))
  a.ns.Editor.screen.scripts.OnMouseDown(a.ns.Editor.screen, "LeftButton")
  assert(not panel:IsShown(), "panel stays after deselect")
end

function T.typed_x_moves_frame(load)
  local a, f = bootBoxes(load)
  local panel = selectBox(a, "player")
  panel.x:SetText("300")
  panel.x:GetScript("OnEnterPressed")(panel.x)
  local p = a.ns.UF:Get("player", "point")
  assert(p[4] == 300 and p[5] == -80, ("point %s,%s"):format(tostring(p[4]), tostring(p[5])))
  local _, _, _, x = f.player:GetPoint()
  assert(x == 300, "frame not moved")
end

function T.typed_garbage_is_ignored(load)
  local a = bootBoxes(load)
  local panel = selectBox(a, "player")
  panel.x:SetText("abc")
  panel.x:GetScript("OnEnterPressed")(panel.x)
  assert(a.ns.UF:Get("player", "point")[4] == 100, "non-number moved the frame")
  assert(panel.x:GetText() == "100", "box not restored")
end

function T.reset_disabled_when_unchanged(load)
  local a = bootBoxes(load)
  local panel = selectBox(a, "player")
  assert(not panel.reset:IsEnabled(), "reset enabled with nothing to reset")
end

function T.reset_enabled_after_drag(load)
  local a = bootBoxes(load)
  local panel = selectBox(a, "player")
  drag(a, "player", 50, -20)
  assert(panel.reset:IsEnabled(), "reset still disabled after a drag")
  assert(panel.x:GetText() == "150", "x not updated after drag")
  panel.reset.scripts.OnClick(panel.reset)
  assert(a.ns.UF:Get("player", "point")[4] == 100 and not panel.reset:IsEnabled())
end

function T.panel_never_covers_the_manager(load)
  local a = bootBoxes(load)
  local panel = selectBox(a, "player")
  local _, _, _, _, y = panel:GetPoint()
  assert(y <= -300, "panel top above the manager's bottom: " .. tostring(y))
end

function T.attached_box_names_show_on_hover(load)
  local a = bootBoxes(load)
  local bar, player = a.ns.Editor.boxes.targetcastbar, a.ns.Editor.boxes.player
  assert(player.label:IsShown(), "screen box label hidden")
  assert(not bar.label:IsShown(), "attached label covers its parent's")
  assert(bar:GetFrameLevel() > player:GetFrameLevel(), "attached box under its parent's")
  bar.scripts.OnEnter(bar)
  assert(bar.label:IsShown())
  bar.scripts.OnLeave(bar)
  assert(not bar.label:IsShown())
  bar.scripts.OnMouseDown(bar, "LeftButton")
  bar.scripts.OnLeave(bar)
  assert(bar.label:IsShown(), "selected box lost its label")
end

function T.box_art_comes_from_media(load)
  local a = bootBoxes(load)
  local box = a.ns.Editor.boxes.player
  local corner = box.NineSlice.TopRightCorner
  assert(corner:GetTexture():find("BetterMoPFrames\\Media\\Editmode\\", 1, true), corner:GetTexture())
  assert(#{ corner:GetTexCoord() } == 8, "corner not rotated")
end

-- Previews --------------------------------------------------------------------------

local function unitFrame(a, name, nameText)
  local f = a.world:MakeFrame(name, true)
  f:Hide()
  a.world:MakeFrame(name .. "HealthBar")
  a.world:MakeFrame(name .. "ManaBar")
  if nameText then a.world:MakeFontString(name .. nameText) end
  return f
end

local function bootPreviews(load, units)
  local a = load({ skins = false })
  for i = 1, 4 do
    unitFrame(a, "PartyMemberFrame" .. i, "Name")
    unitFrame(a, "PartyMemberFrame" .. i .. "PetFrame")
    unitFrame(a, "Boss" .. i .. "TargetFrame", "TextureFrameName")
  end
  for i = 1, 3 do unitFrame(a, "ArenaEnemyFrame" .. i, "Name") end
  a.G.UnitExists = function(unit) return units and units[unit] or false end
  a.G.PartyMemberFrame_UpdateMember = function(frame) frame:Hide() end
  a.G.PartyMemberFrame_UpdatePet = function() end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

function T.previews_show_without_group(load)
  local a = bootPreviews(load)
  a.ns.Editor:Open()
  for _, name in ipairs({ "PartyMemberFrame1", "PartyMemberFrame4", "PartyMemberFrame2PetFrame",
    "Boss1TargetFrame", "Boss4TargetFrame", "ArenaEnemyFrame3" }) do
    assert(a.G[name]:IsShown(), name .. " not previewed")
  end
  assert(a.G.PartyMemberFrame1Name:GetText() == "Party 1")
  assert(a.G.Boss2TargetFrameTextureFrameName:GetText() == "Boss 2")
  assert(a.G.ArenaEnemyFrame3Name:GetText() == "Arena 3")
  local bar = a.G.PartyMemberFrame1HealthBar
  local _, max = bar:GetMinMaxValues()
  assert(bar:GetValue() == max, "health bar not full")
end

-- Blizzard_ArenaUI loads on demand, so outside an arena its frames do not exist until the editor asks.
function T.previews_load_the_arena_ui(load)
  local a = bootPreviews(load)
  for i = 1, 3 do a.G["ArenaEnemyFrame" .. i] = nil end
  a.G.LoadAddOn = function(name)
    if name == "Blizzard_ArenaUI" then
      for i = 1, 3 do a.world:MakeFrame("ArenaEnemyFrame" .. i):Hide() end
    end
  end
  a.ns.Editor:Open()
  assert(a.G.ArenaEnemyFrame1 and a.G.ArenaEnemyFrame1:IsShown(), "no arena preview without Blizzard_ArenaUI")
end

function T.previews_hidden_on_close(load)
  local a = bootPreviews(load)
  a.ns.Editor:Open()
  a.ns.Editor:Close()
  for _, name in ipairs({ "PartyMemberFrame1", "PartyMemberFrame1PetFrame", "Boss1TargetFrame", "ArenaEnemyFrame1" }) do
    assert(not a.G[name]:IsShown(), name .. " left visible")
  end
end

function T.previews_never_touch_frames_with_units(load)
  local a = bootPreviews(load, { party2 = true, boss1 = true })
  a.G.PartyMemberFrame2:Show()
  a.G.PartyMemberFrame2Name:SetText("Realguy")
  a.ns.Editor:Open()
  a.ns.Editor:Close()
  assert(a.G.PartyMemberFrame2:IsShown(), "real party frame hidden on close")
  assert(a.G.PartyMemberFrame2Name:GetText() == "Realguy", "real name overwritten")
  assert(not a.G.Boss1TargetFrame:IsShown(), "boss with a unit was shown by the preview")
end

function T.previews_survive_blizzard_update(load)
  local a = bootPreviews(load)
  a.ns.Editor:Open()
  a.G.PartyMemberFrame_UpdateMember(a.G.PartyMemberFrame1)
  assert(a.G.PartyMemberFrame1:IsShown(), "Blizzard's update hid the preview")
  a.ns.Editor:Close()
  a.G.PartyMemberFrame_UpdateMember(a.G.PartyMemberFrame1)
  assert(not a.G.PartyMemberFrame1:IsShown(), "preview came back after close")
end

function T.profile_switch_refreshes_panel_and_grid(load)
  local a = bootBoxes(load)
  drag(a, "player", 50, -20)
  local panel = selectBox(a, "player")
  a.ns.Editor:SetGrid(false)
  assert(a.ns:SetProfile("Other"))
  assert(panel.x:GetText() == "100", "panel X shows the old profile: " .. tostring(panel.x:GetText()))
  assert(not panel.reset:IsEnabled(), "reset enabled for an unchanged profile")
  assert(a.ns.Editor.grid:IsShown(), "grid follows the old profile's setting")
  assert(a.ns.Editor.manager.gridCheck:GetChecked(), "grid box shows the old profile")
end

function T.preview_close_spares_frames_that_got_a_unit(load)
  local units = {}
  local a = bootPreviews(load, units)
  a.world:MakeFrame("ArenaEnemyFrames"):Hide()
  a.ns.Editor:Open()
  units.arena1 = true
  a.G.ArenaEnemyFrames:Show()
  a.ns.Editor:Close()
  assert(a.G.ArenaEnemyFrame1:IsShown(), "real arena frame hidden on close")
  assert(a.G.ArenaEnemyFrames:IsShown(), "arena container hidden while it has a unit")
  assert(not a.G.ArenaEnemyFrame2:IsShown(), "empty preview left shown")
end

function T.pet_and_stance_previewed(load)
  local a = bootPreviews(load)
  local pet, stance = a.world:MakeFrame("PetActionBarFrame"), a.world:MakeFrame("StanceBarFrame")
  pet:Hide()
  stance:Hide()
  a.G.GetNumShapeshiftForms = function() return 0 end
  a.ns.Editor:Open()
  assert(pet:IsShown() and stance:IsShown(), "pet/stance bars not previewed")
  a.ns.Editor:Close()
  assert(not pet:IsShown() and not stance:IsShown(), "pet/stance previews left shown")
end

return T
