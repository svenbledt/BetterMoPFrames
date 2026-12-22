-- Records at login which UnitFrames/Names.lua entries exist in this client, into
-- BetterMoPFramesDB.probe, so the registry can be checked without a chat paste.
local _, ns = ...

local function probe()
  for _, addon in ipairs(ns.Names.addons) do LoadAddOn(addon) end
  local missing, present = {}, 0
  for _, name in ipairs(ns.Names:Expand()) do
    if _G[name] == nil then
      missing[#missing + 1] = name
    else
      present = present + 1
    end
  end
  for _, name in ipairs(ns.Names.api) do
    if _G[name] == nil then
      missing[#missing + 1] = name
    else
      present = present + 1
    end
  end
  for _, m in ipairs(ns.Names.methods) do
    local obj = _G[m.object]
    if obj == nil or type(obj[m.method]) ~= "function" then
      missing[#missing + 1] = m.object .. ":" .. m.method
    end
  end
  local layers = {}
  for _, name in ipairs({ "PlayerPVPIcon", "PlayerStatusTexture", "PlayerRestIcon", "PlayerPortrait" }) do
    local r = _G[name]
    local parent = type(r) == "table" and r.GetParent and r:GetParent()
    if parent and r.GetDrawLayer then
      local layer, sub = r:GetDrawLayer()
      layers[name] = { parent = parent:GetName() or "?", level = parent:GetFrameLevel(), layer = layer, sub = sub }
    end
  end
  local micro = {}
  for _, name in ipairs({ "CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton",
    "AchievementMicroButton", "QuestLogMicroButton", "GuildMicroButton", "PVPMicroButton", "LFDMicroButton",
    "CompanionsMicroButton", "EJMicroButton", "StoreMicroButton", "MainMenuMicroButton", "HelpMicroButton" }) do
    local b = _G[name]
    if type(b) == "table" and b.IsShown then
      local tip = b.tooltipText
      micro[#micro + 1] = name .. " shown=" .. tostring(b:IsShown()) .. " x=" .. tostring(b.GetLeft and b:GetLeft())
        .. " tip=" .. tostring(tip)
    end
  end
  ns.db.probe = { at = time(), missing = missing, present = present, layers = layers, micro = micro }
  ns.db.petTrace = nil
end

ns:RegisterEvent("PLAYER_LOGIN", probe)

-- First nameplate seen: object types of its children and regions, to check the TidyPlates layout.
local function types(...)
  local out = {}
  for i = 1, select("#", ...) do
    local o = select(i, ...)
    out[i] = o and o.GetObjectType and o:GetObjectType() or "?"
  end
  return out
end

function ns.ProbePlate(plate)
  if not ns.db or not ns.db.probe or ns.db.probe.plates then return end
  local bars, names = plate:GetChildren()
  local rec = { name = plate:GetName(), children = plate:GetNumChildren(), plateRegions = types(plate:GetRegions()) }
  if bars then rec.bars = { children = types(bars:GetChildren()), regions = types(bars:GetRegions()) } end
  if names then rec.names = { regions = types(names:GetRegions()) } end
  if bars then
    local _, cast = bars:GetChildren()
    if cast then rec.cast = { regions = types(cast:GetRegions()) } end
  end
  ns.db.probe.plates = rec
end

-- Five seconds after login, once every layout pass is done: the game menu button as drawn.
local function lateProbe()
  local b = _G["MainMenuMicroButton"]
  if type(b) ~= "table" or not b.GetNormalTexture then return end
  local n = b:GetNormalTexture()
  local p, rel, rp, x, y = b:GetPoint(1)
  local bar = _G["MainMenuBarPerformanceBar"]
  ns.db.probe.late = {
    point = tostring(p) .. " " .. tostring(rel and rel.GetName and rel:GetName()) .. " " .. tostring(rp) .. " " .. tostring(x) .. " " .. tostring(y),
    size = tostring(b:GetWidth()) .. "x" .. tostring(b:GetHeight()),
    right = tostring(b:GetRight()) .. " of " .. tostring(UIParent:GetRight()),
    normal = n and (tostring(n:GetTexture()) .. " a=" .. tostring(n:GetAlpha()) .. " shown=" .. tostring(n:IsShown())
      .. " tc=" .. table.concat({ tostring((n:GetTexCoord())) }, ",")) or "none",
    enabled = tostring(b:IsEnabled()),
    bar = bar and (tostring(bar:GetAlpha()) .. " " .. tostring(bar:IsShown())) or "none",
  }
end

local waited, waiter = 0, CreateFrame("Frame")
ns:RegisterEvent("PLAYER_LOGIN", function()
  waiter:SetScript("OnUpdate", function(self, elapsed)
    waited = waited + elapsed
    if waited < 5 then return end
    self:SetScript("OnUpdate", nil)
    lateProbe()
  end)
end)
