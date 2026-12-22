-- Dark mode (DarkMode/): DragonUI's darkmode.lua tint on the art this addon draws, and an exact undo.
local T = {}

local function near(a, b) return math.abs(a - b) < 1e-6 end

local function color(tex, r, g, b, what)
  local cr, cg, cb = tex:GetVertexColor()
  assert(near(cr, r) and near(cg, g) and near(cb, b),
    string.format("%s: vertex %.3f %.3f %.3f, want %.3f %.3f %.3f", what, cr, cg, cb, r, g, b))
end

-- PlayerFrame.xml / CastingBarFrame.xml (18414): the castbar's Border, Flash and BorderShield are named regions.
local function world(a)
  a.player = a.world:MakeFrame("PlayerFrame")
  a.status = a.player:CreateTexture("PlayerStatusTexture", "ARTWORK")
  a.cast = a.world:MakeFrame("CastingBarFrame")
  a.castBorder = a.cast:CreateTexture("CastingBarFrameBorder", "OVERLAY")
  a.castFlash = a.cast:CreateTexture("CastingBarFrameFlash", "OVERLAY")
  a.castBorder:SetVertexColor(0.9, 0.8, 0.7)
  a.castBorder:SetAlpha(0.5)
end

local function boot(load, on, before)
  local a = load()
  world(a)
  if before then before(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  if on ~= nil then a.ns.DarkMode.db.enabled = on end
  a.world:Fire("PLAYER_LOGIN")
  a.world:Fire("PLAYER_ENTERING_WORLD")
  return a
end

local function piece(a, skinKey, frame, key)
  local built = a.ns.UF.byKey[skinKey].built[frame]
  return assert(built and built[key], skinKey .. " piece " .. key .. " not built")
end

function T.off_by_default_and_draws_nothing(load)
  local a = boot(load, nil)
  assert(a.ns.DarkMode.db.enabled == false, "dark mode should be off by default (DragonUI's database.lua)")
  color(piece(a, "player", a.player, "background"), 1, 1, 1, "player frame art with dark mode off")
  color(a.castBorder, 0.9, 0.8, 0.7, "castbar border with dark mode off")
end

function T.unit_frames_take_the_darker_tint_and_chrome_the_preset(load)
  local a = boot(load, true)
  color(piece(a, "player", a.player, "background"), 0.09, 0.09, 0.09, "player frame art (Dark x 0.6)")
  color(piece(a, "player", a.player, "corner"), 0.09, 0.09, 0.09, "player corner")
  color(a.castBorder, 0.15, 0.15, 0.15, "castbar border (Dark)")
  color(piece(a, "castbar", a.cast, "background"), 0.15, 0.15, 0.15, "castbar background")
  color(a.castFlash, 1, 1, 1, "castbar flash must keep its colour")
  color(a.status, 1, 1, 1, "status glow must keep its colour")
  assert(a.castBorder:GetAlpha() == 0.5, "darkening changed the border's alpha")
end

function T.intensity_and_custom_colour_apply_live(load)
  local a = boot(load, true)
  a.ns.UF:Set("darkmode", "options.intensity", 1, "look")
  color(a.castBorder, 0.5, 0.5, 0.5, "castbar border (Light)")
  color(piece(a, "player", a.player, "background"), 0.3, 0.3, 0.3, "player art (Light x 0.6)")
  a.ns.UF:Set("darkmode", "options.color", { 0.2, 0.4, 0.6 }, "look")
  color(a.castBorder, 0.5, 0.5, 0.5, "custom colour used while its switch is off")
  a.ns.UF:Set("darkmode", "options.customColor", true, "look")
  color(a.castBorder, 0.2, 0.4, 0.6, "castbar border (custom)")
  color(piece(a, "player", a.player, "background"), 0.12, 0.24, 0.36, "player art (custom x 0.6)")
end

function T.turning_it_off_restores_the_exact_colours(load)
  local a = boot(load, true)
  a.ns.DarkMode.db.enabled = false
  a.ns.UF:OnProfileChanged()
  color(a.castBorder, 0.9, 0.8, 0.7, "castbar border after dark mode off")
  assert(a.castBorder:GetAlpha() == 0.5, "restore changed the border's alpha")
  color(piece(a, "player", a.player, "background"), 1, 1, 1, "player art after dark mode off")
end

function T.outside_colour_writes_stay_dark_and_come_back_on_restore(load)
  local a = boot(load, true)
  a.castBorder:SetVertexColor(1, 0, 0)
  color(a.castBorder, 0.15, 0.15, 0.15, "border re-coloured by its owner while dark")
  a.ns.DarkMode.db.enabled = false
  a.ns.DarkMode:Refresh()
  color(a.castBorder, 1, 0, 0, "the owner's last colour after dark mode off")
  a.castBorder:SetVertexColor(0, 1, 0)
  color(a.castBorder, 0, 1, 0, "dark mode still guarding after it was turned off")
end

function T.frames_restyled_later_are_darkened_through_the_engine(load)
  local a = boot(load, true)
  local target = a.world:MakeFrame("TargetFrame")
  a.ns.UF:Restyle("target")
  color(piece(a, "target", target, "background"), 0.09, 0.09, 0.09, "target art restyled after login")
  color(piece(a, "target", target, "ring"), 0.09, 0.09, 0.09, "target elite ring")
end

-- Neither DragonUI nor BetterBlizzFrames darkens windows (owner 2026-12-23: parity, one dark mode).
function T.window_chrome_stays_bright(load)
  local a = boot(load, true)
  local win = a.world:MakeFrame("FriendsFrame")
  a.ns.Chrome.Apply(win, "PortraitFrameTemplate", { stock = false, portrait = false, close = false })
  a.ns.DarkMode:Refresh()
  color(a.ns.Chrome.Pieces(win).TopLeftCorner, 1, 1, 1, "window corner darkened")
end

-- Button art and micro/bag backgrounds are ours (ActionBars/Buttons.lua, MicroArt.lua): border and slot only.
function T.bars_micro_bags_and_minimap_chrome(load)
  local a = boot(load, true, function(a)
    a.button = a.world:MakeFrame("ActionButton1")
    a.icon = a.button:CreateTexture("ActionButton1Icon", "BACKGROUND")
    a.micro = a.world:MakeFrame("CharacterMicroButton")
    a.bag = a.world:MakeFrame("CharacterBag0Slot")
  end)
  local art = { frame = a.button:CreateTexture(nil, "ARTWORK"), slot = a.button:CreateTexture(nil, "BACKGROUND") }
  a.ns.Buttons.art[a.button] = art
  a.micro.bmfBG = a.micro:CreateTexture(nil, "BACKGROUND")
  a.bag.bmfBG = a.bag:CreateTexture(nil, "BACKGROUND")
  a.bag.bmfRing = a.bag:CreateTexture(nil, "OVERLAY")
  a.ns.MinimapUI.border = a.world:MakeTexture()
  a.ns.DarkMode:Refresh()
  color(art.frame, 0.15, 0.15, 0.15, "action button border")
  color(art.slot, 0.15, 0.15, 0.15, "action button slot")
  color(a.icon, 1, 1, 1, "ability icon must keep its colour")
  color(a.micro.bmfBG, 0.15, 0.15, 0.15, "micro button background")
  color(a.bag.bmfRing, 0.15, 0.15, 0.15, "bag slot ring")
  color(a.bag.bmfBG, 0.15, 0.15, 0.15, "bag slot background")
  color(a.ns.MinimapUI.border, 0.15, 0.15, 0.15, "minimap border")
end

function T.options_page_and_switch(load)
  local a = boot(load, true)
  local keys = {}
  for _, e in ipairs(a.ns.Settings:For("darkmode")) do keys[e.key .. (e.index and ("." .. e.index) or "")] = true end
  for _, k in ipairs({ "options.intensity", "options.customColor", "options.color.1", "options.color.2",
    "options.color.3" }) do
    assert(keys[k], "missing dark mode setting " .. k)
  end
  assert(a.ns.UF:Get("darkmode", "options.intensity") == 3, "DragonUI's default intensity is Dark (3)")
  assert(a.ns.UF.byKey.darkmode.module == "DarkMode", "settings page must belong to the DarkMode module")
end

-- BetterBlizzFrames dark-mode extras (package E) ---------------------------------------------------

-- MirrorTimer.xml / CastingBarFrame.xml (18414): MirrorTimer1Border, <bar>Border and <bar>BorderShield.
local function extrasWorld(a)
  a.mirror = a.world:MakeTexture("MirrorTimer1Border")
  a.buff = a.world:MakeFrame("TargetFrameBuff1")
  a.debuff = a.world:MakeFrame("TargetFrameDebuff1")
  a.toggle = a.world:MakeFrame("BetterMoPFramesBuffToggle")
  a.toggle.tex = a.toggle:CreateTexture(nil, "ARTWORK")
end

local function slice(a)
  local s = {}
  for i = 1, 9 do s[i] = a.world:MakeTexture() end
  return s
end

function T.extras_tint_timers_toggle_party_castbars(load)
  local a = boot(load, true, extrasWorld)
  local party = a.G.BetterMoPFramesPartyCastbar1Border
  a.ns.DarkMode:Refresh()
  color(a.mirror, 0.15, 0.15, 0.15, "mirror timer border")
  color(a.toggle.tex, 0.15, 0.15, 0.15, "buff collapse button")
  if party then color(party, 0.15, 0.15, 0.15, "party castbar border") end
end

function T.extras_aura_borders_buffs_only(load)
  local a = boot(load, true, extrasWorld)
  local buffRing, debuffRing = a.ns.AuraBorder(a.buff), a.ns.AuraBorder(a.debuff)
  debuffRing:SetVertexColor(0.8, 0, 0)
  a.ns.DarkMode:Refresh()
  color(buffRing, 0.15, 0.15, 0.15, "buff border")
  color(debuffRing, 0.8, 0, 0, "debuff border keeps its dispel colour")
  a.ns.UF:Set("darkmode", "options.auras", false, "look")
  color(buffRing, 1, 1, 1, "buff border with aura darkening off")
end

function T.extras_nameplate_borders(load)
  local a = boot(load, true, extrasWorld)
  local p = { bg = slice(a), castFrame = slice(a) }
  a.ns.Nameplates.plates[a.world:MakeFrame()] = p
  a.ns.DarkMode:Refresh()
  color(p.bg[5], 0.15, 0.15, 0.15, "plate border")
  color(p.castFrame[1], 0.15, 0.15, 0.15, "plate castbar border")
  a.ns.UF:Set("darkmode", "options.nameplates", false, "look")
  color(p.bg[5], 1, 1, 1, "plate border with plate darkening off")
end

function T.extras_tooltip_edge(load)
  local a = boot(load, true, extrasWorld)
  local r = a.ns.DarkMode:TooltipEdge()
  assert(r and near(r[1], 0.15), "no dark tooltip edge")
  a.ns.UF:Set("darkmode", "options.tooltip", false, "look")
  assert(a.ns.DarkMode:TooltipEdge() == nil, "tooltip edge with the option off")
end

return T
