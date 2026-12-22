local _, ns = ...

-- Finds Blizzard's 5.4.8 nameplates (WorldFrame children named NamePlate%d) and hands each to the
-- styling code once. Plate layout follows TidyPlates 6.14 for 50400; Dev/Probe.lua records the real one.
local Nameplates = ns:NewModule("Nameplates", { enabled = true })
ns.Nameplates = Nameplates
Nameplates.plates, Nameplates.callbacks, Nameplates.count = {}, {}, 0

local BLOCKERS = { "Plater", "TidyPlates", "Kui_Nameplates", "ElvUI" }
function Nameplates:Blocker()
  for _, name in ipairs(BLOCKERS) do
    if IsAddOnLoaded(name) then return name end
  end
end
function Nameplates:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end

function Nameplates:OnPlate(fn) self.callbacks[#self.callbacks + 1] = fn end

function Nameplates:Each(fn)
  for plate, parts in pairs(self.plates) do fn(plate, parts) end
end

local function isPlate(frame)
  local name = frame.GetName and frame:GetName()
  if not name or not name:find("^NamePlate%d") then return false end
  local _, names = frame:GetChildren()
  local text = names and names:GetRegions()
  return text ~= nil and text:GetObjectType() == "FontString"
end

local function parts(plate)
  local bars, names = plate:GetChildren()
  local health, cast = bars:GetChildren()
  local p = { bars = bars, names = names, health = health, cast = cast }
  p.threat, p.border, p.highlight, p.level, p.skull, p.raid, p.elite = bars:GetRegions()
  p.name = names:GetRegions()
  p.castBorder, p.shield, p.icon, p.spell, p.shadow = select(2, cast:GetRegions())
  return p
end

function Nameplates:Add(plate)
  local p = parts(plate)
  self.plates[plate] = p
  if ns.ProbePlate then ns.ProbePlate(plate, p) end
  for _, fn in ipairs(self.callbacks) do fn(plate, p) end
end

-- Walks WorldFrame's children only when their number changed: plates are created once and reused.
function Nameplates:Scan()
  if not self.active then return end
  local world = _G["WorldFrame"]
  local count = world:GetNumChildren()
  if count == self.count then return end
  self.count = count
  for i = 1, count do
    local frame = select(i, world:GetChildren())
    if not self.plates[frame] and isPlate(frame) then self:Add(frame) end
  end
end

local scanner = CreateFrame("Frame")
scanner:SetScript("OnUpdate", function() Nameplates:Scan() end)

-- Enemy players are told apart by their class-coloured bars, so the client's setting goes on with the
-- module; it goes back off only if this addon was the one that switched it on.
local function classColors(on)
  ns.Secure:Run("nameplates:classcolor", function()
    if on and GetCVar("ShowClassColorInNameplate") ~= "1" then
      SetCVar("ShowClassColorInNameplate", "1")
      ns.db.plateClassWritten = true
    elseif not on and ns.db.plateClassWritten then
      SetCVar("ShowClassColorInNameplate", "0")
      ns.db.plateClassWritten = nil
    end
  end)
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  Nameplates.active = Nameplates:Active()
  classColors(Nameplates.active)
  if not Nameplates.active then scanner:Hide() end
end)
