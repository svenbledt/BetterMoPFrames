-- The retail Settings panel look (Blizzard_Settings, 10.0 and later) for the options window, the editor and the
-- small tool windows. Art is the retail client's own (Media/Settings, Media/Windows, Media/Dialogs); 5.4.8 has no
-- atlases, so each piece is a texture cut from its sheet. Positions: docs/2026-12-22-retail-settings-kit.md.
local _, ns = ...

local Kit = {}
ns.Kit = Kit

local function media(path) return ns.UF.Media(path) end

-- name -> { sheet, sheet width, sheet height, left, right, top, bottom } in pixels (UiTextureAtlasMember).
local OPTIONS, SLIDER, CHECK = "Settings\\options", "Settings\\minimalsliderbar", "Settings\\minimalcheckbox"
local DROPDOWN, BAR = "Settings\\commondropdown", "Settings\\minimalscrollbarproportional"
local THUMB_CAPS, THUMB_MID = "Settings\\minimalscrollbarsmallproportional", "Settings\\minimalscrollbarsmallvertical"
local ATLAS = {
  TabActiveLeft = { OPTIONS, 1024, 1024, 607, 614, 24, 50 },
  TabActiveMiddle = { OPTIONS, 1024, 1024, 604, 605, 49, 75 },
  TabActiveRight = { OPTIONS, 1024, 1024, 607, 614, 77, 103 },
  TabLeft = { OPTIONS, 1024, 1024, 607, 614, 52, 75 },
  TabMiddle = { OPTIONS, 1024, 1024, 604, 605, 24, 47 },
  TabRight = { OPTIONS, 1024, 1024, 607, 614, 105, 128 },
  ListActive = { OPTIONS, 1024, 1024, 604, 791, 1, 22 },
  ListHover = { OPTIONS, 1024, 1024, 793, 980, 1, 22 },
  Header1 = { OPTIONS, 1024, 1024, 1, 200, 1, 145 },
  Header2 = { OPTIONS, 1024, 1024, 403, 602, 1, 145 },
  Divider = { OPTIONS, 1024, 1024, 1, 631, 147, 148 },
  InnerFrame = { OPTIONS, 1024, 1024, 1, 887, 150, 768 },
  SliderThumb = { SLIDER, 32, 128, 1, 21, 20, 39 },
  SliderBack = { SLIDER, 32, 128, 1, 12, 41, 60 },
  SliderForward = { SLIDER, 32, 128, 1, 10, 81, 99 },
  SliderLeft = { SLIDER, 32, 128, 14, 25, 41, 58 },
  SliderMiddle = { SLIDER, 32, 128, 0, 1, 1, 18 },
  SliderRight = { SLIDER, 32, 128, 1, 12, 62, 79 },
  Checkbox = { CHECK, 64, 64, 1, 31, 1, 30 },
  Checkmark = { CHECK, 64, 64, 1, 31, 32, 61 },
  CheckmarkDisabled = { CHECK, 64, 64, 33, 63, 1, 30 },
  DropdownArrow = { DROPDOWN, 512, 256, 57, 84, 163, 190 },
  DropdownArrowHover = { DROPDOWN, 512, 256, 175, 202, 221, 248 },
  DropdownArrowOpen = { DROPDOWN, 512, 256, 216, 243, 209, 236 },
  DropdownHolder = { DROPDOWN, 512, 256, 1, 55, 163, 204 },
  TrackTop = { BAR, 128, 64, 21, 29, 39, 47 },
  TrackBottom = { BAR, 128, 64, 11, 19, 49, 57 },
  ArrowUp = { BAR, 128, 64, 88, 105, 1, 12 },
  ArrowDown = { BAR, 128, 64, 31, 48, 52, 63 },
  ArrowUpOver = { BAR, 128, 64, 50, 67, 14, 25 },
  ArrowDownOver = { BAR, 128, 64, 69, 86, 1, 12 },
  ThumbTop = { THUMB_CAPS, 64, 64, 20, 28, 54, 62 },
  ThumbBottom = { THUMB_CAPS, 64, 64, 39, 47, 31, 39 },
  ThumbMiddle = { THUMB_MID, 64, 1024, 31, 39, 1, 716 },
  ThumbTopOver = { THUMB_CAPS, 64, 64, 30, 38, 54, 62 },
  ThumbBottomOver = { THUMB_CAPS, 64, 64, 20, 28, 44, 52 },
  ThumbMiddleOver = { THUMB_MID, 64, 1024, 21, 29, 1, 716 },
}
Kit.ATLAS = ATLAS

