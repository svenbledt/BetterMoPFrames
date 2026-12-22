-- Aura rules after BetterBlizzFrames' aura options (behaviour only: BBF is All Rights Reserved, nothing of
-- its code or text is used). Which target, focus and player auras show, how big, how they glow and sort.
-- Applied by UnitFrames/Auras.lua (target/focus) and Buffs/Buffs.lua (player). docs/2026-12-23-bbf-auras.md.
local _, ns = ...

local Rules = {}
ns.AuraRules = Rules

local function filter()
  return { show = true, blacklist = true, whitelist = false, short = false, mine = false, purgeable = false,
    mount = false }
end

ns.UF:RegisterSkin({ key = "auras", label = "Auras",
  defaults = {
    options = { enabled = false, clickthrough = false, printIds = false, quickLists = true, plainBorder = false,
      sameSize = false },
    target = { buffs = filter(), debuffs = filter() },
    focus = { buffs = filter(), debuffs = filter() },
    player = { buffs = filter(), debuffs = filter() },
    layout = { perRow = 6, gapX = 3, gapY = 4, scale = 1, smallScale = 1, x = 0, y = 0 },
    size = { enlarged = 1.4, compacted = 0.7, purgeable = 1 },
    sort = { important = true, enlarged = true, mine = true, purgeable = false },
    glow = { important = true, pandemic = true, pandemicMine = true, purge = false },
    cooldown = { swipe = false, hideText = false },
    lists = { whitelist = {}, blacklist = {} },
  },
})

local function check(key, label, group)
  return { key = key, kind = "check", label = label, group = group, scope = "look" }
end
local function slider(key, label, min, max, step, group)
  return { key = key, kind = "slider", label = label, min = min, max = max, step = step, group = group or "size",
    scope = "look" }
end

