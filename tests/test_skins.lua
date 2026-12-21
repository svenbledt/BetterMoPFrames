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
      assert(piece.layer and piece.size and piece.point and piece.texture, skin.key .. "." .. key .. " incomplete")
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

return T
