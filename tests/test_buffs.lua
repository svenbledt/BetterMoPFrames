local T = {}

-- Blizzard's buff world as BuffFrame.lua (build 18414) leaves it: buttons made, filled and shown.
local function boot(load, before)
  local a = load()
  local w, G = a.world, a.G
  w:MakeFrame("PlayerFrame").unit = "player"
  w:MakeFrame("BuffFrame").numEnchants = 0
  w:MakeFrame("ConsolidatedBuffs"):Hide()
  w:MakeFrame("TemporaryEnchantFrame")
  for i = 1, 3 do
    w:MakeFrame("TempEnchant" .. i):Hide()
    w:MakeTexture("TempEnchant" .. i .. "Border"):SetVertexColor(0.5, 0, 1)
  end
  a.casters = {}
  G.UnitAura = function(unit, i, filter)
    local c = a.casters[i]
    if not c then return nil end
    return "Buff" .. i, "", "icon", 0, nil, 60, c[2], c[1]
  end
  G.BUFF_ACTUAL_DISPLAY, G.DEBUFF_ACTUAL_DISPLAY = 0, 0
  G.BuffFrame_UpdateAllBuffAnchors = function() end
  G.TemporaryEnchantFrame_Update = function() end
  a.buffs = function(n)
    for i = 1, n do
      local b = G["BuffButton" .. i] or w:MakeFrame("BuffButton" .. i)
      b:SetID(i)
      b:Show()
    end
    G.BUFF_ACTUAL_DISPLAY = n
  end
  a.debuffs = function(n)
    for i = 1, n do
      local d = G["DebuffButton" .. i] or w:MakeFrame("DebuffButton" .. i)
      if not G["DebuffButton" .. i .. "Border"] then w:MakeTexture("DebuffButton" .. i .. "Border") end
      G["DebuffButton" .. i .. "Border"]:SetVertexColor(0.2, 0.6, 1)
      d:SetID(i)
      d:Show()
    end
    G.DEBUFF_ACTUAL_DISPLAY = n
  end
  a.update = function() G.BuffFrame_UpdateAllBuffAnchors() end
  if before then before(a) end
  w:Fire("ADDON_LOADED", "BetterMoPFrames")
  w:Fire("PLAYER_LOGIN")
  return a
end

local function point(f)
  local p, rel, rp, x, y = f:GetPoint(1)
  return p, rel, rp, x, y
end

function T.buffs_fill_rows_from_the_anchor(load)
  local a = boot(load)
  a.buffs(14)
  a.update()
  local anchor = a.G.BetterMoPFramesBuffAnchor
  local p, rel, _, x, y = point(a.G.BuffButton1)
  assert(p == "TOPRIGHT" and rel == anchor and x == 0 and y == 0, "first buff not at the anchor's corner")
  local _, _, _, x2 = point(a.G.BuffButton2)
  assert(x2 == -36, "second buff not 30 + 6 px left: " .. tostring(x2))
  local _, _, _, x13, y13 = point(a.G.BuffButton13)
  assert(x13 == 0 and y13 == -45, "13th buff not first of row two: " .. tostring(x13) .. "," .. tostring(y13))
  assert(a.G.BuffButton1:GetNumPoints() == 1, "stock anchor left on the button")
end

function T.tray_and_enchants_lead_the_row(load)
  local a = boot(load)
  a.G.ConsolidatedBuffs:Show()
  a.G.BuffFrame.numEnchants = 1
  a.G.TempEnchant1:Show()
  a.buffs(1)
  a.update()
  local _, _, _, xc = point(a.G.ConsolidatedBuffs)
  local _, _, _, xe = point(a.G.TempEnchant1)
  local _, _, _, xb = point(a.G.BuffButton1)
  assert(xc == 0 and xe == -36 and xb == -72, "order not tray, enchant, buff")
end

function T.debuffs_sit_below_the_last_buff_row(load)
  local a = boot(load)
  a.buffs(13)
  a.debuffs(2)
  a.update()
  local _, rel, _, x, y = point(a.G.DebuffButton1)
  assert(rel == a.G.BetterMoPFramesBuffAnchor and x == 0, "debuff row not at the anchor")
  assert(y == -45 - 60, "debuffs not 60 below the last buff row: " .. tostring(y))
  local ring = a.ns.AuraBorder(a.G.DebuffButton1)
  local r, g, b = ring:GetVertexColor()
  assert(r == 0.2 and g == 0.6 and b == 1, "retail border not tinted by dispel type")
  assert(a.G.DebuffButton1Border.alpha == 0, "stock debuff border still drawn")
