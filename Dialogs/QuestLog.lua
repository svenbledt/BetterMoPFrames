-- The quest log and its detail window: retail chrome with the book icon in the portrait ring, the title
-- centred between ring and close button (DragonflightUI's ChangeQuestLogFrameCata, MIT), the retail
-- parchment on the detail page and red buttons, in the look of DragonUI's quest dialog.
local _, ns = ...

local DialogsUI = ns.DialogsUI

-- QuestLogFrame.xml, build 18414.
local BUTTONS = { "QuestLogFrameAbandonButton", "QuestLogFrameTrackButton", "QuestLogFramePushQuestButton",
  "QuestLogFrameCancelButton" }

-- The unnamed BookIcon texture both windows draw where a portrait would be.
local function bookIcon(frame)
  for _, region in ipairs({ frame:GetRegions() }) do
    local path = region:GetObjectType() == "Texture" and region:GetTexture()
    if type(path) == "string" and path:lower():find("ui%-questlog%-bookicon") then return region end
  end
end

local function dress(ledger, frame, page, pageX, title)
  if not frame then return end
  ns.Chrome.Apply(frame, "PortraitFrameTemplate", { portrait = { "$parentPortrait", bookIcon(frame) } })
  ledger:Undo(function() ns.Chrome.Restore(frame) end)
  DialogsUI.Parchment(ledger, frame, page, pageX, -62)
  if title then
    ledger:Point(title, "TOP", frame, "TOP", 0, -5)
    ledger:AddPoint(title, "LEFT", frame, "LEFT", 60, 0)
    ledger:AddPoint(title, "RIGHT", frame, "RIGHT", -60, 0)
  end
end

DialogsUI.handlers.questLog = function(ledger, frame)
  dress(ledger, frame, QuestLogFramePageBg, 336, QuestLogTitleText)
  dress(ledger, QuestLogDetailFrame, QuestLogDetailFramePageBg, 6)
  DialogsUI.HideScrollTrim(ledger, QuestLogDetailScrollFrame)
  for _, name in ipairs(BUTTONS) do DialogsUI.RedButton(_G[name], ledger) end
end