-- Draws a cell; sub = { left, right, top, bottom } in pixels inside the cell cuts a slice of it.
function Kit.SetAtlas(tex, name, useSize, sub)
  local e = assert(ATLAS[name], "no settings atlas " .. tostring(name))
  local l, r, t, b = e[4], e[5], e[6], e[7]
  if sub then l, r, t, b = l + sub[1], l + sub[2], t + sub[3], t + sub[4] end
  tex:SetTexture(media(e[1]))
  tex:SetTexCoord(l / e[2], r / e[2], t / e[3], b / e[3])
  if useSize then tex:SetSize(r - l, b - t) end
  return tex
end
local set = Kit.SetAtlas

local function makeFont(name, base, size)
  local font = CreateFont(name)
  font:CopyFontObject(base)
  local path, _, flags = base:GetFont()
  if path then font:SetFont(path, size, flags) end
  return font
end
Kit.Fonts = {
  Normal = GameFontNormal, Highlight = GameFontHighlight, Disable = GameFontDisable,
  HighlightSmall = GameFontHighlightSmall,
  HighlightMedium = makeFont("BetterMoPFramesKitHighlightMedium", GameFontHighlight, 14),
  HighlightHuge = makeFont("BetterMoPFramesKitHighlightHuge", GameFontHighlight, 20),
}

local function enabled(button)
  local on = button:IsEnabled()
  return on == true or on == 1
end

-- Window ----------------------------------------------------------------------------------------------------


-- opts: width, height, title, inset, strata, escClose. Retail's ButtonFrameTemplateNoPortrait: metal border,
-- red close button, flat ground (Lua-set tiling smears on 5.4.8); with inset, the Settings inner frame.
function Kit.CreateWindow(name, parent, opts)
  local f = CreateFrame("Frame", name, parent or UIParent)
  f:SetSize(opts.width, opts.height)
  f:SetFrameStrata(opts.strata or "DIALOG")
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  local bg = f:CreateTexture(nil, "BACKGROUND", nil, -6)
  bg:SetTexture(0.08, 0.08, 0.08, 0.97)
  bg:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -21)
  bg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -2, 2)
  local top = f:CreateTexture(nil, "BACKGROUND", nil, -5)
  top:SetTexture(0, 0, 0, 1)
  top:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -2)
  top:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -2, -21)
  f.Bg = bg
  f.BorderPieces = ns.Chrome.ApplyLayout(f, "NoPortraitFrameTemplate")
  f.TitleText = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  f.TitleText:SetPoint("TOP", f, "TOP", 0, -5)
  f.TitleText:SetText(opts.title or "")
  function f:SetTitle(text) self.TitleText:SetText(text or "") end
  f.CloseButton = CreateFrame("Button", nil, f, "UIPanelCloseButton")
  f.CloseButton:SetScript("OnClick", function() f:Hide() end)
  ns.Chrome.SkinCloseButton(f.CloseButton, f, 1, 0)
  f.CloseButton:SetFrameLevel(f:GetFrameLevel() + 10)
  local content = CreateFrame("Frame", nil, f)
  content:SetPoint("TOPLEFT", f, "TOPLEFT", opts.inset and 17 or 12, opts.inset and -64 or -30)
  content:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", opts.inset and -17 or -12, opts.inset and 42 or 12)
  content:SetSize(opts.width - (opts.inset and 34 or 24), opts.height - (opts.inset and 106 or 42))
  if opts.inset then
    local inner = content:CreateTexture(nil, "BACKGROUND")
    set(inner, "InnerFrame")
    inner:SetAllPoints(content)
    f.Inset = content
  end
  f.Content = content
  if opts.escClose and name then table.insert(UISpecialFrames, name) end
  f:Hide()
  return f
end

function Kit.CreateDivider(parent)
  local line = parent:CreateTexture(nil, "ARTWORK")
  set(line, "Divider")
  line:SetHeight(1)
  return line
end

-- A flat dark box with a one-pixel edge (list and text areas).
function Kit.AttachBoxBorder(frame, color)
  local c = color or { 0, 0, 0, 0.4 }
  frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
  frame:SetBackdropColor(c[1], c[2], c[3], c[4])
  frame:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)
end

-- Button: retail's red UIPanelButtonTemplate (cells as Dialogs/RedButton.lua) ---------------------------------

