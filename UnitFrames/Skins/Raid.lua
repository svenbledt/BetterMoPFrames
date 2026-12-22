-- Raid-style frames after BetterBlizzFrames' party/raid hides, target highlight, pixel border and name
-- options (from BetterBlizzFrames). Regions only: textures, font strings and an unprotected child frame.
local _, ns = ...

local Raid = {}
ns.RaidFrames = Raid

ns.UF:RegisterSkin({ key = "raid", label = "Raid frames",
  defaults = { options = { hideNames = false, hideRoles = false, hideAggro = false, hideTitle = false,
    hideBorder = false, hideManager = false, highlightStyle = "default", highlightColor = "default",
    pixelBorder = false, pixelBorderSize = 1, nameAlign = "", nameY = 0 } } })
local function check(key, label)
  return { key = "options." .. key, kind = "check", label = label, group = "visibility", scope = "look" }
end
ns.Settings:Register("raid", {
  check("hideNames", "Hide names"), check("hideRoles", "Hide role icons"), check("hideAggro", "Hide aggro highlight"),
  check("hideTitle", "Hide the \"Party\" title over raid-style party frames"),
  check("hideBorder", "Hide the border around the frames"),
  check("hideManager", "Hide the raid manager until moused over"),
  { key = "options.highlightStyle", kind = "select", label = "Target highlight", group = "features", scope = "look",
    choices = { { value = "default", label = "Blizzard's" }, { value = "aggro", label = "Aggro frame" } } },
  { key = "options.highlightColor", kind = "select", label = "Target highlight colour", group = "features",
    scope = "look", choices = { { value = "default", label = "Blizzard's" }, { value = "green", label = "Green" },
      { value = "white", label = "White" }, { value = "gold", label = "Gold" }, { value = "red", label = "Red" },
      { value = "blue", label = "Blue" } } },
  { key = "options.pixelBorder", kind = "check", label = "Pixel border", group = "style", scope = "look" },
  { key = "options.pixelBorderSize", kind = "slider", label = "Pixel border size", min = 1, max = 3, step = 1,
    group = "style", scope = "look" },
  { key = "options.nameAlign", kind = "select", label = "Name alignment", group = "text", scope = "look",
    choices = { { value = "", label = "Blizzard's" }, { value = "LEFT", label = "Left" },
      { value = "CENTER", label = "Centre" }, { value = "RIGHT", label = "Right" } } },
  { key = "options.nameY", kind = "slider", label = "Name height", min = -30, max = 10, step = 1, group = "text",
    scope = "look" },
})

local function isCompactName(frame)
  local name = type(frame) == "table" and frame.GetName and frame:GetName()
  return name ~= nil and name:find("^Compact") ~= nil
end
local isCompact = isCompactName
local units = setmetatable({}, { __mode = "k" })

local function opt(key) return ns.UF:Get("raid", "options." .. key) == true end
local function value(key) return ns.UF:Get("raid", "options." .. key) end

-- CompactUnitFrame.lua (18414) texCoords: the target and aggro pieces of Raid-FrameHighlights.
local HIGHLIGHT = { default = { 0.00781250, 0.55468750, 0.28906250, 0.55468750 },
  aggro = { 0.00781250, 0.55468750, 0.00781250, 0.27343750 } }
local COLORS = { green = { 0, 1, 0 }, white = { 1, 1, 1 }, gold = { 1, 0.82, 0 }, red = { 1, 0.2, 0.2 },
  blue = { 0.3, 0.6, 1 } }
local tinted = setmetatable({}, { __mode = "k" })

function Raid.Highlight(frame)
  local tex = type(frame) == "table" and frame.selectionHighlight
  if not tex or not isCompactName(frame) then return end
  units[frame] = true
  local style, color = value("highlightStyle"), COLORS[value("highlightColor")]
  if style == "default" and not color and not tinted[tex] then return end
  tex:SetTexCoord(unpack(HIGHLIGHT[style] or HIGHLIGHT.default))
  local c = color or COLORS.white
  tex:SetVertexColor(c[1], c[2], c[3])
  tinted[tex] = (style ~= "default" or color) and true or nil
end

-- Four black edges round health and power on an unprotected child frame.
local borders = setmetatable({}, { __mode = "k" })
function Raid.Border(frame) return borders[frame] end

local function layoutBorder(frame)
  local box = borders[frame]
  if not opt("pixelBorder") then
    if box then box:Hide() end
    return
  end
  if not box then
    box = CreateFrame("Frame", nil, frame)
    box.edges = {}
    for i = 1, 4 do
      box.edges[i] = box:CreateTexture(nil, "OVERLAY")
      box.edges[i]:SetTexture(0, 0, 0, 1)
    end
    borders[frame] = box
  end
  local size = value("pixelBorderSize") or 1
  local bottom = frame.powerBar and frame.powerBar:IsShown() and frame.powerBar or frame.healthBar
  box:ClearAllPoints()
  box:SetPoint("TOPLEFT", frame.healthBar or frame, "TOPLEFT", -size, size)
  box:SetPoint("BOTTOMRIGHT", bottom or frame, "BOTTOMRIGHT", size, -size)
  local e = box.edges
  local spots = { { "TOPLEFT", "TOPRIGHT", nil, size }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, size },
    { "TOPLEFT", "BOTTOMLEFT", size }, { "TOPRIGHT", "BOTTOMRIGHT", size } }
  for i, s in ipairs(spots) do
    e[i]:ClearAllPoints()
    e[i]:SetPoint(s[1], box, s[1], 0, 0)
    e[i]:SetPoint(s[2], box, s[2], 0, 0)
    if s[3] then e[i]:SetWidth(s[3]) else e[i]:SetHeight(s[4]) end
  end
  box:Show()
end

-- DefaultCompactUnitFrameSetup (18414) anchors the name beside the role icon, 3 px down, left-aligned.
local moved = setmetatable({}, { __mode = "k" })
local function placeName(frame)
  local name = frame.name
  if not name or not frame.roleIcon then return end
  local align, y = value("nameAlign") or "", value("nameY") or 0
  if align == "" and y == 0 and not moved[name] then return end
  name:ClearAllPoints()
  name:SetPoint("TOPLEFT", frame.roleIcon, "TOPRIGHT", 0, -1 + y)
  name:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -3, -3 + y)
  name:SetJustifyH(align ~= "" and align or "LEFT")
  moved[name] = (align ~= "" or y ~= 0) and true or nil
end

function Raid.Setup(frame)
  if not isCompactName(frame) then return end
  units[frame] = true
  layoutBorder(frame)
  local bg, c = frame.background, ns.UF.CustomColors and ns.UF.CustomColors.raidBackground()
  if bg and (c or bg.bmfTinted) then
    local t = c or { 1, 1, 1 }
    bg:SetVertexColor(t[1], t[2], t[3])
    bg.bmfTinted = c ~= nil or nil
  end
  placeName(frame)
end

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
  if type(_G.CompactUnitFrame_UpdateSelectionHighlight) == "function" then
    hooksecurefunc("CompactUnitFrame_UpdateSelectionHighlight", Raid.Highlight)
  end
  if type(_G.DefaultCompactUnitFrameSetup) == "function" then hooksecurefunc("DefaultCompactUnitFrameSetup", Raid.Setup) end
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
  for frame in pairs(units) do
    Raid.StyleUnit(frame)
    Raid.Highlight(frame)
    Raid.Setup(frame)
  end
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
  hooksecurefunc(ns.UF, method, function(_, key) if key == "raid" or key == "media" then Raid.Refresh() end end)
end
hooksecurefunc(ns.UF, "OnProfileChanged", Raid.Refresh)
