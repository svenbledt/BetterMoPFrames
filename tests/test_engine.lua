local T = {}

local function engineOnly(load) return function() return load({ skins = false }) end end

local MEDIA = "Interface\\AddOns\\BetterMoPFrames\\Media\\"

local function playerSkin()
  return {
    key = "player",
    frame = "PlayerFrame",
    hooks = { "PlayerFrame_ToVehicleArt" },
    placeHooks = { "PlayerFrame_SetLocked", "PlayerFrame_ResetUserPlacedPosition" },
    hide = { "PlayerFrameTexture" },
    select = function(frame) return frame.state end,
    defaults = {
      scale = 1,
      point = { "TOPLEFT", "UIParent", "TOPLEFT", 20, -20 },
      pieces = {
        border = {
          layer = "ARTWORK", texture = "Unitframe\\Border", texcoord = { 0, 1, 0, 1 },
          size = { 200, 80 }, point = { "TOPLEFT", "$parent", "TOPLEFT", 0, 0 },
        },
      },
      bars = {
        PlayerFrameHealthBar = {
          texture = "Unitframe\\Health", size = { 120, 20 },
          point = { "TOPLEFT", "$parent", "TOPLEFT", 80, -30 },
        },
      },
      texts = {
        PlayerName = {
          font = { "Fonts\\FRIZQT__.TTF", 12, "OUTLINE" },
          point = { "BOTTOM", "PlayerFrameHealthBar", "TOP", 0, 2 },
        },
      },
      variants = { elite = { pieces = { border = { texture = "Unitframe\\BorderElite" } } } },
    },
  }
end

local function blizzardPlayer(a)
  a.world:MakeFrame("PlayerFrame", true):SetMovable(true)
  a.world:MakeTexture("PlayerFrameTexture")
  a.world:MakeFrame("PlayerFrameHealthBar")
  a.world:MakeFontString("PlayerName")
  for _, fn in ipairs({ "PlayerFrame_ToVehicleArt", "PlayerFrame_SetLocked", "PlayerFrame_ResetUserPlacedPosition" }) do
    a.G[fn] = function() end
  end
end

local function boot(load)
  local a = load()
  blizzardPlayer(a)
  a.ns.UF:RegisterSkin(playerSkin())
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a, a.G.PlayerFrame
end

local function border(frame) return frame.textures[1] end

function T.get_set_overrides(load)
  load = engineOnly(load)
  local a = boot(load)
  local UF = a.ns.UF
  assert(UF:Get("player", "scale") == 1)
  UF:Set("player", "scale", 1.2)
  assert(UF.db.overrides["player.scale"] == 1.2 and UF:Get("player", "scale") == 1.2)
  UF:Set("player", "scale", 1)
  assert(UF.db.overrides["player.scale"] == nil, "default value was stored")
  assert(UF:Get("player", "pieces.border.size")[1] == 200)
end

function T.bad_override_type_falls_back(load)
  load = engineOnly(load)
  local a = boot(load)
  a.ns.UF.db.overrides["player.scale"] = "big"
  assert(a.ns.UF:Get("player", "scale") == 1)
  a.ns.UF:Apply("player")
  assert(a.G.PlayerFrame:GetScale() == 1)
end

