-- BetterBlizzFrames castbar options on our castbar skins (docs/2026-12-23-bbf-phase.md, package C).
local T = {}

local KICK = 1766

-- Castbars as FrameXML-18414 builds them: TargetFrame_CreateSpellbar gives the spellbar
-- unit "target" and showTradeSkills false; PetCastingBarFrame_OnLoad shows it only when possessed.
local function boot(load)
  local a = load()
  local G = a.G
  a.casts, a.channels, a.cds, a.known, a.names, a.classes = {}, {}, {}, {}, { player = "Tester" }, {}
  a.world.time = 100
  G.UnitCastingInfo = function(unit)
    local c = a.casts[unit]
    if c then return c.name, nil, c.name, "Icon", c.start * 1000, c["end"] * 1000, c.trade, 1, c.noInt end
  end
  G.UnitChannelInfo = function(unit)
    local c = a.channels[unit]
    if c then return c.name, nil, c.name, "Icon", c.start * 1000, c["end"] * 1000, c.trade, c.noInt end
  end
  G.UnitCanAttack = function(_, unit) return unit == "target" or unit == "focus" end
  G.IsSpellKnown = function(id) return a.known[id] or false end
  G.GetSpellCooldown = function(id)
    local cd = a.cds[id]
    if cd then return cd[1], cd[2], 1 end
    return 0, 0, 1
  end
  G.GetSpellInfo = function(id) if id == KICK then return "Kick" end end
  G.GetSpellTexture = function(id) if id == KICK then return "Interface\\Icons\\Ability_Kick" end end
  G.IsSpellInRange = function() return a.inRange end
  G.UnitName = function(unit) return a.names[unit] end
  G.UnitClass = function(unit) local c = a.classes[unit] return c, c end
  G.UnitIsPlayer = function(unit) return a.classes[unit] ~= nil end
  G.UnitIsUnit = function(u1, u2) return u1 == u2 or (a.names[u1] ~= nil and a.names[u1] == a.names[u2]) end
  G.RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.5, b = 1 } }
  a.player = a.world:MakeFrame("CastingBarFrame")
  a.player.unit = "player"
  a.world:MakeFontString("CastingBarFrameText")
  a.pet = a.world:MakeFrame("PetCastingBarFrame")
  a.pet.unit, a.pet.showCastbar = "pet", false
  for _, f in ipairs({ "Target", "Focus" }) do
    local owner = a.world:MakeFrame(f .. "Frame", true)
    local bar = a.world:MakeFrame(f .. "FrameSpellBar")
    bar:SetParent(owner)
    bar.unit, bar.showTradeSkills, bar.showCastbar = f:lower(), false, true
    a.world:MakeFontString(f .. "FrameSpellBarText")
    a.world:MakeTexture(f .. "FrameSpellBarIcon")
    a[f:lower()] = bar
  end
  for i = 1, 4 do a.world:MakeFrame("PartyMemberFrame" .. i, true) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

local function startCast(a, bar, unit, from, to, extra)
  local c = { name = "Polymorph", start = from, ["end"] = to }
  for k, v in pairs(extra or {}) do c[k] = v end
  a.casts[unit] = c
  bar.casting, bar.channeling = 1, nil
end

local function tick(a, bar)
  bar.scripts.OnUpdate(bar, 0.01)
  return { bar:GetStatusBarColor() }, bar:GetStatusBarTexture().desaturated
end

local function near(c, r, g, b)
  return math.abs(c[1] - r) < 0.01 and math.abs(c[2] - g) < 0.01 and math.abs(c[3] - b) < 0.01
end

local function labels(a, key)
  local seen = {}
  for _, e in ipairs(a.ns.Settings:For(key)) do seen[e.label] = e end
  return seen
end

function T.target_and_focus_offer_the_bbf_options(load)
  local a = boot(load)
  for _, key in ipairs({ "targetcastbar", "focuscastbar" }) do
    local seen = labels(a, key)
    for _, label in ipairs({ "Interrupt cooldown colour", "Interrupt cooldown icon", "Interrupt range colour",
      "Edge highlight", "Recolour between edges", "Edge start (s)", "Edge end (s)", "Cast target text",
      "Highlight casts on me", "Detach from frame", "Raise strata", "Show tradeskill casts" }) do
      assert(seen[label], key .. " has no '" .. label .. "' setting")
      assert(seen[label].group == "castbar", label .. " not in the castbar group")
    end
  end
  assert(labels(a, "castbar")["Cast target text"], "player castbar has no target text")
  assert(labels(a, "petcastbar")["Show pet casts"], "pet castbar cannot show pet casts")
  assert(labels(a, "partycastbar")["Show party castbars"], "party castbars have no switch")
end

