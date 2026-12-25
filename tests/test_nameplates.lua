local T = {}

-- A plate built the way TidyPlates 6.14 (50400) reads one; the probe checks it against the client.
local function makePlate(a, n)
  local w = a.world
  local plate = w:MakeFrame("NamePlate" .. n)
  local bars, names = w:MakeFrame(), w:MakeFrame()
  plate.children = { bars, names }
  local health, cast = w:MakeFrame(), w:MakeFrame()
  health.kind, cast.kind = "StatusBar", "StatusBar"
  bars.children = { health, cast }
  local function tex() return w:MakeTexture() end
  local level, name, spell = w:MakeFontString(), w:MakeFontString(), w:MakeFontString()
  level.kind, name.kind, spell.kind = "FontString", "FontString", "FontString"
  level:SetWidth(30)
  bars.textures = { tex(), tex(), tex(), level, tex(), tex(), tex() }
  names.textures = { name }
  cast.textures = { tex(), tex(), tex(), tex(), spell, tex() }
  plate.parts = { bars = bars, names = names, health = health, cast = cast, name = name, level = level,
    threat = bars.textures[1], border = bars.textures[2], highlight = bars.textures[3],
    castBorder = cast.textures[2], shield = cast.textures[3], icon = cast.textures[4], spell = spell }
  for _, t in ipairs({ bars.textures[1], bars.textures[2], bars.textures[3], cast.textures[2], cast.textures[3] }) do
    t:SetTexture("Interface\\Stock")
  end
  cast.textures[3]:Hide()
  health:SetSize(110, 9)
  cast:SetSize(110, 9)
  health:SetMinMaxValues(0, 100)
  health:SetValue(100)
  plate:SetAlpha(1)
  a.G.WorldFrame.children[#a.G.WorldFrame.children + 1] = plate
  return plate
end

local function boot(load, before)
  local a = load()
  a.role = "DAMAGER"
  a.G.GetSpecialization = function() return 1 end
  a.G.GetSpecializationRole = function() return a.role end
  a.world:MakeFrame("WorldFrame")
  a.G.WorldFrame.children = {}
  local other = a.world:MakeFrame("SomeAddonFrame")
  a.G.WorldFrame.children[1] = other
  if before then before(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

function T.finds_new_plates(load)
  local a = boot(load)
  local seen = {}
  a.ns.Nameplates:OnPlate(function(plate) seen[#seen + 1] = plate end)
  local p1 = makePlate(a, 1)
  a.ns.Nameplates:Scan()
  assert(#seen == 1 and seen[1] == p1, "first plate not found")
  local p2 = makePlate(a, 2)
  a.ns.Nameplates:Scan()
  assert(#seen == 2 and seen[2] == p2, "second plate not found, or the first handed out twice")
  assert(a.ns.Nameplates.plates[p1].health == p1.parts.health, "plate parts not mapped")
  assert(a.ns.Nameplates.plates[p1].name == p1.parts.name, "name text not mapped")
end

function T.scan_only_on_new_children(load)
  local a = boot(load)
  makePlate(a, 1)
  a.ns.Nameplates:Scan()
  local walks, world = 0, a.G.WorldFrame
  local getChildren = world.GetChildren
  function world:GetChildren() walks = walks + 1 return getChildren(self) end
  a.ns.Nameplates:Scan()
  a.ns.Nameplates:Scan()
  assert(walks == 0, "walked WorldFrame children without a new child")
end

function T.plates_untouched_when_module_off(load)
  local a = boot(load, function(a) a.G.IsAddOnLoaded = function(n) return n == "Plater" end end)
  local seen = 0
  a.ns.Nameplates:OnPlate(function() seen = seen + 1 end)
  makePlate(a, 1)
  a.ns.Nameplates:Scan()
  assert(seen == 0, "plate handled with Plater loaded")
end

function T.probe_records_plate(load)
  local a = boot(load)
  if not a.ns.ProbePlate then return end -- the release leaves Dev/ out; test_probe checks the source has it
  makePlate(a, 1)
  a.ns.Nameplates:Scan()
  local rec = a.ns.db.probe and a.ns.db.probe.plates
  assert(rec and rec.children == 2, "plate layout not recorded")
  assert(rec.bars and rec.bars.children[1] == "StatusBar", "bar group children not recorded")
  assert(rec.bars.regions[4] == "FontString", "bar group regions not recorded")
  assert(rec.cast and rec.cast.regions[5] == "FontString", "cast bar regions not recorded")
end

local function styledPlate(a, n)
  local plate = makePlate(a, n)
  a.ns.Nameplates:Scan()
  return plate, a.ns.Nameplates.plates[plate]
end

function T.plate_gets_retail_art(load)
  local a = boot(load)
  local plate, p = styledPlate(a, 1)
  for _, k in ipairs({ "threat", "border", "highlight", "castBorder" }) do
    assert(plate.parts[k]:GetTexture() == nil, "stock art kept: " .. k)
  end
  assert(p.bg and p.bg[5]:GetTexture():find("nameplate-bar", 1, true), "no retail capsule behind the health bar")
  assert(plate.parts.health:GetStatusBarTexture():GetAlpha() == 0, "stock health fill still drawn")
  assert(p.fill and p.fill[5]:IsShown(), "no retail health fill")
  assert(tostring(plate.parts.cast.statusBarTexture):find("cast-fill-standard", 1, true), "cast bar not retail")
end

function T.cast_bar_states(load)
  local a = boot(load)
  local plate = styledPlate(a, 1)
  local cast = plate.parts.cast
  plate.parts.shield:Show()
  cast:GetScript("OnShow")(cast)
  assert(tostring(cast.statusBarTexture):find("uninterruptible", 1, true), "uninterruptible fill missing")
  plate.parts.shield:Hide()
  cast:GetScript("OnShow")(cast)
  assert(tostring(cast.statusBarTexture):find("cast-fill-standard", 1, true), "standard fill not back")
end

-- Owner 2026-12-23: enemy channels looked stretched. DragonUI crops the fill to the progress
-- (castbar.lua AttachTextureClipping) and tells a channel by its value counting down.
function T.cast_fill_cropped_and_channel_art(load)
  local a = boot(load)
  local plate = styledPlate(a, 1)
  local cast = plate.parts.cast
  cast:SetMinMaxValues(0, 2)
  cast:GetScript("OnShow")(cast)
  cast:SetValue(0.5)
  cast:SetValue(1)
  local fill = cast:GetStatusBarTexture()
  assert(select(2, fill:GetTexCoord()) == 0.5, "fill art stretched over the bar, not cropped to the progress")
  assert(tostring(cast.statusBarTexture):find("cast-fill-standard", 1, true), "a cast lost its standard fill")
  cast:GetScript("OnShow")(cast)
  cast:SetValue(1.5)
  cast:SetValue(1.2)
  assert(tostring(cast.statusBarTexture):find("cast-fill-channel", 1, true), "a channel kept the cast fill")
  assert(math.abs(select(2, fill:GetTexCoord()) - 0.6) < 1e-9, "channel fill not cropped")
  plate.parts.shield:Show()
  cast:SetValue(1.0)
  assert(tostring(cast.statusBarTexture):find("uninterruptible", 1, true), "shielded channel not uninterruptible")
end

-- In-game probe 2026-12-22: a shielded cast drew its near-white art green. The client tints the bar;
-- DragonUI resets the fill to white (castbar.lua PrepareCastFillTexture) so the art keeps its own colour.
function T.cast_fill_keeps_its_own_colour(load)
  local a = boot(load)
  local plate = styledPlate(a, 1)
  local cast = plate.parts.cast
  cast:SetMinMaxValues(0, 2)
  cast:GetScript("OnShow")(cast)
  cast:SetStatusBarColor(0, 1, 0)
  cast:SetValue(0.4)
  local r, g, b = cast:GetStatusBarColor()
  assert(r == 1 and g == 1 and b == 1, "client tint kept on the cast fill: " .. r .. "," .. g .. "," .. b)
end

-- Retail (DragonUI LayoutCastIconShield): the 10x12 shield takes the spell icon's slot, the icon hides meanwhile.
function T.uninterruptible_shield_takes_the_icon_slot(load)
  local a = boot(load)
  local plate = styledPlate(a, 1)
  local cast, shield, icon = plate.parts.cast, plate.parts.shield, plate.parts.icon
  cast:SetMinMaxValues(0, 2)
  shield:Show()
  cast:GetScript("OnShow")(cast)
  cast:SetValue(0.4)
  local p, rel, rp = shield:GetPoint(1)
  assert(shield:GetNumPoints() == 1 and p == "RIGHT" and rel == icon and rp == "RIGHT", "shield not in the icon slot")
  assert(math.abs(shield:GetHeight() - icon:GetHeight()) < 0.01, "shield not icon-tall")
  assert(icon:GetAlpha() == 0, "icon drawn under the shield")
  shield:Hide()
  cast:SetValue(0.8)
  assert(icon:GetAlpha() == 1, "icon stayed hidden on an interruptible cast")
end

-- Owner 2026-12-23: one frame of the client's own layout when a cast starts (bar lower and wider, big shield).
-- The client re-lays its cast bar after OnShow; the next value tick must put ours back.
function T.client_cast_layout_undone_on_the_next_tick(load)
  local a = boot(load)
  local plate = styledPlate(a, 1)
  local cast, shield, icon, health = plate.parts.cast, plate.parts.shield, plate.parts.icon, plate.parts.health
  cast:SetMinMaxValues(0, 2)
  shield:Show()
  cast:GetScript("OnShow")(cast)
  local w, h = cast:GetWidth(), cast:GetHeight()
  cast:ClearAllPoints()
  cast:SetPoint("TOP", plate, "BOTTOM", 0, -20)
  cast:SetSize(w + 40, h + 6)
  shield:ClearAllPoints()
  shield:SetPoint("LEFT", cast, "LEFT", -30, 0)
  shield:SetSize(32, 32)
  cast:SetValue(0.1)
  local _, rel = cast:GetPoint(1)
  assert(cast:GetNumPoints() == 1 and rel == health, "cast bar left where the client put it")
  assert(cast:GetWidth() == w and cast:GetHeight() == h, "cast bar kept the client's size")
  local _, srel = shield:GetPoint(1)
  assert(srel == icon and math.abs(shield:GetHeight() - icon:GetHeight()) < 0.01, "shield kept the client's layout")
end

function T.cast_icon_and_name_under_bar(load)
  local a = boot(load)
  local plate = styledPlate(a, 1)
  local cast, icon, spell = plate.parts.cast, plate.parts.icon, plate.parts.spell
  local point, rel, relPoint, x, y = icon:GetPoint(1)
  assert(point == "TOPLEFT" and rel == cast and relPoint == "BOTTOMLEFT" and x == 0 and y == -3,
    "icon not hung under the bar's left end: " .. tostring(point) .. " " .. tostring(relPoint))
  assert(icon.width == 11 and icon.height == 11, "icon not 1.2x the cast height: " .. tostring(icon.width))
  assert(icon.texcoord and icon.texcoord[1] == 0.08, "icon edges not cropped")
  point, rel, relPoint = spell:GetPoint(1)
  assert(point == "LEFT" and rel == icon and relPoint == "RIGHT", "spell name not beside the icon")
  assert(spell.justify == "LEFT", "spell name not left-justified")
  assert(spell.font and spell.font[2] == 9 and spell.font[3] == "OUTLINE", "spell name font not 9 outline")
  icon:ClearAllPoints()
  cast:GetScript("OnShow")(cast)
  assert(icon:GetPoint(1) == "TOPLEFT", "icon not re-placed when a cast starts")
end

function T.target_border_follows_target(load)
  local a = boot(load)
  local p1, d1 = styledPlate(a, 1)
  local p2, d2 = styledPlate(a, 2)
  a.G.UnitExists = function(u) return u == "target" or u == "player" end
  p1:SetAlpha(1)
  p2:SetAlpha(0.5)
  a.ns.PlateStyle:Sync()
  assert(d1.selected[5]:IsShown() and not d2.selected[5]:IsShown(), "selection border not on the target")
  p1:SetAlpha(0.5)
  p2:SetAlpha(1)
  a.ns.PlateStyle:Sync()
  assert(d2.selected[5]:IsShown() and not d1.selected[5]:IsShown(), "selection border did not follow the target")
  a.world.inCombat = true
  a.ns.PlateStyle:Sync()
end

-- Owner 2026-12-23: full-health plates drawn empty. The client can change a reused plate's range and value
-- without OnValueChanged reaching us; the sync pass must catch it.
function T.fill_follows_silent_client_changes(load)
  local a = boot(load)
  local plate, p = styledPlate(a, 1)
  local health = plate.parts.health
  health:SetValue(0)
  local function width() return p.fill[4]:GetWidth() + p.fill[5]:GetWidth() + p.fill[6]:GetWidth() end
  assert(not p.fill[5]:IsShown(), "fixture: fill shown at 0")
  health.min, health.max, health.value = 0, 17200, 17200
  a.ns.PlateStyle:Sync()
  assert(p.fill[5]:IsShown(), "full health drawn empty")
  assert(math.abs(width() - health:GetWidth()) < 0.01, "full health drawn as " .. width())
end

-- Owner 2026-12-25: full bar drawn as its two end caps. A plate first seen at a sliver of health has no
-- middle column yet; the middle must still have its texture once the bar grows.
function T.fill_first_laid_out_at_low_health(load)
  local a = boot(load)
  local plate = makePlate(a, 1)
  plate.parts.health:SetValue(2)
  a.ns.Nameplates:Scan()
  local p = a.ns.Nameplates.plates[plate]
  assert(not p.fill[5]:IsShown(), "fixture: middle shown at 2%")
  plate.parts.health:SetValue(100)
  for i = 1, 9 do
    assert(p.fill[i]:IsShown() and p.fill[i]:GetTexture(), "piece " .. i .. " has no texture at full health")
  end
end

function T.recycled_plate_restyled(load)
  local a = boot(load)
  local plate, p = styledPlate(a, 1)
  local health = plate.parts.health
  local full = p.fill[5]:GetWidth()
  plate:Hide()
  health:SetValue(50)
  plate:Show()
  plate:GetScript("OnShow")(plate)
  assert(p.fill[5]:GetWidth() < full, "reused plate kept the old fill")
end

-- Owner 2026-12-22: the stock dragon, skull and level mixed old art into the retail plate.
function T.elite_mark_replaces_stock(load)
  local a = boot(load)
  local plate, p = styledPlate(a, 1)
  local bars = plate.parts.bars
  local level, skull, elite = bars.textures[4], bars.textures[5], bars.textures[7]
  elite:SetTexture("Interface\\Tooltips\\EliteNameplateIcon")
  elite:Show()
  a.ns.PlateStyle:Sync()
  assert(level:GetAlpha() == 0 and skull:GetAlpha() == 0 and elite:GetAlpha() == 0, "stock level/skull/dragon still drawn")
  assert(p.mark:IsShown() and p.mark:GetTexture():find("elite-icon", 1, true), "no retail elite mark")
  elite:SetTexture("Interface\\Tooltips\\RareEliteNameplateIcon")
  a.ns.PlateStyle:Sync()
  assert(p.mark:GetTexture():find("rare-icon", 1, true), "rare shown as elite")
  elite:Hide()
  a.ns.PlateStyle:Sync()
  assert(not p.mark:IsShown(), "mark on a normal mob")
end

-- Owner screenshot 2026-12-22: friendly level numbers kept showing; the client resets the level's alpha.
function T.level_stays_hidden_after_client_reset(load)
  local a = boot(load)
  local plate = styledPlate(a, 1)
  local level = plate.parts.bars.textures[4]
  level:SetAlpha(1)
  a.ns.PlateStyle:Sync()
  assert(level:GetWidth() < 0.01, "level text can still draw after the client resets its alpha")
end

local function fillColor(p) return p.fill[5]:GetVertexColor() end

local function setThreat(plate, r, g, b)
  local glow = plate.parts.bars.textures[1]
  if r then glow:SetVertexColor(r, g, b) glow:Show() else glow:Hide() end
end

function T.reaction_colours(load)
  local a = boot(load)
  local plate, p = styledPlate(a, 1)
  for _, case in ipairs({ { { 1, 0, 0 }, "hostile" }, { { 1, 1, 0 }, "neutral" }, { { 0, 1, 0 }, "friendly" },
    { { 0, 0, 1 }, "friendlyPlayer" }, { { 0.5, 0.5, 0.5 }, "tapped" }, { { 0.41, 0.8, 0.94 }, "enemyPlayer" } }) do
    plate.parts.health:SetStatusBarColor(unpack(case[1]))
    assert(a.ns.PlateStyle.Kind(p) == case[2], "bar colour not read as " .. case[2])
  end
end

function T.threat_colours_by_role(load)
  local a = boot(load)
  local plate, p = styledPlate(a, 1)
  plate.parts.health:SetStatusBarColor(1, 0, 0)
  setThreat(plate, 1, 0, 0)
  a.ns.PlateStyle:Sync()
  local r, g, b = fillColor(p)
  assert(r == 1 and g == 0.6 and b == 0, "dps holding aggro not orange")
  setThreat(plate, 1, 1, 0.47)
  a.ns.PlateStyle:Sync()
  r, g = fillColor(p)
  assert(r == 1 and g == 1, "dps gaining threat not yellow")
  a.role = "TANK"
  setThreat(plate, 1, 0, 0)
  a.ns.PlateStyle:Sync()
  r, g, b = fillColor(p)
  assert(r == 0 and g == 1 and b == 0, "tank holding aggro not green")
  setThreat(plate, nil)
  a.ns.PlateStyle:Sync()
  r, g, b = fillColor(p)
  assert(r == 1 and g == 0 and b == 0, "no threat did not fall back to the bar colour")
end

function T.friendly_elite_no_mark(load)
  local a = boot(load)
  local plate, p = styledPlate(a, 1)
  local elite = plate.parts.bars.textures[7]
  elite:SetTexture("Interface\\Tooltips\\EliteNameplateIcon")
  elite:Show()
  plate.parts.health:SetStatusBarColor(0, 1, 0)
  a.ns.PlateStyle:Sync()
  assert(not p.mark:IsShown(), "friendly elite got a mark")
end

function T.class_cvar_written_once(load)
  local a = boot(load, function(a) a.world.cvars.ShowClassColorInNameplate = "0" end)
  assert(a.world.cvars.ShowClassColorInNameplate == "1", "class colours on plates not switched on")
  assert(a.ns.db.plateClassWritten, "write not remembered")
  local b = boot(load, function(b)
    b.world.cvars.ShowClassColorInNameplate = "1"
    b.G.IsAddOnLoaded = function(n) return n == "Plater" end
  end)
  assert(b.world.cvars.ShowClassColorInNameplate == "1", "a setting we never wrote was switched off")
end

-- Owner 2026-12-22: stock and retail fills tied on ARTWORK, so either could draw on top.
function T.stock_fill_stays_hidden_after_client_reset(load)
  local a = boot(load)
  local plate = styledPlate(a, 1)
  local stock = plate.parts.health:GetStatusBarTexture()
  stock:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-BarFill")
  stock:SetAlpha(1)
  a.ns.PlateStyle:Sync()
  local layer, sub = stock:GetDrawLayer()
  assert(layer == "BACKGROUND" and sub == -8, "stock fill can draw over the retail fill")
  assert(stock:GetAlpha() == 0, "stock fill alpha not re-zeroed")
  assert(stock:GetTexture(), "stock fill left without a texture (draws as solid colour)")
end

function T.options_resize_plates(load)
  local a = boot(load)
  local enemy = styledPlate(a, 1)
  local friend = styledPlate(a, 2)
  enemy.parts.health:SetStatusBarColor(1, 0, 0)
  friend.parts.health:SetStatusBarColor(0, 1, 0)
  a.ns.UF:Set("plateEnemy", "size.width", 180, "look")
  a.ns.UF:Set("plateEnemy", "size.height", 14, "look")
  a.ns.UF:Set("plateEnemy", "text.name", 15, "look")
  a.ns.UF:Set("plateFriendly", "size.width", 90, "look")
  a.ns.UF:Set("plateCast", "size.height", 12, "look")
  assert(enemy.parts.health:GetWidth() == 180 and enemy.parts.health:GetHeight() == 14, "enemy bar not resized")
  assert(select(2, enemy.parts.name:GetFont()) == 15, "enemy name size not applied")
  assert(friend.parts.health:GetWidth() == 90, "friendly bar not resized")
  assert(enemy.parts.cast:GetWidth() == 180 and enemy.parts.cast:GetHeight() == 12, "cast bar does not follow")
end

function T.name_only_friendlies(load)
  local a = boot(load)
  local friend = styledPlate(a, 1)
  friend.parts.health:SetStatusBarColor(0, 1, 0)
  a.ns.UF:Set("plateFriendly", "options.nameOnly", true, "look")
  assert(friend.parts.health:GetAlpha() == 0, "friendly bar shown with name only on")
  friend.parts.health:SetStatusBarColor(1, 0, 0)
  a.ns.PlateStyle:Sync()
  assert(friend.parts.health:GetAlpha() == 1, "reused plate kept the name-only look on an enemy")
end

function T.show_level_option(load)
  local a = boot(load)
  local plate = styledPlate(a, 1)
  plate.parts.health:SetStatusBarColor(1, 0, 0)
  a.ns.UF:Set("plateEnemy", "options.level", true, "look")
  local level = plate.parts.bars.textures[4]
  assert(level:GetWidth() > 0.01, "level still squeezed with the option on")
end

function T.threat_mode_setting(load)
  local a = boot(load)
  local plate, p = styledPlate(a, 1)
  plate.parts.health:SetStatusBarColor(1, 0, 0)
  setThreat(plate, 1, 0, 0)
  a.ns.UF:Set("plateEnemy", "options.threat", "tank", "look")
  local r, g = fillColor(p)
  assert(r == 0 and g == 1, "forced tank colours not used")
  a.ns.UF:Set("plateEnemy", "options.threat", "off", "look")
  r, g = fillColor(p)
  assert(r == 1 and g == 0, "threat colour shown with threat off")
end

function T.profile_switch_restyles_plates(load)
  local a = boot(load)
  local plate = styledPlate(a, 1)
  plate.parts.health:SetStatusBarColor(1, 0, 0)
  a.ns.UF:Set("plateEnemy", "size.width", 200, "look")
  assert(plate.parts.health:GetWidth() == 200)
  assert(a.ns:SetProfile("B"))
  assert(plate.parts.health:GetWidth() == a.ns.UF:Get("plateEnemy", "size.width"), "profile switch kept the old plate size")
end

-- Aura fixtures: UnitAura rows are { name, icon, count, duration, expires, caster, spellId }.
local function auraWorld(a)
  a.guids = { player = "P" }
  a.auras = {}
  a.G.UnitGUID = function(u) return a.guids[u] end
  a.G.UnitAura = function(u, i, filter)
    local row = (a.auras[u] or {})[i]
    if not row then return nil end
    return row[1], "", row[2], row[3], "Magic", row[4], row[5], row[6], false, false, row[7]
  end
  a.G.GetSpellTexture = function(id) return "Interface\\Icons\\Spell" .. id end
end

local function cleu(a, event, src, dst, dstName, spell)
  a.world:Fire("COMBAT_LOG_EVENT_UNFILTERED", 0, event, false, src, "src", 0, 0, dst, dstName, 0, 0, spell, "x", 1, "DEBUFF")
end

function T.unit_scan_fills_store(load)
  local a = boot(load, auraWorld)
  a.world.time = 100
  a.guids.target = "G1"
  a.auras.target = { { "Corruption", "icon1", 0, 18, 115, "player", 172 }, { "Sap", "icon2", 0, 60, 150, "party1", 6770 },
    { "Rend", "icon3", 0, 15, 110, "party1", 772 } }
  a.world:Fire("PLAYER_TARGET_CHANGED")
  local store = a.ns.PlateAuras.Store.G1
  assert(store and store[172] and store[172].expires == 115, "own debuff not stored")
  assert(store[6770], "crowd control from another player not stored")
  assert(not store[772], "another player's debuff stored")
end

function T.combat_log_tracks_own_debuffs(load)
  local a = boot(load, auraWorld)
  a.world.time = 100
  a.guids.target = "G1"
  a.auras.target = { { "Corruption", "icon1", 0, 18, 115, "player", 172 } }
  a.world:Fire("PLAYER_TARGET_CHANGED")
  a.world.time = 200
  cleu(a, "SPELL_AURA_APPLIED", "P", "G2", "Wolf", 172)
  cleu(a, "SPELL_AURA_APPLIED", "P", "G2", "Wolf", 999)
  cleu(a, "SPELL_AURA_APPLIED", "X", "G2", "Wolf", 1234)
  local store = a.ns.PlateAuras.Store.G2
  assert(store[172].duration == 18 and store[172].expires == 218, "learnt duration not used")
  assert(store[999] and store[999].duration == 0, "unknown duration should show with no timer")
  assert(not store[1234], "another player's apply tracked")
  cleu(a, "SPELL_AURA_REMOVED", "P", "G2", "Wolf", 172)
  assert(not store[172], "removed debuff kept")
  a.world:Fire("COMBAT_LOG_EVENT_UNFILTERED", 0, "UNIT_DIED", false, "", "", 0, 0, "G2", "Wolf", 0, 0)
  assert(not a.ns.PlateAuras.Store.G2, "dead unit's auras kept")
end

function T.target_plate_binds_guid(load)
  local a = boot(load, auraWorld)
  local plate = styledPlate(a, 1)
  plate.parts.health:SetStatusBarColor(1, 0, 0)
  a.guids.target = "G1"
  a.G.UnitExists = function(u) return u == "target" or u == "player" end
  a.ns.PlateStyle:Sync()
  assert(a.ns.PlateAuras.guid[plate] == "G1", "target plate not bound")
end

function T.same_name_plates_stay_bare(load)
  local a = boot(load, auraWorld)
  local p1, p2 = styledPlate(a, 1), styledPlate(a, 2)
  p1.parts.name:SetText("Wolf")
  p2.parts.name:SetText("Wolf")
  cleu(a, "SPELL_AURA_APPLIED", "P", "G2", "Wolf", 172)
  assert(not a.ns.PlateAuras.guid[p1] and not a.ns.PlateAuras.guid[p2], "guessed a plate in a same-name pack")
  p2:Hide()
  cleu(a, "SPELL_AURA_APPLIED", "P", "G2", "Wolf", 172)
  assert(a.ns.PlateAuras.guid[p1] == "G2", "only plate with the name not bound")
end

function T.recycled_plate_drops_guid(load)
  local a = boot(load, auraWorld)
  local plate = styledPlate(a, 1)
  a.ns.PlateAuras:Bind(plate, "G1")
  plate:Hide()
  plate:GetScript("OnHide")(plate)
  assert(not a.ns.PlateAuras.guid[plate], "reused plate kept the old mob")
end

local function shownIcons(p)
  local out = {}
  for _, icon in ipairs(p.auraIcons or {}) do
    if icon:IsShown() then out[#out + 1] = icon end
  end
  return out
end

local function debuffedPlate(a)
  local plate, p = styledPlate(a, 1)
  plate.parts.health:SetStatusBarColor(1, 0, 0)
  a.world.time = 100
  a.ns.PlateAuras.Store.G1 = { [172] = { icon = "i172", count = 0, duration = 18, expires = 118 },
    [980] = { icon = "i980", count = 3, duration = 24, expires = 110 } }
  a.ns.PlateAuras:Bind(plate, "G1")
  return plate, p
end

function T.plate_shows_own_debuff_icons(load)
  local a = boot(load, auraWorld)
  local _, p = debuffedPlate(a)
  local icons = shownIcons(p)
  assert(#icons == 2, "expected two icons, got " .. #icons)
  assert(icons[1].tex:GetTexture() == "i980", "soonest-expiring debuff not first")
  assert(icons[1].count:GetText() == "3" and icons[2].count:GetText() == "", "stack count wrong")
  assert(icons[1].time:GetText() == "10", "time text wrong: " .. tostring(icons[1].time:GetText()))
  -- 14 of 24 s gone: the shade covers 14/24 of the 20 px icon, from the top.
  assert(math.abs(icons[1].swipe:GetHeight() - 20 * 14 / 24) < 0.01, "countdown shade wrong")
  assert(icons[1].swipe:GetPoint(1) == "TOPLEFT", "shade not growing from the top")
end

function T.icons_follow_settings(load)
  local a = boot(load, auraWorld)
  local _, p = debuffedPlate(a)
  a.ns.UF:Set("plateAuras", "size.icon", 30, "look")
  a.ns.UF:Set("plateAuras", "layout.perRow", 1, "look")
  local icons = shownIcons(p)
  assert(icons[1]:GetWidth() == 30, "icon size not applied")
  local _, _, _, x1, y1 = icons[1]:GetPoint(1)
  local _, _, _, x2, y2 = icons[2]:GetPoint(1)
  assert(x1 == x2 and y2 > y1, "one per row should stack upwards")
  a.ns.UF:Set("plateAuras", "options.show", false, "look")
  assert(#shownIcons(p) == 0, "icons shown with auras off")
end

function T.friendly_plate_has_no_auras(load)
  local a = boot(load, auraWorld)
  local plate, p = debuffedPlate(a)
  plate.parts.health:SetStatusBarColor(0, 1, 0)
  a.ns.PlateAuras:Render(plate)
  assert(#shownIcons(p) == 0, "auras on a friendly plate")
end

function T.expired_aura_drops_on_tick(load)
  local a = boot(load, auraWorld)
  local _, p = debuffedPlate(a)
  a.world.time = 111
  a.ns.PlateAuras:Tick()
  assert(#shownIcons(p) == 1 and not a.ns.PlateAuras.Store.G1[980], "expired debuff kept")
  assert(shownIcons(p)[1].time:GetText() == "7", "time text not ticking")
  assert(math.abs(shownIcons(p)[1].swipe:GetHeight() - 20 * 11 / 18) < 0.01, "shade not ticking")
end

function T.moved_guid_clears_old_plate(load)
  local a = boot(load, auraWorld)
  local _, p = debuffedPlate(a)
  local other = styledPlate(a, 2)
  other.parts.health:SetStatusBarColor(1, 0, 0)
  a.ns.PlateAuras:Bind(other, "G1")
  assert(#shownIcons(p) == 0, "old plate kept the moved mob's icons")
end

-- Owner 2026-12-22: the timer drew under the icon (the swirl frame sat above the text).
function T.aura_text_above_swirl(load)
  local a = boot(load, auraWorld)
  local _, p = debuffedPlate(a)
  local icon = shownIcons(p)[1]
  assert(not icon.cd, "native swirl kept (stale on moving plates)")
  assert(icon.time:GetPoint(1) == "CENTER", "time not centred on the icon")
  assert(icon.border and icon.border:GetVertexColor() == 0, "no black border")
end

-- Owner 2026-12-22: plates flickered on camera moves; the client reports 149.9999 for 150, which
-- re-anchored every plate ten times a second.
function T.near_equal_size_not_reapplied(load)
  local a = boot(load)
  local plate, p = styledPlate(a, 1)
  plate.parts.health:SetSize(150 - 0.0001, 9 + 0.0001)
  plate.parts.cast:SetSize(150, 9 - 0.0001)
  assert(a.ns.PlateStyle.Size(plate, p) == false, "float noise re-anchored the plate")
end

-- Owner 2026-12-22: dummies flickered on camera moves; mouseover rescans redrew every icon, restarting
-- the swirl and re-setting fonts each time.
function T.unchanged_auras_not_redrawn(load)
  local a = boot(load, auraWorld)
  local plate, p = debuffedPlate(a)
  local icon = shownIcons(p)[1]
  local calls = 0
  local time = icon.time
  local setFont, setPoint = time.SetFont, icon.SetPoint
  time.SetFont = function(...) calls = calls + 1 return setFont(...) end
  icon.SetPoint = function(...) calls = calls + 1 return setPoint(...) end
  a.ns.PlateAuras.Store.G1[172] = { icon = "i172", count = 0, duration = 18, expires = 118 }
  a.ns.PlateAuras.Store.G1[980] = { icon = "i980", count = 3, duration = 24, expires = 110 }
  a.ns.PlateAuras:Render(plate)
  assert(calls == 0, "unchanged icon redrawn (" .. calls .. " calls)")
  a.ns.PlateAuras.Store.G1[980] = { icon = "i980", count = 3, duration = 24, expires = 130 }
  a.ns.PlateAuras:Render(plate)
  local refreshed
  for _, i in ipairs(shownIcons(p)) do
    if i.tex:GetTexture() == "i980" then refreshed = i end
  end
  assert(math.abs(refreshed.swipe:GetHeight() - 20 * 0 / 24) < 0.01 + 1e-3, "refreshed debuff did not reset its shade")
end

-- Owner 2026-12-22 (per-frame probe): the client dims the health bar to 0.502 while moving; forcing it
-- back to 1 every pass made the plate flicker.
function T.client_bar_alpha_left_alone(load)
  local a = boot(load)
  local plate = styledPlate(a, 1)
  plate.parts.health:SetStatusBarColor(1, 0, 0)
  plate.parts.health:SetAlpha(0.502)
  plate.parts.cast:SetAlpha(0.502)
  a.ns.PlateStyle:Sync()
  assert(plate.parts.health:GetAlpha() == 0.502, "fought the client's bar alpha")
  assert(plate.parts.cast:GetAlpha() == 0.502, "fought the client's cast alpha")
end

-- Owner 2026-12-22 (probe): the client itself (no Lua caller) holds dummy health bars at 0.502; our art
-- must not inherit it.
function T.retail_art_not_on_dimmed_health(load)
  local a = boot(load)
  local plate, p = styledPlate(a, 1)
  for _, slice in ipairs({ p.bg, p.fill, p.selected }) do
    assert(slice[5].parent ~= plate.parts.health, "retail art drawn on the client-dimmed health bar")
  end
  assert(p.mark.parent ~= plate.parts.health and p.mouse.parent ~= plate.parts.health, "marks on the dimmed bar")
end

function T.name_only_hides_retail_art(load)
  local a = boot(load)
  local plate, p = styledPlate(a, 1)
  plate.parts.health:SetStatusBarColor(0, 1, 0)
  a.ns.UF:Set("plateFriendly", "options.nameOnly", true, "look")
  assert(not p.art:IsShown(), "retail art shown with name only on")
  plate.parts.health:SetStatusBarColor(1, 0, 0)
  a.ns.PlateStyle:Sync()
  assert(p.art:IsShown(), "enemy on a reused plate lost its art")
end

-- Step 3 extras ------------------------------------------------------------------

local function extrasWorld(a)
  a.objectives = {}
  a.G.GetNumQuestLogEntries = function() return 1 end
  a.G.GetQuestLogTitle = function() return "Wolves", 5, nil, false end
  a.G.GetNumQuestLeaderBoards = function() return #a.objectives end
  a.G.GetQuestLogLeaderBoard = function(j) return unpack(a.objectives[j]) end
  a.combo = 0
  a.G.GetComboPoints = function() return a.combo end
  a.G.GetSpellInfo = function(id)
    if id == 3599 then return "Searing Totem", "", "Interface\\Icons\\Spell_Fire_SearingTotem" end
    return "Totem" .. id, "", "icon" .. id
  end
end

function T.quest_mark_on_objective_mob(load)
  local a = boot(load, extrasWorld)
  local wolf, wolfP = styledPlate(a, 1)
  local deer, deerP = styledPlate(a, 2)
  wolf.parts.name:SetText("Mangy Wolf")
  deer.parts.name:SetText("Deer")
  a.objectives = { { "Mangy Wolf slain: 3/10", "monster", false } }
  a.world:Fire("QUEST_LOG_UPDATE")
  a.ns.PlateStyle:Sync()
  assert(wolfP.quest and wolfP.quest:IsShown(), "no quest mark on the objective mob")
  assert(not (deerP.quest and deerP.quest:IsShown()), "quest mark on an unrelated mob")
  a.objectives = { { "Mangy Wolf slain: 10/10", "monster", true } }
  a.world:Fire("QUEST_LOG_UPDATE")
  a.ns.PlateStyle:Sync()
  assert(not wolfP.quest:IsShown(), "quest mark kept after the objective finished")
end

function T.combo_points_on_target_plate(load)
  local a = boot(load, extrasWorld)
  local target, tp = styledPlate(a, 1)
  local other, op = styledPlate(a, 2)
  target.parts.health:SetStatusBarColor(1, 0, 0)
  other:SetAlpha(0.5)
  a.G.UnitExists = function(u) return u == "target" or u == "player" end
  a.combo = 3
  a.ns.PlateStyle:Sync()
  local lit = 0
  for _, point in ipairs(tp.combo or {}) do
    if point:IsShown() and point.lit:IsShown() then lit = lit + 1 end
  end
  assert(lit == 3, "expected 3 lit combo points, got " .. lit)
  assert(not (op.comboFrame and op.comboFrame:IsShown()), "combo points on a non-target plate")
  a.combo = 0
  a.ns.PlateStyle:Sync()
  assert(not tp.comboFrame:IsShown(), "combo points shown with none")
end

function T.totem_plate_shows_icon(load)
  local a = boot(load, extrasWorld)
  local plate, p = styledPlate(a, 1)
  plate.parts.health:SetStatusBarColor(1, 0, 0)
  plate.parts.name:SetText("Searing Totem")
  a.ns.PlateStyle:Sync()
  assert(p.totem and p.totem:IsShown() and p.totem:GetTexture():find("SearingTotem", 1, true), "no totem icon")
  assert(not p.art:IsShown() and plate.parts.health:GetAlpha() == 0, "totem bar still drawn")
  plate.parts.name:SetText("Mangy Wolf")
  a.ns.PlateStyle:Sync()
  assert(not p.totem:IsShown() and p.art:IsShown() and plate.parts.health:GetAlpha() == 1, "reused plate kept the totem look")
end

function T.click_area_enlarged(load)
  local a = boot(load, extrasWorld)
  local plate = makePlate(a, 1)
  plate:SetSize(141, 39)
  a.ns.Nameplates:Scan()
  a.ns.PlateStyle:Sync()
  assert(plate:GetWidth() == 160 and plate:GetHeight() == 45, "click area not enlarged")
  a.ns.UF:Set("plateExtras", "options.click", false, "look")
  assert(plate:GetWidth() == 141 and plate:GetHeight() == 39, "native click area not restored")
end

-- Owner 2026-12-22: the stock bar sits 9.45 px left of centre (room for the level); ours is centred.
function T.bar_centred_on_plate(load)
  local a = boot(load)
  local plate = makePlate(a, 1)
  plate.parts.health.GetCenter = function() return -9.45, -9.18 end
  a.ns.Nameplates:Scan()
  local _, _, _, x, y = plate.parts.health:GetPoint(1)
  assert(x == 0, "bar off centre: " .. tostring(x))
  assert(y == -9.18, "bar height on the plate changed: " .. tostring(y))
end

-- Owner dump 2026-12-22: plates styled while new read 500-1300 px for the bar, so it drew off the plate
-- (name only) for every unit that plate was reused for. Good plates all read -9.18.
function T.new_plate_bar_ignores_stale_layout(load)
  local a = boot(load)
  local plate = makePlate(a, 1)
  plate.parts.health.GetCenter = function() return 120, 812.5 end
  a.ns.Nameplates:Scan()
  local _, _, _, x, y = plate.parts.health:GetPoint(1)
  assert(x == 0 and y == -9.18, "bar placed from a stale layout: " .. tostring(y))
end

-- Owner 2026-12-22: Questie draws its own quest icons on plates; ours step aside.
function T.quest_marks_step_aside_for_questie(load)
  local a = boot(load, function(a)
    extrasWorld(a)
    a.G.IsAddOnLoaded = function(n) return n == "Questie" end
  end)
  local wolf, wolfP = styledPlate(a, 1)
  wolf.parts.name:SetText("Mangy Wolf")
  a.objectives = { { "Mangy Wolf slain: 3/10", "monster", false } }
  a.world:Fire("QUEST_LOG_UPDATE")
  a.ns.PlateStyle:Sync()
  assert(not (wolfP.quest and wolfP.quest:IsShown()), "second quest icon next to Questie's")
end

-- Owner screenshot 2026-12-22: "Prowler or Forest Wolf slain: 0/8" names two mobs.
function T.quest_objective_with_several_mobs(load)
  local a = boot(load, extrasWorld)
  local names = { "Prowler", "Forest Wolf", "Kobold", "Murloc" }
  local plates = {}
  for n, name in ipairs(names) do
    local plate, p = styledPlate(a, n)
    plate.parts.name:SetText(name)
    plates[name] = p
  end
  a.objectives = { { "Prowler or Forest Wolf slain: 0/8", "monster", false },
    { "Kobold, Murloc or Gnoll slain: 1/5", "monster", false } }
  a.world:Fire("QUEST_LOG_UPDATE")
  a.ns.PlateStyle:Sync()
  for _, name in ipairs(names) do
    assert(plates[name].quest and plates[name].quest:IsShown(), "no quest mark on " .. name)
  end
end

-- Owner screenshot 2026-12-22: the Extras page had no click-area sliders ("size" group filtered out).
function T.size_rows_on_nameplate_pages(load)
  local a = boot(load)
  a.ns.Options:Toggle()
  local win = a.G.BetterMoPFramesOptions
  for skin, key in pairs({ plateEnemy = "size.width", plateCast = "size.height", plateAuras = "size.icon",
    plateExtras = "size.clickWidth" }) do
    a.ns.Options:Select(skin)
    local found = false
    for _, row in ipairs(win.page.rows) do
      if row.entry.key == key then found = true end
    end
    assert(found, skin .. " page misses " .. key)
  end
end

-- Owner probe 2026-12-22: no names read; GetQuestLogTitle's 4th value is a number (0 is true in Lua).
function T.quest_read_ignores_title_fields(load)
  local a = boot(load, extrasWorld)
  a.G.GetQuestLogTitle = function() return "Protect the Frontier", 10, 0, 0 end
  local plate, p = styledPlate(a, 1)
  plate.parts.name:SetText("Prowler")
  a.objectives = { { "Prowler or Forest Wolf slain: 0/8", "monster", nil } }
  a.world:Fire("QUEST_LOG_UPDATE")
  a.ns.PlateStyle:Sync()
  assert(p.quest and p.quest:IsShown(), "quest skipped as a header")
end

-- Owner screenshot 2026-12-22: loot objectives ("Torn Murloc Fin: 0/8") never name the mob; the unit
-- tooltip does, so a hovered mob's name is learnt from it.
local function tooltipWorld(a)
  extrasWorld(a)
  local tt = a.world:MakeFrame("GameTooltip")
  a.tipLines = {}
  function tt:NumLines() return #a.tipLines end
  function tt:GetUnit() return a.tipName, "mouseover" end
  for n = 1, 4 do a.world:MakeFontString("GameTooltipTextLeft" .. n) end
  a.G.UnitIsPlayer = function() return false end
  a.showTip = function(name, lines)
    a.tipName, a.tipLines = name, lines
    for n = 1, 4 do a.G["GameTooltipTextLeft" .. n]:SetText(lines[n]) end
    tt:GetScript("OnTooltipSetUnit")(tt)
  end
end

function T.loot_quest_mob_learnt_from_tooltip(load)
  local a = boot(load, tooltipWorld)
  local plate, p = styledPlate(a, 1)
  plate.parts.name:SetText("Murloc Lurker")
  a.showTip("Murloc Lurker", { "Murloc Lurker", "Level 10 Humanoid", "Bounty on Murlocs", " - Torn Murloc Fin: 0/8" })
  a.ns.PlateStyle:Sync()
  assert(p.quest and p.quest:IsShown(), "loot quest mob not marked after its tooltip")
  a.showTip("Murloc Lurker", { "Murloc Lurker", "Level 10 Humanoid", "Bounty on Murlocs", " - Torn Murloc Fin: 8/8" })
  a.ns.PlateStyle:Sync()
  assert(not p.quest:IsShown(), "mark kept once the loot objective was done")
end

-- Final review 2026-12-22 (1): raid-sized event floods stay off the shared bus, and off entirely with a blocker.
function T.combat_events_skip_the_bus(load)
  local a = boot(load, function(a) a.G.IsAddOnLoaded = function(n) return n == "Plater" end end)
  for _, f in ipairs(a.world.frames) do
    assert(not f.events.COMBAT_LOG_EVENT_UNFILTERED and not f.events.UNIT_AURA, "combat events with Plater loaded")
  end
end

-- (2): settings are read many times per pass; the path split must not allocate each time.
function T.settings_reads_do_not_split_paths(load)
  local a = boot(load)
  styledPlate(a, 1)
  styledPlate(a, 2)
  a.ns.PlateStyle:Sync()
  local real, calls = string.gmatch, 0
  string.gmatch = function(...) calls = calls + 1 return real(...) end
  a.ns.PlateStyle:Sync()
  string.gmatch = real
  assert(calls == 0, "paths split " .. calls .. " times in one pass")
end

-- (3): a health tick only stretches the middle of the fill; no full nine-piece relayout.
function T.health_tick_does_not_relayout_fill(load)
  local a = boot(load)
  local plate, p = styledPlate(a, 1)
  local health = plate.parts.health
  health:SetMinMaxValues(0, 100)
  health:SetValue(100)
  local cleared = 0
  for i = 1, 9 do
    local tex = p.fill[i]
    local real = tex.ClearAllPoints
    tex.ClearAllPoints = function(self) cleared = cleared + 1 return real(self) end
  end
  health:SetValue(40)
  assert(cleared == 0, "fill re-anchored " .. cleared .. " times on one tick")
  local full = p.fill[4]:GetWidth() + p.fill[5]:GetWidth() + p.fill[6]:GetWidth()
  assert(math.abs(full - health:GetWidth() * 0.4) < 0.01, "fill width " .. full)
end

-- (4): with the target off screen the client may leave every plate at full alpha.
function T.target_needs_its_name(load)
  local a = boot(load, auraWorld)
  local p1, d1 = styledPlate(a, 1)
  local p2, d2 = styledPlate(a, 2)
  p1.parts.name:SetText("Wolf")
  p2.parts.name:SetText("Bear")
  a.guids.target = "ME"
  a.G.UnitExists = function(u) return u == "target" or u == "player" end
  a.G.UnitName = function(u) return u == "target" and "Healer" or nil end
  p1:SetAlpha(1)
  p2:SetAlpha(1)
  a.ns.PlateStyle:Sync()
  assert(not d1.selected[5]:IsShown() and not d2.selected[5]:IsShown(), "border on a plate that is not the target")
  assert(a.ns.PlateAuras.guid[p1] == nil and a.ns.PlateAuras.guid[p2] == nil, "target guid bound to a stranger")
  a.G.UnitName = function(u) return u == "target" and "Wolf" or nil end
  a.ns.PlateStyle:Sync()
  assert(d1.selected[5]:IsShown() and not d2.selected[5]:IsShown(), "named target not found")
end

-- (5) Owner's call "Strict": once two mobs share a name, only target or mouseover binds that name.
function T.shared_names_bind_only_by_target(load)
  local a = boot(load, auraWorld)
  local plate = styledPlate(a, 1)
  plate.parts.name:SetText("Wolf")
  a.world:Fire("COMBAT_LOG_EVENT_UNFILTERED", 0, "SWING_DAMAGE", false, "GA", "Wolf", 0, 0, "P", "Tester", 0, 0)
  cleu(a, "SPELL_AURA_APPLIED", "P", "GB", "Wolf", 172)
  assert(a.ns.PlateAuras.guid[plate] == nil, "off-screen wolf's debuff put on another wolf")
end

-- (6): loot marks learnt from tooltips drop once the quest log's item objectives change.
function T.loot_marks_clear_when_quest_done(load)
  local a = boot(load, tooltipWorld)
  local plate, p = styledPlate(a, 1)
  plate.parts.name:SetText("Murloc Lurker")
  a.objectives = { { "Torn Murloc Fin: 0/8", "item", nil } }
  a.world:Fire("QUEST_LOG_UPDATE")
  a.showTip("Murloc Lurker", { "Murloc Lurker", "Level 10 Humanoid", "Bounty on Murlocs", " - Torn Murloc Fin: 0/8" })
  a.objectives = {}
  a.world:Fire("QUEST_LOG_UPDATE")
  a.ns.PlateStyle:Sync()
  assert(not (p.quest and p.quest:IsShown()), "loot mark kept after the quest was turned in")
end

return T
