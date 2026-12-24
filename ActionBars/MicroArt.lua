local _, ns = ...

-- Retail art on Blizzard's own micro buttons and bag slots. Cells and sizes are DragonflightUI's
-- (Mixin/Micromenu.mixin.lua) and DragonUI's (modules/micromenu.lua; MIT); the art is Blizzard's.
local MicroArt = {}
ns.MicroArt = MicroArt

local SHEET, PVP, BAGS = "Micromenu\\uimicromenu2x", "Micromenu\\micropvp", "Bags\\bagslots2x"
local function cell(c, r) return { (1 + 66 * c) / 1024, (65 + 66 * c) / 1024, (1 + 84 * r) / 512, (83 + 84 * r) / 512 } end
local function px(l, r, t, b) return { l / 512, r / 512, t / 128, b / 128 } end

local ORDER = { "CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "AchievementMicroButton",
  "QuestLogMicroButton", "GuildMicroButton", "PVPMicroButton", "LFDMicroButton", "CompanionsMicroButton",
  "EJMicroButton", "StoreMicroButton", "MainMenuMicroButton", "HelpMicroButton" }
local GAME_MENU = { cell(2, 5), cell(2, 3), cell(2, 4), cell(2, 2) }
-- Up, Down, Highlight, Disabled. Help shares the game menu cell (hidden on this client, probe 2026-12-22).
MicroArt.CELLS = {
  SpellbookMicroButton = { cell(8, 0), cell(7, 4), cell(7, 5), cell(7, 3) },
  TalentMicroButton = { cell(7, 2), cell(7, 0), cell(7, 1), cell(6, 5) },
  AchievementMicroButton = { cell(0, 3), cell(0, 1), cell(0, 2), cell(0, 0) },
  QuestLogMicroButton = { cell(6, 0), cell(5, 4), cell(5, 5), cell(5, 3) },
  GuildMicroButton = { cell(4, 5), cell(3, 5), cell(4, 4), cell(3, 4) },
  LFDMicroButton = { cell(3, 3), cell(3, 1), cell(3, 2), cell(3, 0) },
  CompanionsMicroButton = { cell(2, 1), cell(1, 5), cell(2, 0), cell(1, 4) },
  EJMicroButton = { cell(1, 1), cell(0, 5), cell(1, 0), cell(0, 4) },
  StoreMicroButton = { cell(6, 4), cell(6, 3), cell(6, 2), cell(6, 1) },
  MainMenuMicroButton = GAME_MENU,
  HelpMicroButton = GAME_MENU,
}
local BG_UP, BG_DOWN = cell(1, 2), cell(1, 3)
-- Blizzard's stacked spot is laid out for 58px buttons with an 18px empty top; ours have none.
local STOCK_TOP = 26
local STATES = { "Normal", "Pushed", "Highlight", "Disabled" }

-- Pinned: any later reset of the file, by button or by texture, is undone (late probe 2026-12-22).
local busy = false
local function paint(button, kind)
  local want = button.bmfArt[kind]
  busy = true
  button["Set" .. kind .. "Texture"](button, want.path)
  local t = button["Get" .. kind .. "Texture"](button)
  if t then t:SetTexCoord(unpack(want.coords)) end
  busy = false
  return t
end

local function stateArt(button, kind, file, coords)
  button.bmfArt = button.bmfArt or {}
  local first = not button.bmfArt[kind]
  button.bmfArt[kind] = { path = ns.UF.Media(file), coords = coords }
  local t = paint(button, kind)
  if first then
    hooksecurefunc(button, "Set" .. kind .. "Texture", function() if not busy then paint(button, kind) end end)
    if t then
      hooksecurefunc(t, "SetTexture", function(_, path)
        if not busy and path ~= button.bmfArt[kind].path then paint(button, kind) end
      end)
    end
  end
  return t
end

local function background(button)
  if not button.bmfBG then
    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetPoint("TOPLEFT", button, "TOPLEFT", -1, 1)
    bg:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 0)
    bg:SetTexture(ns.UF.Media(SHEET))
    button.bmfBG = bg
    button:HookScript("OnMouseDown", function() bg:SetTexCoord(unpack(BG_DOWN)) end)
    button:HookScript("OnMouseUp", function() bg:SetTexCoord(unpack(BG_UP)) end)
  end
  button.bmfBG:SetTexCoord(unpack(BG_UP))
