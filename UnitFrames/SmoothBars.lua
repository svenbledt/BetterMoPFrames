-- Smooth health and power bars, after BetterBlizzFrames' smoothBars.lua (used with permission). 5.4.8 has no
-- StatusBar interpolation, so a fill texture inside the bar (under its text, like the stock fill) glides to
-- each new value, cropped the way a StatusBar crops its fill.
local _, ns = ...

local UF = ns.UF
local SPEED = 10

local BARS = {
  player = { "PlayerFrameHealthBar", "PlayerFrameManaBar" },
  target = { "TargetFrameHealthBar", "TargetFrameManaBar" },
  focus = { "FocusFrameHealthBar", "FocusFrameManaBar" },
}

local overlays, paths, on = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" }),
  setmetatable({}, { __mode = "k" })
UF.SmoothOverlays = overlays

local function draw(ov)
  local lo, hi = ov.lo or 0, ov.hi or 0
  local frac = hi > lo and math.max(0, math.min(1, ((ov.value or 0) - lo) / (hi - lo))) or 0
  ov.width = ov.bar:GetWidth()
  local w = ov.width * frac
  if w <= 0 then ov.tex:Hide() return end
  ov.tex:SetWidth(w)
  ov.tex:SetTexCoord(0, frac, 0, 1)
  ov.tex:SetAlpha(1)
  ov.tex:Show()
end

-- 5.4.8 does not fire OnSizeChanged for an anchored child, and a full bar gets no SetValue to redraw it.
local function glide(ov, elapsed)
  if ov.bar:GetWidth() ~= ov.width then draw(ov) end
  local cur, goal = ov.value, ov.goal
  if not (goal and cur) or cur == goal then return end
  local step = (goal - cur) * math.min(1, elapsed * SPEED)
  if math.abs(goal - cur) < 0.5 or math.abs(step) < 0.01 then ov:SetValue(goal) else ov:SetValue(cur + step) end
end

-- 5.4.8's GetStatusBarTexture can name our own texture (seen in game), so the stock fill is the one read
-- before ours existed unless the bar hands back another.
local function stockFill(ov)
  local fill = ov.bar:GetStatusBarTexture()
  if fill and fill ~= ov.tex then ov.fill = fill end
  return ov.fill
end

local function mirror(bar)
  local ov = overlays[bar]
  local fill = stockFill(ov)
  ov.tex:SetTexture(paths[bar] or (fill and fill:GetTexture()) or "Interface\\TargetingFrame\\UI-StatusBar")
  ov.tex:SetVertexColor(bar:GetStatusBarColor())
  if on[bar] and fill then fill:SetAlpha(0) end
end

local function unitOf(bar)
  local owner = bar:GetParent()
  return bar.unit or (owner and owner.unit)
end

local function setup(bar)
  if overlays[bar] then return overlays[bar] end
  local ov = CreateFrame("Frame", nil, bar)
  ov:SetAllPoints(bar)
  ov.bar = bar
  ov.fill = bar:GetStatusBarTexture()
  ov.tex = bar:CreateTexture(nil, "ARTWORK", nil, 1)
  ov.tex:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
  ov.tex:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 0)
  function ov:SetValue(v)
    self.value = v
    draw(self)
  end
  function ov:GetValue() return self.value end
  function ov:SetMinMaxValues(lo, hi)
    self.lo, self.hi = lo, hi
    draw(self)
  end
  ov:SetScript("OnUpdate", glide)
  overlays[bar] = ov
  hooksecurefunc(bar, "SetStatusBarTexture", function(_, path)
    paths[bar] = path
    if on[bar] then mirror(bar) end
  end)
  hooksecurefunc(bar, "SetStatusBarColor", function() if on[bar] then mirror(bar) end end)
  hooksecurefunc(bar, "SetMinMaxValues", function(_, lo, hi)
    if on[bar] then ov:SetMinMaxValues(lo, hi) end
  end)
  hooksecurefunc(bar, "SetValue", function(_, value)
    if not on[bar] then return end
    local guid = UnitGUID(unitOf(bar) or "")
    ov.goal = bar:GetValue() or value
    if guid ~= ov.guid then
      ov.guid = guid
      ov:SetValue(ov.goal)
    end
  end)
  return ov
end

local function enable(bar)
  local ov = setup(bar)
  on[bar] = true
  local lo, hi = bar:GetMinMaxValues()
  if lo and hi then ov:SetMinMaxValues(lo, hi) end
  ov.goal = bar:GetValue()
  ov.guid = UnitGUID(unitOf(bar) or "")
  if ov.goal then ov:SetValue(ov.goal) end
  mirror(bar)
  ov:Show()
  draw(ov)
end

local function disable(bar)
  if not on[bar] then return end
  on[bar] = nil
  overlays[bar]:Hide()
  overlays[bar].tex:Hide()
  local fill = stockFill(overlays[bar])
  if fill then fill:SetAlpha(1) end
end

UF.restylers[#UF.restylers + 1] = function(skin)
  local names = BARS[skin.key]
  if not names then return end
  local want = UF:Get(skin.key, "options.smoothBars") == true
  for _, name in ipairs(names) do
    local bar = _G[name]
    if bar then
      if want then enable(bar) else disable(bar) end
    end
  end
end

for key in pairs(BARS) do
  local d = UF.byKey[key] and UF.byKey[key].defaults
  if d then
    d.options = d.options or {}
    d.options.smoothBars = false
    ns.Settings:Register(key, { { key = "options.smoothBars", kind = "check", label = "Smooth bar changes",
      group = "style", scope = "look" } })
  end
end
