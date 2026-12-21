local addonName, ns = ...

ns.name = addonName
ns.modules = {}
ns.moduleOrder = {}

local eventFrame = CreateFrame("Frame")
local handlers = {}

-- Each handler runs under xpcall so one module's error cannot skip the rest;
-- the error handler runs inside the failing call, keeping the stack for error addons.
eventFrame:SetScript("OnEvent", function(_, event, ...)
  local list = handlers[event]
  if not list then return end
  local n, args, fn = select("#", ...), { ... }, nil
  local function call() return fn(event, unpack(args, 1, n)) end
  for i = 1, #list do
    fn = list[i]
    xpcall(call, geterrorhandler())
  end
end)

function ns:RegisterEvent(event, fn)
  local list = handlers[event]
  if not list then
    list = {}
    handlers[event] = list
    eventFrame:RegisterEvent(event)
  end
  list[#list + 1] = fn
end

-- OnInitialize runs at ADDON_LOADED once mod.db is bound; OnEnable waits for
-- PLAYER_LOGIN because unit and Blizzard frames are not ready before it.
function ns:NewModule(name, defaults)
  assert(not self.modules[name], "duplicate module " .. tostring(name))
  local mod = { name = name, defaults = defaults or {} }
  self.modules[name] = mod
  self.moduleOrder[#self.moduleOrder + 1] = name
  return mod
end

function ns:EachModule(method, ...)
  for _, name in ipairs(self.moduleOrder) do
    local mod = self.modules[name]
    if mod[method] then mod[method](mod, ...) end
  end
end

ns:RegisterEvent("ADDON_LOADED", function(_, loaded)
  if loaded ~= addonName then return end
  ns:LoadDB()
  ns:EachModule("OnInitialize")
end)

ns:RegisterEvent("PLAYER_LOGIN", function()
  ns:SettleProfile()
  ns:EachModule("OnEnable")
end)
