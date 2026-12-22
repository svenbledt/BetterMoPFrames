-- BetterBlizzFrames package E: combo points, totems, eclipse and chi options on the existing skins.
local T = {}

-- ComboFrame.xml / TotemFrame.xml / EclipseBarFrame.xml / MonkHarmonyBar.xml as build 18414 names them.
local function boot(load, before)
  local a = load()
  local w, G = a.world, a.G
  w:MakeFrame("ComboFrame")
  for i = 1, 5 do
    local point = w:MakeFrame("ComboPoint" .. i)
    point:SetParent(G.ComboFrame)
    point:CreateTexture("ComboPoint" .. i .. "Highlight", "ARTWORK")
    point:CreateTexture("ComboPoint" .. i .. "Shine", "OVERLAY")
  end
  a.points, a.fading = 0, {}
  G.GetComboPoints = function() return a.points end
  G.UIFrameFadeRemoveFrame = function(f) a.fading[f] = nil end
  G.ComboFrame_Update = function()
    if a.points > 0 then
      G.ComboFrame:Show()
      for i = 1, 5 do
        if i <= a.points then a.fading[G["ComboPoint" .. i .. "Highlight"]] = true end
      end
    else
      G.ComboFrame:Hide()
    end
  end
  w:MakeFrame("TotemFrame")
  for i = 1, 4 do
    local t = w:MakeFrame("TotemFrameTotem" .. i)
    t:CreateFontString("TotemFrameTotem" .. i .. "Duration")
    w:MakeFrame("TotemFrameTotem" .. i .. "IconCooldown")
  end
  w:MakeFrame("EclipseBarFrame")
  w:MakeFontString("EclipseBarFramePowertext")
  local chi = w:MakeFrame("MonkHarmonyBar")
  chi:CreateTexture(nil, "BACKGROUND")
  chi:CreateTexture(nil, "BORDER")
  G.UnitClass = function() return "Rogue", "ROGUE" end
  G.RAID_CLASS_COLORS = { ROGUE = { r = 1, g = 0.96, b = 0.41 } }
  G.UnitExists = function(unit) return unit == "player" or (unit == "target" and a.target) end
  G.UnitCanAttack = function() return true end
  G.GetSpellInfo = function(id) if id == 115189 then return "Anticipation" end end
  G.UnitBuff = function(_, name)
    if name == "Anticipation" and a.anticipation then return name, "", "", a.anticipation end
  end
  if before then before(a) end
  w:Fire("ADDON_LOADED", "BetterMoPFrames")
  w:Fire("PLAYER_LOGIN")
  return a
end

local function update(a, points)
  a.points = points
  a.G.ComboFrame_Update()
end

function T.combo_points_untouched_by_default(load)
  local a = boot(load)
  update(a, 2)
  assert(a.fading[a.G.ComboPoint1Highlight], "fade cancelled by default")
  local r, g, b = a.G.ComboPoint1Highlight:GetVertexColor()
  assert(r == 1 and g == 1 and b == 1, "recoloured by default")
end

function T.combo_points_instant(load)
  local a = boot(load)
  a.ns.UF:Set("target", "combo.instant", true, "look")
  update(a, 3)
  assert(not a.fading[a.G.ComboPoint2Highlight], "highlight still fading in")
  assert(a.G.ComboPoint3Highlight:GetAlpha() == 1 and a.G.ComboPoint4Highlight:GetAlpha() == 0, "wrong lit points")
  assert(a.G.ComboPoint1Shine:GetAlpha() == 0, "shine kept")
end

function T.combo_points_class_colour(load)
  local a = boot(load)
  a.ns.UF:Set("target", "combo.classColor", true, "look")
  update(a, 1)
  local r, g = a.G.ComboPoint1Highlight:GetVertexColor()
  assert(r == 1 and g == 0.96, "not class coloured")
  a.ns.UF:Set("target", "combo.classColor", false, "look")
  r, g = a.G.ComboPoint1Highlight:GetVertexColor()
  assert(g == 1, "colour not handed back")
