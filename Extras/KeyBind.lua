-- Hover a bar button and press a key to bind it: DragonUI's keybinding.lua (MIT, (c) NeticSoul), without
-- LibKeyBound, on 5.4.8's own SetBinding and SaveBindings. /bmf kb toggles it; combat ends it.
local _, ns = ...

local KeyBind = ns.Extras.Module("KeyBind", true)

-- Binding commands per bar, from Bindings.xml and MultiActionBars.xml (18414).
local BARS = {
  { "ActionButton%d", 12, "ACTIONBUTTON%d" }, { "MultiBarBottomLeftButton%d", 12, "MULTIACTIONBAR1BUTTON%d" },
  { "MultiBarBottomRightButton%d", 12, "MULTIACTIONBAR2BUTTON%d" }, { "MultiBarRightButton%d", 12, "MULTIACTIONBAR3BUTTON%d" },
  { "MultiBarLeftButton%d", 12, "MULTIACTIONBAR4BUTTON%d" }, { "PetActionButton%d", 10, "BONUSACTIONBUTTON%d" },
  { "StanceButton%d", 10, "SHAPESHIFTBUTTON%d" },
}
local IGNORED = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, UNKNOWN = true }
local MOUSE = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }

local function say(msg) print("|cff33ff99BetterMoPFrames|r: " .. msg) end

local catcher = CreateFrame("Button", "BetterMoPFramesKeyBinder", UIParent)
catcher:SetFrameStrata("DIALOG")
catcher:EnableKeyboard(true)
catcher:EnableMouseWheel(true)
catcher:RegisterForClicks("AnyUp")
catcher:Hide()
local glow = catcher:CreateTexture(nil, "OVERLAY")
glow:SetAllPoints(catcher)
glow:SetTexture(0, 0.6, 1, 0.35)
KeyBind.catcher = catcher

local function keysOf(command)
  local keys = { GetBindingKey(command) }
  return #keys > 0 and table.concat(keys, ", ") or "Not bound"
end

local function tooltip()
  local tt = _G["GameTooltip"]
  tt:SetOwner(catcher, "ANCHOR_RIGHT")
  tt:SetText(_G["BINDING_NAME_" .. catcher.command] or catcher.command)
  tt:AddLine(keysOf(catcher.command), 1, 1, 1)
  tt:AddLine("Press a key to bind it, Escape to clear.", 0.7, 0.7, 0.7)
  tt:Show()
end

function KeyBind:Press(key)
  local command = catcher.command
  if not (self.active and command) or IGNORED[key] then return end
  if key == "ESCAPE" then
    for _, bound in ipairs({ GetBindingKey(command) }) do SetBinding(bound) end
  else
    local mods = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "")
      .. (IsShiftKeyDown() and "SHIFT-" or "")
    SetBinding(mods .. key, command)
  end
  self.changed = true
  tooltip()
end

catcher:SetScript("OnKeyDown", function(_, key) KeyBind:Press(key) end)
catcher:SetScript("OnClick", function(_, button) if MOUSE[button] then KeyBind:Press(MOUSE[button]) end end)
catcher:SetScript("OnMouseWheel", function(_, delta) KeyBind:Press(delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN") end)
catcher:SetScript("OnLeave", function(self)
  self:Hide()
  _G["GameTooltip"]:Hide()
end)

local function onEnter(button)
  if not KeyBind.active then return end
  catcher.command = button.bmfBindCommand
  catcher:ClearAllPoints()
  catcher:SetAllPoints(button)
  catcher:Show()
  tooltip()
end

local function buildBanner()
  local banner = CreateFrame("Frame", nil, UIParent)
  banner:SetSize(420, 56)
  banner:SetPoint("TOP", UIParent, "TOP", 0, -120)
  banner:SetFrameStrata("DIALOG")
  banner:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
  banner:SetBackdropColor(0.06, 0.06, 0.08, 0.92)
  local text = banner:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  text:SetPoint("TOP", banner, "TOP", 0, -10)
  text:SetText("Keybinding mode: hover a button and press a key.")
  local done = ns.W.Button(banner, "Done", function() KeyBind:Stop() end, 90, 20)
  done:SetPoint("BOTTOM", banner, "BOTTOM", 0, 6)
  banner:Hide()
  return banner
end

function KeyBind:Start()
  if not self:Active() or self.active then return end
  if InCombatLockdown() then return say("keybinding mode is not available in combat.") end
  self.banner = self.banner or buildBanner()
  self.active, self.changed = true, false
  self.banner:Show()
end

function KeyBind:Stop()
  if not self.active then return end
  self.active = false
  catcher:Hide()
  if self.banner then self.banner:Hide() end
  if self.changed then SaveBindings(GetCurrentBindingSet()) end
end

function KeyBind:Toggle()
  if self.active then self:Stop() else self:Start() end
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  for _, bar in ipairs(BARS) do
    for i = 1, bar[2] do
      local button = _G[bar[1]:format(i)]
      if button then
        button.bmfBindCommand = bar[3]:format(i)
        button:HookScript("OnEnter", onEnter)
      end
    end
  end
end)
-- Bindings cannot change in combat; what was set so far is saved.
ns:RegisterEvent("PLAYER_REGEN_DISABLED", function() KeyBind:Stop() end)
