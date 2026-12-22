local _, ns = ...

-- Retail art on Blizzard's own action buttons. Atlas rects and the 79-cell canvas are
-- DragonUI's (modules/buttons.lua, utils/atlas.lua; MIT, (c) NeticSoul); the art is Blizzard's.
local Buttons = { art = {}, overlays = {} }
ns.Buttons = Buttons

local NEW, NEW2 = "ActionBars\\uiactionbar2x_new", "ActionBars\\uiactionbar2x_new2"
local function rect(l, r, t, b) return { l / 512, r / 512, t / 1024, b / 1024 } end
local FRAME, SLOT = rect(359, 451, 649, 739), rect(359, 487, 209, 333)
local HIGHLIGHT, PUSHED = rect(360, 452, 186, 276), rect(361, 453, 353, 443)
local EQUIPPED, FLASH = rect(361, 453, 449, 539), rect(358, 450, 92, 182)
local SKINNERS = { "Masque", "ButtonFacade" }

ns.UF:RegisterSkin({
  key = "buttons", module = "ActionBars", label = "Buttons",
  defaults = { text = { hotkey = true, short = true, hotkeySize = 12, macro = true, countSize = 14 }, tint = true,
    rangeStyle = "icon", zoom = false, hideEquipped = false, keys = { down = false } },
})
ns.Settings:Register("buttons", {
  { key = "text.hotkey", kind = "check", label = "Show key bindings", group = "text", scope = "look" },
  { key = "text.short", kind = "check", label = "Short key names", group = "text", scope = "look" },
  { key = "text.hotkeySize", kind = "slider", label = "Key binding size", min = 8, max = 20, step = 1,
    group = "text", scope = "look" },
  { key = "text.macro", kind = "check", label = "Show macro names", group = "text", scope = "look" },
  { key = "text.countSize", kind = "slider", label = "Count size", min = 8, max = 20, step = 1,
    group = "text", scope = "look" },
  { key = "tint", kind = "check", label = "Range colour", group = "color", scope = "look" },
  { key = "rangeStyle", kind = "select", label = "Out of range", group = "color", scope = "look",
    choices = { { value = "icon", label = "Red icon" }, { value = "overlay", label = "Red overlay" },
      { value = "desaturate", label = "Grey icon" } } },
  { key = "zoom", kind = "check", label = "Zoom icons", group = "text", scope = "look" },
  { key = "hideEquipped", kind = "check", label = "Hide equipped item border", group = "text", scope = "look" },
  { key = "keys.down", kind = "check", label = "Cast on key down", group = "keys", scope = "look" },
})

local FONT = "Fonts\\ARIALN.TTF"

function Buttons:SkinBlocked()
  for _, name in ipairs(SKINNERS) do
    if IsAddOnLoaded(name) then return name end
  end
end

function Buttons:Each(fn)
  for _, bar in ipairs(ns.ActionBarList) do
    for i = 1, bar.count do
      local button = _G[bar.pattern:format(i)]
      if button then fn(button, bar) end
    end
  end
end

-- Retail's 79-px icon opening inside a 92x90 frame: the art reaches 9 right, 4 up, 4 left, 7 down.
local function canvas(tex, button, right, top, left, bottom)
  local c = button:GetWidth() / 79
  tex:ClearAllPoints()
  tex:SetPoint("TOPRIGHT", button, "TOPRIGHT", right * c, top * c)
  tex:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", -left * c, -bottom * c)
end

local function dress(tex, button, sheet, coords)
  if not tex then return end
  tex:SetTexture(ns.UF.Media(sheet))
  tex:SetTexCoord(unpack(coords))
  canvas(tex, button, 9, 4, 4, 7)
end

