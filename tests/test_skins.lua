local T = {}

local EXPECTED_SKINS = { "player", "target", "focus", "targettarget", "focustarget", "pet", "party", "partypet", "boss", "arena", "classres_PaladinPowerBar", "castbar", "petcastbar", "targetcastbar", "focuscastbar" }

local function fileExists(path)
  local f = io.open(path, "rb")
  if f then f:close() return true end
  return false
end

local function manifestTargets()
  local set = {}
  for line in io.lines("tools/media_manifest.txt") do
    local dst = line:match("%->%s*(%S+)")
    if dst and not line:match("^%s*#") then set[(dst:gsub("%.%w+$", ""))] = true end
  end
  return set
end

local function texturesOf(skin)
  local out = {}
  local function add(t) if t then out[#out + 1] = t end end
  local d = skin.defaults or {}
  for _, piece in pairs(d.pieces or {}) do add(piece.texture) end
  for _, bar in pairs(d.bars or {}) do
    add(bar.texture)
    add(bar.colorTexture)
    for _, t in pairs(bar.powerTextures or {}) do add(t) end
  end
  for _, region in pairs(d.regions or {}) do add(region.texture) end
  for _, variant in pairs(d.variants or {}) do
    for _, piece in pairs(variant.pieces or {}) do add(piece.texture) end
  end
  return out
end

local function skins(load)
  local a = load()
  return a.ns.UF:Skins()
end

function T.skins_registered(load)
  local have = {}
  for _, skin in ipairs(skins(load)) do have[skin.key] = true end
  for _, key in ipairs(EXPECTED_SKINS) do assert(have[key], "skin not registered: " .. key) end
end

function T.every_texture_is_in_media(load)
  local manifest = manifestTargets()
  for _, skin in ipairs(skins(load)) do
    for _, rel in ipairs(texturesOf(skin)) do
      local disk = "Media/" .. rel:gsub("\\", "/")
      assert(fileExists(disk .. ".blp") or fileExists(disk .. ".tga"), skin.key .. ": missing file " .. disk)
      assert(manifest[rel:gsub("\\", "/")], skin.key .. ": not in manifest " .. rel)
    end
  end
end

function T.no_forward_slashes(load)
  for _, skin in ipairs(skins(load)) do
    for _, rel in ipairs(texturesOf(skin)) do
      assert(not rel:find("/", 1, true), skin.key .. ": forward slash in " .. rel)
    end
  end
end

function T.every_piece_has_layer_size_point(load)
  for _, skin in ipairs(skins(load)) do
    for key, piece in pairs((skin.defaults or {}).pieces or {}) do
      assert(piece.layer and (piece.size or piece.grow) and piece.point and piece.texture, skin.key .. "." .. key .. " incomplete")
    end
  end
end

function T.rest_flipbook_steps_through_frames(load)
  local a = load()
  local coords = a.ns.UF.RestFlipbookCoords
  local l, r, t, b = coords(0)
  local cell = 60 / 512
  assert(l == 0 and r == cell and t == 0 and b == cell, "first frame")
  l, r, t, b = coords(7)
  assert(l == cell and r == 2 * cell and t == cell and b == 2 * cell, "frame 7 is column 1, row 1")
  l = coords(42)
  assert(l == 0, "42 frames wrap")
end

local function bootCastbar(load)
  local a = load()
  local bar = a.world:MakeFrame("CastingBarFrame")
  a.world:MakeFrame("TargetFrame", true)
  a.world:MakeFrame("TargetFrameSpellBar")
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a, bar
end

function T.castbar_timer_counts_down(load)
  local a, bar = bootCastbar(load)
  local timer = a.ns.UF.CastbarTimer(bar)
  assert(timer, "no timer text on the player castbar")
  bar.casting, bar.value, bar.maxValue = true, 0.5, 2
  bar.scripts.OnUpdate(bar, 0.01)
  assert(timer:GetText() == "1.5", "casting shows " .. tostring(timer:GetText()))
  bar.casting, bar.channeling, bar.value = nil, true, 3.25
  bar.scripts.OnUpdate(bar, 0.01)
  assert(timer:GetText() == "3.3" or timer:GetText() == "3.2", "channel shows " .. tostring(timer:GetText()))
  bar.channeling = nil
  bar.scripts.OnUpdate(bar, 0.01)
  assert(timer:GetText() == "", "idle shows " .. tostring(timer:GetText()))
end

function T.castbar_timer_off_hides_text(load)
  local a, bar = bootCastbar(load)
  a.ns.UF:Set("castbar", "options.timer", false, "look")
  bar.casting, bar.value, bar.maxValue = true, 0.5, 2
  bar.scripts.OnUpdate(bar, 0.01)
  assert(a.ns.UF.CastbarTimer(bar):GetText() == "", "timer shown while off")
end

function T.attached_offset_keeps_anchor(load)
  local a = bootCastbar(load)
  local entry
  for _, e in ipairs(a.ns.Settings:For("targetcastbar")) do
    if e.key == "point" and e.index == 4 then entry = e end
  end
  assert(entry, "no x offset entry for the target castbar")
  a.ns.Settings:Write("targetcastbar", entry, 30)
  local point = a.ns.UF:Get("targetcastbar", "point")
  local default = a.ns.UF:Default("targetcastbar", "point")
  for i = 1, 3 do assert(point[i] == default[i], "anchor element " .. i .. " changed") end
  assert(point[4] == 30 and point[5] == default[5])
  assert(a.ns.Settings:Read("targetcastbar", entry) == 30)
end

function T.castbar_size_and_icon_entries(load)
  local a = bootCastbar(load)
  local seen = {}
  for _, e in ipairs(a.ns.Settings:For("castbar")) do seen[e.label] = e end
  assert(seen["Width"] and seen["Width"].index == 1 and seen["Height"].index == 2, "size entries")
  assert(seen["Show icon"] and seen["Show icon"].invert, "icon entry")
  assert(a.ns.Settings:Read("castbar", seen["Show icon"]) == true, "icon shown by default")
end

function T.castbar_art_follows_size(load)
  local a = load()
  a.world:MakeFrame("CastingBarFrame")
  a.world:MakeTexture("CastingBarFrameBorder")
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  a.ns.UF:Set("castbar", "size", { 300, 20 })
  local w, h = a.G.CastingBarFrameBorder:GetSize()
  assert(w == 304 and h == 24, "border " .. tostring(w) .. "x" .. tostring(h))
  local bg = a.ns.UF.byKey.castbar.built[a.G.CastingBarFrame].background
  w, h = bg:GetSize()
  assert(w == 302 and h == 22, "background " .. tostring(w) .. "x" .. tostring(h))
end

-- Measured 2026-12-21 (Dev/PetTrace): PartyMemberFrame_UpdatePet re-anchors a shown pet to
-- TOPLEFT, owner, TOPLEFT, 23, -43 on every roster and pet event, in combat too.
function T.party_pet_rests_where_blizzard_anchors_it(load)
  local a = load()
  local owner = a.world:MakeFrame("PartyMemberFrame1", true)
  local pet = a.world:MakeFrame("PartyMemberFrame1PetFrame", true)
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  local p, rel, rp, x, y = pet:GetPoint()
  assert(p == "TOPLEFT" and rel == owner and rp == "TOPLEFT" and x == 23 and y == -43,
    "pet placed away from Blizzard's anchor: " .. tostring(x) .. "," .. tostring(y))
  local l, r, t, b = pet:GetHitRectInsets()
  assert(l == 75 and r == -75 and t == 41 and b == -41, "click area not moved with the art")
end

-- FrameXML PartyFrameTemplates.xml: Debuff1 sits at TOPLEFT 24, -16 of the pet frame; 2-4 chain off it.
function T.party_pet_debuffs_follow_the_art(load)
  local a = load()
  a.world:MakeFrame("PartyMemberFrame1", true)
  local pet = a.world:MakeFrame("PartyMemberFrame1PetFrame", true)
  local debuff = a.world:MakeFrame("PartyMemberFrame1PetFrameDebuff1")
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  local p, rel, rp, x, y = debuff:GetPoint()
  assert(p == "TOPLEFT" and rel == pet and rp == "TOPLEFT" and x == 24 + 75 and y == -16 - 41,
    "pet debuffs left on the owner's bars: " .. tostring(x) .. "," .. tostring(y))
end

local function petTop(load, class)
  local a = load({ class = class })
  local player = a.world:MakeFrame("PlayerFrame", true)
  local pet = a.world:MakeFrame("PetFrame", true)
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  local p, rel, rp, x, y = pet:GetPoint()
  assert(p == "TOPLEFT" and rel == player and rp == "TOPLEFT" and x == 100, "pet not under the player frame")
  return y, a, pet, player
end

-- Runes are 18 high, hung by their top from the player's bottom edge (100 below its top).
function T.death_knight_pet_sits_below_the_runes(load)
  local y, a = petTop(load, "DEATHKNIGHT")
  local runesBottom = -100 + a.ns.UF:Default("classres_RuneFrame", "point")[5] - 18
  assert(y <= runesBottom, "ghoul at " .. y .. " overlaps runes ending at " .. runesBottom)
end

-- ShardBar.xml 18414: shards are the tallest art hung from the top of WarlockPowerFrame, 29 high.
function T.warlock_pet_sits_below_the_shards(load)
  local y, a = petTop(load, "WARLOCK")
  local shardsBottom = -100 + a.ns.UF:Default("classres_WarlockPowerFrame", "point")[5] - 29
  assert(y <= shardsBottom, "pet at " .. y .. " overlaps shards ending at " .. shardsBottom)
end

-- TotemFrame_AdjustPetFrame re-anchors a warlock's pet to 60, -90 on every totem update.
function T.warlock_pet_returns_after_a_totem_update(load)
  local y, _, pet, player = petTop(load, "WARLOCK")
  pet:SetPoint("TOPLEFT", player, "TOPLEFT", 60, -90)
  local _, _, _, x, now = pet:GetPoint()
  assert(pet:GetNumPoints() == 1 and x == 100 and now == y, "Blizzard's anchor kept: " .. x .. "," .. now)
end

function T.other_classes_keep_the_pet_spot(load)
  assert(petTop(load, "HUNTER") == -70, "hunter pet moved")
end

local function bootPlayer(load)
  local a = load()
  a.world:MakeFrame("PlayerFrame", true)
  local flash = a.world:MakeTexture("PlayerFrameFlash")
  local role = a.world:MakeTexture("PlayerFrameRoleIcon")
  a.world:MakeFontString("PlayerLevelText")
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a, flash, role
end

-- In game 2026-12-21: the aggro flash kept the stock frame outline around the new art.
function T.player_aggro_flash_uses_frame_art(load)
  local _, flash = bootPlayer(load)
  assert(tostring(flash:GetTexture()):find("PortraitOn%-Status"), "flash keeps stock art: " .. tostring(flash:GetTexture()))
  local p, _, _, x = flash:GetPoint()
  assert(p == "CENTER" and x == 15, "flash not over the frame art")
end

function T.player_role_icon_beside_level(load)
  local a, _, role = bootPlayer(load)
  local p, rel, rp = role:GetPoint()
  assert(rel == a.G.PlayerLevelText and p == "RIGHT" and rp == "LEFT", "role icon not beside the level")
end

-- Probe 2026-12-21: PvP icon and status ring share a frame at ARTWORK 0, so order was undefined.
function T.pvp_icon_draws_above_rest_ring(load)
  local player
  for _, skin in ipairs(skins(load)) do if skin.key == "player" then player = skin end end
  local pvp, ring = player.defaults.regions.PlayerPVPIcon, player.defaults.regions.PlayerStatusTexture
  assert(pvp and pvp.layer == "ARTWORK", "PvP icon layer not set")
  assert((pvp.sublevel or 0) > (ring.sublevel or 0), "PvP icon not above the rest ring")
end

return T
