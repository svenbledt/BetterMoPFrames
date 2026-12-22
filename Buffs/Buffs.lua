local _, ns = ...

-- Player auras in DragonUI's layout (modules/buff_frame.lua, MIT, (c) NeticSoul), retail border. Blizzard
-- fills the (non-secure) buttons; each of its anchor passes is followed by ours, in combat too.
local BuffsUI = ns:NewModule("BuffsUI", { enabled = true })
ns.BuffsUI = BuffsUI

local BLOCKERS = { "ElvUI" }
function BuffsUI:Blocker()
  for _, name in ipairs(BLOCKERS) do
    if IsAddOnLoaded(name) then return name end
  end
end
function BuffsUI:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end

local SIZE, BASE_GAP = 30, 6
local anchor = CreateFrame("Frame", "BetterMoPFramesBuffAnchor", UIParent)
anchor:SetSize(SIZE * 12 + BASE_GAP * 11, SIZE * 2 + 15)
local enchantAnchor = CreateFrame("Frame", "BetterMoPFramesEnchantAnchor", UIParent)
enchantAnchor:SetSize(SIZE * 3 + BASE_GAP * 2, SIZE)

ns.Settings:RegisterMovable({
  key = "buffs", module = "BuffsUI", frame = "BetterMoPFramesBuffAnchor",
  defaults = { point = { "TOPRIGHT", "UIParent", "TOPRIGHT", -270, -15 },
    grid = { buffsPerRow = 12, debuffsPerRow = 12, buffRows = 0, debuffRows = 0, gapX = 0, gapY = 15,
      debuffOffset = 60 },
    options = { durationFont = "", durationSize = 0, durationOutline = "", buffScale = 1, debuffScale = 1, order = "blizzard", debuffs = true, toggle = true, collapsed = false,
      separate = false, border = true } },
}, "screen", "Buffs")
ns.Settings:RegisterMovable({
  key = "enchants", module = "BuffsUI", frame = "BetterMoPFramesEnchantAnchor",
  editorWhen = function() return ns.UF:Get("buffs", "options.separate") end,
  defaults = { point = { "TOPRIGHT", "UIParent", "TOPRIGHT", -270, -170 } },
}, "screen", "Weapon enchants")

local function slider(key, label, min, max, step)
  return { key = key, kind = "slider", label = label, min = min, max = max, step = step, group = "size", scope = "look" }
end
ns.Settings:Register("buffs", {
  slider("grid.buffsPerRow", "Buffs per row", 1, 32, 1),
  slider("grid.buffRows", "Buff rows (0: all)", 0, 8, 1),
  slider("grid.debuffsPerRow", "Debuffs per row", 1, 16, 1),
  slider("grid.debuffRows", "Debuff rows (0: all)", 0, 8, 1),
  slider("grid.gapX", "Extra space between icons", 0, 20, 1),
  slider("grid.gapY", "Space between rows", 0, 40, 1),
  slider("grid.debuffOffset", "Debuffs below buffs", 30, 150, 1),
  slider("options.buffScale", "Buff size", 0.5, 2, 0.05),
  slider("options.debuffScale", "Debuff size", 0.5, 2, 0.05),
  { key = "options.durationFont", kind = "select", label = "Timer font", group = "text", scope = "look",
    choices = ns.Media.Choices("font", "Blizzard's") },
  { key = "options.durationSize", kind = "slider", label = "Timer size (0: Blizzard's)", min = 0, max = 24, step = 1,
    group = "text", scope = "look" },
  { key = "options.durationOutline", kind = "select", label = "Timer outline", group = "text", scope = "look",
    choices = { { value = "", label = "Blizzard's" }, { value = "NONE", label = "None" },
      { value = "OUTLINE", label = "Outline" }, { value = "THICKOUTLINE", label = "Thick outline" } } },
  { key = "options.debuffs", kind = "check", label = "Show debuffs", group = "visibility", scope = "look" },
  { key = "options.toggle", kind = "check", label = "Collapse button", group = "visibility", scope = "look" },
  { key = "options.order", kind = "select", label = "Buff order", group = "features", scope = "look",
    choices = { { value = "blizzard", label = "Blizzard's" }, { value = "player_first", label = "Mine first" },
      { value = "other_first", label = "Others' first" }, { value = "duration", label = "Shortest first" } } },
  { key = "options.separate", kind = "check", label = "Weapon enchants on their own", group = "features",
    scope = "look" },
  { key = "options.border", kind = "check", label = "Retail icon border", group = "features", scope = "look" },
})