local function skinButton(button, bar)
  local name = button:GetName()
  local art = Buttons.art[button]
  if not art then
    art = { frame = button:CreateTexture(nil, "ARTWORK", nil, 7) }
    if bar.key == "mainbar" then art.slot = button:CreateTexture(nil, "BACKGROUND", nil, -8) end
    Buttons.art[button] = art
  end
  dress(art.frame, button, NEW, FRAME)
  if art.slot then
    art.slot:SetTexture(ns.UF.Media(NEW))
    art.slot:SetTexCoord(unpack(SLOT))
    canvas(art.slot, button, 7, 4, 4, 7)
  end
  -- Pet and stance buttons have no <name>NormalTexture (probe), so ask the button for it.
  local stock = button:GetNormalTexture() or _G[name .. "NormalTexture"]
  if stock then stock:SetAlpha(0) end
  button:SetPushedTexture(ns.UF.Media(NEW2))
  dress(button:GetPushedTexture(), button, NEW2, PUSHED)
  button:SetHighlightTexture(ns.UF.Media(NEW2))
  dress(button:GetHighlightTexture(), button, NEW2, HIGHLIGHT)
  if button.SetCheckedTexture then
    button:SetCheckedTexture(ns.UF.Media(NEW2))
    dress(button:GetCheckedTexture(), button, NEW2, HIGHLIGHT)
  end
  dress(_G[name .. "Border"], button, NEW2, EQUIPPED)
  dress(_G[name .. "Flash"], button, NEW2, FLASH)
end

-- Shortest form first: whole key names, then modifier prefixes (English client).
local SHORT = {
  { "Middle Mouse", "M3" }, { "Mouse Wheel Up", "MU" }, { "Mouse Wheel Down", "MD" },
  { "Mouse Button ", "M" }, { "Num Pad ", "N" }, { "Spacebar", "BAR" }, { "Caps Lock", "CL" },
  { "Num Lock", "NL" }, { "MOUSEWHEELUP", "MU" }, { "MOUSEWHEELDOWN", "MD" }, { "BUTTON", "M" },
  { "NUMPAD", "N" }, { "SPACE", "BAR" }, { "ALT%-", "a" }, { "CTRL%-", "c" }, { "SHIFT%-", "s" },
  { "([ACSacs])%-", string.lower },
}

function Buttons.ShortKey(text)
  for _, rule in ipairs(SHORT) do text = text:gsub(rule[1], rule[2]) end
  return text
end

local function get(path) return ns.UF:Get("buttons", path) end

local function styleHotkey(button)
  local hotkey = _G[button:GetName() .. "HotKey"]
  if not hotkey then return end
  hotkey:SetFont(ns.Media.Font(FONT), get("text.hotkeySize"), "OUTLINE")
  hotkey:SetAlpha(get("text.hotkey") and 1 or 0)
  local text = hotkey:GetText()
  if get("text.short") and text then hotkey:SetText(Buttons.ShortKey(text)) end
end

-- Regions are not protected, so text, icon crop and the equipped border follow settings even in combat.
local function styleText(button)
  styleHotkey(button)
  local name = button:GetName()
  local macro, count = _G[name .. "Name"], _G[name .. "Count"]
  if macro then macro:SetAlpha(get("text.macro") and 1 or 0) end
  if count then count:SetFont(ns.Media.Font(FONT), get("text.countSize"), "OUTLINE") end
  local icon, border = _G[name .. "Icon"], _G[name .. "Border"]
  if icon and not Buttons:SkinBlocked() then
    local c = get("zoom") and 0.12 or 0.05
    icon:SetTexCoord(c, 1 - c, c, 1 - c)
  end
  if border then border:SetAlpha(get("hideEquipped") and 0 or 1) end
end

function Buttons:RefreshText()
  if ns.ActionBars:Active() then self:Each(styleText) end
end

local function overlay(button, icon)
  local tex = Buttons.overlays[button]
  if not tex then
    tex = button:CreateTexture(nil, "OVERLAY")
    tex:SetTexture(1, 0, 0, 0.35)
    tex:SetAllPoints(icon)
    Buttons.overlays[button] = tex
  end
  return tex
end

local function clearRange(button, icon)
  if icon.SetDesaturated then icon:SetDesaturated(false) end
  local tex = Buttons.overlays[button]
  if tex then tex:Hide() end
end

