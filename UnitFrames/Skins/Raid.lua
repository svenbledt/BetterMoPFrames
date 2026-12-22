-- Raid-style frames after BetterBlizzFrames' party/raid hides (behaviour only: BBF is All Rights Reserved,
-- nothing of its code or text is used). Alpha only, so it is safe on the secure compact frames in combat.
local _, ns = ...

local Raid = {}
ns.RaidFrames = Raid

ns.UF:RegisterSkin({ key = "raid", label = "Raid frames",
  defaults = { options = { hideNames = false, hideRoles = false, hideAggro = false, hideTitle = false,
    hideBorder = false, hideManager = false } } })
local function check(key, label)
  return { key = "options." .. key, kind = "check", label = label, group = "visibility", scope = "look" }
end
ns.Settings:Register("raid", {
  check("hideNames", "Hide names"), check("hideRoles", "Hide role icons"), check("hideAggro", "Hide aggro highlight"),
  check("hideTitle", "Hide the \"Party\" title over raid-style party frames"),
  check("hideBorder", "Hide the border around the frames"),
  check("hideManager", "Hide the raid manager until moused over"),
})

local function opt(key) return ns.UF:Get("raid", "options." .. key) == true end

-- Only regions this file faded are given back, so Blizzard's own alpha stays otherwise.
local faded = setmetatable({}, { __mode = "k" })
local function fade(region, on)
  if not region then return end
  if on then
    region:SetAlpha(0)
    faded[region] = true
  elseif faded[region] then
    region:SetAlpha(1)
    faded[region] = nil
  end
end

local REGIONS = { UpdateName = { "name", "hideNames" }, UpdateRoleIcon = { "roleIcon", "hideRoles" },
  UpdateAggroHighlight = { "aggroHighlight", "hideAggro" } }

local units = setmetatable({}, { __mode = "k" })
local function isCompact(frame)
  local name = type(frame) == "table" and frame.GetName and frame:GetName()
  return name ~= nil and name:find("^Compact") ~= nil
end

function Raid.StyleUnit(frame)
  if not isCompact(frame) then return end
  units[frame] = true
  for _, r in pairs(REGIONS) do fade(frame[r[1]], opt(r[2])) end
end

function Raid.StyleGroups()
  local container = CompactRaidFrameContainer
  fade(container and container.borderFrame, opt("hideBorder"))
  local groups = { CompactPartyFrame }
  for i = 1, 8 do groups[#groups + 1] = _G["CompactRaidGroup" .. i] end
  for _, g in pairs(groups) do
    fade(g.title, opt("hideTitle") and g == CompactPartyFrame)
    fade(g.borderFrame, opt("hideBorder"))
  end
end

-- The container is a child of the manager, so the manager's own art fades, never the manager.
local function managerParts(m)
  local parts = { m.toggleButton, m.displayFrame }
  for _, region in ipairs({ m:GetRegions() }) do parts[#parts + 1] = region end
  return parts
end

local hovered = false
function Raid.StyleManager()
  local m = CompactRaidFrameManager
  if not m then return end
  local hide = opt("hideManager") and m.collapsed and not hovered
  for _, part in ipairs(managerParts(m)) do fade(part, hide) end
end

local function hover(on)
  return function()
    hovered = on
    Raid.StyleManager()
  end
end

local installed = false
function Raid.Install()
  if installed or not CompactRaidFrameManager then return end
  installed = true
  for fn in pairs(REGIONS) do
    if type(_G["CompactUnitFrame_" .. fn]) == "function" then hooksecurefunc("CompactUnitFrame_" .. fn, Raid.StyleUnit) end
  end
  if type(_G.CompactRaidFrameContainer_LayoutFrames) == "function" then
    hooksecurefunc("CompactRaidFrameContainer_LayoutFrames", Raid.StyleGroups)
  end
  for _, fn in ipairs({ "CompactRaidFrameManager_Expand", "CompactRaidFrameManager_Collapse" }) do
    if type(_G[fn]) == "function" then hooksecurefunc(fn, Raid.StyleManager) end
  end
  local m = CompactRaidFrameManager
  for _, f in ipairs({ m, m.toggleButton }) do
    f:HookScript("OnEnter", hover(true))
    f:HookScript("OnLeave", hover(false))
  end
end

function Raid.Refresh()
  Raid.Install()
  for frame in pairs(units) do Raid.StyleUnit(frame) end
  for i = 1, 40 do
    local f = _G["CompactRaidFrame" .. i]
    if f then Raid.StyleUnit(f) end
  end
  Raid.StyleGroups()
  Raid.StyleManager()
end

ns:RegisterEvent("PLAYER_LOGIN", Raid.Refresh)
ns:RegisterEvent("ADDON_LOADED", function(_, addon)
  if addon == "Blizzard_CompactRaidFrames" and ns.UF.enabled then Raid.Refresh() end
end)
for _, method in ipairs({ "Set", "Reset" }) do
  hooksecurefunc(ns.UF, method, function(_, key) if key == "raid" then Raid.Refresh() end end)
end
hooksecurefunc(ns.UF, "OnProfileChanged", Raid.Refresh)
