-- The dressing room: retail chrome around the visible part of the old 384x512 window, red buttons, and
-- DragonUI's choice of backdrop: the client's race art or retail's class art (modules/dressupframe.lua,
-- MIT, (c) NeticSoul). 5.4.8 still builds DressUpFrame with the vanilla art, as 3.3.5a does.
local _, ns = ...

local DialogsUI = ns.DialogsUI

-- The drawn window inside the 384x512 frame (DragonUI's LEFT, TOP, RIGHT, BOTTOM).
local LEFT, TOP, RIGHT, BOTTOM = 11, -12, -32, 76
local ART_W, ART_H = 318, 331
local CLASS_TC = { 1 / 512, 479 / 512, 3 / 512, 501 / 512 }
-- Retail class art exists for the ten classes DragonUI ships; Monk keeps the race art.
local CLASS_ART = { DEATHKNIGHT = true, DRUID = true, HUNTER = true, MAGE = true, PALADIN = true, PRIEST = true,
  ROGUE = true, SHAMAN = true, WARLOCK = true, WARRIOR = true }
-- DressUpFrames.xml, build 18414: the unnamed vanilla art and the race backdrop quarters.
local STOCK_ART = { "ui%-character%-general%-top", "skillframe%-bot" }
local QUARTERS = { "DressUpBackgroundTopLeft", "DressUpBackgroundTopRight", "DressUpBackgroundBotLeft",
  "DressUpBackgroundBotRight" }

local holder, rock, classArt, classLedger

local function stockArt(frame)
  local out = {}
  for _, region in ipairs({ frame:GetRegions() }) do
    local path = region:GetObjectType() == "Texture" and not region:GetName() and region:GetTexture()
    if type(path) == "string" then
      for _, pattern in ipairs(STOCK_ART) do
        if path:lower():find(pattern) then out[#out + 1] = region end
      end
    end
  end
  return out
end

-- Under the window's own level, so the race art, title and model all draw over the chrome.
local function build(frame)
  holder = CreateFrame("Frame", nil, frame)
  holder:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT, TOP)
  holder:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", RIGHT, BOTTOM)
  holder:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
  rock = holder:CreateTexture(nil, "BACKGROUND")
  rock:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", true)
  rock:SetHorizTile(true)
  rock:SetVertTile(true)
  rock:SetPoint("TOPLEFT", holder, "TOPLEFT", 2, -21)
  rock:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -2, 2)
  classArt = frame:CreateTexture(nil, "ARTWORK")
  classArt:SetDrawLayer("ARTWORK", 1)
  classArt:SetSize(ART_W, ART_H)
  classArt:SetTexCoord(unpack(CLASS_TC))
  classArt:SetPoint("TOPLEFT", DressUpBackgroundTopLeft, "TOPLEFT", 0, 0)
  classArt:Hide()
end

local function paint()
  local _, classFile = UnitClass("player")
  local want = DialogsUI:On("dressUp") and DialogsUI:Option("dressUpBackdrop") == "class" and CLASS_ART[classFile]
  if want and not classLedger then
    classLedger = DialogsUI.NewLedger()
    for _, name in ipairs(QUARTERS) do classLedger:Alpha(_G[name], 0) end
    classArt:SetTexture(ns.UF.Media("Dialogs\\DressingRoom\\dressingroom" .. classFile:lower()))
    classLedger:Own(classArt)
  elseif not want and classLedger then
    classLedger:Run()
    classLedger = nil
  end
end

DialogsUI.refreshers.dressUp = paint

DialogsUI.handlers.dressUp = function(ledger, frame)
  if not holder then build(frame) end
  ledger:Own(holder)
  for _, region in ipairs(stockArt(frame)) do ledger:Alpha(region, 0) end
  ns.Chrome.Apply(holder, "PortraitFrameTemplate", { stock = false, portrait = { DressUpFramePortrait },
    close = DressUpFrameCloseButton })
  ledger:Undo(function() ns.Chrome.Restore(holder) end)
  ledger:Point(DressUpFrameTitleText, "TOP", holder, "TOP", 0, -5)
  DialogsUI.RedButton(DressUpFrameResetButton, ledger)
  DialogsUI.RedButton(DressUpFrameCancelButton, ledger)
  paint()
  ledger:Undo(paint)
end
