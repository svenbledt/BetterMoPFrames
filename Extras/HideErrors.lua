-- BetterBlizzFrames' hide UI error frame, written fresh for 5.4.8: UIErrorsFrame stops listening for the red
-- errors and only "inventory full" and "quest log full" are passed on. Its handler stays Blizzard's.
local _, ns = ...

local HideErrors = ns.Extras.Module("HideErrors", false)
local KEEP = { "ERR_INV_FULL", "ERR_QUEST_LOG_FULL" }
local EVENT = "UI_ERROR_MESSAGE"

local relay = CreateFrame("Frame")
relay:SetScript("OnEvent", function(_, _, msg)
  for _, name in ipairs(KEEP) do
    if msg ~= nil and msg == _G[name] then
      _G["UIErrorsFrame"]:AddMessage(msg, 1.0, 0.1, 0.1, 1.0)
      return
    end
  end
end)

function HideErrors:Apply()
  local frame = _G["UIErrorsFrame"]
  if not frame then return end
  if self:Active() then
    frame:UnregisterEvent(EVENT)
    relay:RegisterEvent(EVENT)
    self.applied = true
  elseif self.applied then
    relay:UnregisterEvent(EVENT)
    frame:RegisterEvent(EVENT)
    self.applied = nil
  end
end

ns:RegisterEvent("PLAYER_LOGIN", function() HideErrors:Apply() end)
hooksecurefunc(ns.UF, "OnProfileChanged", function() HideErrors:Apply() end)
