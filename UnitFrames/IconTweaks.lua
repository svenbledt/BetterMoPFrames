-- Icon and level tweaks (from BetterBlizzFrames, iconTweaks.lua and levelTweaks.lua): move and size the
-- level text and each status icon inside the player, target, focus and party frames. Offsets apply on top of
-- wherever the skin or Blizzard last put the region, so repeated restyles never add up.
local _, ns = ...

local UF = ns.UF

-- skin key -> { element, region name ("%d" for party), label }; names from PlayerFrame.xml, TargetFrame.xml
-- and PartyFrameTemplates.xml (18414).
local function targetLike(prefix)
  return { { "Level", prefix .. "TextureFrameLevelText", "Level" }, { "Leader", prefix .. "TextureFrameLeaderIcon", "Leader icon" },
    { "Pvp", prefix .. "TextureFramePVPIcon", "PvP icon" }, { "RaidTarget", prefix .. "TextureFrameRaidTargetIcon", "Raid marker" },
    { "PetBattle", prefix .. "TextureFramePetBattleIcon", "Pet battle icon" }, { "Quest", prefix .. "TextureFrameQuestIcon", "Quest icon" } }
end
local ELEMENTS = {
  player = { { "Level", "PlayerLevelText", "Level" }, { "Leader", "PlayerLeaderIcon", "Leader icon" },
    { "Pvp", "PlayerPVPIcon", "PvP icon" }, { "Combat", "PlayerAttackIcon", "Combat icon" },
    { "Role", "PlayerFrameRoleIcon", "Role icon" } },
  target = targetLike("TargetFrame"),
  focus = targetLike("FocusFrame"),
  party = { { "Leader", "PartyMemberFrame%dLeaderIcon", "Leader icon" }, { "Pvp", "PartyMemberFrame%dPVPIcon", "PvP icon" },
    { "Role", "PartyMemberFrame%dRoleIcon", "Role icon" }, { "ReadyCheck", "PartyMemberFrame%dReadyCheck", "Ready check" },
    { "NotPresent", "PartyMemberFrame%dNotPresentIcon", "Out of range icon" } },
}
ns.IconTweaks = { ELEMENTS = ELEMENTS }

local state = setmetatable({}, { __mode = "k" })

local function sizeOf(region)
  if region.GetFont and region.SetFont then
    local _, size = region:GetFont()
    return size
  end
  return region:GetWidth(), region:GetHeight()
end

local function setSize(region, s, w, h)
  if region.GetFont and region.SetFont then
    local face, _, flags = region:GetFont()
    if face and w then region:SetFont(face, w * s, flags) end
  elseif w and h then
    region:SetSize(w * s, h * s)
  end
end

local function tweak(region, x, y, scale)
  local st = state[region]
  local p, rel, rp, cx, cy = region:GetPoint(1)
  if not p then return end
  local idle = x == 0 and y == 0 and scale == 1
  if not st then
    if idle then return end
    st = {}
    state[region] = st
  end
  -- Someone else placed or sized it since we did: that is the new base.
  if not st.at or st.at[1] ~= cx or st.at[2] ~= cy or st.rel ~= rel then
    st.base = { p, rel, rp, cx, cy }
  end
  local w, h = sizeOf(region)
  if not st.sized or st.sized[1] ~= w or st.sized[2] ~= h then st.size = { w, h } end
  local b = st.base
  region:ClearAllPoints()
  region:SetPoint(b[1], b[2], b[3], (b[4] or 0) + x, (b[5] or 0) + y)
  setSize(region, scale, st.size[1], st.size[2])
  if idle then
    state[region] = nil
    return
  end
  st.at, st.rel = { (b[4] or 0) + x, (b[5] or 0) + y }, rel
  st.sized = { sizeOf(region) }
end

UF.restylers[#UF.restylers + 1] = function(skin, frame, index)
  local list = ELEMENTS[skin.key]
  if not list then return end
  for _, e in ipairs(list) do
    local region = _G[e[2]:format(index or 1)]
    if region then
      local base = "tweaks." .. e[1] .. "."
      tweak(region, UF:Get(skin.key, base .. "x") or 0, UF:Get(skin.key, base .. "y") or 0,
        UF:Get(skin.key, base .. "scale") or 1)
    end
  end
end

for key, list in pairs(ELEMENTS) do
  local skin = UF.byKey[key]
  if skin then
    skin.defaults.tweaks = skin.defaults.tweaks or {}
    local entries = {}
    for _, e in ipairs(list) do
      skin.defaults.tweaks[e[1]] = { x = 0, y = 0, scale = 1 }
      local base = "tweaks." .. e[1] .. "."
      entries[#entries + 1] = { key = base .. "x", kind = "slider", label = e[3] .. ": across", min = -60, max = 60,
        step = 1, group = "tweaks", scope = "look" }
      entries[#entries + 1] = { key = base .. "y", kind = "slider", label = e[3] .. ": up/down", min = -60, max = 60,
        step = 1, group = "tweaks", scope = "look" }
      entries[#entries + 1] = { key = base .. "scale", kind = "slider", label = e[3] .. ": size", min = 0.5, max = 2,
        step = 0.05, group = "tweaks", scope = "look" }
    end
    ns.Settings:Register(key, entries)
  end
end
