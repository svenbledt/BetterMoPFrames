local T = {}

-- A plate built the way TidyPlates 6.14 (50400) reads one; the probe checks it against the client.
local function makePlate(a, n)
  local w = a.world
  local plate = w:MakeFrame("NamePlate" .. n)
  local bars, names = w:MakeFrame(), w:MakeFrame()
  plate.children = { bars, names }
  local health, cast = w:MakeFrame(), w:MakeFrame()
  health.kind, cast.kind = "StatusBar", "StatusBar"
  bars.children = { health, cast }
  local function tex() return w:MakeTexture() end
  local level, name, spell = w:MakeFontString(), w:MakeFontString(), w:MakeFontString()
  level.kind, name.kind, spell.kind = "FontString", "FontString", "FontString"
  bars.textures = { tex(), tex(), tex(), level, tex(), tex(), tex() }
  names.textures = { name }
  cast.textures = { tex(), tex(), tex(), tex(), spell, tex() }
  plate.parts = { bars = bars, names = names, health = health, cast = cast, name = name, level = level }
  a.G.WorldFrame.children[#a.G.WorldFrame.children + 1] = plate
  return plate
end

local function boot(load, before)
  local a = load()
  a.world:MakeFrame("WorldFrame")
  a.G.WorldFrame.children = {}
  local other = a.world:MakeFrame("SomeAddonFrame")
  a.G.WorldFrame.children[1] = other
  if before then before(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

function T.finds_new_plates(load)
  local a = boot(load)
  local seen = {}
  a.ns.Nameplates:OnPlate(function(plate) seen[#seen + 1] = plate end)
  local p1 = makePlate(a, 1)
  a.ns.Nameplates:Scan()
  assert(#seen == 1 and seen[1] == p1, "first plate not found")
  local p2 = makePlate(a, 2)
  a.ns.Nameplates:Scan()
  assert(#seen == 2 and seen[2] == p2, "second plate not found, or the first handed out twice")
  assert(a.ns.Nameplates.plates[p1].health == p1.parts.health, "plate parts not mapped")
  assert(a.ns.Nameplates.plates[p1].name == p1.parts.name, "name text not mapped")
end

function T.scan_only_on_new_children(load)
  local a = boot(load)
  makePlate(a, 1)
  a.ns.Nameplates:Scan()
  local walks, world = 0, a.G.WorldFrame
  local getChildren = world.GetChildren
  function world:GetChildren() walks = walks + 1 return getChildren(self) end
  a.ns.Nameplates:Scan()
  a.ns.Nameplates:Scan()
  assert(walks == 0, "walked WorldFrame children without a new child")
end

function T.plates_untouched_when_module_off(load)
  local a = boot(load, function(a) a.G.IsAddOnLoaded = function(n) return n == "Plater" end end)
  local seen = 0
  a.ns.Nameplates:OnPlate(function() seen = seen + 1 end)
  makePlate(a, 1)
  a.ns.Nameplates:Scan()
  assert(seen == 0, "plate handled with Plater loaded")
end

function T.probe_records_plate(load)
  local a = boot(load)
  makePlate(a, 1)
  a.ns.Nameplates:Scan()
  local rec = a.ns.db.probe and a.ns.db.probe.plates
  assert(rec and rec.children == 2, "plate layout not recorded")
  assert(rec.bars and rec.bars.children[1] == "StatusBar", "bar group children not recorded")
  assert(rec.bars.regions[4] == "FontString", "bar group regions not recorded")
  assert(rec.cast and rec.cast.regions[5] == "FontString", "cast bar regions not recorded")
end

return T