-- BBF defaults: tradeskill casts and raised strata on; everything else off.
function T.defaults_follow_bbf(load)
  local a = boot(load)
  local UF = a.ns.UF
  assert(UF:Get("targetcastbar", "options.tradeskills") == true)
  assert(UF:Get("targetcastbar", "options.raiseStrata") == true)
  for _, opt in ipairs({ "interruptColor", "interruptIcon", "interruptRange", "edgeHighlight", "edgeMiddle",
    "targetText", "castOnMe", "detach" }) do
    assert(UF:Get("focuscastbar", "options." .. opt) == false, opt .. " on by default")
  end
  assert(UF:Get("targetcastbar", "options.edgeStart") == 0.8 and UF:Get("targetcastbar", "options.edgeEnd") == 0.6)
  assert(UF:Get("partycastbar", "options.enabled") == false and UF:Get("petcastbar", "options.petCasts") == false)
end

function T.tradeskill_casts_flag_the_blizzard_bars(load)
  local a = boot(load)
  assert(a.target.showTradeSkills == true and a.focus.showTradeSkills == true, "tradeskills not shown by default")
  a.ns.UF:Set("targetcastbar", "options.tradeskills", false, "look")
  assert(a.target.showTradeSkills == false, "tradeskill switch ignored")
  assert(a.focus.showTradeSkills == true, "focus followed the target's switch")
end

function T.raise_strata_and_restore(load)
  local a = boot(load)
  assert(a.target:GetFrameStrata() == "HIGH", "target castbar strata not raised")
  a.ns.UF:Set("targetcastbar", "options.raiseStrata", false, "look")
  assert(a.target:GetFrameStrata() == "MEDIUM", "strata not restored: " .. a.target:GetFrameStrata())
end

function T.pet_casts_keep_the_pet_bar_enabled(load)
  local a = boot(load)
  a.G.UnitIsPossessed = function() return false end
  assert(not a.pet.showCastbar, "pet bar enabled while the option is off")
  a.ns.UF:Set("petcastbar", "options.petCasts", true, "look")
  assert(a.pet.showCastbar == true, "pet bar not enabled")
  a.pet.showCastbar = false
  a.pet.scripts.OnEvent(a.pet, "UNIT_PET", "player")
  assert(a.pet.showCastbar == true, "UNIT_PET turned the pet bar back off")
  a.ns.UF:Set("petcastbar", "options.petCasts", false, "look")
  assert(a.pet.showCastbar == false, "pet bar stayed on after the option went off")
end

function T.party_castbars_use_blizzards_small_castbar(load)
  local a = boot(load)
  for i = 1, 4 do
    local bar = a.G["BetterMoPFramesPartyCastbar" .. i]
    assert(bar, "no party castbar " .. i)
    assert(bar.template == "SmallCastingBarFrameTemplate", "party castbar not from the small castbar template")
    assert(bar:GetParent() == a.G["PartyMemberFrame" .. i], "party castbar not on its party frame")
    assert(bar.unit == "party" .. i, "party castbar " .. i .. " follows " .. tostring(bar.unit))
    assert(bar.showCastbar == false and not bar:IsShown(), "party castbar shown while off")
  end
  local skin = a.ns.UF.byKey.partycastbar
  assert(skin.movable == "attached" and skin.instances.count == 4, "party castbars not movable")
  a.ns.UF:Set("partycastbar", "options.enabled", true, "look")
  assert(a.G.BetterMoPFramesPartyCastbar2.showCastbar == true, "switch did not enable the bars")
  local p, rel = a.G.BetterMoPFramesPartyCastbar2:GetPoint()
  assert(p and rel == a.G.PartyMemberFrame2, "party castbar 2 not placed by its frame")
end

function T.interrupt_colour_on_cooldown(load)
  local a = boot(load)
  a.known[KICK] = true
  a.world:Fire("SPELLS_CHANGED")
  a.ns.UF:Set("targetcastbar", "options.interruptColor", true, "look")
  startCast(a, a.target, "target", 99, 102)
  a.cds[KICK] = { 95, 15 }
  local c, desat = tick(a, a.target)
  assert(desat and near(c, 1, 0, 0.016), "kick back after the cast: not red")
  a.cds[KICK] = { 86, 15 }
  c = tick(a, a.target)
  assert(near(c, 1, 0.478, 0.957), "kick back during the cast: not purple")
  local mark = a.ns.CastbarFeatures.Tick(a.target)
  assert(mark and mark:IsShown(), "no mark where the kick comes back")
  a.cds[KICK] = nil
  c, desat = tick(a, a.target)
  assert(not desat and near(c, 1, 1, 1), "kick ready: castbar keeps a tint")
  assert(not mark:IsShown(), "mark left on")
end

function T.no_tint_on_uninterruptible_or_friendly_casts(load)
  local a = boot(load)
  a.known[KICK] = true
  a.world:Fire("SPELLS_CHANGED")
  a.ns.UF:Set("targetcastbar", "options.interruptColor", true, "look")
  a.cds[KICK] = { 95, 15 }
  startCast(a, a.target, "target", 99, 102, { noInt = true })
  local c, desat = tick(a, a.target)
  assert(not desat and near(c, 1, 1, 1), "uninterruptible cast tinted")
  a.G.UnitCanAttack = function() return false end
  startCast(a, a.target, "target", 99, 102)
  c = tick(a, a.target)
  assert(near(c, 1, 1, 1), "friendly cast tinted")