local RED = "Dialogs\\redbutton3slice"
local RED_STATES = {
  NORMAL = { cap = { 4, 61, 76, 140 }, mid = { 4, 36, 148, 212 } },
  PUSHED = { cap = { 136, 193, 76, 140 }, mid = { 84, 116, 148, 212 } },
  DISABLED = { cap = { 70, 127, 76, 140 }, mid = { 44, 76, 148, 212 } },
}
local CAP_W, ART_H = 114, 128

local function paintButton(b, state)
  state = state or (not enabled(b) and "DISABLED") or (b:GetButtonState() == "PUSHED" and "PUSHED") or "NORMAL"
  local r = RED_STATES[state]
  b.Left:SetTexCoord(r.cap[1] / 256, r.cap[2] / 256, r.cap[3] / 256, r.cap[4] / 256)
  b.Right:SetTexCoord(r.cap[2] / 256, r.cap[1] / 256, r.cap[3] / 256, r.cap[4] / 256)
  b.Middle:SetTexCoord(r.mid[1] / 256, r.mid[2] / 256, r.mid[3] / 256, r.mid[4] / 256)
  local shade = state == "DISABLED" and 0.55 or 1
  for _, tex in ipairs({ b.Left, b.Right, b.Middle }) do
    tex:SetDesaturated(state == "DISABLED")
    tex:SetVertexColor(shade, shade, shade)
  end
  local h = b:GetHeight()
  local cap = math.min(CAP_W * h / ART_H, b:GetWidth() * 0.4)
  b.Left:SetWidth(cap)
  b.Right:SetWidth(cap)
end

function Kit.CreateButton(parent, text, width, height)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(width or 120, height or 22)
  local sheet = media(RED)
  local function piece(layer, sub)
    local tex = b:CreateTexture(nil, layer, nil, sub)
    tex:SetTexture(sheet)
    return tex
  end
  b.Left, b.Right, b.Middle = piece("BACKGROUND"), piece("BACKGROUND"), piece("BACKGROUND")
  b.Left:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
  b.Left:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
  b.Right:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
  b.Right:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
  b.Middle:SetPoint("TOPLEFT", b.Left, "TOPRIGHT", 0, 0)
  b.Middle:SetPoint("BOTTOMRIGHT", b.Right, "BOTTOMLEFT", 0, 0)
  local glow = piece("HIGHLIGHT")
  glow:SetTexCoord(4 / 256, 225 / 256, 4 / 256, 68 / 256)
  glow:SetAllPoints(b)
  glow:SetBlendMode("ADD")
  glow:SetAlpha(0.6)
  local label = b:CreateFontString(nil, "OVERLAY")
  label:SetPoint("CENTER", b, "CENTER", 0, 0)
  b:SetFontString(label)
  b:SetNormalFontObject(GameFontNormal)
  b:SetHighlightFontObject(GameFontHighlight)
  b:SetDisabledFontObject(GameFontDisable)
  b:SetPushedTextOffset(1, -1)
  b:SetText(text or "")
  b:HookScript("OnMouseDown", function(self) paintButton(self, enabled(self) and "PUSHED" or "DISABLED") end)
  b:HookScript("OnMouseUp", function(self) paintButton(self, enabled(self) and "NORMAL" or "DISABLED") end)
  b:HookScript("OnEnable", function(self) paintButton(self, "NORMAL") end)
  b:HookScript("OnDisable", function(self) paintButton(self, "DISABLED") end)
  b:HookScript("OnSizeChanged", function(self) paintButton(self) end)
  b:HookScript("OnShow", function(self) paintButton(self) end)
  paintButton(b, "NORMAL")
  return b
end

-- Check box: checkbox-minimal with checkmark-minimal ---------------------------------------------------------

function Kit.CreateCheckbox(parent, label, onClick)
  local size = label and 22 or 26
  local box = CreateFrame("CheckButton", nil, parent)
  box:SetSize(size, size)
  box:SetNormalTexture(set(box:CreateTexture(nil, "BACKGROUND"), "Checkbox"))
  box:SetCheckedTexture(set(box:CreateTexture(nil, "ARTWORK"), "Checkmark"))
  box:SetDisabledCheckedTexture(set(box:CreateTexture(nil, "ARTWORK"), "CheckmarkDisabled"))
  local hl = set(box:CreateTexture(nil, "HIGHLIGHT"), "Checkbox")
  hl:SetAllPoints(box)
  hl:SetBlendMode("ADD")
  hl:SetAlpha(0.35)
  box:SetHighlightTexture(hl)
  for _, tex in ipairs({ box:GetNormalTexture(), box:GetCheckedTexture(), box:GetDisabledCheckedTexture() }) do
    tex:SetAllPoints(box)
  end
  if label then
    box.Text = box:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    box.Text:SetPoint("LEFT", box, "RIGHT", 2, 0)
    box.Text:SetText(label)
  end
  box:SetScript("OnClick", function(self)
    PlaySound(self:GetChecked() and "igMainMenuOptionCheckBoxOn" or "igMainMenuOptionCheckBoxOff")
    if onClick then onClick(self:GetChecked() and true or false) end
  end)
  return box
