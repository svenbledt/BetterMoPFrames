-- Retail player arrow on the world map: DragonUI's modules/worldmap/playerarrow.lua (MIT, (c) NeticSoul).
-- On 5.4.8 the stock arrow is a flat texture (WorldMapPlayerLower/Upper .icon, turned by UpdateWorldMapArrow
-- every frame), not 3.3.5's model, so ours sits over it on the same frames and only the facing is ours to drive.
local _, ns = ...

local UI = ns.WorldMapUI
local ARROW = ns.UF.Media("WorldMap\\poi-player")
local SIZE = 36

local Arrow = { textures = {} }
UI.arrow = Arrow

local function players() return WorldMapPlayerLower, WorldMapPlayerUpper end

-- Every frame, as the client turns the minimap's: a throttled arrow reads as stuttering.
local function tick()
  local now = GetPlayerFacing() or 0
  if now == Arrow.facing then return end
  Arrow.facing = now
  for _, tex in ipairs(Arrow.textures) do tex:SetRotation(now) end
end

-- The player frames carry the canvas scale (windowed, fullscreen, zoom); retail keeps the arrow one size.
function Arrow.Size()
  local factor = WorldMapFrame:GetEffectiveScale() / WorldMapButton:GetEffectiveScale()
  for _, tex in ipairs(Arrow.textures) do tex:SetSize(SIZE * factor, SIZE * factor) end
end

local function build()
  for _, frame in ipairs({ players() }) do
    local tex = frame:CreateTexture(nil, "OVERLAY")
    tex:SetTexture(ARROW)
    tex:SetPoint("CENTER", frame, "CENTER", 0, 0)
    Arrow.textures[#Arrow.textures + 1] = tex
  end
  -- Shown only while Blizzard shows the player on this map.
  local driver = CreateFrame("Frame", nil, WorldMapPlayerLower)
  driver:SetScript("OnUpdate", tick)
  Arrow.driver = driver
end

local function restyle()
  if not Arrow.driver then return end
  local on = UI.Opt("arrow") and true or false
  for _, frame in ipairs({ players() }) do frame.icon:SetAlpha(on and 0 or 1) end
  for _, tex in ipairs(Arrow.textures) do tex:SetShown(on) end
  Arrow.driver:SetShown(on)
  Arrow.facing = nil
  if on then
    Arrow.Size()
    tick()
  end
end

UI:AddPart({ Build = build, Restyle = restyle, Layout = function() if Arrow.driver then Arrow.Size() end end })
