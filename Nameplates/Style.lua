local _, ns = ...

-- Restyles each plate Plates.lua finds: Blizzard's bars keep their values, their art becomes retail.
-- Pads and margins follow DragonUI's retail_chrome.lua (MIT).
local Style = {}
ns.PlateStyle = Style
local A = ns.PlateAtlas

local BG_PAD = { 2, 3, 6, 6 }
local SEL_PAD, CAST_PAD = 4, 3
local MOUSEOVER_ALPHA = 0.25
local MARK = { elite = "Nameplates\\elite-icon", rare = "Nameplates\\rare-icon" }
local MARK_SIZE, MARK_GAP = 16, 4

local function layoutFill(p)
  local health = p.health
  local lo, hi = health:GetMinMaxValues()
  local value = health:GetValue() or 0
  local fraction = (hi and lo and hi > lo) and (value - lo) / (hi - lo) or 1
  local w, h = health:GetWidth(), health:GetHeight()
  A.LayoutSlice(p.fill, "barFill", health, w * math.max(0, math.min(1, fraction)), h, 0, 0, 0, 0)
end

local function colorFill(p)
  local r, g, b = p.health:GetStatusBarColor()
  if r ~= p.r or g ~= p.g or b ~= p.b then
    p.r, p.g, p.b = r, g, b
    A.ColorSlice(p.fill, r, g, b)
  end
end

local function castState(p)
  local fill = p.shield:IsShown() and A.CAST_FILL.uninterruptible or A.CAST_FILL.standard
  if p.castFill ~= fill then
    p.castFill = fill
    p.cast:SetStatusBarTexture(A.Media(fill))
  end
end

function Style.Layout(p)
  local health, cast = p.health, p.cast
  local w, h = health:GetWidth(), health:GetHeight()
  A.LayoutSlice(p.bg, "barBg", health, w, h, BG_PAD[1], BG_PAD[2], BG_PAD[3], BG_PAD[4])
  A.LayoutSlice(p.selected, "selected", health, w, h, SEL_PAD, SEL_PAD, SEL_PAD, SEL_PAD)
  A.LayoutSlice(p.castFrame, "castFrame", cast, cast:GetWidth(), cast:GetHeight(), CAST_PAD, CAST_PAD, CAST_PAD, CAST_PAD)
  layoutFill(p)
  colorFill(p)
  castState(p)
end

function Style.Apply(plate, p)
  for _, region in ipairs({ p.threat, p.border, p.highlight, p.castBorder }) do
    if region then region:SetTexture(nil) end
  end
  p.health:GetStatusBarTexture():SetAlpha(0)
  p.bg = A.CreateSlice(p.health, "BACKGROUND")
  p.fill = A.CreateSlice(p.health, "ARTWORK")
  p.selected = A.CreateSlice(p.health, "OVERLAY")
  p.castFrame = A.CreateSlice(p.cast, "OVERLAY")
  A.ShowSlice(p.bg, true)
  A.ShowSlice(p.fill, true)
  A.ShowSlice(p.castFrame, true)
  A.ShowSlice(p.selected, false)
  if p.shield then
    A.Apply(p.shield, "castShield")
    p.shield:SetSize(10, 12)
  end
  for _, region in ipairs({ p.level, p.skull, p.elite }) do
    if region then region:SetAlpha(0) end
  end
  -- The client resets the level's alpha; a near-zero width (TidyPlates' 5.4.8 trick) leaves nothing to draw.
  if p.level then p.level:SetWidth(0.001) end
  p.mark = p.health:CreateTexture(nil, "OVERLAY")
  p.mark:SetSize(MARK_SIZE, MARK_SIZE)
  p.mark:SetPoint("RIGHT", p.health, "LEFT", -MARK_GAP, 0)
  p.mark:Hide()
  p.mouse = p.health:CreateTexture(nil, "OVERLAY")
  p.mouse:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-BarFill")
  p.mouse:SetAllPoints(p.health)
  p.mouse:SetAlpha(MOUSEOVER_ALPHA)
  p.mouse:Hide()
  p.health:HookScript("OnValueChanged", function() layoutFill(p) end)
  p.cast:HookScript("OnShow", function() castState(p) end)
  plate:HookScript("OnShow", function() Style.Layout(p) end)
  Style.Layout(p)
end

-- The stock dragon stays hidden but still tells elite (and, by its file, rare) apart.
function Style.Mark(p)
  local stock = p.elite
  if not stock or not stock:IsShown() then
    p.mark:Hide()
    return
  end
  local file = tostring(stock:GetTexture() or "")
  p.mark:SetTexture(A.Media(file:find("[Rr]are") and MARK.rare or MARK.elite))
  p.mark:Show()
end

-- Target and mouseover have no event per plate in 5.4.8: the target is the plate the client
-- leaves at full alpha, the mouseover the one whose stock highlight is shown. Read ten times a second.
function Style:Sync()
  local hasTarget = UnitExists("target")
  ns.Nameplates:Each(function(plate, p)
    if p.bg and plate:IsShown() then
      A.ShowSlice(p.selected, hasTarget and plate:GetAlpha() > 0.99)
      if p.highlight:IsShown() then p.mouse:Show() else p.mouse:Hide() end
      colorFill(p)
      Style.Mark(p)
    end
  end)
end

local ticker, elapsed = CreateFrame("Frame"), 0
ticker:SetScript("OnUpdate", function(_, dt)
  elapsed = elapsed + dt
  if elapsed < 0.1 then return end
  elapsed = 0
  if ns.Nameplates.active then Style:Sync() end
end)

ns.Nameplates:OnPlate(function(plate, p) Style.Apply(plate, p) end)