end

-- Slider: Minimal_SliderBar with step arrows -----------------------------------------------------------------

local function decimals(step)
  local s = tostring(step)
  local dot = s:find("%.")
  return dot and (#s - dot) or 0
end

-- opts: label, labelWidth, min, max, step, width, set(value) on user changes, format(value) -> text.
function Kit.CreateSlider(parent, opts)
  local row = CreateFrame("Frame", nil, parent)
  row:SetSize(opts.width or 480, 32)
  local labelWidth = opts.labelWidth or 175
  row.label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  row.label:SetPoint("LEFT", row, "LEFT", 0, 0)
  row.label:SetWidth(labelWidth - 3)
  row.label:SetJustifyH("LEFT")
  row.label:SetText(opts.label or "")
  local min, max, step = opts.min, opts.max, opts.step or 1
  local places = decimals(step)
  local quiet = false
  local function snap(v)
    v = math.max(min, math.min(max, v))
    v = min + math.floor((v - min) / step + 0.5) * step
    return tonumber(string.format("%." .. places .. "f", v))
  end
  row.back = CreateFrame("Button", nil, row)
  row.back:SetPoint("LEFT", row, "LEFT", labelWidth, 0)
  set(row.back:CreateTexture(nil, "ARTWORK"), "SliderBack", true):SetPoint("CENTER", row.back, "CENTER", 0, 0)
  row.back:SetSize(11, 19)
  local slider = CreateFrame("Slider", nil, row)
  slider:SetOrientation("HORIZONTAL")
  slider:SetHeight(17)
  slider:SetPoint("LEFT", row.back, "RIGHT", 4, 0)
  slider:SetWidth(math.max(60, (opts.width or 480) - labelWidth - 11 - 9 - 8 - 56))
  slider:SetHitRectInsets(0, 0, -6, -6)
  local left = set(slider:CreateTexture(nil, "BACKGROUND"), "SliderLeft", true)
  left:SetPoint("LEFT", slider, "LEFT", 0, 0)
  local right = set(slider:CreateTexture(nil, "BACKGROUND"), "SliderRight", true)
  right:SetPoint("RIGHT", slider, "RIGHT", 0, 0)
  local middle = set(slider:CreateTexture(nil, "BACKGROUND"), "SliderMiddle")
  middle:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, 0)
  middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT", 0, 0)
  slider:SetThumbTexture(set(slider:CreateTexture(nil, "OVERLAY"), "SliderThumb", true))
  slider:SetMinMaxValues(min, max)
  slider:SetValueStep(step)
  row.forward = CreateFrame("Button", nil, row)
  row.forward:SetPoint("LEFT", slider, "RIGHT", 4, 0)
  set(row.forward:CreateTexture(nil, "ARTWORK"), "SliderForward", true):SetPoint("CENTER", row.forward, "CENTER", 0, 0)
  row.forward:SetSize(9, 18)
  row.valueText = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  row.valueText:SetPoint("LEFT", row.forward, "RIGHT", 8, 0)
  row.valueText:SetJustifyH("LEFT")
  row.slider = slider
  local function show(v)
    row.value = v
    row.valueText:SetText(opts.format and opts.format(v) or tostring(v))
  end
  local function user(v)
    v = snap(v)
    if v == row.value then return end
    show(v)
    if opts.set then opts.set(v) end
  end
  slider:SetScript("OnValueChanged", function(_, v)
    if quiet then return end
    user(v)
  end)
  local function nudge(by)
    local v = snap((row.value or min) + by)
    quiet = true
    slider:SetValue(v)
    quiet = false
    user(v)
  end
  row.back:SetScript("OnClick", function() nudge(-step) end)
  row.forward:SetScript("OnClick", function() nudge(step) end)
  function row:SetValue(v)
    v = snap(tonumber(v) or min)
    quiet = true
    slider:SetValue(v)
    quiet = false
    show(v)
  end
  function row:GetValue() return self.value end
  return row
end