end

local function retailSize(button)
  button:SetHitRectInsets(0, 0, 0, 0)
end

local function styleCharacter(button)
  for _, kind in ipairs({ "Normal", "Pushed", "Disabled" }) do
    local t = button["Get" .. kind .. "Texture"](button)
    if t then t:SetAlpha(0) end
  end
  local hl = stateArt(button, "Highlight", SHEET, BG_UP)
  if hl then
    hl:SetBlendMode("ADD")
    hl:SetAlpha(0.5)
  end
  local portrait = _G["MicroButtonPortrait"]
  if portrait then
    portrait:ClearAllPoints()
    local w, h = button:GetSize()
    portrait:SetSize(w * 18 / 32, h * 24 / 40)
    portrait:SetPoint("CENTER", button, "CENTER", 0, -0.5)
  end
end

-- Blizzard sets these icons' alpha again on every press and release (PVPMicroButton_SetPushed / _SetNormal).
local function keepInvisible(name)
  local icon = _G[name]
  if not icon then return end
  icon:SetAlpha(0)
  if icon.bmfInvisible then return end
  icon.bmfInvisible = true
  hooksecurefunc(icon, "SetAlpha", function(self, alpha) if alpha ~= 0 then self:SetAlpha(0) end end)
end

local function stylePVP(button)
  local horde = UnitFactionGroup("player") == "Horde"
  local coords = horde and { 118 / 256, 236 / 256, 0, 151 / 256 } or { 0, 118 / 256, 0, 151 / 256 }
  for _, kind in ipairs(STATES) do
    local t = stateArt(button, kind, PVP, coords)
    if t and kind == "Disabled" and t.SetDesaturated then t:SetDesaturated(true) end
    if t and kind == "Highlight" then t:SetBlendMode("ADD") end
  end
  keepInvisible("PVPMicroButtonTexture")
end

-- Blizzard's alert flash is a 64px glow offset for 58px buttons; it becomes the highlight cell over ours.
local function flash(button, name)
  local glow = _G[name .. "Flash"]
  if not glow then return end
  glow:ClearAllPoints()
  glow:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
  glow:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
  local cells = MicroArt.CELLS[name]
  glow:SetTexture(ns.UF.Media(SHEET))
  glow:SetTexCoord(unpack(cells and cells[3] or BG_UP))
  glow:SetBlendMode("ADD")
end

function MicroArt:StyleMicro()
  for _, name in ipairs(ORDER) do
    local button = _G[name]
    if button then
      retailSize(button)
      flash(button, name)
      background(button)
      if name == "CharacterMicroButton" then
        styleCharacter(button)
      elseif name == "PVPMicroButton" then
        stylePVP(button)
      else
        for i, kind in ipairs(STATES) do stateArt(button, kind, SHEET, MicroArt.CELLS[name][i]) end
      end
    end
  end
  keepInvisible("GuildMicroButtonTabard")
  -- The latency bar covers the whole game menu button; retail has none.
  keepInvisible("MainMenuBarPerformanceBar")
end

-- Character is placed by the `micromenu` skin (or Blizzard in vehicles and pet battles); the rest
-- follow it, hidden ones left out. Blizzard's narrow stacked spot gets smaller buttons and a row gap.
function MicroArt:Chain()
  local own = ns.ActionBars.MicroOwnSpot()
  local w, h, step = 32, 40, -3
  if not own then w, h, step = 24, 30, -1 end
  local character, prev = _G["CharacterMicroButton"], nil
  for _, name in ipairs(ORDER) do
    local button = _G[name]
    if button then
      button:SetSize(w, h)
      if button:IsShown() then
        local _, rel, relPoint = button:GetPoint(1)
        if prev and not own and rel == character and relPoint == "BOTTOMLEFT" then
          button:ClearAllPoints()
          button:SetPoint("TOPLEFT", character, "BOTTOMLEFT", 0, -2)
        elseif prev then
          button:ClearAllPoints()
          button:SetPoint("BOTTOMLEFT", prev, "BOTTOMRIGHT", step, 0)
        end
        prev = button
      end
    end
  end
  if character then styleCharacter(character) end
  self:ApplyHidden()
