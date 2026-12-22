-- Retail party/raid pins on the world map: DragonUI's modules/worldmap/grouppins.lua (MIT, (c) NeticSoul).
-- 5.4.8 already draws class-coloured blips (WorldMapButton_OnUpdate re-crops each .icon every frame), so the
-- retail circle or class emblem is our own texture over the pin, the stock icon kept but transparent.
local _, ns = ...

local UI = ns.WorldMapUI
local CIRCLE, DOT = ns.UF.Media("WorldMap\\whitecircle-raidblips"), ns.UF.Media("WorldMap\\whitedotcircle-raidblips")
local EMBLEMS = "Interface\\TargetingFrame\\UI-Classes-Circles"
local FULL = { 0, 1, 0, 1 }
-- Retail's GroupMembersDataProvider sizes, in window units; the stock pin is 16 in the canvas's.
local SIZES, STOCK_SIZE = { icon = 17, party = 11, raid = 8.25 }, 16
local PVP_INACTIVE = { r = 0.5, g = 0.2, b = 0.8 }
local POLL = 0.2
local NAME_HEALTH = "%s |cffb3b3b3%s|r"

local Pins = { all = {}, party = {}, owners = {}, since = 0 }
UI.groupPins = Pins

local function style() return UI.Opt("groupPins") end

local function factor()
  return WorldMapFrame:GetEffectiveScale() / WorldMapButton:GetEffectiveScale()
end

-- Returns texture, crop, size key and colour; nil leaves the stock blip.
local function lookFor(pin, who)
  local _, class = UnitClass(who)
  if not class then return end
  if style() == "icon" then
    local c = CLASS_ICON_TCOORDS[class]
    if c then return EMBLEMS, c, "icon" end
    return
  end
  local color = RAID_CLASS_COLORS[class]
  if not color then return end
  if Pins.party[pin] then return CIRCLE, FULL, "party", color end
  -- In a raid your own subgroup carries the centre dot and the rest draw smaller.
  if pin.unit and UnitInParty(pin.unit) then return DOT, FULL, "party", color end
  return CIRCLE, FULL, "raid", color
end

local function stock(pin)
  pin.bmfPin:Hide()
  pin.icon:SetAlpha(1)
  pin:SetSize(STOCK_SIZE, STOCK_SIZE)
end

local function dress(pin)
  local over = pin.bmfPin
  if not over then return end
  local who = pin.unit or pin.name
  Pins.owners[pin] = who
  local tex, crop, size, color
  if style() ~= "blizzard" and who then tex, crop, size, color = lookFor(pin, who) end
  if not tex then return stock(pin) end
  over:SetTexture(tex)
  over:SetTexCoord(crop[1], crop[2], crop[3], crop[4])
  local px = SIZES[size] * factor()
  pin:SetSize(px, px)
  pin.icon:SetAlpha(0)
  over:Show()
  local c = (who and PlayerIsPVPInactive(who)) and PVP_INACTIVE or color
  if c then over:SetVertexColor(c.r, c.g, c.b) else over:SetVertexColor(1, 1, 1) end
end

-- When a raid member leaves the map the later pins shift to other units with no fresh OnShow.
local function poll(_, elapsed)
  Pins.since = Pins.since + elapsed
  if Pins.since < POLL then return end
  Pins.since = 0
  for _, pin in ipairs(Pins.all) do
    if pin:IsShown() and Pins.owners[pin] ~= (pin.unit or pin.name) then dress(pin) end
  end
end

local function dressAll()
  wipe(Pins.owners)
  for _, pin in ipairs(Pins.all) do dress(pin) end
end

local roster = {}
local function fillRoster()
  wipe(roster)
  roster[UnitName("player") or ""] = "player"
  local prefix = IsInRaid() and "raid" or "party"
  for i = 1, GetNumGroupMembers() do
    local unit = prefix .. i
    local name = UnitName(unit)
    if name then roster[name] = unit end
  end
end

local function decorate(line)
  local unit = roster[line]
  if not unit then return end
  local _, class = UnitClass(unit)
  local c = class and RAID_CLASS_COLORS[class]
  local name = c and format("|cff%02x%02x%02x%s|r", c.r * 255, c.g * 255, c.b * 255, line) or line
  local health = UnitIsDeadOrGhost(unit) and DEAD
    or format("%d%%", 100 * UnitHealth(unit) / math.max(UnitHealthMax(unit), 1))
  return format(NAME_HEALTH, name, health)
end

-- Blizzard writes every hovered name as one line of TextLeft1, so only whole lines are matched.
local function decorateTooltip()
  if style() == "blizzard" then return end
  local tip = WorldMapTooltip
  local text = _G[tip:GetName() .. "TextLeft1"]:GetText()
  if not text then return end
  fillRoster()
  tip:SetText((text:gsub("[^\n]+", decorate)))
  tip:Show()
end

local function collect(prefix, party)
  local i = 1
  while _G[prefix .. i] do
    local pin = _G[prefix .. i]
    pin.bmfPin = pin:CreateTexture(nil, "OVERLAY")
    pin.bmfPin:SetAllPoints(pin)
    pin.bmfPin:Hide()
    if party then Pins.party[pin] = true end
    Pins.all[#Pins.all + 1] = pin
    i = i + 1
  end
end

local function build()
  collect("WorldMapParty", true)
  collect("WorldMapRaid", false)
  Pins.driver = CreateFrame("Frame", nil, WorldMapFrame)
  Pins.driver:SetScript("OnUpdate", poll)
  hooksecurefunc("WorldMapUnit_Update", dress)
  hooksecurefunc("WorldMapUnit_OnEnter", decorateTooltip)
  ns:RegisterEvent("GROUP_ROSTER_UPDATE", function() if Pins.driver then dressAll() end end)
end

local function restyle()
  if not Pins.driver then return end
  Pins.driver:SetShown(style() ~= "blizzard")
  dressAll()
end

UI:AddPart({ Build = build, Restyle = restyle, Layout = restyle })