-- Dropdown: WowStyle1DropdownTemplate (text holder and arrow) with one shared list -------------------------

local MENU_ROWS, MENU_ROW_H, MENU_W_MIN = 16, 20, 120
local menu

local function menuRow(i)
  local b = menu.buttons[i]
  if b then return b end
  b = CreateFrame("Button", nil, menu)
  b:SetHeight(MENU_ROW_H)
  b:SetPoint("TOPLEFT", menu, "TOPLEFT", 8, -8 - (i - 1) * MENU_ROW_H)
  b:SetPoint("RIGHT", menu, "RIGHT", -8, 0)
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetTexture(1, 1, 1, 0.12)
  hl:SetAllPoints(b)
  b.check = set(b:CreateTexture(nil, "ARTWORK"), "Checkmark")
  b.check:SetSize(14, 14)
  b.check:SetPoint("LEFT", b, "LEFT", 0, 0)
  b.text = b:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  b.text:SetPoint("LEFT", b, "LEFT", 18, 0)
  b.text:SetPoint("RIGHT", b, "RIGHT", 0, 0)
  b.text:SetJustifyH("LEFT")
  b.defaultFont = { b.text:GetFont() }
  b:SetScript("OnClick", function(self)
    local owner = menu.owner
    menu:Hide()
    if owner and self.entry then owner:Choose(self.entry.value) end
  end)
  menu.buttons[i] = b
  return b
end