end

-- Bags ------------------------------------------------------------------------------------

local SLOTS = { "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot" }
local RING, SLOT_BG, SLOT_HL = px(295, 356, 1, 62), px(295, 356, 64, 125), px(358, 419, 1, 62)
local ARROW = px(484, 504, 1, 33)

-- No mask textures on 5.4.8; SetPortraitToTexture draws an icon as a circle, as portraits are.
local function roundIcon(icon)
  if icon.bmfRound then return end
  icon.bmfRound = true
  local busy = false
  local function round(self, path)
    if busy or type(path) ~= "string" or path == "" then return end
    busy = true
    SetPortraitToTexture(self, path)
    self:SetTexCoord(0, 1, 0, 1)
    busy = false
  end
  hooksecurefunc(icon, "SetTexture", round)
  round(icon, icon:GetTexture())
end

local function overlay(button, key, layer, coords, w, h)
  local t = button[key]
  if not t then
    t = button:CreateTexture(nil, layer)
    t:SetTexture(ns.UF.Media(BAGS))
    t:SetTexCoord(unpack(coords))
    button[key] = t
  end
  t:ClearAllPoints()
  if w then
    t:SetSize(w, h)
    t:SetPoint("CENTER", button, "CENTER", 0, 0)
  else
    t:SetAllPoints(button)
  end
end

function MicroArt:StyleBags()
  local pack = _G["MainMenuBarBackpackButton"]
  if not pack then return end
  pack:SetSize(50, 50)
  if _G["MainMenuBarBackpackButtonNormalTexture"] then _G["MainMenuBarBackpackButtonNormalTexture"]:SetAlpha(0) end
  local icon = _G["MainMenuBarBackpackButtonIconTexture"]
  if icon then
    icon:SetTexture(ns.UF.Media(BAGS))
    icon:SetTexCoord(unpack(px(1, 97, 1, 97)))
  end
  for _, kind in ipairs({ "Pushed", "Highlight", "Checked" }) do
    local t = stateArt(pack, kind, BAGS, px(99, 195, 1, 97))
    if t then t:SetBlendMode("ADD") end
  end
  local prev
  for i, name in ipairs(SLOTS) do
    local slot = _G[name]
    if slot then
      slot:SetSize(28, 28)
      local normal = _G[name .. "NormalTexture"]
      if normal then normal:SetAlpha(0) end
      local slotIcon = _G[name .. "IconTexture"]
      if slotIcon then roundIcon(slotIcon) end
      overlay(slot, "bmfBG", "BACKGROUND", SLOT_BG)
      overlay(slot, "bmfRing", "OVERLAY", RING, 34, 34)
      for _, kind in ipairs({ "Pushed", "Highlight", "Checked" }) do
        local t = stateArt(slot, kind, BAGS, SLOT_HL)
        if t then t:SetBlendMode("ADD") end
      end
      slot:ClearAllPoints()
      if i == 1 then
        slot:SetPoint("RIGHT", pack, "LEFT", -14, -2)
      else
        slot:SetPoint("RIGHT", prev, "LEFT", -4, 0)
      end
      prev = slot
    end
  end
  self:BagToggle(pack)
  self:ApplyCollapse()
end

function MicroArt:BagToggle(pack)
  if self.bagToggle then return end
  local toggle = CreateFrame("Button", nil, pack)
  toggle:SetSize(12, 18)
  toggle:SetPoint("RIGHT", pack, "LEFT", 0, -2)
  toggle.tex = toggle:CreateTexture(nil, "ARTWORK")
  toggle.tex:SetAllPoints(toggle)
  toggle.tex:SetTexture(ns.UF.Media(BAGS))
  toggle:SetScript("OnClick", function()
    ns.UF:Set("bags", "options.collapsed", not ns.UF:Get("bags", "options.collapsed"), "look")
  end)
  self.bagToggle = toggle
end

