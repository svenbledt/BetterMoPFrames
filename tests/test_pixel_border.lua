-- BBF's pixel-border frames (owner 2026-12-23): flat bars in 1 px black boxes, the round portrait kept.
local T = {}

local function boot(load)
  local a = load()
  local w = a.world
  for _, spec in ipairs({ { "PlayerFrame", "player", "Player" }, { "TargetFrame", "target", "TargetFrame" } }) do
    local f = w:MakeFrame(spec[1], true)
    f.unit = spec[2]
    w:MakeFrame(spec[1] .. "HealthBar")
    w:MakeFrame(spec[1] .. "ManaBar")
    f:CreateTexture(spec[3] .. "Portrait")
  end
  w:MakeFontString("PlayerName")
  w:MakeFontString("PlayerLevelText")
  a.G.UnitPowerType = function() return 0, "MANA" end
  a.G.UnitClassification = function() return "normal" end
  a.G.UnitIsPlayer = function() return true end
  a.G.UnitReaction = function() return 4 end
  w:Fire("ADDON_LOADED", "BetterMoPFrames")
  w:Fire("PLAYER_LOGIN")
  return a
end

local function anchor(region)
  local p, rel, rp, x, y = region:GetPoint(1)
  return p, rel, rp, x, y
end

function T.player_pixel_border_look(load)
  local a = boot(load)
  local G, UF = a.G, a.ns.UF
  UF:Set("player", "options.style", "pixel", "look")
  local health, mana, portrait = G.PlayerFrameHealthBar, G.PlayerFrameManaBar, G.PlayerPortrait
  assert(health:GetWidth() == 130 and health:GetHeight() == 22, "health not 130x22")
  assert(mana:GetWidth() == 130 and mana:GetHeight() == 8, "power not 130x8")
  local p, rel, rp = anchor(health)
  assert(p == "TOPLEFT" and rel == portrait and rp == "RIGHT", "health not beside the portrait")
  local mp, mrel, mrp, _, my = anchor(mana)
  assert(mp == "TOPLEFT" and mrel == health and mrp == "BOTTOMLEFT" and my == -1, "power not 1 px under health")
  for key, tex in pairs(UF.byKey.player.built[G.PlayerFrame]) do
    assert(not tex:IsShown(), "frame art " .. key .. " still drawn")
  end
  local box = UF.PixelBoxes[health]
  assert(box and box:IsShown() and #box.edges == 4, "no border box")
  local c = a.world.solid[box.edges[1]]
  assert(c and c[1] == 0 and c[2] == 0 and c[3] == 0 and c[4] == 1, "border not solid black")
  assert(not tostring(health.statusBarTexture):find("PortraitOn", 1, true), "health keeps the frame art fill")
  local ring = UF.PixelRings[portrait]
  assert(ring and ring:IsShown() and ring:GetWidth() == portrait:GetWidth() + 2, "no ring round the portrait")
  UF:Set("player", "options.style", "retail", "look")
  assert(health:GetWidth() == 124 and not box:IsShown() and not ring:IsShown(), "retail look not restored")
  assert(UF.byKey.player.built[G.PlayerFrame].background:IsShown(), "frame art not back")
end

function T.target_pixel_border_mirrors(load)
  local a = boot(load)
  local G = a.G
  a.ns.UF:Set("target", "options.style", "pixel", "look")
  local p, rel, rp = anchor(G.TargetFrameHealthBar)
  assert(p == "TOPRIGHT" and rel == G.TargetFramePortrait and rp == "LEFT", "target bars not mirrored")
end

function T.pixel_sizes_are_settings(load)
  local a = boot(load)
  local UF = a.ns.UF
  UF:Set("player", "options.style", "pixel", "look")
  UF:Set("player", "options.pixelWidth", 160, "look")
  UF:Set("player", "options.pixelPower", 0, "look")
  assert(a.G.PlayerFrameHealthBar:GetWidth() == 160, "width setting ignored")
  assert(not UF.PixelBoxes[a.G.PlayerFrameManaBar]:IsShown(), "power box shown at height 0")
  local found = {}
  for _, e in ipairs(a.ns.Settings:For("player")) do found[e.key] = e.group end
  assert(found["options.style"] == "style" and found["options.pixelWidth"] == "style", "options not on the Look tab")
end

function T.small_frames_use_bbf_small_sizes(load)
  local a = load()
  local w = a.world
  local pet = w:MakeFrame("PetFrame", true)
  pet.unit = "pet"
  w:MakeFrame("PetFrameHealthBar")
  w:MakeFrame("PetFrameManaBar")
  pet:CreateTexture("PetPortrait")
  local party = w:MakeFrame("PartyMemberFrame1", true)
  party.unit = "party1"
  w:MakeFrame("PartyMemberFrame1HealthBar")
  w:MakeFrame("PartyMemberFrame1ManaBar")
  party:CreateTexture("PartyMemberFrame1Portrait")
  a.G.UnitPowerType = function() return 0, "MANA" end
  w:Fire("ADDON_LOADED", "BetterMoPFrames")
  w:Fire("PLAYER_LOGIN")
  local UF = a.ns.UF
  UF:Set("pet", "options.style", "pixel", "look")
  UF:Set("party", "options.style", "pixel", "look")
  local G = a.G
  assert(G.PetFrameHealthBar:GetWidth() == 65 and G.PetFrameHealthBar:GetHeight() == 15, "pet not 65x15")
  local _, _, _, _, y = G.PetFrameManaBar:GetPoint(1)
  assert(y == -3, "pet gap not 3")
  assert(G.PartyMemberFrame1HealthBar:GetWidth() == 100, "party not 100 wide")
  local _, rel = G.PartyMemberFrame1HealthBar:GetPoint(1)
  assert(rel == G.PartyMemberFrame1Portrait, "party bars not beside its own portrait")
end

return T