end

function T.collapse_hides_buffs_and_keeps_debuffs(load)
  local a = boot(load)
  a.buffs(3)
  a.debuffs(1)
  a.update()
  local toggle = a.G.BetterMoPFramesBuffToggle
  assert(toggle and toggle:IsShown(), "no collapse button")
  toggle:GetScript("OnClick")(toggle)
  a.update()
  assert(not a.G.BuffButton1:IsShown() and not a.G.BuffButton3:IsShown(), "buffs still shown collapsed")
  assert(a.G.DebuffButton1:IsShown(), "debuffs hidden with the buffs")
  assert(a.ns.UF:Get("buffs", "options.collapsed") == true, "collapsed state not saved")
end

function T.row_cap_hides_the_rest(load)
  local a = boot(load)
  a.ns.UF:Set("buffs", "grid.buffsPerRow", 4, "look")
  a.ns.UF:Set("buffs", "grid.buffRows", 1, "look")
  a.buffs(6)
  a.update()
  assert(a.G.BuffButton4:IsShown() and not a.G.BuffButton5:IsShown(), "row cap not applied")
end

function T.mine_first_order(load)
  local a = boot(load)
  a.casters = { { "party1", 0 }, { "player", 0 }, { "raid3", 0 } }
  a.buffs(3)
  a.ns.UF:Set("buffs", "options.order", "player_first", "look")
  a.update()
  local _, _, _, x2 = point(a.G.BuffButton2)
  local _, _, _, x1 = point(a.G.BuffButton1)
  assert(x2 == 0 and x1 == -36, "own buff not first")
end

function T.separate_enchants_use_their_anchor(load)
  local a = boot(load)
  a.ns.UF:Set("buffs", "options.separate", true, "look")
  a.G.BuffFrame.numEnchants = 1
  a.G.TempEnchant1:Show()
  a.buffs(1)
  a.update()
  local _, rel = point(a.G.TempEnchant1)
  local _, _, _, xb = point(a.G.BuffButton1)
  assert(rel == a.G.BetterMoPFramesEnchantAnchor, "enchant not on its own anchor")
  assert(xb == 0, "buff still leaves room for the enchant")
end

function T.buffs_untouched_with_elvui(load)
  local a = boot(load, function(a) a.G.IsAddOnLoaded = function(n) return n == "ElvUI" end end)
  a.buffs(2)
  a.update()
  assert(a.G.BuffButton1:GetNumPoints() == 0, "buff moved with ElvUI loaded")
  assert(a.G.BetterMoPFramesBuffToggle == nil, "collapse button made with ElvUI loaded")
end

function T.expanding_shows_buffs_again(load)
  local a = boot(load)
  a.buffs(2)
  a.update()
  local toggle = a.G.BetterMoPFramesBuffToggle
  toggle:GetScript("OnClick")(toggle)
  toggle:GetScript("OnClick")(toggle)
  assert(a.G.BuffButton1:IsShown() and a.G.BuffButton2:IsShown(), "buffs stay hidden after expanding")
end

-- BBF shared/buffDurationFont.lua: font, size and outline of the buff/debuff timers.
function T.duration_text_takes_the_chosen_font(load)
  local a = boot(load)
  a.buffs(1)
  local text = a.world:MakeFontString("BuffButton1Duration")
  text:SetFont("Fonts\\FRIZQT__.TTF", 10, "")
  local UF = a.ns.UF
  UF:Set("buffs", "options.durationFont", "Morpheus", "look")
  UF:Set("buffs", "options.durationSize", 14, "look")
  UF:Set("buffs", "options.durationOutline", "THICKOUTLINE", "look")
  a.update()
  local path, size, flags = text:GetFont()
  assert(path == a.G.LibStub("LibSharedMedia-3.0"):Fetch("font", "Morpheus"), "duration font not applied")
  assert(size == 14 and flags == "THICKOUTLINE", "duration size/outline not applied")
  UF:Set("buffs", "options.durationFont", "", "look")
  UF:Set("buffs", "options.durationSize", 0, "look")
  UF:Set("buffs", "options.durationOutline", "", "look")
  a.update()
  path, size, flags = text:GetFont()
  assert(path == "Fonts\\FRIZQT__.TTF" and size == 10 and flags == "", "stock duration font not restored")
end

return T
