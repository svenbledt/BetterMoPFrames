-- Minimal 5.4.8 client stand-in. Grow it only with API the addon actually calls,
-- and only with behaviour verified in game.
local M = {}

function M.newWorld()
  local world = { frames = {} }
  local G = setmetatable({}, { __index = _G })
  G._G = G
  world.G = G

  local aliases = {
    strmatch = string.match, strfind = string.find, strsub = string.sub, strlen = string.len,
    strlower = string.lower, strupper = string.upper, strrep = string.rep, strbyte = string.byte,
    strchar = string.char, format = string.format, gsub = string.gsub, gmatch = string.gmatch,
    tinsert = table.insert, tremove = table.remove, sort = table.sort,
    floor = math.floor, ceil = math.ceil, abs = math.abs, min = math.min, max = math.max,
  }
  for k, v in pairs(aliases) do G[k] = v end
  G.wipe = function(t) for k in pairs(t) do t[k] = nil end return t end

  local function newFrame(kind, name)
    local f = { kind = kind, name = name, scripts = {}, events = {} }
    function f:SetScript(script, fn) self.scripts[script] = fn end
    function f:GetScript(script) return self.scripts[script] end
    function f:RegisterEvent(event) self.events[event] = true end
    function f:UnregisterEvent(event) self.events[event] = nil end
    function f:IsEventRegistered(event) return self.events[event] == true end
    world.frames[#world.frames + 1] = f
    if name then G[name] = f end
    return f
  end

  G.CreateFrame = function(kind, name) return newFrame(kind, name) end
  G.UIParent = newFrame("Frame", "UIParent")

  world.player, world.realm, world.inCombat = "Tester", "Whitemane", false
  G.UnitName = function(unit)
    if unit == "player" then return world.player end
  end
  G.GetRealmName = function() return world.realm end
  G.InCombatLockdown = function() return world.inCombat end
  world.specGroup = 1
  G.GetActiveSpecGroup = function() return world.specGroup end
  G.GetNumSpecGroups = function() return 2 end
  G.time = os.time
  G.LoadAddOn = function() end

  function world:Fire(event, ...)
    for _, f in ipairs(self.frames) do
      if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
  end

  return world
end

return M