function T.apply_builds_pieces_once(load)
  load = engineOnly(load)
  local a, frame = boot(load)
  assert(#frame.textures == 1)
  local b = border(frame)
  assert(b:GetTexture() == MEDIA .. "Unitframe\\Border", tostring(b:GetTexture()))
  assert(b.texcoord[2] == 1 and b.width == 200 and b.height == 80)
  local _, rel = b:GetPoint()
  assert(rel == frame, "$parent not resolved to the skinned frame")
  assert(a.G.PlayerFrameTexture:GetAlpha() == 0, "stock art not hidden")
  assert(a.G.PlayerFrameHealthBar.statusBarTexture == MEDIA .. "Unitframe\\Health")
  local _, textRel = a.G.PlayerName:GetPoint()
  assert(textRel == a.G.PlayerFrameHealthBar and a.G.PlayerName.font[2] == 12)
  local p, prel, _, x, y = frame:GetPoint()
  assert(p == "TOPLEFT" and prel == a.G.UIParent and x == 20 and y == -20)
  assert(frame.movable == true and frame.userPlaced == false, "drag state broken")

  a.ns.UF:Apply("player")
  assert(#frame.textures == 1, "pieces rebuilt on re-apply")
end

function T.variant_pieces_override_base(load)
  load = engineOnly(load)
  local a, frame = boot(load)
  frame.state = "elite"
  a.ns.UF:Apply("player")
  assert(border(frame):GetTexture() == MEDIA .. "Unitframe\\BorderElite")
  assert(border(frame).width == 200, "variant lost base fields")
  frame.state = nil
  a.ns.UF:Apply("player")
  assert(border(frame):GetTexture() == MEDIA .. "Unitframe\\Border")
end

function T.variant_shows_hidden_piece(load)
  load = engineOnly(load)
  local a = load()
  blizzardPlayer(a)
  local skin = playerSkin()
  skin.defaults.pieces.ring = { layer = "ARTWORK", texture = "Unitframe\\Ring", size = { 80, 79 }, point = { "CENTER" }, hidden = true }
  skin.defaults.variants.elite.pieces.ring = { hidden = false }
  a.ns.UF:RegisterSkin(skin)
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  local frame = a.G.PlayerFrame
  local ring
  for _, t in ipairs(frame.textures) do if t:GetTexture() == MEDIA .. "Unitframe\\Ring" then ring = t end end
  assert(ring and ring.shown == false, "hidden piece shown")
  frame.state = "elite"
  a.ns.UF:Apply("player")
  assert(ring.shown == true, "variant did not show piece")
end

function T.reapplies_after_hook(load)
  load = engineOnly(load)
  local a, frame = boot(load)
  border(frame):SetTexture("stock")
  a.G.PlayerFrameTexture:SetAlpha(1)
  a.G.PlayerFrame_ToVehicleArt()
  assert(border(frame):GetTexture() == MEDIA .. "Unitframe\\Border")
  assert(a.G.PlayerFrameTexture:GetAlpha() == 0)
end

function T.placement_deferred_in_combat(load)
  load = engineOnly(load)
  local a, frame = boot(load)
  a.world.inCombat = true
  a.ns.UF:Set("player", "scale", 1.5)
  a.ns.UF:Set("player", "pieces.border.texture", "Unitframe\\Other")
  assert(frame:GetScale() == 1, "secure change ran in combat")
  assert(border(frame):GetTexture() == MEDIA .. "Unitframe\\Other", "texture change was deferred")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(frame:GetScale() == 1.5)
end

function T.lock_hooks_replace_frame(load)
  load = engineOnly(load)
  local a, frame = boot(load)
  frame:ClearAllPoints()
  frame:SetPoint("CENTER")
  frame:SetUserPlaced(true)
  a.G.PlayerFrame_SetLocked()
  local p = frame:GetPoint()
  assert(p == "TOPLEFT" and #frame.points == 1 and frame.userPlaced == false)
end

function T.place_tolerates_unmovable_frame(load)
  load = engineOnly(load)
  local a, frame = boot(load)
  frame.movable = false
  a.ns.UF:Place("player")
  local p = frame:GetPoint()
  assert(p == "TOPLEFT", "frame not placed")
end

function T.prev_anchor_chains_instances(load)
  load = engineOnly(load)
  local a = load()
  for i = 1, 4 do a.world:MakeFrame("PartyMemberFrame" .. i, true):SetMovable(true) end
  local first = a.G.PartyMemberFrame1
  first:SetPoint("TOPLEFT", a.G.UIParent, "TOPLEFT", 10, -160)
  a.ns.UF:RegisterSkin({
    key = "party",
    instances = { pattern = "PartyMemberFrame%d", count = 4 },
    defaults = { point = { "TOPLEFT", "PartyMemberFrame$prev", "BOTTOMLEFT", 0, -10 } },
  })
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  local _, rel, _, x, y = first:GetPoint()
  assert(rel == a.G.UIParent and x == 10 and y == -160, "first instance moved")
  for i = 2, 4 do
    local _, prel, _, _, py = a.G["PartyMemberFrame" .. i]:GetPoint()
    assert(prel == a.G["PartyMemberFrame" .. (i - 1)] and py == -10, "member " .. i .. " not chained")
  end
end

function T.instances_expand(load)
  load = engineOnly(load)
  local a = load()
  for i = 1, 4 do
    a.world:MakeFrame("PartyMemberFrame" .. i, true)
    a.world:MakeTexture("PartyMemberFrame" .. i .. "Texture")
  end
  a.ns.UF:RegisterSkin({
    key = "party",
    instances = { pattern = "PartyMemberFrame%d", count = 4 },
    hide = { "PartyMemberFrame$iTexture" },
    defaults = {
      scale = 1,
      point = { "TOPLEFT", "UIParent", "TOPLEFT", 10, -100 },
      pieces = { border = { layer = "ARTWORK", texture = "Party\\Border", size = { 120, 50 }, point = { "TOPLEFT", "$parent", "TOPLEFT", 0, 0 } } },
    },
  })
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  for i = 1, 4 do
    assert(#a.G["PartyMemberFrame" .. i].textures == 1, "party " .. i .. " not skinned")
    assert(a.G["PartyMemberFrame" .. i .. "Texture"]:GetAlpha() == 0)
  end
end

local function arenaSkin()
  return {
    key = "arena",
    instances = { pattern = "ArenaEnemyFrame%d", count = 5 },
    loadOnDemand = "Blizzard_ArenaUI",
    defaults = {
      pieces = { border = { layer = "ARTWORK", texture = "Arena\\Border", size = { 100, 40 }, point = { "TOPLEFT", "$parent", "TOPLEFT", 0, 0 } } },
    },
  }
end

function T.load_on_demand_before_and_after(load)
  load = engineOnly(load)
  local late = load()
  late.ns.UF:RegisterSkin(arenaSkin())
  late.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  late.world:Fire("PLAYER_LOGIN")
  for i = 1, 5 do late.world:MakeFrame("ArenaEnemyFrame" .. i, true) end
  late.world:Fire("ADDON_LOADED", "Blizzard_ArenaUI")
  assert(#late.G.ArenaEnemyFrame5.textures == 1, "not skinned when the addon loaded later")

  local early = load()
  for i = 1, 5 do early.world:MakeFrame("ArenaEnemyFrame" .. i, true) end
  early.ns.UF:RegisterSkin(arenaSkin())
  early.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  early.world:Fire("PLAYER_LOGIN")
  assert(#early.G.ArenaEnemyFrame1.textures == 1, "not skinned when already loaded")
end

function T.profile_change_reapplies(load)
  load = engineOnly(load)
  local a, frame = boot(load)
  a.ns.UF:Set("player", "scale", 1.3)
  assert(a.ns:SetProfile("B"))
  assert(frame:GetScale() == 1)
  assert(a.ns:SetProfile("Default"))
  assert(frame:GetScale() == 1.3)
end

local function bootWith(load, extend)
  local a = load()
  blizzardPlayer(a)
  a.world:MakeTexture("PlayerPortrait")
  a.world:MakeTexture("PlayerStatusTexture")
  a.world:MakeFrame("PlayerFrameManaBar")
  a.world:MakeFontString("PlayerFrameHealthBarText")
  a.world.power = "MANA"
  a.G.UnitPowerType = function() return 0, a.world.power end
  a.G.UnitFrameManaBar_UpdateType = function() a.G.PlayerFrameManaBar.statusBarColor = { 0, 0, 1 } end
  a.G.TextStatusBar_UpdateTextStringWithValues = function(_, textString, value, _, max)
    textString:SetText(value .. " / " .. max)
  end
  local skin = playerSkin()
  extend(skin)
  a.ns.UF:RegisterSkin(skin)
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

function T.regions_restyled(load)
  load = engineOnly(load)
  local a = bootWith(load, function(skin)
    skin.defaults.regions = {
      PlayerPortrait = { size = { 57, 57 }, layer = "BACKGROUND", sublevel = -1, point = { "TOPLEFT", "$parent", "TOPLEFT", 42, -15 } },
      PlayerStatusTexture = { texture = "Unitframe2x\\Status", texcoord = { 0, 0.75, 0, 0.5 } },
    }
  end)
  local portrait = a.G.PlayerPortrait
  local p, rel, _, x = portrait:GetPoint()
  assert(portrait.width == 57 and p == "TOPLEFT" and rel == a.G.PlayerFrame and x == 42)
  assert(portrait.layer == "BACKGROUND" and portrait.sublevel == -1)
  assert(a.G.PlayerStatusTexture:GetTexture() == MEDIA .. "Unitframe2x\\Status")
  assert(a.G.PlayerStatusTexture.texcoord[2] == 0.75)
end

function T.power_bar_texture_follows_power_type(load)
  load = engineOnly(load)
  local a = bootWith(load, function(skin)
    skin.hooks[#skin.hooks + 1] = "UnitFrameManaBar_UpdateType"
    skin.defaults.bars.PlayerFrameManaBar = {
      powerUnit = "player", color = { 1, 1, 1 },
      powerTextures = { MANA = "Unitframe\\Mana", RAGE = "Unitframe\\Rage" },
    }
  end)
  local bar = a.G.PlayerFrameManaBar
  assert(bar.statusBarTexture == MEDIA .. "Unitframe\\Mana")
  a.world.power = "RAGE"
  a.G.UnitFrameManaBar_UpdateType()
  assert(bar.statusBarTexture == MEDIA .. "Unitframe\\Rage")
  assert(bar.statusBarColor[3] == 1 and bar.statusBarColor[1] == 1, "Blizzard tint not reset")
  a.world.power = "RUNIC_POWER"
  a.ns.UF:Apply("player")
  assert(bar.statusBarTexture == MEDIA .. "Unitframe\\Mana", "unknown power type has no fallback")
  -- Measured in game 2026-12-21: no target gives an empty power token.
  a.world.power = ""
  a.ns.UF:Apply("player")
  assert(bar.statusBarTexture == MEDIA .. "Unitframe\\Mana", "empty power token")
end

function T.status_text_short_format(load)
  load = engineOnly(load)
  local a = bootWith(load, function(skin)
    skin.defaults.texts.PlayerFrameHealthBarText = { format = "short" }
  end)
  a.G.TextStatusBar_UpdateTextStringWithValues(a.G.PlayerFrameHealthBar, a.G.PlayerFrameHealthBarText, 245300, 0, 500000)
  assert(a.G.PlayerFrameHealthBarText:GetText() == "245.3k / 500k", tostring(a.G.PlayerFrameHealthBarText:GetText()))
  local other = a.world:MakeFontString(nil)
  a.G.TextStatusBar_UpdateTextStringWithValues(a.G.PlayerFrameHealthBar, other, 245300, 0, 500000)
  assert(other:GetText() == "245300 / 500000", "formatted a text no skin owns")
  local bar = a.G.PlayerFrameHealthBar
  bar.unit = "player"
  a.G.UnitIsDeadOrGhost = function(unit) return unit == "player" end
  a.G.TextStatusBar_UpdateTextStringWithValues(bar, a.G.PlayerFrameHealthBarText, 0, 0, 500000)
  assert(a.G.PlayerFrameHealthBarText:GetText() == "", "dead unit text overlaps the Dead label")
end

function T.bar_color_survives_blizzard_recolor(load)
  load = engineOnly(load)
  local a = load()
  a.G.HealthBar_OnValueChanged = function(bar) bar:SetStatusBarColor(0, 1, 0) end
  local a2 = bootWith(function() return a end, function(skin)
    skin.defaults.bars.PlayerFrameHealthBar.color = { 1, 1, 1 }
  end)
  local bar = a2.G.PlayerFrameHealthBar
  a2.G.HealthBar_OnValueChanged(bar, 100)
  assert(bar.statusBarColor[1] == 1 and bar.statusBarColor[3] == 1, "Blizzard green tint kept")
  local other = a2.world:MakeFrame(nil)
  a2.G.HealthBar_OnValueChanged(other, 100)
  assert(other.statusBarColor[1] == 0, "recoloured a bar no skin owns")
end

function T.frame_size_is_placed_and_deferred(load)
  load = engineOnly(load)
  local a = bootWith(load, function(skin) skin.defaults.size = { 120, 49 } end)
  local frame = a.G.PlayerFrame
  assert(frame.width == 120 and frame.height == 49, "size not applied")
  a.world.inCombat = true
  a.ns.UF:Set("player", "size", { 130, 50 })
  assert(frame.width == 120, "secure resize ran in combat")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(frame.width == 130)
end

function T.variant_bar_texture(load)
  load = engineOnly(load)
  local a = bootWith(load, function(skin)
    skin.select = function(frame) return frame.state end
    skin.defaults.variants.channel = { bars = { PlayerFrameHealthBar = { texture = "Castbar\\Channel" } } }
  end)
  local frame, bar = a.G.PlayerFrame, a.G.PlayerFrameHealthBar
  assert(bar.statusBarTexture == MEDIA .. "Unitframe\\Health")
  frame.state = "channel"
  a.ns.UF:Apply("player")
  assert(bar.statusBarTexture == MEDIA .. "Castbar\\Channel", tostring(bar.statusBarTexture))
  frame.state = nil
  a.ns.UF:Apply("player")
  assert(bar.statusBarTexture == MEDIA .. "Unitframe\\Health")
end

function T.unprotected_frame_placed_in_combat(load)
  load = engineOnly(load)
  local a = load()
  a.world:MakeFrame("CastingBarFrame")
  a.G.UIParent_ManageFramePositions = function() a.G.CastingBarFrame:SetPoint("TOPLEFT", a.G.PlayerFrame) end
  a.world:MakeFrame("PlayerFrame", true)
  a.ns.UF:RegisterSkin({
    key = "castbar", frame = "CastingBarFrame", placeHooks = { "UIParent_ManageFramePositions" },
    defaults = { point = { "CENTER", "UIParent", "BOTTOM", 0, 245 } },
  })
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  a.world.inCombat = true
  a.G.UIParent_ManageFramePositions()
  local p, rel = a.G.CastingBarFrame:GetPoint()
  assert(p == "CENTER" and rel == a.G.UIParent, "unprotected castbar waited for combat end")
  assert(a.ns.Secure:Pending() == 0)
end

function T.hook_applies_only_the_frame_it_was_called_for(load)
  load = engineOnly(load)
  local a = load()
  for i = 1, 2 do
    a.world:MakeFrame("PartyMemberFrame" .. i, true)
    a.world:MakeTexture("PartyMemberFrame" .. i .. "Texture")
  end
  a.G.PartyMemberFrame_UpdateMember = function() end
  a.ns.UF:RegisterSkin({
    key = "party", instances = { pattern = "PartyMemberFrame%d", count = 2 },
    hooks = { "PartyMemberFrame_UpdateMember" }, hide = { "PartyMemberFrame$iTexture" }, defaults = {},
  })
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  a.G.PartyMemberFrame1Texture:SetAlpha(1)
  a.G.PartyMemberFrame2Texture:SetAlpha(1)
  a.G.PartyMemberFrame_UpdateMember(a.G.PartyMemberFrame2)
  assert(a.G.PartyMemberFrame2Texture:GetAlpha() == 0, "called frame not restyled")
  assert(a.G.PartyMemberFrame1Texture:GetAlpha() == 1, "restyled a frame the hook was not called for")
end

function T.visual_hook_does_not_place(load)
  load = engineOnly(load)
  local a = boot(load)
  a.world.inCombat = true
  a.G.PlayerFrame_ToVehicleArt()
  assert(a.ns.Secure:Pending() == 0, "a look-only hook queued a placement")
end

function T.queued_placement_reads_values_when_it_runs(load)
  load = engineOnly(load)
  local a, frame = boot(load)
  a.world.inCombat = true
  a.ns.UF:Set("player", "scale", 1.5)
  -- At combat end the profile handler runs before the queue (TOC order).
  a.world.inCombat = false
  a.ns.UF.db.overrides["player.scale"] = 2
  a.ns.UF:OnProfileChanged()
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(frame:GetScale() == 2, "stale queued scale " .. tostring(frame:GetScale()))
end

function T.bad_table_override_shape_falls_back(load)
  load = engineOnly(load)
  local a = boot(load)
  a.ns.UF.db.overrides["player.point"] = { "TOP" }
  a.ns.UF.db.overrides["player.pieces.border.size"] = { "a", "b" }
  a.ns.UF:OnProfileChanged()
  local point = a.ns.UF:Get("player", "point")
  assert(#point == 5, "short point accepted")
  assert(type(a.ns.UF:Get("player", "pieces.border.size")[1]) == "number", "string size accepted")
end

function T.pinned_frame_returns_when_moved(load)
  load = engineOnly(load)
  local a = load()
  local bar = a.world:MakeFrame("CastingBarFrame")
  a.world:MakeFrame("PlayerFrame", true)
  a.ns.UF:RegisterSkin({
    key = "castbar", frame = "CastingBarFrame", pinned = true,
    defaults = { point = { "CENTER", "UIParent", "BOTTOM", 0, 245 } },
  })
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  a.world.inCombat = true
  bar:ClearAllPoints()
  bar:SetPoint("LEFT", a.G.PlayerFrame, "LEFT", 78, 0)
  local p, rel = bar:GetPoint()
  assert(p == "CENTER" and rel == a.G.UIParent, "pinned castbar stayed where Blizzard put it")
  assert(#bar.points == 1)
end

function T.pinned_protected_frame_waits_for_combat_end(load)
  load = engineOnly(load)
  local a = load()
  local pet = a.world:MakeFrame("PetFrame", true)
  a.world:MakeFrame("PlayerFrame", true)
  a.ns.UF:RegisterSkin({
    key = "pet", frame = "PetFrame", pinned = true,
    defaults = { point = { "TOPLEFT", "PlayerFrame", "TOPLEFT", 100, -70 } },
  })
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  a.world.inCombat = true
  a.world.secureCaller = true
  pet:SetPoint("CENTER", a.G.UIParent)
  a.world.secureCaller = false
  assert(a.ns.Secure:Pending() == 1, "re-place not queued in combat")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  local p, rel = pet:GetPoint()
  assert(p == "TOPLEFT" and rel == a.G.PlayerFrame)
end

function T.rejects_unregistered_names(load)
  load = engineOnly(load)
  local a = load()
  local bad = playerSkin()
  bad.hide = { "NotABlizzardFrame" }
  assert(not pcall(a.ns.UF.RegisterSkin, a.ns.UF, bad), "unregistered name accepted")
  a.ns.UF:RegisterSkin(playerSkin())
  assert(not pcall(a.ns.UF.RegisterSkin, a.ns.UF, playerSkin()), "duplicate key accepted")
end

function T.hit_rect_applied_with_placement(load)
  load = engineOnly(load)
  local a = load()
  local pet = a.world:MakeFrame("PetFrame", true)
  a.world:MakeFrame("PlayerFrame", true)
  a.ns.UF:RegisterSkin({
    key = "pet", frame = "PetFrame", hitRect = { 75, -75, 41, -41 },
    defaults = { point = { "TOPLEFT", "PlayerFrame", "TOPLEFT", 100, -70 } },
  })
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  local l, r, t, b = pet:GetHitRectInsets()
  assert(l == 75 and r == -75 and t == 41 and b == -41, "hit rect not applied")
end

-- In game 2026-12-21: a stock SetPoint without ClearAllPoints left the moved PlayerFrame
-- with two anchors, stretched between the old and new spot.
function T.foreign_setpoint_cannot_stretch_a_placed_frame(load)
  load = engineOnly(load)
  local a = load()
  local f = a.world:MakeFrame("PlayerFrame", true)
  a.ns.UF:RegisterSkin({
    key = "player", frame = "PlayerFrame",
    defaults = { point = { "TOPLEFT", "UIParent", "TOPLEFT", -19, -4 } },
  })
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  a.ns.UF:Set("player", "point", { "BOTTOM", "UIParent", "BOTTOM", -247, 296 }, "place")
  f:SetPoint("TOPLEFT", a.G.UIParent, "TOPLEFT", -19, -4)
  assert(f:GetNumPoints() == 1, "frame has " .. f:GetNumPoints() .. " anchors")
  local p, _, _, x, y = f:GetPoint(1)
  assert(p == "BOTTOM" and x == -247 and y == 296, "foreign anchor kept: " .. tostring(p))
end

function T.foreign_setpoint_left_alone_at_default(load)
  load = engineOnly(load)
  local a = load()
  local f = a.world:MakeFrame("TargetFrame", true)
  a.ns.UF:RegisterSkin({ key = "target", frame = "TargetFrame", defaults = { scale = 1 } })
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  f:SetPoint("TOPLEFT", a.G.UIParent, "TOPLEFT", 250, -4)
  local p, _, _, x = f:GetPoint(1)
  assert(p == "TOPLEFT" and x == 250, "Blizzard's own placement overridden with no point set")
end

function T.bad_imported_values_fall_back(load)
  load = engineOnly(load)
  local a = load()
  local f = a.world:MakeFrame("PlayerFrame", true)
  a.ns.UF:RegisterSkin({ key = "player", frame = "PlayerFrame",
    defaults = { scale = 1, point = { "TOPLEFT", "UIParent", "TOPLEFT", -19, -4 } } })
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  local o = a.ns.UF.db.overrides
  o["player.scale"] = 0
  o["player.point"] = { "FOO", "UIParent", "FOO", 0, 0 }
  assert(a.ns.UF:Get("player", "scale") == 1, "scale 0 accepted")
  assert(a.ns.UF:Get("player", "point")[1] == "TOPLEFT", "bad anchor accepted")
  o["player.point"] = { "TOPLEFT", "PlayerFrame", "TOPLEFT", 0, 0 }
  assert(a.ns.UF:Get("player", "point")[2] == "UIParent", "frame anchored to itself accepted")
  o["player.scale"] = 99
  assert(a.ns.UF:Get("player", "scale") == 1, "scale out of range accepted")
end

function T.guard_moves_position_only(load)
  load = engineOnly(load)
  local a = load()
  local f = a.world:MakeFrame("PlayerFrame", true)
  a.ns.UF:RegisterSkin({ key = "player", frame = "PlayerFrame",
    defaults = { scale = 1, point = { "TOPLEFT", "UIParent", "TOPLEFT", -19, -4 } } })
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  a.ns.UF:Set("player", "point", { "BOTTOM", "UIParent", "BOTTOM", -247, 296 }, "place")
  local scaled = 0
  local orig = f.SetScale
  f.SetScale = function(self, v) scaled = scaled + 1 return orig(self, v) end
  f:SetPoint("TOPLEFT", a.G.UIParent, "TOPLEFT", -19, -4)
  assert(scaled == 0, "guard re-ran the whole placement")
  assert(f:GetNumPoints() == 1)
end

function T.guard_skips_pinned_and_unmoved(load)
  load = engineOnly(load)
  local a = load()
  local f = a.world:MakeFrame("PlayerFrame", true)
  a.ns.UF:RegisterSkin({ key = "player", frame = "PlayerFrame",
    defaults = { point = { "TOPLEFT", "UIParent", "TOPLEFT", -19, -4 } } })
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", a.G.UIParent, "TOPLEFT", 40, -4)
  local _, _, _, x = f:GetPoint(1)
  assert(x == 40, "guard fought Blizzard on a frame the player never moved")
end

-- Grid layout -----------------------------------------------------------------------

local function bootGrid(load, columns)
  load = engineOnly(load)
  local a = load()
  local f = {}
  for i = 1, 12 do f[i] = a.world:MakeFrame("ActionButton" .. i) end
  a.ns.UF:RegisterSkin({
    key = "bar", instances = { pattern = "ActionButton%d", count = 12 }, layout = true,
    defaults = { groupPoint = { "BOTTOM", "UIParent", "BOTTOM", 0, 20 },
      layout = { columns = columns or 6, spacing = 7 } },
  })
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a, f
end

local function pointOf(frame)
  local p, rel, rp, x, y = frame:GetPoint(1)
  return p, rel, rp, x, y
end

function T.grid_row_wraps(load)
  local _, f = bootGrid(load)
  local p, rel, rp, x, y = pointOf(f[2])
  assert(p == "LEFT" and rel == f[1] and rp == "RIGHT" and x == 7 and y == 0, "member 2: " .. tostring(p))
  p, rel, rp, x, y = pointOf(f[7])
  assert(p == "TOP" and rel == f[1] and rp == "BOTTOM" and x == 0 and y == -7, "member 7: " .. tostring(p))
  p, rel = pointOf(f[8])
  assert(p == "LEFT" and rel == f[7], "member 8 not after member 7")
  assert(f[1]:GetNumPoints() == 1 and pointOf(f[1]) == "BOTTOM", "lead lost its group point")
end

function T.grid_follows_settings(load)
  local a, f = bootGrid(load)
  a.ns.UF:Set("bar", "layout.columns", 12, "place")
  local p, rel = pointOf(f[7])
  assert(p == "LEFT" and rel == f[6], "member 7 still wraps")
  local keys = {}
  for k in pairs(a.ns.UF.db.overrides) do keys[#keys + 1] = k end
  assert(#keys == 1 and keys[1] == "bar.layout.columns", "saved: " .. table.concat(keys, ","))
end

function T.bad_layout_values_fall_back(load)
  local a = bootGrid(load)
  local o = a.ns.UF.db.overrides
  for _, bad in ipairs({ 0, 99 }) do
    o["bar.layout.columns"] = bad
    assert(a.ns.UF:Get("bar", "layout.columns") == 6, "columns " .. bad .. " accepted")
  end
  o["bar.layout.spacing"] = -5
  assert(a.ns.UF:Get("bar", "layout.spacing") == 7, "spacing -5 accepted")
end

-- Stacked bars ----------------------------------------------------------------------

local STACK_POINT = { "BOTTOMLEFT", "TOPLEFT", 0, 4 }

local function bootStack(load, before)
  load = engineOnly(load)
  local a = load()
  local lead = {}
  for key, spec in pairs({
    low = { "ActionButton%d", "MainMenuBarArtFrame" },
    mid = { "MultiBarBottomLeftButton%d", "MultiBarBottomLeft" },
    top = { "MultiBarBottomRightButton%d", "MultiBarBottomRight" },
  }) do
    local watch = a.world:MakeFrame(spec[2])
    watch:Show()
    for i = 1, 2 do
      local f = a.world:MakeFrame(spec[1]:format(i), true)
      f:SetParent(watch)
      if i == 1 then lead[key] = f end
    end
  end
  local function skin(key, pattern, watch, on)
    a.ns.UF:RegisterSkin({
      key = key, instances = { pattern = pattern, count = 2 }, layout = true, watch = watch,
      stack = on and { on = on, point = STACK_POINT } or nil,
      defaults = { groupPoint = { "BOTTOM", "UIParent", "BOTTOM", 0, 20 }, layout = { columns = 2, spacing = 7 } },
    })
  end
  skin("low", "ActionButton%d", "MainMenuBarArtFrame")
  skin("mid", "MultiBarBottomLeftButton%d", "MultiBarBottomLeft", { "low" })
  skin("top", "MultiBarBottomRightButton%d", "MultiBarBottomRight", { "mid", "low" })
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  if before then before(a) end
  a.world:Fire("PLAYER_LOGIN")
  return a, lead
end

local function anchoredTo(frame)
  local _, rel = frame:GetPoint(1)
  return rel
end

function T.stack_anchors_to_bar_below(load)
  local _, lead = bootStack(load)
  assert(anchoredTo(lead.top) == lead.mid, "top not on mid")
  assert(anchoredTo(lead.mid) == lead.low, "mid not on low")
  local p, _, rp, x, y = lead.top:GetPoint(1)
  assert(p == "BOTTOMLEFT" and rp == "TOPLEFT" and x == 0 and y == 4)
end

function T.stack_closes_gap_when_bar_hidden(load)
  local a, lead = bootStack(load)
  a.G.MultiBarBottomLeft:Hide()
  assert(anchoredTo(lead.top) == lead.low, "gap left open")
  a.G.MultiBarBottomLeft:Show()
  assert(anchoredTo(lead.top) == lead.mid, "top did not return to mid")
end

function T.dragged_bar_leaves_stack(load)
  local a, lead = bootStack(load)
  a.ns.UF:Set("mid", "groupPoint", { "CENTER", "UIParent", "CENTER", 10, 10 }, "place")
  a.G.MainMenuBarArtFrame:Hide()
  local p, rel = lead.mid:GetPoint(1)
  assert(p == "CENTER" and rel == a.G.UIParent, "dragged bar pulled back into the stack")
end

function T.reset_rejoins_stack(load)
  local a, lead = bootStack(load)
  a.ns.UF:Set("mid", "groupPoint", { "CENTER", "UIParent", "CENTER", 10, 10 }, "place")
  a.ns.UF:ResetPosition("mid")
  assert(anchoredTo(lead.mid) == lead.low, "reset bar not back in the stack")
end

function T.restack_in_combat_waits(load)
  local a, lead = bootStack(load)
  a.world.inCombat = true
  a.G.MultiBarBottomLeft:Hide()
  assert(anchoredTo(lead.top) == lead.mid, "moved in combat")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(anchoredTo(lead.top) == lead.low, "restack not applied after combat")
end

function T.profile_switch_restacks(load)
  local a, lead = bootStack(load)
  a.ns.UF:Set("mid", "groupPoint", { "CENTER", "UIParent", "CENTER", 10, 10 }, "place")
  assert(a.ns:SetProfile("B"))
  assert(anchoredTo(lead.mid) == lead.low, "profile without overrides left mid out of the stack")
end

function T.settings_only_skin_registers(load)
  local a = engineOnly(load)()
  a.ns.UF:RegisterSkin({ key = "holder", defaults = { text = { size = 12 } } })
  a.ns.Settings:Register("holder", { { key = "text.size", kind = "slider", label = "Size", min = 8, max = 20 } })
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  a.ns.UF:Set("holder", "text.size", 14, "look")
  assert(a.ns.UF:Get("holder", "text.size") == 14)
end

return T