local function layoutMenu()
  local owner, items = menu.owner, menu.items
  local shown = math.min(#items, MENU_ROWS)
  menu.offset = math.max(0, math.min(menu.offset, #items - shown))
  for i = 1, shown do
    local b, entry = menuRow(i), items[i + menu.offset]
    b.entry = entry
    b.text:SetFont(b.defaultFont[1], b.defaultFont[2], b.defaultFont[3])
    b.text:SetText(entry.text)
    b.check:SetShown(entry.value == owner.selected)
    if owner.decorate then owner.decorate(b, entry) end
    b:Show()
  end
  for i = shown + 1, #menu.buttons do
    menu.buttons[i].entry = nil
    menu.buttons[i]:Hide()
  end
  menu:SetHeight(16 + shown * MENU_ROW_H)
end

local function buildMenu()
  menu = CreateFrame("Frame", "BetterMoPFramesMenu", UIParent)
  menu:SetFrameStrata("FULLSCREEN_DIALOG")
  menu:SetClampedToScreen(true)
  menu:EnableMouse(true)
  menu:EnableMouseWheel(true)
  menu:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
  menu:SetBackdropColor(0.05, 0.05, 0.05, 0.96)
  menu:SetBackdropBorderColor(0.45, 0.45, 0.45, 1)
  menu.buttons, menu.offset = {}, 0
  menu:SetScript("OnMouseWheel", function(_, delta)
    menu.offset = menu.offset - delta * 3
    layoutMenu()
  end)
  -- A click anywhere else closes the list, as retail's menus do.
  local catcher = CreateFrame("Button", nil, UIParent)
  catcher:SetFrameStrata("FULLSCREEN")
  catcher:SetAllPoints(UIParent)
  catcher:Hide()
  catcher:SetScript("OnClick", function() menu:Hide() end)
  menu:SetScript("OnShow", function() catcher:Show() end)
  menu:SetScript("OnHide", function()
    catcher:Hide()
    if menu.owner then menu.owner:SetOpen(false) end
    menu.owner = nil
  end)
  menu:Hide()
  table.insert(UISpecialFrames, "BetterMoPFramesMenu")
end

-- opts: width, builder() -> { { value, text } }, set(value) on user picks, placeholder, decorate(row, entry).
function Kit.CreateDropdown(parent, opts)
  local d = CreateFrame("Button", nil, parent)
  d:SetSize(opts.width or 200, 25)
  local holderL = set(d:CreateTexture(nil, "BACKGROUND"), "DropdownHolder", false, { 0, 14, 0, 41 })
  holderL:SetSize(14, 41)
  holderL:SetPoint("TOPLEFT", d, "TOPLEFT", -8, 7)
  local holderR = set(d:CreateTexture(nil, "BACKGROUND"), "DropdownHolder", false, { 40, 54, 0, 41 })
  holderR:SetSize(14, 41)
  holderR:SetPoint("TOPRIGHT", d, "TOPRIGHT", 8, 7)
  local holderM = set(d:CreateTexture(nil, "BACKGROUND"), "DropdownHolder", false, { 14, 40, 0, 41 })
  holderM:SetPoint("TOPLEFT", holderL, "TOPRIGHT", 0, 0)
  holderM:SetPoint("BOTTOMRIGHT", holderR, "BOTTOMLEFT", 0, 0)
  d.Arrow = set(d:CreateTexture(nil, "ARTWORK"), "DropdownArrow", true)
  d.Arrow:SetPoint("RIGHT", d, "RIGHT", 1, -3)
  d.Text = d:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  d.Text:SetPoint("LEFT", d, "LEFT", 9, 0)
  d.Text:SetPoint("RIGHT", d.Arrow, "LEFT", -2, 0)
  d.Text:SetJustifyH("LEFT")
  d.decorate = opts.decorate
  local function items() return opts.builder and opts.builder() or {} end
  d.builder = items
  local function label(value)
    for _, e in ipairs(items()) do
      if e.value == value then return e.text end
    end
    return opts.placeholder or ""
  end
  function d:SetOpen(open)
    self.open = open
    set(self.Arrow, open and "DropdownArrowOpen" or (self:IsMouseOver() and "DropdownArrowHover" or "DropdownArrow"))
  end
  function d:SetSelection(value)
    self.selected = value
    self.Text:SetText(label(value))
  end
  function d:GetSelection() return self.selected end
  function d:GetText() return self.Text:GetText() end
  function d:Choose(value)
    self:SetSelection(value)
    if opts.set then opts.set(value) end
  end
  function d:OpenMenu()
    if not menu then buildMenu() end
    menu:Hide()
    menu.owner, menu.items, menu.offset = self, items(), 0
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", self, "BOTTOMLEFT", -4, -2)
    menu:SetWidth(math.max(MENU_W_MIN, self:GetWidth() + 8))
    layoutMenu()
    menu:Show()
    self:SetOpen(true)
  end
  d:SetScript("OnClick", function(self)
    if menu and menu:IsShown() and menu.owner == self then menu:Hide() else self:OpenMenu() end
  end)
  d:SetScript("OnEnter", function(self) if not self.open then set(self.Arrow, "DropdownArrowHover") end end)
  d:SetScript("OnLeave", function(self) if not self.open then set(self.Arrow, "DropdownArrow") end end)
  d:HookScript("OnHide", function(self) if menu and menu.owner == self then menu:Hide() end end)
  d:SetSelection(nil)
  return d
end

-- Text input and search: 5.4.8's own InputBoxTemplate / SearchBoxTemplate are retail's Common-Input-Border.

function Kit.CreateEditBox(parent, width, height)
  local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
  box:SetSize(width, height or 22)
  box:SetAutoFocus(false)
  box:SetFontObject(ChatFontNormal)
  box:SetTextInsets(0, 0, 0, 0)
  box:SetScript("OnEscapePressed", box.ClearFocus)
  return box
end

function Kit.CreateSearchBox(parent, width, hint)
  local box = CreateFrame("EditBox", nil, parent, "SearchBoxTemplate")
  box:SetSize(width, 20)
  box:SetAutoFocus(false)
  if box.Instructions and hint then box.Instructions:SetText(hint) end
  return box
end

-- Scroll bar: MinimalScrollBar (thin track, small thumb, arrows) beside a ScrollFrame ------------------------

local WHEEL_STEP, MIN_THUMB = 40, 24

local function paintThumb(bar, over)
  set(bar.thumbTop, over and "ThumbTopOver" or "ThumbTop")
  set(bar.thumbMid, over and "ThumbMiddleOver" or "ThumbMiddle")
  set(bar.thumbBottom, over and "ThumbBottomOver" or "ThumbBottom")
end

-- opts: scrollFrame, x (offset of the bar from parent's right edge), inset (track to parent's ends, 16), arrows
-- (false: none), slider (a HybridScrollFrame's own bar, which then keeps the value; call bar.Update after a refill).
function Kit.CreateScrollBar(parent, opts)
  local scroll = opts.scrollFrame
  local bar = CreateFrame("Slider", nil, parent)
  bar:SetOrientation("VERTICAL")
  bar:SetWidth(8)
  bar:SetPoint("TOPRIGHT", parent, "TOPRIGHT", (opts.x or 0) - 6, -(opts.inset or 16))
  bar:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", (opts.x or 0) - 6, opts.inset or 16)
  local top = set(bar:CreateTexture(nil, "BACKGROUND"), "TrackTop", true)
  top:SetPoint("TOP", bar, "TOP", 0, 0)
  local bottom = set(bar:CreateTexture(nil, "BACKGROUND"), "TrackBottom", true)
  bottom:SetPoint("BOTTOM", bar, "BOTTOM", 0, 0)
  local mid = set(bar:CreateTexture(nil, "BACKGROUND"), "TrackTop", false, { 0, 8, 7, 8 })
  mid:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 0, 0)
  mid:SetPoint("BOTTOMRIGHT", bottom, "TOPRIGHT", 0, 0)
  -- The slider moves an unseen thumb with the art inside it: art as the thumb itself drew at its native 1024 px
  -- until first sized, and its caps stuck out of the track.
  bar.thumb = bar:CreateTexture(nil, "ARTWORK")
  bar.thumb:SetTexture(0, 0, 0, 0)
  bar.thumb:SetSize(8, MIN_THUMB)
  bar:SetThumbTexture(bar.thumb)
  bar.thumbTop = bar:CreateTexture(nil, "ARTWORK")
  bar.thumbTop:SetSize(8, 8)
  bar.thumbTop:SetPoint("TOP", bar.thumb, "TOP", 0, 0)
  bar.thumbBottom = bar:CreateTexture(nil, "ARTWORK")
  bar.thumbBottom:SetSize(8, 8)
  bar.thumbBottom:SetPoint("BOTTOM", bar.thumb, "BOTTOM", 0, 0)
  bar.thumbMid = bar:CreateTexture(nil, "ARTWORK")
  bar.thumbMid:SetPoint("TOPLEFT", bar.thumbTop, "BOTTOMLEFT", 0, 0)
  bar.thumbMid:SetPoint("BOTTOMRIGHT", bar.thumbBottom, "TOPRIGHT", 0, 0)
  paintThumb(bar, false)
  bar:SetScript("OnEnter", function() paintThumb(bar, true) end)
  bar:SetScript("OnLeave", function() paintThumb(bar, false) end)
  local function arrow(name, point, rel, by)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(17, 11)
    b:SetPoint(point, bar, rel, 0, by)
    set(b:CreateTexture(nil, "ARTWORK"), name):SetAllPoints(b)
    local hl = set(b:CreateTexture(nil, "HIGHLIGHT"), name .. "Over")
    hl:SetAllPoints(b)
    return b
  end
  bar.up = arrow("ArrowUp", "BOTTOM", "TOP", 3)
  bar.down = arrow("ArrowDown", "TOP", "BOTTOM", -3)
  if opts.arrows == false then
    bar.up:Hide()
    bar.down:Hide()
  end
  local shownParts = opts.arrows == false and { bar } or { bar, bar.up, bar.down }
  local slider = opts.slider
  local function rangeOf() return (slider and scroll.range or not slider and scroll:GetVerticalScrollRange()) or 0 end
  local function valueOf() return (slider and slider:GetValue() or not slider and scroll:GetVerticalScroll()) or 0 end
  local function scrollTo(v)
    if slider then slider:SetValue(v) else scroll:SetVerticalScroll(v) end
  end
  local syncing = false
  local function update()
    local range = rangeOf()
    local shown = range > 0
    for _, region in ipairs(shownParts) do region:SetShown(shown) end
    syncing = true
    bar:SetMinMaxValues(0, math.max(range, 0))
    bar:SetValue(valueOf())
    syncing = false
    local view = scroll:GetHeight() or 0
    local track = (bar:GetHeight() or 0)
    if shown and view > 0 and track > 0 then
      bar.thumb:SetHeight(math.max(MIN_THUMB, track * view / (view + range)))
    end
  end
  bar:SetScript("OnValueChanged", function(_, v)
    if not syncing then scrollTo(v) end
  end)
  local function nudge(by)
    scrollTo(math.max(0, math.min(rangeOf(), valueOf() + by)))
    update()
  end
  bar.up:SetScript("OnClick", function() nudge(-WHEEL_STEP) end)
  bar.down:SetScript("OnClick", function() nudge(WHEEL_STEP) end)
  if not scroll:GetScript("OnMouseWheel") then
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta) nudge(-delta * WHEEL_STEP) end)
  end
  -- A bar shown this frame has no height until the client lays it out, so the thumb is sized on the next.
  bar:HookScript("OnShow", function(self)
    self:SetScript("OnUpdate", function()
      self:SetScript("OnUpdate", nil)
      update()
    end)
  end)
  scroll:HookScript("OnShow", update)
  if slider then
    slider:HookScript("OnValueChanged", update)
  else
    scroll:HookScript("OnScrollRangeChanged", update)
    scroll:HookScript("OnVerticalScroll", update)
    scroll.ScrollBar = scroll.ScrollBar or bar
  end
  scroll:HookScript("OnSizeChanged", update)
  bar.Update = update
  update()
  return bar
end

-- Tabs and the category list -----------------------------------------------------------------------------------

-- MinimalTabTemplate: Options_Tab art, 23 px tall, 26 px when selected.
function Kit.CreateTab(parent)
  local tab = CreateFrame("Button", nil, parent)
  tab:SetHeight(23)
  tab.Left = tab:CreateTexture(nil, "BACKGROUND")
  tab.Left:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 0, 0)
  tab.Right = tab:CreateTexture(nil, "BACKGROUND")
  tab.Right:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", 0, 0)
  tab.Middle = tab:CreateTexture(nil, "BACKGROUND")
  tab.Middle:SetPoint("TOPLEFT", tab.Left, "TOPRIGHT", 0, 0)
  tab.Middle:SetPoint("BOTTOMRIGHT", tab.Right, "BOTTOMLEFT", 0, 0)
  tab.Text = tab:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  tab.Text:SetPoint("CENTER", tab, "CENTER", 0, -1)
  local hl = tab:CreateTexture(nil, "HIGHLIGHT")
  hl:SetTexture(1, 1, 1, 0.08)
  hl:SetPoint("TOPLEFT", tab, "TOPLEFT", 4, -3)
  hl:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -4, 0)
  function tab:SetTabText(text)
    self.Text:SetText(text)
    self:SetWidth(math.max(60, (self.Text:GetStringWidth() or 0) + 30))
  end
  function tab:SetSelected(on)
    self.selected = on and true or false
    local kind = self.selected and "TabActive" or "Tab"
    set(self.Left, kind .. "Left", true)
    set(self.Right, kind .. "Right", true)
    set(self.Middle, kind .. "Middle")
    self:SetHeight(self.selected and 26 or 23)
    self.Text:SetFontObject(self.selected and GameFontHighlight or GameFontNormal)
  end
  function tab:IsSelected() return self.selected == true end
  tab:SetSelected(false)
  return tab
