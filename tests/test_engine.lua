local T = {}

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
  a.world:MakeFrame("PlayerFrame", true)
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
  local a = boot(load)
  a.ns.UF.db.overrides["player.scale"] = "big"
  assert(a.ns.UF:Get("player", "scale") == 1)
  a.ns.UF:Apply("player")
  assert(a.G.PlayerFrame:GetScale() == 1)
end

function T.apply_builds_pieces_once(load)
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
  assert(frame.movable == false and frame.userPlaced == false)

  a.ns.UF:Apply("player")
  assert(#frame.textures == 1, "pieces rebuilt on re-apply")
end

function T.variant_pieces_override_base(load)
  local a, frame = boot(load)
  frame.state = "elite"
  a.ns.UF:Apply("player")
  assert(border(frame):GetTexture() == MEDIA .. "Unitframe\\BorderElite")
  assert(border(frame).width == 200, "variant lost base fields")
  frame.state = nil
  a.ns.UF:Apply("player")
  assert(border(frame):GetTexture() == MEDIA .. "Unitframe\\Border")
end

function T.reapplies_after_hook(load)
  local a, frame = boot(load)
  border(frame):SetTexture("stock")
  a.G.PlayerFrameTexture:SetAlpha(1)
  a.G.PlayerFrame_ToVehicleArt()
  assert(border(frame):GetTexture() == MEDIA .. "Unitframe\\Border")
  assert(a.G.PlayerFrameTexture:GetAlpha() == 0)
end

function T.placement_deferred_in_combat(load)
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
  local a, frame = boot(load)
  frame:ClearAllPoints()
  frame:SetPoint("CENTER")
  frame:SetUserPlaced(true)
  a.G.PlayerFrame_SetLocked()
  local p = frame:GetPoint()
  assert(p == "TOPLEFT" and #frame.points == 1 and frame.userPlaced == false)
end

function T.instances_expand(load)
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
  local a, frame = boot(load)
  a.ns.UF:Set("player", "scale", 1.3)
  assert(a.ns:SetProfile("B"))
  assert(frame:GetScale() == 1)
  assert(a.ns:SetProfile("Default"))
  assert(frame:GetScale() == 1.3)
end

function T.rejects_unregistered_names(load)
  local a = load()
  local bad = playerSkin()
  bad.hide = { "NotABlizzardFrame" }
  assert(not pcall(a.ns.UF.RegisterSkin, a.ns.UF, bad), "unregistered name accepted")
  a.ns.UF:RegisterSkin(playerSkin())
  assert(not pcall(a.ns.UF.RegisterSkin, a.ns.UF, playerSkin()), "duplicate key accepted")
end

return T