function MicroArt:ApplyCollapse()
  if not self.bagToggle then return end
  local collapsed = ns.UF:Get("bags", "options.collapsed") and true or false
  for _, name in ipairs(SLOTS) do
    local slot = _G[name]
    if slot then
      if collapsed then slot:Hide() else slot:Show() end
    end
  end
  local l, r, t, b = unpack(ARROW)
  if collapsed then self.bagToggle.tex:SetTexCoord(l, r, t, b) else self.bagToggle.tex:SetTexCoord(r, l, t, b) end
end

-- Alpha and mouse, not Hide: Blizzard shows these itself and carries the menu onto vehicle and pet battle bars.
local function vanish(frame, hide)
  if not frame then return end
  frame:SetAlpha(hide and 0 or 1)
  frame:EnableMouse(not hide)
end

function MicroArt:ApplyHidden()
  if not ns.ActionBars:Active() then return end
  local menu = ns.UF:Get("micromenu", "options.hide") == true and ns.ActionBars.MicroOwnSpot()
  for _, name in ipairs(ORDER) do vanish(_G[name], menu) end
  local bags = ns.UF:Get("bags", "options.hide") == true
  vanish(_G["MainMenuBarBackpackButton"], bags)
  for _, name in ipairs(SLOTS) do vanish(_G[name], bags) end
  if self.bagToggle then self.bagToggle:EnableMouse(not bags) end
end

function MicroArt:Apply()
  if not ns.ActionBars:Active() then return end
  self:StyleMicro()
  self:Chain()
  self:StyleBags()
  self:ApplyHidden()
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  if not ns.ActionBars:Active() then return end
  MicroArt:Apply()
  if type(_G["UpdateMicroButtons"]) == "function" then
    hooksecurefunc("UpdateMicroButtons", function() MicroArt:StyleMicro() MicroArt:Chain() end)
  end
  if type(_G["MoveMicroButtons"]) == "function" then
    hooksecurefunc("MoveMicroButtons", function()
      local character = _G["CharacterMicroButton"]
      if not ns.ActionBars.MicroOwnSpot() and character then
        local point, rel, relPoint, x, y = character:GetPoint(1)
        -- The empty top only matters for a top anchor (pet battle); the vehicle bar anchors the bottom.
        if point and point:find("^TOP") then
          character:ClearAllPoints()
          character:SetPoint(point, rel, relPoint, x, (y or 0) - STOCK_TOP)
        end
      end
      MicroArt:Chain()
    end)
  end
  if type(_G["CharacterMicroButton_SetNormal"]) == "function" then
    hooksecurefunc("CharacterMicroButton_SetNormal", function() styleCharacter(_G["CharacterMicroButton"]) end)
    hooksecurefunc("CharacterMicroButton_SetPushed", function() styleCharacter(_G["CharacterMicroButton"]) end)
  end
end)

-- Blizzard moves the menu home while the battle or vehicle is still reported; wait until it is not.
MicroArt.settle = CreateFrame("Frame")
function MicroArt:WaitForOwnSpot()
  if not ns.ActionBars:Active() then return end
  local waited = 0
  self.settle:SetScript("OnUpdate", function(frame, elapsed)
    waited = waited + elapsed
    if ns.ActionBars.MicroOwnSpot() then
      frame:SetScript("OnUpdate", nil)
      ns.UF:Place("micromenu")
      MicroArt:Chain()
    elseif waited > 3 then
      frame:SetScript("OnUpdate", nil)
    end
  end)
end
for _, event in ipairs({ "PET_BATTLE_CLOSE", "PET_BATTLE_OVER" }) do
  ns:RegisterEvent(event, function() MicroArt:WaitForOwnSpot() end)
end
ns:RegisterEvent("UNIT_EXITED_VEHICLE", function(_, unit) if unit == "player" then MicroArt:WaitForOwnSpot() end end)

for _, method in ipairs({ "Set", "Reset" }) do
  hooksecurefunc(ns.UF, method, function(_, key)
    if key == "bags" then MicroArt:ApplyCollapse() end
    if key == "bags" or key == "micromenu" then MicroArt:ApplyHidden() end
  end)
end
hooksecurefunc(ns.UF, "OnProfileChanged", function() MicroArt:ApplyCollapse() MicroArt:ApplyHidden() end)
