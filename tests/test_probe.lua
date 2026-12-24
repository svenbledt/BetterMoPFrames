local T = {}

local function engineOnly(load) return function() return load({ skins = false }) end end

local function contains(list, value)
  for _, v in ipairs(list) do
    if v == value then return true end
  end
  return false
end

-- Builds a world where every registered name exists, except those in `absent`.
local function populate(a, absent, absentMethod)
  for _, name in ipairs(a.ns.Names:Expand()) do
    if not absent[name] then a.G[name] = a.G[name] or {} end
  end
  for _, name in ipairs(a.ns.Names.api or {}) do
    if not absent[name] then a.G[name] = a.G[name] or {} end
  end
  for _, m in ipairs(a.ns.Names.methods) do
    local obj = a.G[m.object]
    if obj and (m.object .. ":" .. m.method) ~= absentMethod then obj[m.method] = function() end end
  end
end

function T.expands_patterns(load)
  load = engineOnly(load)
  local a = load()
  local names = a.ns.Names:Expand()
  for i = 1, 4 do
    assert(contains(names, "PartyMemberFrame" .. i), "PartyMemberFrame" .. i)
  end
  assert(not contains(names, "PartyMemberFrame5"))
  assert(not contains(names, "PartyMemberFrame%d"))
  assert(contains(names, "TargetFrame_CheckClassification"), "functions are part of the expansion")
end

function T.records_missing(load)
  load = engineOnly(load)
  local a = load()
  local loaded = {}
  a.G.LoadAddOn = function(name) loaded[#loaded + 1] = name end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  populate(a, { Boss3TargetFrame = true }, "PlayerFrame:SetUserPlaced")
  a.world:Fire("PLAYER_LOGIN")

  local probe = a.G.BetterMoPFramesDB.probe
  assert(probe, "no probe result saved")
  assert(contains(probe.missing, "Boss3TargetFrame"), "missing frame not recorded")
  assert(contains(probe.missing, "PlayerFrame:SetUserPlaced"), "missing method not recorded")
  assert(#probe.missing == 2, "unexpected missing: " .. table.concat(probe.missing, ","))
  assert(probe.present == #a.ns.Names:Expand() + #a.ns.Names.api - 1)
  assert(type(probe.at) == "number")
  assert(contains(loaded, "Blizzard_ArenaUI"), "arena addon not loaded before probing")
  assert(a.ns.ProbePlate, "nameplate probe missing")
end

function T.probe_checks_api_list(load)
  load = engineOnly(load)
  local a = load()
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  populate(a, { InterfaceOptions_AddCategory = true })
  a.G.InterfaceOptions_AddCategory = nil
  a.world:Fire("PLAYER_LOGIN")
  local probe = a.G.BetterMoPFramesDB.probe
  assert(contains(probe.missing, "InterfaceOptions_AddCategory"), "api name not probed")
  assert(#probe.missing == 1, "unexpected missing: " .. table.concat(probe.missing, ","))
end

return T
