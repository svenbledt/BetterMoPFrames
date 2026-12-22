local T = {}

local function fakeTooltip(a, name)
  local tt = a.world:MakeFrame(name)
  tt.lines = {}
  function tt:AddLine(text, r, g, b) self.lines[#self.lines + 1] = { text, r, g, b } end
  function tt:AddDoubleLine(l, r) self.lines[#self.lines + 1] = { l .. " " .. r } end
  function tt:NumLines() return #self.lines end
  function tt:GetUnit() return a.tipName, a.tipUnit end
  function tt:SetOwner(owner, anchor) self.owner, self.anchor = owner, anchor end
  function tt:SetUnitBuff() end
  function tt:SetUnitDebuff() end
  function tt:SetUnitAura() end
  function tt:GetSpell() return "Fireball", "", a.spellId end
  tt.border = { 1, 1, 1 }
  function tt:SetBackdropBorderColor(r, g, b) self.border = { r, g, b } end
  function tt:GetBackdropBorderColor() return unpack(self.border) end
  return tt
end

local function boot(load, before)
  local a = load()
  local G = a.G
  a.tip = fakeTooltip(a, "GameTooltip")
  fakeTooltip(a, "ItemRefTooltip")
  local bar = a.world:MakeFrame("GameTooltipStatusBar")
  function bar:SetStatusBarColor(r, g, b) self.color = { r, g, b } end
  a.world:MakeFontString("GameTooltipTextLeft1")
  G.GameTooltip_SetDefaultAnchor = function(tooltip, parent)
    tooltip:SetOwner(parent, "ANCHOR_NONE")
    tooltip:ClearAllPoints()
    tooltip:SetPoint("BOTTOMRIGHT", G.UIParent, "BOTTOMRIGHT", -13, 64)
  end
  G.RAID_CLASS_COLORS = { MAGE = { r = 0.41, g = 0.8, b = 0.94 }, WARRIOR = { r = 0.78, g = 0.61, b = 0.43 } }
  G.UnitExists = function(unit) return unit == "player" or (a.units and a.units[unit] ~= nil) end
  G.UnitIsPlayer = function(unit) return a.units and a.units[unit] and a.units[unit].class ~= nil end
  G.UnitClass = function(unit)
    local u = a.units and a.units[unit]
    return u and u.class, u and u.class
  end
  local unitName = G.UnitName
  G.UnitName = function(unit)
    local u = a.units and a.units[unit]
    if u then return u.name end
    return unitName(unit)
  end
  G.UnitReaction = function() return 2 end
  G.UnitAura = function(_, index)
    if index == 1 then return "Arcane Brilliance", "", "", 0, nil, 0, 0, "party1", nil, nil, 1459 end
  end
  if before then before(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

local function hover(a, unit)
  a.tipUnit, a.tipName = unit, a.units[unit] and a.units[unit].name
  a.tip:GetScript("OnTooltipSetUnit")(a.tip)
end

local function hasLine(tt, needle)
  for _, l in ipairs(tt.lines) do
    if tostring(l[1]):find(needle, 1, true) then return true end
  end
end

function T.tooltip_class_colours_name_and_border(load)
  local a = boot(load)
  a.units = { mouseover = { name = "Jaina", class = "MAGE" } }
  hover(a, "mouseover")
  local r, g, b = a.G.GameTooltipTextLeft1:GetTextColor()
  assert(r == 0.41 and g == 0.8 and b == 0.94, "name not class coloured")
  local br, bg = a.tip:GetBackdropBorderColor()
  assert(br == 0.41 and bg == 0.8, "border not class coloured")
  assert(a.G.GameTooltipStatusBar.color[1] == 0.41, "health bar not class coloured")
end

function T.tooltip_target_line(load)
  local a = boot(load)
  a.units = { mouseover = { name = "Jaina", class = "MAGE" }, mouseovertarget = { name = "Thrall", class = "WARRIOR" } }
  hover(a, "mouseover")
  assert(hasLine(a.tip, "Thrall"), "no target line")
  a.tip.lines = {}
  a.ns.UF:Set("tooltip", "options.target", false, "look")
  hover(a, "mouseover")
  assert(not hasLine(a.tip, "Thrall"), "target line with the option off")
end

function T.tooltip_no_unit(load)
  local a = boot(load)
  a.units = {}
  a.tipUnit, a.tipName = nil, nil
  a.tip:GetScript("OnTooltipSetUnit")(a.tip)
  assert(#a.tip.lines == 0, "lines added without a unit")
end

function T.tooltip_anchor_moves_to_our_spot(load)
  local a = boot(load)
  a.G.GameTooltip_SetDefaultAnchor(a.tip, a.G.UIParent)
  local _, rel = a.tip:GetPoint(1)
  assert(rel == a.G.BetterMoPFramesTooltipAnchor, "tooltip not on our anchor")
end

function T.tooltip_cursor_anchor(load)
  local a = boot(load)
  a.ns.UF:Set("tooltip", "options.cursor", true, "look")
  a.G.GameTooltip_SetDefaultAnchor(a.tip, a.G.UIParent)
  assert(a.tip.anchor == "ANCHOR_CURSOR", "tooltip not at the cursor")
end

function T.tooltip_spell_id_and_caster_lines(load)
  local a = boot(load)
  a.units = { party1 = { name = "Jaina", class = "MAGE" } }
  a.tip:SetUnitBuff("player", 1)
  assert(hasLine(a.tip, "1459"), "no spell id on the aura")
  assert(hasLine(a.tip, "Jaina"), "no caster on the aura")
  a.tip.lines = {}
  a.spellId = 133
  a.tip:GetScript("OnTooltipSetSpell")(a.tip)
  assert(hasLine(a.tip, "133"), "no spell id on the spell")
  a.tip.lines = {}
  a.ns.UF:Set("tooltip", "options.ids", false, "look")
  a.tip:SetUnitBuff("player", 1)
  assert(not hasLine(a.tip, "1459"), "spell id with the option off")
end

-- Plater too: the nameplate module reads unit tooltips for quest mobs, which is not the tooltip skin.
function T.tooltip_untouched_when_module_off(load)
  local a = boot(load, function(a) a.G.IsAddOnLoaded = function(n) return n == "TipTac" or n == "Plater" end end)
  assert(a.tip:GetScript("OnTooltipSetUnit") == nil, "hooked with TipTac loaded")
  assert(a.tip.backdrop == nil, "restyled with TipTac loaded")
end

-- Owner screenshot 2026-12-22: another ID addon's "SpellID: 117666" line plus ours showed the ID twice.
function T.tooltip_spell_id_not_doubled(load)
  local a = boot(load)
  a.units = {}
  a.tip.lines = { { "SpellID:" } }
  a.G.GameTooltipTextLeft1:SetText("SpellID:")
  a.world:MakeFontString("GameTooltipTextRight1"):SetText("1459")
  a.tip:SetUnitBuff("player", 1)
  assert(not hasLine(a.tip, "Spell ID:"), "spell id added a second time")
end

return T
