-- Smooth bars (BBF smoothBars.lua; 5.4.8 has no StatusBar interpolation, so an overlay glides).
local T = {}

local function boot(load)
  local a = load()
  local w = a.world
  local f = w:MakeFrame("PlayerFrame", true)
  f.unit = "player"
  w:MakeFrame("PlayerFrameHealthBar")
  w:MakeFrame("PlayerFrameManaBar")
  a.G.UnitPowerType = function() return 0, "MANA" end
  a.guid = "Player-1"
  a.G.UnitGUID = function() return a.guid end
  w:Fire("ADDON_LOADED", "BetterMoPFrames")
  w:Fire("PLAYER_LOGIN")
  return a
end

local function tick(ov, seconds)
  for _ = 1, math.floor(seconds / 0.02) do ov.scripts.OnUpdate(ov, 0.02) end
end

function T.health_glides_to_its_new_value(load)
  local a = boot(load)
  local bar, UF = a.G.PlayerFrameHealthBar, a.ns.UF
  bar:SetMinMaxValues(0, 100)
  bar:SetValue(100)
  UF:Set("player", "options.smoothBars", true, "look")
  local ov = UF.SmoothOverlays[bar]
  assert(ov and ov:IsShown(), "no smooth overlay")
  assert(ov:GetValue() == 100, "overlay not at the bar's value")
  assert(bar:GetStatusBarTexture():GetAlpha() == 0, "stock fill still drawn under the overlay")
  bar:SetValue(40)
  assert(ov:GetValue() == 100, "jumped instead of gliding")
  tick(ov, 0.05)
  local mid = ov:GetValue()
  assert(mid < 100 and mid > 40, "not part-way after a frame: " .. tostring(mid))
  tick(ov, 1)
  assert(math.abs(ov:GetValue() - 40) < 0.01, "did not arrive: " .. tostring(ov:GetValue()))
end

function T.new_unit_snaps_instead_of_gliding(load)
  local a = boot(load)
  local bar, UF = a.G.PlayerFrameHealthBar, a.ns.UF
  bar:SetMinMaxValues(0, 100)
  bar:SetValue(100)
  UF:Set("player", "options.smoothBars", true, "look")
  a.guid = "Player-2"
  bar:SetValue(10)
  assert(UF.SmoothOverlays[bar]:GetValue() == 10, "glided across a unit change")
end

function T.off_puts_the_stock_fill_back(load)
  local a = boot(load)
  local bar, UF = a.G.PlayerFrameHealthBar, a.ns.UF
  UF:Set("player", "options.smoothBars", true, "look")
  UF:Set("player", "options.smoothBars", false, "look")
  assert(not UF.SmoothOverlays[bar]:IsShown(), "overlay left on")
  assert(bar:GetStatusBarTexture():GetAlpha() == 1, "stock fill not back")
end

-- At login the bar has no width yet; at full health no value change follows to redraw the fill.
function T.full_bar_draws_once_the_bar_has_a_width(load)
  local a = boot(load)
  local bar, UF = a.G.PlayerFrameHealthBar, a.ns.UF
  bar:SetSize(0, 0)
  bar:SetMinMaxValues(0, 100)
  bar:SetValue(100)
  UF:Set("player", "options.smoothBars", true, "look")
  local ov = UF.SmoothOverlays[bar]
  bar:SetSize(120, 20)
  tick(ov, 0.02)
  assert(ov.tex:IsShown() and ov.tex:GetWidth() == 120, "full bar left empty: " .. tostring(ov.tex:GetWidth()))
end

-- In game (5.4.8) both fills read alpha 0 after a re-skin: GetStatusBarTexture can name our own fill.
function T.reskin_never_hides_the_smooth_fill(load)
  local a = boot(load)
  local bar, UF = a.G.PlayerFrameHealthBar, a.ns.UF
  bar:SetMinMaxValues(0, 100)
  bar:SetValue(100)
  UF:Set("player", "options.smoothBars", true, "look")
  local ov = UF.SmoothOverlays[bar]
  local stock = bar:GetStatusBarTexture()
  bar.GetStatusBarTexture = function() return ov.tex end
  bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  assert(ov.tex:GetAlpha() == 1 and ov.tex:IsShown(), "smooth fill hid itself")
  assert(stock:GetAlpha() == 0, "stock fill shown again")
end

return T