local function opt(key) return ns.UF:Get("buffs", "options." .. key) end
local function grid(key) return ns.UF:Get("buffs", "grid." .. key) end

-- DragonUI's collapse arrow (CollapseButton atlas, RetailUI's cut of Blizzard art).
local ARROW = { right = { 5 / 64, 22 / 64, 31 / 64, 62 / 64 }, left = { 4 / 64, 22 / 64, 0, 31 / 64 } }
local toggle

-- BBF buffDurationFont.lua: the timer text's font, size and outline; the stock font is kept to hand back.
local stockFont = setmetatable({}, { __mode = "k" })
local function durationFont(name)
  local text = _G[name .. "Duration"]
  if not text then return end
  local face, size, outline = opt("durationFont"), opt("durationSize"), opt("durationOutline")
  local custom = (face ~= nil and face ~= "") or (size or 0) > 0 or (outline ~= nil and outline ~= "")
  local stock = stockFont[text]
  if not stock then
    if not custom then return end
    stock = { text:GetFont() }
    if not stock[1] then return end
    stockFont[text] = stock
  end
  text:SetFont(ns.Media.Path("font", face) or stock[1], (size or 0) > 0 and size or stock[2],
    outline == "NONE" and "" or (outline ~= nil and outline ~= "") and outline or stock[3])
end

-- Retail border; debuffs and enchants keep the stock border's colour (dispel type, enchant purple).
local function border(button, name)
  durationFont(name)
  local stock = _G[name .. "Border"]
  local on = opt("border")
  local ring = (on or button.bmfRing) and ns.AuraBorder(button)
  if ring then
    button.bmfRing = true
    if on then ring:Show() else ring:Hide() end
    local rules = ns.AuraRules
    if rules and rules.On() and rules.Get("options.plainBorder") and name:find("^Debuff") then
      ring:SetVertexColor(1, 1, 1)
    elseif stock and on then
      ring:SetVertexColor(stock:GetVertexColor())
    end
  end
  if stock then stock:SetAlpha(on and 0 or 1) end
end

-- Only icons we hid come back on our own pass; Blizzard shows the rest on its next update.
local hiddenByUs = {}
local function hide(button)
  if button:IsShown() then
    button:Hide()
    hiddenByUs[button] = true
  end
end

-- The aura rules (UnitFrames/Skins/AuraRules.lua) decide per button; off, every button shows.
local function keep(button, kind)
  local rules = ns.AuraRules
  if not rules then return true end
  return rules.Player(button, kind, PlayerFrame.unit or "player")
end

local function put(button, index, perRow, scale, top, relTo)
  if hiddenByUs[button] then
    hiddenByUs[button] = nil
    button:Show()
  end
  local col, row = (index - 1) % perRow, math.floor((index - 1) / perRow)
  local step = SIZE * scale + BASE_GAP + grid("gapX")
  local y = top - row * (SIZE * scale + grid("gapY"))
  button:SetScale(scale)
  button:ClearAllPoints()
  button:SetPoint("TOPRIGHT", relTo, "TOPRIGHT", -col * step / scale, y / scale)
end