end

function Kit.CreateCategoryHeader(parent)
  local h = CreateFrame("Frame", nil, parent)
  h:SetHeight(30)
  h:SetFrameLevel(parent:GetFrameLevel() + 1)
  h.Background = h:CreateTexture(nil, "BACKGROUND")
  h.Background:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0)
  h.Label = h:CreateFontString(nil, "OVERLAY")
  h.Label:SetFontObject(Kit.Fonts.HighlightMedium)
  h.Label:SetJustifyH("LEFT")
  h.Label:SetPoint("LEFT", h, "LEFT", 14, -1)
  function h:SetIndex(i)
    set(self.Background, (i % 2 == 0) and "Header2" or "Header1")
  end
  function h:SetLabel(text) self.Label:SetText(text) end
  function h:SetBackgroundWidth(w) self.Background:SetSize(w, w * 144 / 199) end
  return h
end

function Kit.CreateCategoryButton(parent)
  local b = CreateFrame("Button", nil, parent)
  b:SetFrameLevel(parent:GetFrameLevel() + 2)
  b.Texture = b:CreateTexture(nil, "BACKGROUND")
  b.Texture:SetPoint("LEFT", b, "LEFT", -6, 0)
  b.Texture:SetPoint("RIGHT", b, "RIGHT", 0, 0)
  b.Texture:SetHeight(21)
  b.Texture:Hide()
  b.Label = b:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  b.Label:SetPoint("LEFT", b, "LEFT", 12, 1)
  b.Label:SetPoint("RIGHT", b, "RIGHT", 0, 1)
  b.Label:SetJustifyH("LEFT")
  local function paint(self)
    if self.selected then
      set(self.Texture, "ListActive")
      self.Texture:Show()
    elseif self.over then
      set(self.Texture, "ListHover")
      self.Texture:Show()
    else
      self.Texture:Hide()
    end
    self.Label:SetFontObject(self.selected and GameFontHighlight or GameFontNormal)
  end
  function b:SetText(text) self.Label:SetText(text) end
  function b:GetText() return self.Label:GetText() end
  function b:SetSelected(on)
    self.selected = on and true or false
    paint(self)
  end
  b:SetScript("OnEnter", function(self)
    self.over = true
    paint(self)
  end)
  b:SetScript("OnLeave", function(self)
    self.over = false
    paint(self)
  end)
  paint(b)
  return b
end
