local T = {}

-- MirrorTimer.xml / MirrorTimer.lua (build 18414): three timer frames, MirrorTimer_Show picks one and colours it.
local function mirrorWorld(a)
  local G = a.G
  G.MirrorTimerColors = { BREATH = { r = 0, g = 0.5, b = 1 }, EXHAUSTION = { r = 1, g = 0.9, b = 0 },
    DEATH = { r = 1, g = 0.7, b = 0 }, FEIGNDEATH = { r = 1, g = 0.7, b = 0 } }
  for i = 1, 3 do
    local name = "MirrorTimer" .. i
    local f = a.world:MakeFrame(name)
    f:SetSize(206, 26)
    local back = f:CreateTexture(nil, "BACKGROUND")
    back:SetTexture(0, 0, 0, 0.5)
    f:CreateFontString(name .. "Text")
    f:CreateTexture(name .. "Border", "OVERLAY"):SetTexture("Interface\\CastingBar\\UI-CastingBar-Border")
    local bar = G.CreateFrame("StatusBar", name .. "StatusBar", f)
    bar:SetSize(195, 13)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    f.back = back
    f:Hide()
  end
  G.MirrorTimer_Show = function(timer, value, maxvalue, _, _, label)
    local f = G.MirrorTimer1
    f.timer, f.value = timer, value / 1000
    G.MirrorTimer1Text:SetText(label)
    local c = G.MirrorTimerColors[timer]
    G.MirrorTimer1StatusBar:SetMinMaxValues(0, maxvalue / 1000)
    G.MirrorTimer1StatusBar:SetValue(f.value)
    G.MirrorTimer1StatusBar:SetStatusBarColor(c.r, c.g, c.b)
    f:Show()
  end
end

local function boot(load)
  local a = load()
  mirrorWorld(a)
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

-- Owner 2026-12-23: the breath bar kept the stock look; DragonflightUI draws mirror timers in the castbar art.
function T.breath_bar_in_retail_castbar_art(load)
  local a = boot(load)
  local G = a.G
  G.MirrorTimer_Show("BREATH", 45000, 60000, -1, 0, "Breath")
  local f, bar = G.MirrorTimer1, G.MirrorTimer1StatusBar
  assert(G.MirrorTimer1Border:GetAlpha() == 0 and f.back:GetAlpha() == 0, "stock border or backing kept")
  assert(tostring(bar.statusBarTexture):find("CastingBarCrafting2", 1, true), "breath fill not the retail art")
  local c = bar.statusBarColor
  assert(c[1] == 1 and c[2] == 1 and c[3] == 1, "stock blue tint left on the art")
  local p, rel = G.MirrorTimer1Text:GetPoint(1)
  assert(p == "LEFT" and rel == bar, "label not inside the bar")
  G.MirrorTimer_Show("EXHAUSTION", 10000, 60000, -1, 0, "Fatigue")
  assert(tostring(bar.statusBarTexture):find("CastingBarStandard2", 1, true), "fatigue fill not the standard art")
  a.ns.UF:Set("mirror", "options.retail", false, "look")
  assert(G.MirrorTimer1Border:GetAlpha() == 1 and f.back:GetAlpha() == 1, "stock look not restored")
  assert(bar.statusBarTexture == "Interface\\TargetingFrame\\UI-StatusBar", "stock fill not restored")
end

return T
