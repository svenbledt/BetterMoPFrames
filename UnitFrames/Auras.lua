-- Target and focus aura icons get the retail icon border. Aura buttons are made
-- on demand by TargetFrame_UpdateAuras, so this hooks it instead of using a skin.
-- With the aura rules on (UnitFrames/Skins/AuraRules.lua) the same hook filters, sizes, sorts and re-lays them;
-- they are plain frames (TargetFrame.xml 18414), so this is safe in combat. Blizzard re-shows them on its next pass.
local _, ns = ...

local BORDER = "Shared\\uiactionbar2x"
local bordered = setmetatable({}, { __mode = "k" })

local function borderFor(button)
  local border = bordered[button]
  if not border then
    border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture(ns.UF.Media(BORDER))
    border:SetTexCoord(0.701171875, 0.880859375, 0.31689453125, 0.36083984375)
    border:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0.25)
    border:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 1.75, -0.75)
    bordered[button] = border
  end
  return border
end
ns.AuraBorder = borderFor
ns.AuraBorders = bordered

local function eachShown(prefix, fn)
  local i = 1
  local button = _G[prefix .. i]
  while button do
    if button:IsShown() then fn(button, prefix .. i) end
    i = i + 1
    button = _G[prefix .. i]
  end
end

local function plain()
  local rules = ns.AuraRules
  return rules and rules.On() and rules.Get("options.plainBorder")
end

local function restyle(frame)
  local name = frame and frame:GetName()
  if not name then return end
  eachShown(name .. "Buff", function(button) borderFor(button) end)
  eachShown(name .. "Debuff", function(button, buttonName)
    local border = borderFor(button)
    local slot = _G[buttonName .. "Border"]
    if slot then
      if plain() then border:SetVertexColor(1, 1, 1) else border:SetVertexColor(slot:GetVertexColor()) end
      slot:SetAlpha(0)
    end
  end)
end

local UNITS = { TargetFrame = "target", FocusFrame = "focus" }
local START_X, START_Y, TOP_Y = 5, 32, -15

-- Reads the aura behind a button the way TargetFrame_UpdateAuras indexed it (same RAID filter rule).
local function auraOf(frame, button, helpful)
  local unit = frame.unit
  local cvar = helpful and SHOW_CASTABLE_BUFFS or SHOW_DISPELLABLE_DEBUFFS
  local filter = (cvar == "1" and UnitCanAssist("player", unit)) and "RAID" or nil
  local name, _, _, _, debuffType, duration, expires, caster, steal, _, id =
    (helpful and UnitBuff or UnitDebuff)(unit, button:GetID(), filter)
  return { name = name, id = id, duration = duration, expires = expires, caster = caster, type = debuffType,
    purgeable = helpful and steal and not UnitIsFriend("player", unit) and true or false,
    friendly = UnitIsFriend("player", unit) and true or false }
end

local function collect(frame, which, kind, list)
  local helpful = kind == "buffs"
  local Rules = ns.AuraRules
  eachShown(frame:GetName() .. which, function(button, buttonName)
    local aura = auraOf(frame, button, helpful)
    local show, info = true, nil
    if aura.name then show, info = Rules.Decide(UNITS[frame:GetName()], kind, aura) end
    Rules.Track(button, aura, true)
    button:EnableMouse(not Rules.Get("options.clickthrough"))
    if not show then
      Rules.Glow(button, nil, false)
      button:Hide()
    else
      list[#list + 1] = { button = button, info = info, mine = Rules.IsMine(aura.caster), purgeable = aura.purgeable,
        duration = aura.duration, expires = aura.expires, order = #list + 1, stealable = _G[buttonName .. "Stealable"] }
    end
  end)
  Rules.Sort(list)
end

local function place(frame, groups)
  local Rules = ns.AuraRules
  local up = frame.buffsOnTop
  local perRow, gapX, gapY = Rules.Get("layout.perRow"), Rules.Get("layout.gapX"), Rules.Get("layout.gapY")
  local x0, y0 = START_X + Rules.Get("layout.x"), (up and TOP_Y or START_Y) + Rules.Get("layout.y")
  local col, cursor, rowTop, rowH = 0, 0, 0, 0
  for g, list in ipairs(groups) do
    if g > 1 and col > 0 then col, cursor, rowTop, rowH = 0, 0, rowTop + rowH + gapY, 0 end
    for _, e in ipairs(list) do
      if col >= perRow then col, cursor, rowTop, rowH = 0, 0, rowTop + rowH + gapY, 0 end
      local size = Rules.Size(e)
      local b = e.button
      b:ClearAllPoints()
      if up then
        b:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", x0 + cursor, y0 + rowTop)
      else
        b:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", x0 + cursor, y0 - rowTop)
      end
      b:SetWidth(size)
      b:SetHeight(size)
      if e.stealable then
        e.stealable:SetSize(size * 24 / 21, size * 24 / 21)
        if Rules.Get("glow.purge") then e.stealable:SetVertexColor(0.35, 0.95, 1) else e.stealable:SetVertexColor(1, 1, 1) end
      end
      Rules.Glow(b, e, true)
      cursor, col, rowH = cursor + size + gapX, col + 1, math.max(rowH, size)
    end
  end
end

local function arrange(frame)
  local Rules = ns.AuraRules
  if not (Rules and frame and UNITS[frame:GetName() or ""] and frame.unit) then return end
  if not Rules.On() then
    for _, which in ipairs({ "Buff", "Debuff" }) do
      eachShown(frame:GetName() .. which, function(button)
        if button.bmfRulesHooked then
          button:EnableMouse(true)
          Rules.Glow(button, nil, false)
        end
      end)
    end
    return
  end
  local buffs, debuffs = {}, {}
  collect(frame, "Buff", "buffs", buffs)
  collect(frame, "Debuff", "debuffs", debuffs)
  if UnitIsFriend("player", frame.unit) then place(frame, { buffs, debuffs }) else place(frame, { debuffs, buffs }) end
end
ns.AuraArrange = arrange

ns:RegisterEvent("PLAYER_LOGIN", function()
  if type(_G.TargetFrame_UpdateAuras) == "function" then
    hooksecurefunc("TargetFrame_UpdateAuras", function(frame)
      restyle(frame)
      arrange(frame)
    end)
  end
end)

-- A rule change re-lays what is shown now; auras it hid come back on Blizzard's next aura update.
hooksecurefunc(ns.UF, "Restyle", function(_, key)
  if key ~= "auras" then return end
  for frameName in pairs(UNITS) do
    local frame = _G[frameName]
    if frame then arrange(frame) end
  end
end)
