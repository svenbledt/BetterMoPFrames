-- Time left to accept a dungeon or battleground queue, over its ready dialog, with an optional alarm:
-- after BetterBlizzFrames' queue timer (behaviour only: BBF is All Rights Reserved, nothing of it is used).
local _, ns = ...

local QueueTimer = ns.Extras.Module("QueueTimer", false)
-- LFG proposals have no expiry API on 5.4.8; 40 s is the client's proposal window.
local PROPOSAL_SECONDS = 40

ns.UF:RegisterSkin({ key = "queueTimer", module = "QueueTimer", label = "Queue timer",
  defaults = { options = { sound = true, warning = false, warnAt = 6 } } })
ns.Settings:Register("queueTimer", {
  { key = "options.sound", kind = "check", label = "Alarm when a queue pops (heard with game sounds off)",
    group = "features", scope = "look" },
  { key = "options.warning", kind = "check", label = "Warning sound when time runs low", group = "features",
    scope = "look" },
  { key = "options.warnAt", kind = "slider", label = "Warn at seconds left", min = 3, max = 20, step = 1,
    group = "features", scope = "look" },
})
local function opt(key) return ns.UF:Get("queueTimer", "options." .. key) end

local frame = CreateFrame("Frame", "BetterMoPFramesQueueTimer", UIParent)
frame:SetFrameStrata("DIALOG")
frame:SetSize(200, 20)
frame:Hide()
frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
frame.text:SetPoint("CENTER", frame, "CENTER", 0, 0)
QueueTimer.frame = frame

local proposalEnds, warned

-- Some clients report the battleground expiry in milliseconds, later ones in seconds.
local function seconds(v)
  if v and v > 1000 then return v / 1000 end
  return v
end

local function current()
  local pvp = PVPReadyDialog
  if pvp and pvp:IsShown() and pvp.activeIndex then
    return pvp, seconds(GetBattlefieldPortExpiration(pvp.activeIndex))
  end
  local pve = LFGDungeonReadyPopup
  if pve and pve:IsShown() and proposalEnds then return pve, proposalEnds - GetTime() end
end

frame:SetScript("OnUpdate", function(self)
  local dialog, left = current()
  if not dialog or not left or left <= 0 then
    self:Hide()
    return
  end
  self:ClearAllPoints()
  self:SetPoint("BOTTOM", dialog, "TOP", 0, 4)
  self.text:SetText(string.format("Expires in %d s", math.ceil(left)))
  if opt("warning") and not warned and left <= opt("warnAt") then
    warned = true
    PlaySound("RaidWarning", "Master")
  end
end)

local function popped()
  if not QueueTimer:Active() then return end
  warned = false
  if opt("sound") then PlaySound("ReadyCheck", "Master") end
  frame:Show()
end

ns:RegisterEvent("LFG_PROPOSAL_SHOW", function()
  proposalEnds = GetTime() + PROPOSAL_SECONDS
  popped()
end)
for _, event in ipairs({ "LFG_PROPOSAL_FAILED", "LFG_PROPOSAL_SUCCEEDED" }) do
  ns:RegisterEvent(event, function() proposalEnds = nil end)
end
ns:RegisterEvent("PLAYER_LOGIN", function()
  if type(PVPReadyDialog_Display) == "function" then hooksecurefunc("PVPReadyDialog_Display", popped) end
end)
