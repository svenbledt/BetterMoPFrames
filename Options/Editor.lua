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
  if box.StopMovingOrSizing then box:StopMovingOrSizing() end
  ns.UF:Set(box.skinKey, box.path or "point", box:CurrentPoint(), "place")
  if box.Attach then box:Attach() end
end

local function round(v) return math.floor(v + 0.5) end

-- The anchor comes from the box centre's screen third on each axis; x, y are the box's
-- matching point minus the screen's.
function Editor.PointFor(left, bottom, width, height, screenW, screenH)
  local cx, cy = left + width / 2, bottom + height / 2
  local h = cx < screenW / 3 and "LEFT" or cx > screenW * 2 / 3 and "RIGHT" or ""
  local v = cy < screenH / 3 and "BOTTOM" or cy > screenH * 2 / 3 and "TOP" or ""
  local x = h == "LEFT" and left or h == "RIGHT" and (left + width - screenW) or (cx - screenW / 2)
  local y = v == "BOTTOM" and bottom or v == "TOP" and (bottom + height - screenH) or (cy - screenH / 2)
  local anchor = (v .. h) ~= "" and (v .. h) or "CENTER"
  return { anchor, "UIParent", anchor, round(x), round(y) }
end

local function snapTo(value, centre)
  return centre + round((value - centre) / GRID) * GRID
end

-- The saved point for a box moved by dx, dy (UIParent units), optionally snapped to the grid.
local function pointAfterMove(box, dx, dy, snap)
  local lead = box.frames[1]
  local s = lead:GetEffectiveScale() / UIParent:GetEffectiveScale()
  if box.skin.movable == "attached" then
    local cur = ns.UF:Get(box.skinKey, "point")
    return { cur[1], cur[2], cur[3], cur[4] + round(dx / s), cur[5] + round(dy / s) }
  end
  local l, b = lead:GetLeft() * s + dx, lead:GetBottom() * s + dy
  local w, h = lead:GetWidth() * s, lead:GetHeight() * s
  local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
  if snap then
    local anchor = Editor.PointFor(l, b, w, h, sw, sh)[1]
    local ax = anchor:find("LEFT") and l or anchor:find("RIGHT") and l + w or l + w / 2
    local ay = anchor:find("BOTTOM") and b or anchor:find("TOP") and b + h or b + h / 2
    l, b = l + snapTo(ax, sw / 2) - ax, b + snapTo(ay, sh / 2) - ay
  end
  local p = Editor.PointFor(l, b, w, h, sw, sh)
  p[4], p[5] = round(p[4] / s), round(p[5] / s)
  return p
end

-- Retail Edit Mode selection art (Blizzard atlas coordinates).
local ART = {
  normal = {
    corner = { 0.03125, 0.53125, 0.285156, 0.347656 }, top = { 0, 0.5, 0.0742188, 0.136719 },
    bottom = { 0, 0.5, 0.00390625, 0.0664062 }, left = { 0.0078125, 0.132812, 0, 1 },
    right = { 0.148438, 0.273438, 0, 1 }, center = "Editmode\\editmodeuihighlightbackground",
  },
  selected = {
    corner = { 0.03125, 0.53125, 0.355469, 0.417969 }, top = { 0, 0.5, 0.214844, 0.277344 },
    bottom = { 0, 0.5, 0.144531, 0.207031 }, left = { 0.289062, 0.414062, 0, 1 },
    right = { 0.429688, 0.554688, 0, 1 }, center = "Editmode\\editmodeuiselectedbackground",
  },
}
local SHEET, VERTICAL, EDGE = ns.UF.Media("Editmode\\editmodeui"), ns.UF.Media("Editmode\\editmodeuivertical"), 16

local function paint(box, look)
  local art, t = ART[look], box.slices
  for _, corner in ipairs({ "tl", "tr", "bl", "br" }) do
    t[corner]:SetTexture(SHEET)
    t[corner]:SetTexCoord(unpack(art.corner))
  end
  t.top:SetTexture(SHEET)
  t.top:SetTexCoord(unpack(art.top))
  t.bottom:SetTexture(SHEET)
  t.bottom:SetTexCoord(unpack(art.bottom))
  t.left:SetTexture(VERTICAL)
  t.left:SetTexCoord(unpack(art.left))
  t.right:SetTexture(VERTICAL)
  t.right:SetTexCoord(unpack(art.right))
  t.center:SetTexture(ns.UF.Media(art.center))
end