end

function T.edge_highlight_and_middle(load)
  local a = boot(load)
  local UF = a.ns.UF
  UF:Set("focuscastbar", "options.edgeHighlight", true, "look")
  startCast(a, a.focus, "focus", 99.5, 103)
  local c = tick(a, a.focus)
  assert(near(c, 0, 1, 0), "start of cast not highlighted")
  a.world.time = 101
  c = tick(a, a.focus)
  assert(near(c, 1, 1, 1), "middle tinted without the middle option")
  UF:Set("focuscastbar", "options.edgeMiddle", true, "look")
  c = tick(a, a.focus)
  assert(near(c, 1, 0, 0), "middle not recoloured")
  a.world.time = 102.5
  c = tick(a, a.focus)
  assert(near(c, 0, 1, 0), "end of cast not highlighted")
end

function T.interrupt_icon_shows_cooldown_and_range(load)
  local a = boot(load)
  a.known[KICK] = true
  a.world:Fire("SPELLS_CHANGED")
  local UF = a.ns.UF
  startCast(a, a.target, "target", 99, 102)
  tick(a, a.target)
  local icon = a.ns.CastbarFeatures.Icon(a.target)
  assert(not (icon and icon:IsShown()), "icon shown while off")
  UF:Set("targetcastbar", "options.interruptIcon", true, "look")
  a.inRange = 1
  tick(a, a.target)
  icon = a.ns.CastbarFeatures.Icon(a.target)
  assert(icon:IsShown() and icon.icon:GetTexture() == "Interface\\Icons\\Ability_Kick", "icon not shown")
  assert(near({ icon.border:GetVertexColor() }, 0, 1, 0), "ready kick border not green")
  a.cds[KICK] = { 95, 15 }
  tick(a, a.target)
  assert(near({ icon.border:GetVertexColor() }, 1, 0, 0), "kick on cooldown border not red")
  assert(icon.cd.cooldown[1] == 95 and icon.cd.cooldown[2] == 15, "cooldown swipe not set")
  UF:Set("targetcastbar", "options.interruptRange", true, "look")
  a.inRange = 0
  tick(a, a.target)
  assert(not near({ icon.icon:GetVertexColor() }, 1, 1, 1), "out of range icon not coloured")
  a.inRange = 1
  tick(a, a.target)
  assert(near({ icon.icon:GetVertexColor() }, 1, 1, 1), "in range icon still coloured")
  a.casts.target, a.target.casting = nil, nil
  tick(a, a.target)
  assert(not icon:IsShown(), "icon left up after the cast")
end

function T.cast_target_text_names_the_casters_target(load)
  local a = boot(load)
  a.ns.UF:Set("targetcastbar", "options.targetText", true, "look")
  a.names.targettarget, a.classes.targettarget = "Bob", "MAGE"
  local text = a.G.TargetFrameSpellBarText
  text:SetText("Polymorph")
  startCast(a, a.target, "target", 99, 102)
  a.target.scripts.OnEvent(a.target, "UNIT_SPELLCAST_START", "target")
  assert(text:GetText() == "Polymorph: |cff4080ffBob|r", "text: " .. tostring(text:GetText()))
  a.target.scripts.OnEvent(a.target, "UNIT_SPELLCAST_CHANNEL_START", "party1")
  assert(text:GetText() == "Polymorph: |cff4080ffBob|r", "another unit's channel added the name again")
  a.ns.UF:Set("targetcastbar", "options.targetText", false, "look")
  text:SetText("Polymorph")
  a.target.scripts.OnEvent(a.target, "UNIT_SPELLCAST_START", "target")
  assert(text:GetText() == "Polymorph", "text changed while off")
end

function T.casts_on_me_are_highlighted(load)
  local a = boot(load)
  a.ns.UF:Set("targetcastbar", "options.castOnMe", true, "look")
  a.names.player, a.names.targettarget = "Tester", "Tester"
  startCast(a, a.target, "target", 99, 102)
  tick(a, a.target)
  local glow = a.ns.CastbarFeatures.Highlight(a.target)
  assert(glow and glow:GetAlpha() == 1, "cast on me not highlighted")
  a.names.targettarget = "Bob"
  tick(a, a.target)
  assert(glow:GetAlpha() == 0, "highlight stayed on another target")
end

function T.detach_moves_to_the_screen_and_back(load)
  local a = boot(load)
  local UF = a.ns.UF
  a.target.rect = { 400, 300, 150, 10 }
  UF:Set("targetcastbar", "options.detach", true, "look")
  local p = UF:Get("targetcastbar", "point")
  assert(p[1] == "BOTTOMLEFT" and p[2] == "UIParent" and p[4] == 400 and p[5] == 300,
    "detached point " .. table.concat({ tostring(p[1]), tostring(p[2]), tostring(p[4]), tostring(p[5]) }, ","))
  UF:Set("targetcastbar", "options.detach", false, "look")
  p = UF:Get("targetcastbar", "point")
  assert(p[2] == "TargetFrame", "reattached point still on screen")
end

return T