-- Out of mana blue first, then out of range (DragonUI's rage_indicator.lua order) in the chosen style.
local function tint(button)
  local action = button.action
  if type(action) ~= "number" or not button:IsVisible() then return end
  local icon = _G[button:GetName() .. "Icon"]
  local usable, noMana = IsUsableAction(action)
  local far = usable and not noMana and IsActionInRange(action) == 0
  local style = get("rangeStyle")
  clearRange(button, icon)
  if noMana then
    icon:SetVertexColor(0.5, 0.5, 1)
  elseif far and style == "icon" then
    icon:SetVertexColor(0.8, 0.2, 0.2)
  elseif usable then
    icon:SetVertexColor(1, 1, 1)
    if far and style == "overlay" then overlay(button, icon):Show() end
    if far and style == "desaturate" then icon:SetDesaturated(true) end
  else
    icon:SetVertexColor(0.4, 0.4, 0.4)
  end
end

local function tinting() return ns.ActionBars:Active() and get("tint") end

function Buttons:RefreshRange()
  self:Each(function(button)
    local icon = _G[button:GetName() .. "Icon"]
    if not icon then return end
    if tinting() then tint(button) else clearRange(button, icon) end
  end)
end

local elapsed = 0
Buttons.ticker = CreateFrame("Frame")
Buttons.ticker:SetScript("OnUpdate", function(_, dt)
  elapsed = elapsed + dt
  if elapsed < 0.2 then return end
  elapsed = 0
  if tinting() then Buttons:Each(tint) end
end)

-- 5.4.8's own ActionButtonUseKeyDown (proven in game 2026-12-21); Blizzard keeps vehicle routing.
-- Module off: CVar left alone, unless a "1" of ours would outlive it.
function Buttons:ApplyKeyDown()
  ns.Secure:Run("buttons:keydown", function()
    if not ns.ActionBars:Active() then
      if ns.db.keyDownWritten then SetCVar("ActionButtonUseKeyDown", "0") end
      ns.db.keyDownWritten = nil
      return
    end
    local on = get("keys.down")
    SetCVar("ActionButtonUseKeyDown", on and "1" or "0")
    ns.db.keyDownWritten = on or nil
  end)
end

-- DragonUI keeps empty main-bar slots shown: one showgrid share of ours on each, released with the module.
Buttons.gridShare = {}
function Buttons:ApplyMainGrid()
  ns.Secure:Run("buttons:grid", function()
    local on = ns.ActionBars:Active()
    for i = 1, 12 do
      local b = _G["ActionButton" .. i]
      if b and on ~= (self.gridShare[b] == true) then
        local count = (b:GetAttribute("showgrid") or 0) + (on and 1 or -1)
        b:SetAttribute("showgrid", math.max(0, count))
        self.gridShare[b] = on or nil
        if on then
          b:Show()
        elseif count <= 0 and not (b.action and HasAction(b.action)) then
          b:Hide()
        end
      end
    end
  end)
end

for _, method in ipairs({ "Set", "Reset" }) do
  hooksecurefunc(ns.UF, method, function(_, key)
    if key == "buttons" and ns.UF.enabled then
      Buttons:RefreshText()
      Buttons:RefreshRange()
      Buttons:ApplyKeyDown()
    end
  end)
end
ns:RegisterEvent("UPDATE_BINDINGS", function() Buttons:RefreshText() end)
ns.Media.Use(function() if ns.UF.enabled then Buttons:RefreshText() end end)
hooksecurefunc(ns.UF, "OnProfileChanged", function()
  Buttons:RefreshText()
  Buttons:ApplyKeyDown()
  Buttons:ApplyMainGrid()
end)

-- Buttons are protected: their art waits for the end of combat like any placement.
function Buttons:Refresh()
  if not ns.ActionBars:Active() or self:SkinBlocked() then return end
  ns.Secure:Run("buttons:art", function() self:Each(skinButton) end)
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  if type(_G.ActionButton_UpdateHotkeys) == "function" then
    hooksecurefunc("ActionButton_UpdateHotkeys", function(button)
      if ns.ActionBars:Active() then styleHotkey(button) end
    end)
  end
  if type(_G.ActionButton_UpdateUsable) == "function" then
    hooksecurefunc("ActionButton_UpdateUsable", function(button)
      if tinting() then tint(button) end
    end)
  end
  Buttons:Refresh()
  Buttons:RefreshText()
  Buttons:ApplyKeyDown()
  Buttons:ApplyMainGrid()
end)