end

function T.combo_points_anticipation_blue(load)
  local a = boot(load)
  a.ns.UF:Set("target", "combo.anticipation", true, "look")
  a.anticipation = 2
  update(a, 5)
  local r1, _, b1 = a.G.ComboPoint2Highlight:GetVertexColor()
  local r3 = a.G.ComboPoint3Highlight:GetVertexColor()
  assert(b1 == 1 and r1 < 0.5, "anticipation stack not blue")
  assert(r3 == 1, "point past the stacks recoloured")
  a.anticipation = nil
  a.world:Fire("UNIT_AURA", "player")
  assert(a.G.ComboPoint2Highlight:GetVertexColor() == 1, "blue left after the stacks went")
end

function T.combo_points_always_shown(load)
  local a = boot(load)
  a.ns.UF:Set("target", "combo.always", true, "look")
  a.target = true
  update(a, 0)
  assert(a.G.ComboFrame:IsShown(), "empty points hidden with a target")
  assert(a.G.ComboPoint1Highlight:GetAlpha() == 0, "empty point lit")
  a.target = nil
  update(a, 0)
  assert(not a.G.ComboFrame:IsShown(), "shown without a target")
end

function T.totem_timer_swipe_and_scale(load)
  local a = boot(load)
  a.ns.UF:Set("player", "options.totemTimer", false, "look")
  a.ns.UF:Set("player", "options.totemSwipe", false, "look")
  a.ns.UF:Set("player", "options.totemScale", 1.3, "look")
  assert(a.G.TotemFrameTotem2Duration:GetAlpha() == 0, "timer shown")
  assert(a.G.TotemFrameTotem3IconCooldown:GetAlpha() == 0, "swipe shown")
  assert(a.G.TotemFrame:GetScale() == 1.3, "totems not scaled")
  a.ns.UF:Reset("player")
  assert(a.G.TotemFrameTotem2Duration:GetAlpha() == 1, "timer not back")
end

function T.eclipse_text_and_chi_background(load)
  local a = boot(load)
  a.ns.UF:Set("classres_EclipseBarFrame", "options.hideText", true, "look")
  assert(a.G.EclipseBarFramePowertext:GetAlpha() == 0, "eclipse text shown")
  a.ns.UF:Set("classres_MonkHarmonyBar", "options.hideBackground", true, "look")
  for _, r in ipairs({ a.G.MonkHarmonyBar:GetRegions() }) do
    assert(r:GetAlpha() == 0, "chi background shown")
  end
  a.ns.UF:Set("classres_MonkHarmonyBar", "options.hideBackground", false, "look")
  assert(select(1, a.G.MonkHarmonyBar:GetRegions()):GetAlpha() == 1, "chi background not back")
end

-- BBF Maelstrom Weapon points: five pips from the stacks of buff 53817, shown while there are any.
function T.maelstrom_weapon_points(load)
  local a = boot(load, function(a)
    a.stacks = 0
    a.G.UnitClass = function() return "Shaman", "SHAMAN" end
    a.G.GetSpellInfo = function(id) if id == 53817 then return "Maelstrom Weapon" end end
    a.G.UnitBuff = function(_, name)
      if name == "Maelstrom Weapon" and a.stacks > 0 then return name, "", "icon", a.stacks end
    end
  end)
  local f = a.G.BetterMoPFramesMaelstrom
  assert(f, "no Maelstrom frame")
  a.ns.UF:Set("classres_Maelstrom", "options.enabled", true, "look")
  assert(not f:IsShown(), "shown without stacks")
  a.stacks = 3
  a.ns.Maelstrom.Update()
  assert(f:IsShown(), "not shown with stacks")
  local lit = 0
  for _, pip in ipairs(f.pips) do if pip.fill:IsShown() then lit = lit + 1 end end
  assert(lit == 3, "lit pips: " .. lit)
  a.ns.UF:Set("classres_Maelstrom", "options.enabled", false, "look")
  assert(not f:IsShown(), "shown with the option off")
end

return T
