-- Editor mode (/bmf edit): a dimmed screen with a grid, a manager window and, from the
-- box layer, draggable frame boxes. Moving protected frames waits for the end of combat.
local _, ns = ...

local Editor = ns:NewModule("Editor", { grid = true })
ns.Editor = Editor

local GRID, TINT = 32, 0.3

local function say(text) print("BetterMoPFrames: " .. text) end

local function buildGrid(screen)
  local grid = CreateFrame("Frame", nil, screen)
  grid:SetAllPoints(screen)
  local w, h = GetScreenWidth(), GetScreenHeight()
  local function line(vertical, offset, centre)
    local t = grid:CreateTexture(nil, "BACKGROUND", nil, centre and 2 or 1)
    if centre then t:SetTexture(1, 0, 0, 0.8) else t:SetTexture(1, 1, 1, 0.3) end
    if vertical then
      t:SetSize(1, h)
      t:SetPoint("CENTER", grid, "CENTER", offset, 0)
    else
      t:SetSize(w, 1)
      t:SetPoint("CENTER", grid, "CENTER", 0, offset)
    end
  end
  line(true, 0, true)
  line(false, 0, true)
  for i = 1, math.floor(w / 2 / GRID) do
    line(true, i * GRID)
    line(true, -i * GRID)
  end
  for i = 1, math.floor(h / 2 / GRID) do
    line(false, i * GRID)
    line(false, -i * GRID)
  end
  return grid
end

local function profileChoices()
  local out = {}
  for _, name in ipairs(ns:GetProfileNames()) do out[#out + 1] = { value = name, label = name } end
  return out
end

StaticPopupDialogs.BETTERMOPFRAMES_RESET_POSITIONS = {
  text = "Move every frame back to its default position and scale?", button1 = "Yes", button2 = "No",
  OnAccept = function()
    for _, key in ipairs(ns.Settings:Keys()) do
      if ns.UF.byKey[key].movable then ns.UF:ResetPosition(key) end
    end
    if Editor.OnPositionsReset then Editor:OnPositionsReset() end
  end,
  timeout = 0, whileDead = 1, hideOnEscape = 1,
}

local function buildManager()
  local m = ns.W.Window("BetterMoPFramesEditor", "Editor mode", 420, 230)
  m:ClearAllPoints()
  m:SetPoint("TOP", UIParent, "TOP", 0, -60)
  local c = m.Content
  local y = 0
  local function put(f)
    f:SetPoint("TOPLEFT", c, "TOPLEFT", 0, -y)
    f:SetPoint("RIGHT", c, "RIGHT", 0, 0)
    y = y + f:GetHeight()
  end
  m.profile = ns.W.Select(c, "Profile", profileChoices, function(name)
    local ok, err = ns:SetProfile(name)
    if not ok then say(tostring(err)) end
    m.profile:SetValue(ns:GetProfileName())
  end)
  put(m.profile)
  m.gridCheck = ns.W.Check(c, "Show grid", function(on) Editor:SetGrid(on) end)
  put(m.gridCheck)
  m.reset = ns.W.Button(c, "Reset all positions", function()
    StaticPopup_Show("BETTERMOPFRAMES_RESET_POSITIONS")
  end, 180, 22)
  m.reset:SetPoint("TOPLEFT", c, "TOPLEFT", 0, -y - 8)
  m.exit = ns.W.Button(c, "Exit", function() Editor:Close() end, 100, 22)
  m.exit:SetPoint("LEFT", m.reset, "RIGHT", 10, 0)
  m:SetScript("OnHide", function() Editor:Close() end)
  return m
end

function Editor:Build()
  local screen = CreateFrame("Frame", "BetterMoPFramesEditorScreen", UIParent)
  screen:SetAllPoints(UIParent)
  screen:SetFrameStrata("BACKGROUND")
  local tint = screen:CreateTexture(nil, "BACKGROUND", nil, 0)
  tint:SetAllPoints(screen)
  tint:SetTexture(0, 0, 0, TINT)
  self.screen = screen
  self.grid = buildGrid(screen)
  self.manager = buildManager()
  screen:Hide()
end

function Editor:IsOpen() return self.open == true end

function Editor:SetGrid(on)
  self.db.grid = on and true or false
  if not self.grid then return end
  if self.db.grid then self.grid:Show() else self.grid:Hide() end
end

function Editor:Open()
  if InCombatLockdown() then
    say("editor mode is not available in combat.")
    return false
  end
  if not self.screen then self:Build() end
  self.open = true
  self.screen:Show()
  self:SetGrid(self.db.grid)
  self.manager.gridCheck:SetChecked(self.db.grid)
  self.manager.profile:SetValue(ns:GetProfileName())
  self.manager:Show()
  if self.OnOpen then self:OnOpen() end
  return true
end

function Editor:Close()
  if not self.open then return end
  self:StopDrag()
  self.open = false
  self.screen:Hide()
  self.manager:Hide()
  if self.OnClose then self:OnClose() end
end

function Editor:Toggle()
  if self.open then self:Close() else self:Open() end
end

-- A box being dragged: { skinKey, path?, CurrentPoint() } (the box layer supplies these).
function Editor:StartDrag(box)
  self.dragging = box
end

function Editor:StopDrag()
  local box = self.dragging
  if not box then return end
  self.dragging = nil
  ns.UF:Set(box.skinKey, box.path or "point", box:CurrentPoint(), "place")
end

-- InCombatLockdown may still be false here; UF:Set queues through ns.Secure either way.
ns:RegisterEvent("PLAYER_REGEN_DISABLED", function()
  if not Editor.open then return end
  Editor:Close()
  say("editor mode closed for combat.")
end)

function Editor:OnProfileChanged()
  if self.open then self.manager.profile:SetValue(ns:GetProfileName()) end
end
