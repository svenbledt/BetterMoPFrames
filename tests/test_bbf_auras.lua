local T = {}

-- Target auras as TargetFrame_UpdateAuras (build 18414) leaves them: buttons filled, shown, indexed by SetID.
-- auras.buffs[i] / auras.debuffs[i] = { name, id, caster, duration, expires, steal }.
local function boot(load, before)
  local a = load()
  local w, G = a.world, a.G
  a.auras = { buffs = {}, debuffs = {} }
  a.friendly = false
  local function reader(kind)
    return function(_, i)
      local x = a.auras[kind][i]
      if not x then return nil end
      return x[1], "", "icon", 0, x.type, x.duration or 0, x.expires or 0, x.caster, x.steal, nil, x.id
    end
  end
  G.UnitBuff, G.UnitDebuff = reader("buffs"), reader("debuffs")
  G.UnitCanAssist = function() return a.friendly end
  G.UnitIsFriend = function() return a.friendly end
  G.GetNumCompanions = function() return 1 end
  G.GetCompanionInfo = function() return 1, "Horse", 458 end
  G.CooldownFrame_SetTimer = function(cd, start, duration) cd.timer = { start, duration } end
  G.GetSpellInfo = function(id) if id == 774 then return "Rejuvenation" end end
  G.SHOW_CASTABLE_BUFFS, G.SHOW_DISPELLABLE_DEBUFFS = "0", "0"
  G.IsAltKeyDown = function() return w.alt end
  w:MakeFrame("TargetFrame").unit = "target"
  G.TargetFrame_UpdateAuras = function() end
  a.printed = {}
  G.print = function(msg) a.printed[#a.printed + 1] = msg end
  a.fill = function()
    for _, kind in ipairs({ "buffs", "debuffs" }) do
      local which = kind == "buffs" and "Buff" or "Debuff"
      for i in ipairs(a.auras[kind]) do
        local name = "TargetFrame" .. which .. i
        local b = G[name] or w:MakeFrame(name)
        if not G[name .. "Border"] then w:MakeTexture(name .. "Border") end
        if kind == "buffs" and not G[name .. "Stealable"] then w:MakeTexture(name .. "Stealable") end
        b:SetID(i)
        b:SetWidth(17)
        b:Show()
      end
    end
    G.TargetFrame_UpdateAuras(G.TargetFrame)
  end
  if before then before(a) end
  w:Fire("ADDON_LOADED", "BetterMoPFrames")
  w:Fire("PLAYER_LOGIN")
  return a
end

local function on(a, path, value) a.ns.UF:Set("auras", path, value, "look") end
local function rules(a) return a.ns.AuraRules end
local function aura(name, extra)
  local t = { name = name, id = extra and extra.id, duration = 0, expires = 0, caster = "target" }
  for k, v in pairs(extra or {}) do t[k] = v end
  return t
end

function T.rules_are_off_by_default_and_change_nothing(load)
  local a = boot(load)
  a.auras.debuffs = { { "Moonfire", id = 8921, caster = "player" } }
  a.fill()
  assert(a.G.TargetFrameDebuff1:GetNumPoints() == 0, "re-laid while the rules are off")
end

function T.everything_shows_with_no_narrowing_filter(load)
  local a = boot(load)
  local show = rules(a).Decide("target", "buffs", aura("Fortitude"))
  assert(show == true)
end

function T.blacklist_by_name_or_id_hides_but_can_keep_mine(load)
  local a = boot(load)
  on(a, "lists.blacklist", { ["fortitude"] = { name = "Fortitude" }, [8921] = { name = "Moonfire", showMine = true } })
  local R = rules(a)
  assert(R.Decide("target", "buffs", aura("Fortitude")) == false, "name entry did not hide")
  assert(R.Decide("target", "debuffs", aura("Moonfire", { id = 8921 })) == false, "others' moonfire shown")
  assert(R.Decide("target", "debuffs", aura("Moonfire", { id = 8921, caster = "player" })) == true, "mine hidden")
  on(a, "target.buffs.blacklist", false)
  assert(R.Decide("target", "buffs", aura("Fortitude")) == true, "blacklist applied while off")
end

function T.narrowing_filters_combine_with_or(load)
  local a = boot(load)
  local R = rules(a)
  on(a, "target.debuffs.short", true)
  assert(R.Decide("target", "debuffs", aura("Long", { duration = 300, expires = 400 })) == false)
  assert(R.Decide("target", "debuffs", aura("Short", { duration = 30, expires = 40 })) == true)
  assert(R.Decide("target", "debuffs", aura("Forever")) == false, "no-duration aura passed under-a-minute")
  on(a, "target.debuffs.mine", true)
  assert(R.Decide("target", "debuffs", aura("Long", { duration = 300, expires = 400, caster = "pet" })) == true)
  on(a, "target.debuffs.whitelist", true)
  on(a, "lists.whitelist", { [1] = { name = "Listed" } })
  assert(R.Decide("target", "debuffs", aura("Listed", { id = 1, duration = 300, expires = 400 })) == true)
end

function T.only_mine_buffs_apply_to_friends_only(load)
  local a = boot(load)
  local R = rules(a)
  on(a, "target.buffs.mine", true)
  assert(R.Decide("target", "buffs", aura("Enemy buff", { friendly = false })) == true, "enemy buffs narrowed")
  assert(R.Decide("target", "buffs", aura("Friend buff", { friendly = true })) == false)
  assert(R.Decide("target", "buffs", aura("My buff", { friendly = true, caster = "player" })) == true)
end

function T.purgeable_and_mount_filters(load)
  local a = boot(load)
  local R = rules(a)
  on(a, "target.buffs.purgeable", true)
  assert(R.Decide("target", "buffs", aura("Magic", { purgeable = true })) == true)
  assert(R.Decide("target", "buffs", aura("Plain")) == false)
  on(a, "target.buffs.mount", true)
  assert(R.Decide("target", "buffs", aura("Horse", { id = 458 })) == true, "known mount not kept")
end

function T.whitelist_flags_force_show_and_only_mine_hides_others(load)
  local a = boot(load)
  local R = rules(a)
  on(a, "target.debuffs.short", true)
  on(a, "lists.whitelist", { ["sap"] = { name = "Sap", important = true }, ["rip"] = { name = "Rip", onlyMine = true } })
  local show, info = R.Decide("target", "debuffs", aura("Sap", { duration = 300, expires = 400 }))
  assert(show == true and info.important == true, "important aura not forced")
  assert(R.Decide("target", "debuffs", aura("Rip", { duration = 10, expires = 20 })) == false, "others' rip shown")
end

function T.untrusted_list_entries_are_ignored(load)
  local a = boot(load)
  on(a, "lists.blacklist", { ["fortitude"] = "yes" })
  assert(rules(a).Decide("target", "buffs", aura("Fortitude")) == true)
end

function T.parse_input_takes_ids_and_names(load)
  local a = boot(load)
  local key, entry = rules(a).ParseInput(" 774 ")
  assert(key == 774 and entry.name == "Rejuvenation", tostring(key))
  key, entry = rules(a).ParseInput("Power Word: Shield")
  assert(key == "power word: shield" and entry.name == "Power Word: Shield")
  assert(rules(a).ParseInput("  ") == nil)
end

function T.target_pass_hides_filtered_and_closes_the_gap(load)
  local a = boot(load)
  on(a, "options.enabled", true)
  on(a, "lists.blacklist", { ["b"] = { name = "B" } })
  a.auras.debuffs = { { "A", caster = "target" }, { "B", caster = "target" }, { "C", caster = "target" } }
  a.fill()
  local G = a.G
  assert(not G.TargetFrameDebuff2:IsShown(), "blacklisted debuff still shown")
  local _, _, _, x1 = G.TargetFrameDebuff1:GetPoint(1)
  local _, _, _, x3 = G.TargetFrameDebuff3:GetPoint(1)
  assert(x1 == 5 and x3 == 5 + 17 + 3, "third debuff did not take the gap: " .. tostring(x3))
end

function T.target_pass_sizes_sorts_and_glows(load)
  local a = boot(load)
  on(a, "options.enabled", true)
  on(a, "lists.whitelist", { ["big"] = { name = "Big", enlarged = true }, ["key"] = { name = "Key", important = true } })
  a.auras.debuffs = { { "Small" }, { "Mine", caster = "player" }, { "Big" }, { "Key" } }
  a.fill()
  local G = a.G
  assert(G.TargetFrameDebuff3:GetWidth() == 17 * 1.4, "enlarged size " .. G.TargetFrameDebuff3:GetWidth())
  assert(G.TargetFrameDebuff2:GetWidth() == 21, "mine not large")
  local _, _, _, xKey = G.TargetFrameDebuff4:GetPoint(1)
  local _, _, _, xBig = G.TargetFrameDebuff3:GetPoint(1)
  local _, _, _, xMine = G.TargetFrameDebuff2:GetPoint(1)
  assert(xKey < xBig and xBig < xMine, "order not important, enlarged, mine")
  assert(G.TargetFrameDebuff4.bmfGlow and G.TargetFrameDebuff4.bmfGlow:IsShown(), "no important glow")
  local r, g = G.TargetFrameDebuff4.bmfGlow:GetVertexColor()
  assert(g > r, "important glow not green")
end

function T.rows_wrap_and_buffs_follow_debuffs_on_enemies(load)
  local a = boot(load)
  on(a, "options.enabled", true)
  on(a, "layout.perRow", 2)
  a.auras.debuffs = { { "A" }, { "B" }, { "C" } }
  a.auras.buffs = { { "X" } }
  a.fill()
  local G = a.G
  local _, _, _, x3, y3 = G.TargetFrameDebuff3:GetPoint(1)
  assert(x3 == 5 and y3 == 32 - (17 + 4), "third debuff not on row two: " .. tostring(y3))
  local _, _, _, xb, yb = G.TargetFrameBuff1:GetPoint(1)
  assert(xb == 5 and yb == 32 - 2 * (17 + 4), "buffs not on their own row under debuffs: " .. tostring(yb))
end

function T.move_and_clickthrough(load)
  local a = boot(load)
  on(a, "options.enabled", true)
  on(a, "options.clickthrough", true)
  on(a, "layout.x", 10)
  on(a, "layout.y", -5)
  a.auras.buffs = { { "X" } }
  a.fill()
  local _, _, _, x, y = a.G.TargetFrameBuff1:GetPoint(1)
  assert(x == 15 and y == 27, "offset not applied")
  assert(a.G.TargetFrameBuff1.mouse == false, "aura still takes clicks")
  on(a, "options.enabled", false)
  a.fill()
  assert(a.G.TargetFrameBuff1.mouse == true, "mouse not given back")
end

function T.purge_glow_recolours_the_stealable_ring(load)
  local a = boot(load)
  on(a, "options.enabled", true)
  on(a, "glow.purge", true)
  a.auras.buffs = { { "Magic", steal = 1 } }
  a.fill()
  local r = a.G.TargetFrameBuff1Stealable:GetVertexColor()
  assert(r < 0.5, "stealable ring not blue")
end

function T.pandemic_glow_turns_on_in_the_last_seconds(load)
  local a = boot(load)
  on(a, "options.enabled", true)
  on(a, "lists.whitelist", { ["rip"] = { name = "Rip", pandemic = true } })
  a.world.time = 100
  a.auras.debuffs = { { "Rip", caster = "player", duration = 20, expires = 110 } }
  a.fill()
  local glow = a.G.TargetFrameDebuff1.bmfGlow
  assert(not (glow and glow:IsShown()), "glowing with 10 s left")
  a.world.time = 106
  rules(a).driver.scripts.OnUpdate(rules(a).driver, 1)
  glow = a.G.TargetFrameDebuff1.bmfGlow
  assert(glow and glow:IsShown(), "no glow with 4 s left")
  local r, g = glow:GetVertexColor()
  assert(r > g, "pandemic glow not red")
end

function T.print_id_and_quick_lists(load)
  local a = boot(load)
  on(a, "options.enabled", true)
  on(a, "options.printIds", true)
  a.auras.buffs = { { "Rejuvenation", id = 774 } }
  a.fill()
  local b = a.G.TargetFrameBuff1
  b.scripts.OnEnter(b)
  b.scripts.OnEnter(b)
  assert(#a.printed == 1 and a.printed[1]:find("774"), "spell ID not printed once")
  a.world.shift, a.world.alt = true, true
  b.scripts.OnMouseUp(b, "RightButton")
  assert(a.ns.UF:Get("auras", "lists.blacklist")[774], "shift+alt right click did not blacklist")
end

function T.player_buffs_filter_through_the_buffs_layout(load)
  local a = load()
  local w, G = a.world, a.G
  w:MakeFrame("PlayerFrame").unit = "player"
  w:MakeFrame("BuffFrame").numEnchants = 0
  w:MakeFrame("ConsolidatedBuffs"):Hide()
  w:MakeFrame("TemporaryEnchantFrame")
  G.BuffFrame_UpdateAllBuffAnchors = function() end
  G.TemporaryEnchantFrame_Update = function() end
  G.CooldownFrame_SetTimer = function(cd, start, duration) cd.timer = { start, duration } end
  local names = { "Keep", "Drop", "Also" }
  G.UnitAura = function(_, i) return names[i], "", "icon", 0, nil, 60, 100, "player", nil, nil, i end
  for i = 1, 3 do
    w:MakeFrame("BuffButton" .. i):SetID(i)
    w:MakeFontString("BuffButton" .. i .. "Duration")
  end
  G.BUFF_ACTUAL_DISPLAY, G.DEBUFF_ACTUAL_DISPLAY = 3, 0
  w:Fire("ADDON_LOADED", "BetterMoPFrames")
  w:Fire("PLAYER_LOGIN")
  a.ns.UF:Set("auras", "options.enabled", true, "look")
  a.ns.UF:Set("auras", "lists.blacklist", { drop = { name = "Drop" } }, "look")
  a.ns.UF:Set("auras", "cooldown.swipe", true, "look")
  a.ns.UF:Set("auras", "cooldown.hideText", true, "look")
  G.BuffFrame_UpdateAllBuffAnchors()
  assert(not G.BuffButton2:IsShown(), "blacklisted player buff shown")
  local _, _, _, x3 = G.BuffButton3:GetPoint(1)
  assert(x3 == -36, "third buff did not close the gap: " .. tostring(x3))
  assert(G.BuffButton1.bmfSwipe and G.BuffButton1.bmfSwipe.timer[2] == 60, "no swipe")
  assert(G.BuffButton1Duration:GetAlpha() == 0, "time text still shown")
  a.ns.UF:Set("auras", "lists.blacklist", {}, "look")
  G.BuffFrame_UpdateAllBuffAnchors()
  assert(G.BuffButton2:IsShown(), "unlisted buff not shown again")
end

function T.list_widget_adds_flags_and_removes(load)
  local a = boot(load)
  local got
  local list = a.ns.W.List(a.G.UIParent, "Whitelist", { { key = "important", label = "Important" } },
    function(v) got = v end, rules(a).ParseInput)
  local value = { ["sap"] = { name = "Sap" } }
  list:SetValue(value)
  assert(got == nil, "SetValue fired onChange")
  list.input:SetText("774")
  list.add:GetScript("OnClick")(list.add)
  assert(got[774] and got[774].name == "Rejuvenation" and got.sap, "add did not keep the old entry and add the new")
  assert(value[774] == nil, "edited the saved table in place")
  list:SetValue(got)
  local line = list.lines[1]
  assert(line.key == 774 or line.key == "sap")
  line.flags.important:Click()
  assert(got[line.key].important == true, "flag box did not set the flag")
  list:SetValue(got)
  line.remove:GetScript("OnClick")(line.remove)
  assert(got[line.key] == nil, "remove did not drop the entry")
end

function T.options_page_has_both_lists(load)
  local a = boot(load)
  local rows = a.ns.Rows.Build(a.G.UIParent, "auras", { lists = true })
  assert(#rows == 2 and rows[1].entry.kind == "list", "list rows " .. #rows)
  on(a, "lists.whitelist", { [774] = { name = "Rejuvenation" } })
  a.ns.Rows.RefreshAll()
  assert(rows[1].lines[1] and rows[1].lines[1]:IsShown(), "list row not refreshed")
end

return T
