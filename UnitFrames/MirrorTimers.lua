-- Breath, fatigue and feign-death bars (MirrorTimer1-3, MirrorTimer.xml 18414) in the retail castbar art, as
-- DragonflightUI's Castbar/MirrorTimer.mixin.lua (MIT, (c) Karl-Heinz Schneider) draws them: fill per timer
-- type, label at the left and "time / max" at the right. Blizzard's frames are restyled, not replaced.
local _, ns = ...

local ART = "Castbar\\uicastingbar2x"
local FILLS = { BREATH = "Castbar\\CastingBarCrafting2", EXHAUSTION = "Castbar\\CastingBarStandard2",
  DEATH = "Castbar\\CastingBarStandard2", FEIGNDEATH = "Castbar\\CastingBarChannel" }
local BAR_W, BAR_H = 195, 12
local STOCK_FILL = "Interface\\TargetingFrame\\UI-StatusBar"

ns.Settings:RegisterMovable({
  key = "mirror", frame = "MirrorTimer1", label = "Breath and fatigue bars",
  defaults = { point = { "TOP", "UIParent", "TOP", 0, -96 }, options = { retail = true, showTime = true } },
}, "screen", "Breath and fatigue bars")
ns.Settings:Register("mirror", {
  { key = "options.retail", kind = "check", label = "Retail castbar look", group = "castbar", scope = "look" },
  { key = "options.showTime", kind = "check", label = "Time left / total", group = "castbar", scope = "look" },
})

local function opt(key) return ns.UF:Get("mirror", "options." .. key) end
local function on() return ns.UF.db ~= nil and opt("retail") end

local skinned = {}

local function backing(f)
  for _, r in ipairs({ f:GetRegions() }) do
    if r:GetObjectType() == "Texture" and not r:GetName() and r:GetDrawLayer() == "BACKGROUND" then return r end
  end
end

local function timeText(f)
  local s = skinned[f]
  local bar = _G[f:GetName() .. "StatusBar"]
  if not (s and bar) then return end
  local _, max = bar:GetMinMaxValues()
  local show = opt("showTime") and f.timer and max and max > 0
  s.time:SetText(show and ("%.0f / %.0f"):format(bar:GetValue(), max) or "")
end

local function paint(f)
  local s = skinned[f]
  local bar = _G[f:GetName() .. "StatusBar"]
  if not (s and bar) then return end
  bar:SetStatusBarTexture(ns.UF.Media(FILLS[f.timer] or FILLS.EXHAUSTION))
  bar:SetStatusBarColor(1, 1, 1)
  timeText(f)
end

local function skin(f)
  local name = f:GetName()
  local bar, text, border = _G[name .. "StatusBar"], _G[name .. "Text"], _G[name .. "Border"]
  if not (bar and text and border) or skinned[f] then return end
  local s = { back = backing(f), bar = { bar:GetWidth(), bar:GetHeight() },
    textPoints = {}, textFont = text:GetFontObject() }
  for i = 1, text:GetNumPoints() do s.textPoints[i] = { text:GetPoint(i) } end
  if not s.bg then
    s.bg = bar:CreateTexture(nil, "BACKGROUND")
    s.bg:SetTexture(ns.UF.Media(ART))
    s.bg:SetTexCoord(0.0009765625, 0.4130859375, 0.3671875, 0.41796875)
    s.bg:SetPoint("TOPLEFT", bar, "TOPLEFT", -1, 1)
    s.bg:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 1, -1)
    s.frame = bar:CreateTexture(nil, "OVERLAY")
    s.frame:SetTexture(ns.UF.Media(ART))
    s.frame:SetTexCoord(0.412109375, 0.828125, 0.001953125, 0.060546875)
    s.frame:SetPoint("TOPLEFT", bar, "TOPLEFT", -2, 2)
    s.frame:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 2, -2)
    s.time = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    s.time:SetPoint("RIGHT", bar, "RIGHT", -6, 0)
  end
  skinned[f] = s
  border:SetAlpha(0)
  if s.back then s.back:SetAlpha(0) end
  s.bg:Show()
  s.frame:Show()
  s.time:Show()
  bar:SetSize(BAR_W, BAR_H)
  text:SetFontObject(GameFontHighlightSmall)
  text:ClearAllPoints()
  text:SetPoint("LEFT", bar, "LEFT", 6, 0)
  paint(f)
end

local function unskin(f)
  local s = skinned[f]
  if not s then return end
  skinned[f] = nil
  local name = f:GetName()
  local bar, text = _G[name .. "StatusBar"], _G[name .. "Text"]
  _G[name .. "Border"]:SetAlpha(1)
  if s.back then s.back:SetAlpha(1) end
  s.bg:Hide()
  s.frame:Hide()
  s.time:Hide()
  bar:SetSize(s.bar[1], s.bar[2])
  bar:SetStatusBarTexture(STOCK_FILL)
  local c = f.timer and MirrorTimerColors[f.timer]
  if c then bar:SetStatusBarColor(c.r, c.g, c.b) end
  if s.textFont then text:SetFontObject(s.textFont) end
  text:ClearAllPoints()
  for _, p in ipairs(s.textPoints) do text:SetPoint(unpack(p)) end
end

local hooked = {}

local function refresh()
  for i = 1, 3 do
    local f = _G["MirrorTimer" .. i]
    if f then
      if on() then skin(f) else unskin(f) end
      if not hooked[f] then
        hooked[f] = true
        f:HookScript("OnUpdate", timeText)
      end
    end
  end
end

-- MirrorTimer_Show re-tints the bar in its stock colour on every start.
ns:RegisterEvent("PLAYER_LOGIN", function()
  hooksecurefunc("MirrorTimer_Show", function()
    for i = 1, 3 do
      local f = _G["MirrorTimer" .. i]
      if f and skinned[f] then paint(f) end
    end
  end)
  refresh()
end)
hooksecurefunc(ns.UF, "Restyle", function(_, key) if key == "mirror" then refresh() end end)
hooksecurefunc(ns.UF, "OnProfileChanged", refresh)