local function nineSlice(box)
  local t = {}
  local function tex(layer) return box:CreateTexture(nil, layer) end
  for _, c in ipairs({ { "tl", "TOPLEFT" }, { "tr", "TOPRIGHT" }, { "bl", "BOTTOMLEFT" }, { "br", "BOTTOMRIGHT" } }) do
    t[c[1]] = tex("BORDER")
    t[c[1]]:SetSize(EDGE, EDGE)
    t[c[1]]:SetPoint(c[2], box, c[2], 0, 0)
  end
  t.top, t.bottom, t.left, t.right = tex("BORDER"), tex("BORDER"), tex("BORDER"), tex("BORDER")
  t.top:SetPoint("TOPLEFT", t.tl, "TOPRIGHT")
  t.top:SetPoint("BOTTOMRIGHT", t.tr, "BOTTOMLEFT")
  t.bottom:SetPoint("TOPLEFT", t.bl, "TOPRIGHT")
  t.bottom:SetPoint("BOTTOMRIGHT", t.br, "BOTTOMLEFT")
  t.left:SetPoint("TOPLEFT", t.tl, "BOTTOMLEFT")
  t.left:SetPoint("BOTTOMRIGHT", t.bl, "TOPRIGHT")
  t.right:SetPoint("TOPLEFT", t.tr, "BOTTOMLEFT")
  t.right:SetPoint("BOTTOMRIGHT", t.br, "TOPRIGHT")
  t.center = tex("BACKGROUND")
  t.center:SetPoint("TOPLEFT", t.tl, "BOTTOMRIGHT")
  t.center:SetPoint("BOTTOMRIGHT", t.br, "TOPLEFT")
  box.slices = t
end

local ARROWS = { LEFT = { -1, 0 }, RIGHT = { 1, 0 }, UP = { 0, 1 }, DOWN = { 0, -1 } }

local Box = {}

