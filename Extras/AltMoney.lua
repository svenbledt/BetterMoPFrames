-- Every character's gold on the bag money tooltip: DragonUI's altmoney.lua (MIT, (c) NeticSoul).
-- Gold is account data, so it lives beside the profiles (BetterMoPFramesDB.characterMoney), not in one.
local _, ns = ...

local AltMoney = ns.Extras.Module("AltMoney", true)

ns.UF:RegisterSkin({ key = "altMoney", module = "AltMoney", label = "Alt gold",
  defaults = { options = { allRealms = true } } })
ns.Settings:Register("altMoney", {
  { key = "options.allRealms", kind = "check", label = "Characters on other realms too", group = "features",
    scope = "look" },
})

local function realm() return GetRealmName() or "" end
local function me() return UnitName("player") end

local function store()
  if not ns.db then return nil end
  ns.db.characterMoney = ns.db.characterMoney or {}
  return ns.db.characterMoney
end

function AltMoney:Save()
  local s = store()
  if not (s and self:Active()) then return end
  local _, class = UnitClass("player")
  s[realm() .. "|" .. me()] = { copper = GetMoney() or 0, class = class }
end

local function money(copper)
  if GetCVar("colorblindMode") ~= "1" and math.abs(copper) < 2147483648 then return GetCoinTextureString(copper) end
  return ("|cffffd700%dg|r |cffc7c7cf%ds|r |cffeda55f%dc|r"):format(math.floor(copper / 10000),
    math.floor(copper % 10000 / 100), copper % 100)
end

-- Own realm first, then by realm name; richest first within a realm.
local function entries()
  local out, here, all = {}, realm(), ns.UF:Get("altMoney", "options.allRealms")
  for key, data in pairs(store() or {}) do
    local r, name = key:match("^(.-)|(.+)$")
    if name and type(data) == "table" and (all or r == here) then
      out[#out + 1] = { realm = r, name = name, copper = data.copper or 0, class = data.class }
    end
  end
  table.sort(out, function(a, b)
    if a.realm ~= b.realm then
      if a.realm == here or b.realm == here then return a.realm == here end
      return a.realm < b.realm
    end
    if a.copper ~= b.copper then return a.copper > b.copper end
    return a.name < b.name
  end)
  return out, all
end

local function onEnter(self)
  if not AltMoney:Active() then return end
  AltMoney:Save()
  local tt, list, all = _G["GameTooltip"], entries()
  tt:SetOwner(self, "ANCHOR_TOPRIGHT")
  tt:AddLine("Character gold", 1, 0.82, 0)
  local total, last = 0, nil
  for _, e in ipairs(list) do
    if all and e.realm ~= last then
      last = e.realm
      tt:AddLine(e.realm ~= "" and e.realm or UNKNOWN, 0.6, 0.6, 0.6)
    end
    local label = e.name
    if e.name == me() and e.realm == realm() then label = label .. " |cff808080(current)|r" end
    local c = e.class and RAID_CLASS_COLORS[e.class] or { r = 1, g = 1, b = 1 }
    tt:AddDoubleLine(label, money(e.copper), c.r, c.g, c.b, 1, 1, 1)
    total = total + e.copper
  end
  if #list <= 1 then
    tt:AddLine("No other characters recorded yet", 0.6, 0.6, 0.6)
  else
    tt:AddLine(" ")
    tt:AddDoubleLine("Total", money(total), 1, 0.82, 0, 1, 1, 1)
  end
  tt:Show()
end

local function onLeave(self)
  if _G["GameTooltip"]:IsOwned(self) then _G["GameTooltip"]:Hide() end
end

-- Only the backpack shows money, but every container frame has the buttons (ContainerFrame.xml).
local function hook()
  for i = 1, NUM_CONTAINER_FRAMES or 13 do
    for _, part in ipairs({ "Gold", "Silver", "Copper" }) do
      local button = _G["ContainerFrame" .. i .. "MoneyFrame" .. part .. "Button"]
      if button and not button.bmfAltMoney then
        button.bmfAltMoney = true
        button:HookScript("OnEnter", onEnter)
        button:HookScript("OnLeave", onLeave)
      end
    end
  end
end

ns:RegisterEvent("PLAYER_LOGIN", hook)
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_MONEY", "PLAYER_LOGOUT" }) do
  ns:RegisterEvent(event, function() AltMoney:Save() end)
end