local entries = {
  check("options.enabled", "Use these aura rules", "features"),
  check("options.clickthrough", "Click through target/focus auras", "features"),
  check("options.quickLists", "Shift+Alt click: left whitelists, right blacklists", "features"),
  check("options.printIds", "Print spell ID on mouse-over", "features"),
  check("options.plainBorder", "No debuff type colour on borders", "features"),
  check("options.sameSize", "Others' auras as big as mine", "features"),
  check("cooldown.swipe", "Cooldown swipe on player auras", "features"),
  check("cooldown.hideText", "Hide time text under player auras", "features"),
}
local UNITS = { { "target", "Target" }, { "focus", "Focus" }, { "player", "Player" } }
for _, u in ipairs(UNITS) do
  for _, k in ipairs({ { "buffs", "buffs" }, { "debuffs", "debuffs" } }) do
    local p, name = u[1] .. "." .. k[1] .. ".", u[2] .. " " .. k[2]
    entries[#entries + 1] = check(p .. "show", name .. ": show", "filter")
    entries[#entries + 1] = check(p .. "blacklist", name .. ": hide blacklisted", "filter")
    entries[#entries + 1] = check(p .. "whitelist", name .. ": whitelisted", "filter")
    entries[#entries + 1] = check(p .. "short", name .. ": under one minute", "filter")
    if u[1] ~= "player" then entries[#entries + 1] = check(p .. "mine", name .. ": only mine", "filter") end
    if k[1] == "buffs" then
      if u[1] ~= "player" then entries[#entries + 1] = check(p .. "purgeable", name .. ": purgeable", "filter") end
      entries[#entries + 1] = check(p .. "mount", name .. ": always mounts", "filter")
    end
  end
end
for _, e in ipairs({
  slider("layout.perRow", "Auras per row", 1, 16, 1),
  slider("layout.gapX", "Space between auras", 0, 12, 1),
  slider("layout.gapY", "Space between rows", 0, 12, 1),
  slider("layout.scale", "Aura size", 0.5, 2, 0.05),
  slider("layout.smallScale", "Others' aura size", 0.5, 2, 0.05),
  slider("layout.x", "Move auras sideways", -100, 100, 1),
  slider("layout.y", "Move auras up/down", -100, 100, 1),
  slider("size.enlarged", "Enlarged aura size", 1, 2.5, 0.05),
  slider("size.compacted", "Compacted aura size", 0.3, 1, 0.05),
  slider("size.purgeable", "Purgeable buff size", 0.5, 2.5, 0.05),
  check("sort.important", "Important first", "sort"),
  check("sort.enlarged", "Enlarged first", "sort"),
  check("sort.purgeable", "Purgeable first", "sort"),
  check("sort.mine", "Mine before others'", "sort"),
  check("glow.important", "Green glow on important auras", "glow"),
  check("glow.pandemic", "Red glow under 5 seconds (whitelist pandemic)", "glow"),
  check("glow.pandemicMine", "Pandemic glow on my auras only", "glow"),
  check("glow.purge", "Blue glow on purgeable buffs", "glow"),
}) do entries[#entries + 1] = e end

function Rules.ParseInput(text)
  text = tostring(text or ""):match("^%s*(.-)%s*$")
  if text == "" then return nil end
  local id = tonumber(text)
  if id then return id, { name = GetSpellInfo(id) or ("Spell " .. id) } end
  return strlower(text), { name = text }
end

local WHITE_FLAGS = { { key = "important", label = "Important" }, { key = "pandemic", label = "Pandemic" },
  { key = "enlarged", label = "Enlarge" }, { key = "compacted", label = "Compact" }, { key = "onlyMine", label = "Mine" } }
local BLACK_FLAGS = { { key = "showMine", label = "Keep mine" } }
entries[#entries + 1] = { key = "lists.whitelist", kind = "list", label = "Whitelist", flags = WHITE_FLAGS,
  parse = Rules.ParseInput, group = "lists", scope = "look" }
entries[#entries + 1] = { key = "lists.blacklist", kind = "list", label = "Blacklist", flags = BLACK_FLAGS,
  parse = Rules.ParseInput, group = "lists", scope = "look" }
ns.Settings:Register("auras", entries)

local function get(path) return ns.UF:Get("auras", path) end
Rules.Get = get
function Rules.On() return ns.UF.db ~= nil and get("options.enabled") == true end

local MINE = { player = true, pet = true, vehicle = true }
function Rules.IsMine(caster) return MINE[caster or ""] == true end

-- Entries are keyed by spell ID or lower-case name; imported lists are untrusted, hence the type checks.
function Rules.Lookup(list, name, id)
  if type(list) ~= "table" then return nil end
  local entry = (id and list[id]) or (type(name) == "string" and list[strlower(name)])
  if type(entry) == "table" then return entry end
end

local mounts, mountCount = {}, -1
function Rules.IsMount(id)
  if not id then return false end
  local n = GetNumCompanions("MOUNT") or 0
  if n ~= mountCount then
    wipe(mounts)
    for i = 1, n do
      local _, _, spellId = GetCompanionInfo("MOUNT", i)
      if spellId then mounts[spellId] = true end
    end
    mountCount = n
  end
  return mounts[id] == true
end

-- aura = { name, id, duration, expires, caster, purgeable, friendly }. Returns show and the whitelist flags.
-- With no narrowing filter on, everything shows; with some on, an aura shows when it matches any of them.
function Rules.Decide(unit, kind, aura)
  local cfg = {}
  for field in pairs(ns.UF:Default("auras", unit .. "." .. kind)) do cfg[field] = get(unit .. "." .. kind .. "." .. field) end
  if not cfg.show then return false end
  local mine = Rules.IsMine(aura.caster)
  local info = {}
  local white = Rules.Lookup(get("lists.whitelist"), aura.name, aura.id)
  if white then
    info.important = white.important == true
    info.pandemic = white.pandemic == true
    info.enlarged = white.enlarged == true
    info.compacted = white.compacted == true
  end
  if cfg.blacklist then
    local black = Rules.Lookup(get("lists.blacklist"), aura.name, aura.id)
    if black and not (black.showMine == true and mine) then return false end
  end
  if white and white.onlyMine == true and not mine then return false end
  if cfg.mount and kind == "buffs" and Rules.IsMount(aura.id) then return true, info end
  local mineApplies = cfg.mine and unit ~= "player" and (kind == "debuffs" or aura.friendly)
  local purgeApplies = cfg.purgeable and kind == "buffs" and unit ~= "player"
  if not (cfg.whitelist or cfg.short or mineApplies or purgeApplies) then return true, info end
  if info.important or info.pandemic or info.enlarged or info.compacted then return true, info end
  local duration, expires = aura.duration or 0, aura.expires or 0
  local short = duration > 0 and duration < 61 and expires > 0
  local ok = (cfg.whitelist and white ~= nil) or (cfg.short and short) or (mineApplies and mine)
    or (purgeApplies and aura.purgeable == true)
  return ok and true or false, info
end

-- Target/focus icon edge: Blizzard's 21 (mine) and 17 (others'), scaled by the rules.
function Rules.Size(entry)
  local base = (entry.mine or get("options.sameSize")) and 21 or 17 * get("layout.smallScale")
  local info = entry.info or {}
  local mult = 1
  if info.enlarged then
    mult = get("size.enlarged")
  elseif info.compacted then
    mult = get("size.compacted")
  elseif entry.purgeable then
    mult = get("size.purgeable")
  end
  return base * mult * get("layout.scale")
end

local function rank(entry)
  local info = entry.info or {}
  if get("sort.important") and info.important then return 1 end
  if get("sort.enlarged") and info.enlarged then return 2 end
  if get("sort.purgeable") and entry.purgeable then return 3 end
  if get("sort.mine") and entry.mine then return 4 end
  return 5
end

function Rules.Sort(list)
  for _, e in ipairs(list) do e.rank = rank(e) end
  table.sort(list, function(a, b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    return a.order < b.order
  end)
end

local function say(msg) print("|cff33ff99BetterMoPFrames|r: " .. msg) end

function Rules.AddToList(which, key, entry)
  local path = "lists." .. which
  local copy = {}
  for k, v in pairs(get(path)) do copy[k] = v end
  copy[key] = entry
  ns.UF:Set("auras", path, copy, "look")
  if ns.Rows then ns.Rows.RefreshAll() end
end

-- Glow: the client's own stealable ring, tinted. Pandemic (red) wins over important (green).
local GLOW = "Interface\\TargetingFrame\\UI-TargetingFrame-Stealable"
local PANDEMIC_SECONDS = 5
local watched = setmetatable({}, { __mode = "k" })

local function glowFor(button)
  if not button.bmfGlow then
    local g = button:CreateTexture(nil, "OVERLAY")
    g:SetTexture(GLOW)
    g:SetBlendMode("ADD")
    g:SetPoint("CENTER", button, "CENTER", 0, 0)
    button.bmfGlow = g
  end
  return button.bmfGlow
end

local function paint(button)
  local state = watched[button]
  local pandemic = state and state.expires and state.expires - GetTime() <= PANDEMIC_SECONDS
  local color = (pandemic and { 1, 0.1, 0.1 }) or (state and state.important and { 0.1, 1, 0.1 }) or nil
  if not color then
    if button.bmfGlow then button.bmfGlow:Hide() end
    return
  end
  local g = glowFor(button)
  local w = button:GetWidth() * 1.4
  g:SetSize(w, w)
  g:SetVertexColor(color[1], color[2], color[3])
  g:Show()
end

-- entry from the caller's pass; on = false clears the button.
function Rules.Glow(button, entry, on)
  local info = on and entry and entry.info or {}
  local state = {
    important = get("glow.important") and info.important or nil,
    expires = (get("glow.pandemic") and info.pandemic and (entry.mine or not get("glow.pandemicMine"))
      and (entry.duration or 0) > 0 and entry.expires) or nil,
  }
  watched[button] = (state.important or state.expires) and state or nil
  paint(button)
end

local driver = CreateFrame("Frame")
Rules.driver = driver
local since = 0
driver:SetScript("OnUpdate", function(_, elapsed)
  since = since + elapsed
  if since < 0.2 then return end
  since = 0
  for button, state in pairs(watched) do
    if state.expires then paint(button) end
  end
end)

local function hookOnce(button)
  if button.bmfRulesHooked then return end
  button.bmfRulesHooked = true
  button:HookScript("OnEnter", function(self)
    local aura = self.bmfAura
    if not (Rules.On() and get("options.printIds") and aura and aura.id) or self.bmfPrinted == aura.id then return end
    self.bmfPrinted = aura.id
    say(tostring(aura.name) .. "  ID: " .. aura.id)
  end)
  button:HookScript("OnMouseUp", function(self, mouse)
    local aura = self.bmfAura
    if not (self.bmfQuick and Rules.On() and get("options.quickLists") and aura and aura.id) then return end
    if not (IsShiftKeyDown() and IsAltKeyDown()) then return end
    local which = mouse == "RightButton" and "blacklist" or "whitelist"
    Rules.AddToList(which, aura.id, { name = aura.name })
    say(tostring(aura.name) .. " (" .. aura.id .. ") added to the " .. which .. ".")
  end)
end

-- Every button our passes touch: remembers its aura for the mouse hooks. quick: Shift+Alt click allowed
-- (not on player buffs, whose right click cancels the buff).
function Rules.Track(button, aura, quick)
  button.bmfAura, button.bmfQuick = aura, quick
  hookOnce(button)
end

-- Player buffs/debuffs: decides, glows and adds the swipe/text options; returns whether it shows.
function Rules.Player(button, kind, unit)
  local id = button:GetID()
  local name, _, _, _, debuffType, duration, expires, caster, _, _, spellId =
    UnitAura(unit, id, kind == "buffs" and "HELPFUL" or "HARMFUL")
  local aura = { name = name, id = spellId, duration = duration, expires = expires, caster = caster,
    friendly = true, type = debuffType }
  local on = Rules.On()
  local show, info = true, nil
  if on and name then show, info = Rules.Decide("player", kind, aura) end
  local entry = { info = info, mine = Rules.IsMine(caster), duration = duration, expires = expires }
  Rules.Track(button, aura, false)
  Rules.Glow(button, entry, on and show)
  local swipe = on and get("cooldown.swipe") and (duration or 0) > 0
  if swipe and not button.bmfSwipe then
    button.bmfSwipe = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    button.bmfSwipe:SetAllPoints(button)
  end
  if button.bmfSwipe then
    if swipe then
      button.bmfSwipe:Show()
      CooldownFrame_SetTimer(button.bmfSwipe, expires - duration, duration, 1)
    else
      button.bmfSwipe:Hide()
    end
  end
  local text = _G[button:GetName() .. "Duration"]
  if text then text:SetAlpha((on and get("cooldown.hideText")) and 0 or 1) end
  return show
end