-- Buff order (DragonUI's CompareBuffEntries): mine/others first or shortest first, then Blizzard's index.
local MINE = { player = true, pet = true, vehicle = true }
local buffs, slots, mine, left = {}, {}, {}, {}
local function before(a, b)
  local order = opt("order")
  if order == "player_first" or order == "other_first" then
    if mine[a] ~= mine[b] then return (mine[a] == true) == (order == "player_first") end
  elseif order == "duration" and left[a] ~= left[b] then
    return left[a] < left[b]
  end
  return a:GetID() < b:GetID()
end

local function sortBuffs()
  if opt("order") == "blizzard" then return end
  local unit, now = PlayerFrame.unit or "player", GetTime()
  for _, b in ipairs(buffs) do
    local _, _, _, _, _, _, expires, caster = UnitAura(unit, b:GetID(), "HELPFUL")
    mine[b] = MINE[caster or ""] == true
    left[b] = (expires and expires > 0) and expires - now or math.huge
  end
  table.sort(buffs, before)
end

function BuffsUI:Layout()
  if not self.installed then return end
  wipe(buffs)
  wipe(slots)
  local separate = opt("separate")
  if ConsolidatedBuffs:IsShown() then slots[#slots + 1] = ConsolidatedBuffs end
  for i = 1, BuffFrame.numEnchants or 0 do
    local e = _G["TempEnchant" .. i]
    if separate then
      put(e, i, 3, opt("buffScale"), 0, enchantAnchor)
    else
      slots[#slots + 1] = e
    end
    border(e, "TempEnchant" .. i)
  end
  for i = 1, BUFF_ACTUAL_DISPLAY do
    local b = _G["BuffButton" .. i]
    if b and not b.consolidated then
      if keep(b, "buffs") then buffs[#buffs + 1] = b else hide(b) end
    end
  end
  sortBuffs()
  for _, b in ipairs(buffs) do
    slots[#slots + 1] = b
    border(b, b:GetName())
  end

  local zoom = anchor:GetScale() or 1
  local perRow, cap, scale = grid("buffsPerRow"), grid("buffRows"), opt("buffScale") * zoom
  local collapsed = opt("toggle") and opt("collapsed")
  local shown = 0
  for i, slot in ipairs(slots) do
    if collapsed or (cap > 0 and i > cap * perRow) then
      hide(slot)
    else
      put(slot, i, perRow, scale, 0, anchor)
      shown = i
    end
  end
  local rows = math.ceil(shown / perRow)
  local top = -(math.max(rows, 1) - 1) * (SIZE * scale + grid("gapY")) - grid("debuffOffset")

  local dPerRow, dCap, dScale = grid("debuffsPerRow"), grid("debuffRows"), opt("debuffScale") * zoom
  local n = 0
  for i = 1, DEBUFF_ACTUAL_DISPLAY do
    local d = _G["DebuffButton" .. i]
    if d then
      local wanted = opt("debuffs") and keep(d, "debuffs")
      if wanted then n = n + 1 end
      if not wanted or (dCap > 0 and n > dCap * dPerRow) then
        hide(d)
      else
        put(d, n, dPerRow, dScale, top, anchor)
        border(d, "DebuffButton" .. i)
      end
    end
  end
  if toggle then toggle:Update(#slots > 0) end
end

local function makeToggle()
  local b = CreateFrame("Button", "BetterMoPFramesBuffToggle", UIParent)
  b:SetSize(9, 17)
  b:SetPoint("LEFT", anchor, "TOPRIGHT", 6, -SIZE / 2)
  local tex = b:CreateTexture(nil, "ARTWORK")
  tex:SetAllPoints(b)
  tex:SetTexture(ns.UF.Media("Buffs\\CollapseButton"))
  b.tex = tex
  b:SetScript("OnClick", function()
    ns.UF:Set("buffs", "options.collapsed", not opt("collapsed"), "look")
  end)
  function b:Update(any)
    tex:SetTexCoord(unpack(opt("collapsed") and ARROW.left or ARROW.right))
    if opt("toggle") and any then self:Show() else self:Hide() end
  end
  return b
end

local enchants = -1
ns:RegisterEvent("PLAYER_LOGIN", function()
  if not BuffsUI:Active() or not _G.ConsolidatedBuffs then
    enchantAnchor:Hide()
    return
  end
  BuffsUI.installed = true
  toggle = makeToggle()
  hooksecurefunc("BuffFrame_UpdateAllBuffAnchors", function() BuffsUI:Layout() end)
  -- Blizzard re-reads enchants twice a second; only a changed count needs a new layout.
  hooksecurefunc("TemporaryEnchantFrame_Update", function()
    if BuffFrame.numEnchants ~= enchants then
      enchants = BuffFrame.numEnchants
      BuffsUI:Layout()
    end
  end)
  ConsolidatedBuffs:HookScript("OnShow", function() BuffsUI:Layout() end)
  ConsolidatedBuffs:HookScript("OnHide", function() BuffsUI:Layout() end)
  BuffsUI:Layout()
end)

hooksecurefunc(ns.UF, "Restyle", function(_, key)
  if key == "buffs" or key == "enchants" or key == "auras" then BuffsUI:Layout() end
end)
hooksecurefunc(ns.UF, "OnProfileChanged", function() BuffsUI:Layout() end)