function Box:Attach()
  self:ClearAllPoints()
  self:SetPoint("TOPLEFT", self.frames[1], "TOPLEFT", 0, 0)
  self:SetPoint("BOTTOMRIGHT", self.frames[#self.frames], "BOTTOMRIGHT", 0, 0)
end

function Box:CurrentPoint()
  local dx, dy = self:GetLeft() - self.start[1], self:GetBottom() - self.start[2]
  return pointAfterMove(self, dx, dy, IsShiftKeyDown())
end

function Box:Nudge(dx, dy)
  ns.UF:Set(self.skinKey, self.path, pointAfterMove(self, dx, dy, false), "place")
  self:Attach()
end

local function makeBox(skin, frames)
  local box = CreateFrame("Frame", nil, Editor.screen)
  for k, fn in pairs(Box) do box[k] = fn end
  box.skin, box.skinKey, box.frames = skin, skin.key, frames
  box.path = skin.movable == "group" and "groupPoint" or "point"
  box:SetFrameStrata("FULLSCREEN_DIALOG")
  box:SetMovable(true)
  box:SetClampedToScreen(true)
  box:EnableMouse(true)
  box:RegisterForDrag("LeftButton")
  nineSlice(box)
  paint(box, "normal")
  box.label = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  box.label:SetPoint("CENTER", box, "CENTER", 0, 0)
  box.label:SetText(skin.label)
  box:SetScript("OnMouseDown", function() Editor:Select(box) end)
  box:SetScript("OnDragStart", function()
    Editor:Select(box)
    box.start = { box:GetLeft(), box:GetBottom() }
    box:StartMoving()
    Editor:StartDrag(box)
  end)
  box:SetScript("OnDragStop", function() Editor:StopDrag() end)
  box:SetScript("OnKeyDown", function(_, key)
    local step = ARROWS[key]
    box:SetPropagateKeyboardInput(not step)
    if step then box:Nudge(step[1], step[2]) end
  end)
  return box
end

-- Per-frame panel ------------------------------------------------------------------

local PANEL_W, PANEL_H, MANAGER_BOTTOM = 440, 480, -300

-- The point the X/Y boxes show and edit: the saved one, or where the frame is now.
local function shownPoint(box)
  local saved = ns.UF:Get(box.skinKey, box.path)
  if type(saved) == "table" then return { unpack(saved) } end
  return pointAfterMove(box, 0, 0, false)
end

local function coordBox(panel, label, index, x)
  local text = panel.Content:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  text:SetPoint("TOPLEFT", panel.Content, "TOPLEFT", x, -8)
  text:SetText(label)
  local edit = ns.W.EditBox(panel.Content, 64, 22)
  edit:SetPoint("LEFT", text, "RIGHT", 8, 0)
  edit:SetScript("OnEnterPressed", function(self)
    local box, value = Editor.selected, tonumber(self:GetText())
    if box and value then
      local p = shownPoint(box)
      p[index] = math.floor(value + 0.5)
      ns.UF:Set(box.skinKey, box.path, p, "place")
    end
    self:ClearFocus()
    Editor:UpdatePanel()
  end)
  local dx, dy = index == 4 and 1 or 0, index == 5 and 1 or 0
  local minus = ns.W.Button(panel.Content, "-", function()
    if Editor.selected then Editor.selected:Nudge(-dx, -dy) end
  end, 24, 22)
  minus:SetPoint("LEFT", edit, "RIGHT", 4, 0)
  local plus = ns.W.Button(panel.Content, "+", function()
    if Editor.selected then Editor.selected:Nudge(dx, dy) end
  end, 24, 22)
  plus:SetPoint("LEFT", minus, "RIGHT", 2, 0)
  return edit
end

local function buildPanel()
  local panel = ns.W.Window("BetterMoPFramesEditorPanel", "", PANEL_W, PANEL_H)
  panel.x = coordBox(panel, "X", 4, 0)
  panel.y = coordBox(panel, "Y", 5, 150)
  panel.reset = ns.W.Button(panel.Content, "Reset this frame", function()
    local box = Editor.selected
    if not box then return end
    ns.UF:Reset(box.skinKey)
    ns.Rows.RefreshAll()
    Editor:UpdatePanel()
  end, 150, 22)
  panel.reset:SetPoint("TOPLEFT", panel.Content, "TOPLEFT", 0, -40)
  panel.body = CreateFrame("Frame", nil, panel.Content)
  panel.body:SetPoint("TOPLEFT", panel.Content, "TOPLEFT", 0, -72)
  panel.body:SetPoint("BOTTOMRIGHT", panel.Content, "BOTTOMRIGHT", 0, 0)
  panel.body:SetSize(PANEL_W - 60, PANEL_H - 72 - 120)
  panel.pages = {}
  panel:SetScript("OnHide", function()
    if Editor.selected then Editor:Select(nil) end
  end)
  return panel
end

-- Beside the box on the side with more room, and never above the manager's bottom edge.
local function placePanel(panel, box)
  local sw = UIParent:GetWidth()
  local left, right = box:GetLeft() or 0, box:GetRight() or 0
  local x = (left + right) / 2 < sw / 2 and right + 20 or left - 20 - PANEL_W
  x = math.max(0, math.min(sw - PANEL_W, x))
  local y = math.min((box:GetTop() or 0) - UIParent:GetHeight(), MANAGER_BOTTOM)
  panel:ClearAllPoints()
  panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, y)
end

function Editor:UpdatePanel()
  local panel, box = self.panel, self.selected
  if not (panel and box and panel:IsShown()) then return end
  local p = shownPoint(box)
  panel.x:SetText(tostring(p[4]))
  panel.y:SetText(tostring(p[5]))
  if ns.UF:IsChanged(box.skinKey) then panel.reset:Enable() else panel.reset:Disable() end
end

function Editor:ShowPanel(box)
  self.panel = self.panel or buildPanel()
  local panel = self.panel
  for _, page in pairs(panel.pages) do page:Hide() end
  local page = panel.pages[box.skinKey]
  if not page then
    page = CreateFrame("Frame", nil, panel.body)
    page:SetAllPoints(panel.body)
    page:SetSize(panel.body:GetWidth(), panel.body:GetHeight())
    local child = ns.W.ScrollPage(page)
    local rows, height = ns.Rows.Build(child, box.skinKey, nil, true)
    child:SetHeight(math.max(height, 1))
    page.rows = rows
    panel.pages[box.skinKey] = page
  end
  page:Show()
  panel.rows = page.rows
  panel:SetTitle(box.skin.label)
  placePanel(panel, box)
  panel:Show()
  self:UpdatePanel()
end

function Editor:Select(box)
  if self.selected and self.selected ~= box then
    paint(self.selected, "normal")
    self.selected:EnableKeyboard(false)
  end
  self.selected = box
  if box then
    paint(box, "selected")
    box:EnableKeyboard(true)
    self:ShowPanel(box)
  elseif self.panel and self.panel:IsShown() then
    self.panel:Hide()
  end
end

for _, method in ipairs({ "Set", "Reset", "ResetPosition" }) do
  hooksecurefunc(ns.UF, method, function() Editor:UpdatePanel() end)
end

-- One box per movable skin whose frames exist; anchored to them, so boxes follow every Place.
function Editor:ShowBoxes()
  self.boxes = self.boxes or {}
  for _, key in ipairs(ns.Settings:Keys()) do
    local skin = ns.UF.byKey[key]
    local frames = skin.movable and ns.UF:Frames(key) or {}
    if frames[1] then
      local box = self.boxes[key] or makeBox(skin, frames)
      box.frames = frames
      self.boxes[key] = box
      box:Attach()
      box:Show()
    end
  end
end

function Editor:OnOpen()
  self.screen:EnableMouse(true)
  self.screen:SetScript("OnMouseDown", function() Editor:Select(nil) end)
  self:ShowBoxes()
end

function Editor:OnClose()
  self:Select(nil)
  for _, box in pairs(self.boxes or {}) do box:Hide() end
end

function Editor:OnPositionsReset()
  if self.open then self:ShowBoxes() end
end

-- InCombatLockdown may still be false here; UF:Set queues through ns.Secure either way.
ns:RegisterEvent("PLAYER_REGEN_DISABLED", function()
  if not Editor.open then return end
  Editor:Close()
  say("editor mode closed for combat.")
end)

function Editor:OnProfileChanged()
  if not self.open then return end
  self.manager.profile:SetValue(ns:GetProfileName())
  self:ShowBoxes()
end
