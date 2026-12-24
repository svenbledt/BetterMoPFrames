local _, ns = ...

-- Party, boss and arena frames with no unit, shown with dummy values while the editor is open.
-- Way (a): Blizzard's own frames, so they carry the restyled look; see docs/2026-12-21-editor-previews.md.
local Previews = { active = false, shown = {} }
ns.Previews = Previews

local LEVEL = "90"

local function slots()
  local list = {}
  for i = 1, 4 do
    list[#list + 1] = { frame = "PartyMemberFrame" .. i, unit = "party" .. i, label = "Party " .. i,
      name = "Name", restore = function(f) PartyMemberFrame_UpdateMember(f) end }
    list[#list + 1] = { frame = "PartyMemberFrame" .. i .. "PetFrame", unit = "partypet" .. i,
      owner = "party" .. i, restore = function() PartyMemberFrame_UpdatePet(_G["PartyMemberFrame" .. i], i) end }
  end
  for i = 1, 4 do
    list[#list + 1] = { frame = "Boss" .. i .. "TargetFrame", unit = "boss" .. i, label = "Boss " .. i,
      name = "TextureFrameName", level = "TextureFrameLevelText" }
  end
  for i = 1, 3 do
    list[#list + 1] = { frame = "ArenaEnemyFrame" .. i, unit = "arena" .. i, label = "Arena " .. i,
      name = "Name", parent = "ArenaEnemyFrames" }
  end
  list[#list + 1] = { frame = "PetActionBarFrame", free = function() return not UnitExists("pet") end }
  list[#list + 1] = { frame = "StanceBarFrame", free = function() return GetNumShapeshiftForms() == 0 end }
  list[#list + 1] = { frame = "BetterMoPFramesGCD", free = function() return true end }
  return list
end
local SLOTS = slots()

local function fill(bar)
  if not bar then return end
  bar:SetMinMaxValues(0, 1)
  bar:SetValue(1)
end

local function paint(slot, f)
  local name = f:GetName()
  if slot.label and slot.name and _G[name .. slot.name] then _G[name .. slot.name]:SetText(slot.label) end
  if slot.level and _G[name .. slot.level] then _G[name .. slot.level]:SetText(LEVEL) end
  fill(_G[name .. "HealthBar"])
  fill(_G[name .. "ManaBar"])
end

local function free(slot)
  if slot.free then return slot.free() end
  return not UnitExists(slot.unit) and not (slot.owner and UnitExists(slot.owner))
end

local function showSlot(slot, f)
  if slot.parent and _G[slot.parent] and not _G[slot.parent]:IsShown() then
    Previews.parents[slot.parent] = true
    _G[slot.parent]:Show()
  end
  f:Show()
  paint(slot, f)
end

-- Blizzard hides a slot with no unit on its next update; put the preview back.
local function guard(slot, f)
  if f.bmfPreviewGuard then return end
  f.bmfPreviewGuard = true
  f:HookScript("OnHide", function(self)
    if Previews.active and Previews.shown[self] and not InCombatLockdown() and free(slot) then
      showSlot(slot, self)
    end
  end)
end

function Previews:Show()
  if self.active or InCombatLockdown() then return end
  self.active, self.parents = true, {}
  -- Blizzard loads its arena frames only inside an arena.
  LoadAddOn("Blizzard_ArenaUI")
  for _, slot in ipairs(SLOTS) do
    local f = _G[slot.frame]
    if f and free(slot) and not f:IsShown() then
      guard(slot, f)
      self.shown[f] = slot
      showSlot(slot, f)
    end
  end
end

function Previews:Hide()
  if not self.active then return end
  self.active = false
  local busy = {}
  for f, slot in pairs(self.shown) do
    if InCombatLockdown() then break end
    if free(slot) then
      f:Hide()
      if slot.restore then slot.restore(f) end
    elseif slot.parent then
      busy[slot.parent] = true
    end
  end
  self.shown = {}
  for parent in pairs(self.parents) do
    if not InCombatLockdown() and not busy[parent] then _G[parent]:Hide() end
  end
  self.parents = {}
end
