-- The options widget kit: one call per control the options window and the editor panel use,
-- built on DragonUI's vendored ForeverUI kit (Options/ForeverUI, MIT).
local _, ns = ...

local W = {}
ns.W = W

local FUI = ns.ForeverUI
local ROW_H, LABEL_W, CONTROL_W, SCROLL_W = 32, 180, 220, 19
W.ROW_H, W.LABEL_W = ROW_H, LABEL_W

-- A row frame with the setting's name in the left column; the control sits right of it.
local function row(parent, text)
  local f = CreateFrame("Frame", nil, parent)
  f:SetHeight(ROW_H)
  f.label = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  f.label:SetPoint("LEFT", f, "LEFT", 0, 0)
  f.label:SetWidth(LABEL_W - 8)
  f.label:SetJustifyH("LEFT")
  f.label:SetText(text)
  return f
end

-- inset: the options window's framed inner area; small tool windows go without.
function W.Window(name, title, w, h, inset)
  local f = FUI.CreateWindow(name, UIParent, {
    width = w, height = h, title = title, inset = inset, strata = "DIALOG", escClose = true,
  })
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  return f
end

-- Section title with the options divider under it; returns a frame ROW_H tall.
function W.Header(parent, text)
  local f = CreateFrame("Frame", nil, parent)
  f:SetHeight(ROW_H)
  f.text = f:CreateFontString(nil, "ARTWORK")
  f.text:SetFontObject(FUI.Fonts.HighlightMedium)
  f.text:SetJustifyH("LEFT")
  f.text:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 8)
  f.text:SetText(text)
  local line = FUI.CreateDivider(f)
  line:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 2)
  line:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 2)
  line:SetHeight(1)
  return f
end

function W.Button(parent, text, onClick, width, height)
  local b = FUI.CreateButton(parent, text, width or 120, height or 22)
  b:SetScript("OnClick", function() onClick(b) end)
  return b
end

-- onChange(value) fires on user changes only; SetValue is silent.
function W.Slider(parent, text, min, max, step, onChange, opts)
  opts = opts or {}
  local s = FUI.CreateSlider(parent, {
    label = text, labelWidth = LABEL_W - 5, min = min, max = max, step = step,
    width = LABEL_W + 300, set = onChange,
    format = function(v) return (v == 0 and opts.zeroLabel) or tostring(v) end,
  })
  s.minus, s.plus = s.back, s.forward
  return s
end

function W.Check(parent, text, onChange)
  local f = row(parent, text)
  f.box = FUI.CreateCheckbox(f, nil, function(checked) onChange(checked) end)
  f.box:SetPoint("LEFT", f, "LEFT", LABEL_W, 0)
  function f:SetChecked(on) self.box:SetChecked(on and true or false) end
  function f:GetChecked() return self.box:GetChecked() end
  return f
end

-- value = { r, g, b }; the swatch opens 5.4.8's ColorPickerFrame the way AceGUI's colour widget does here.
function W.Color(parent, text, onChange)
  local f = row(parent, text)
  local current = { 1, 1, 1 }
  local swatch = CreateFrame("Button", nil, f)
  swatch:SetSize(20, 20)
  swatch:SetPoint("LEFT", f, "LEFT", LABEL_W, 0)
  local edge = swatch:CreateTexture(nil, "BACKGROUND")
  edge:SetAllPoints(swatch)
  edge:SetTexture(0, 0, 0, 1)
  local fill = swatch:CreateTexture(nil, "ARTWORK")
  fill:SetPoint("TOPLEFT", swatch, "TOPLEFT", 2, -2)
  fill:SetPoint("BOTTOMRIGHT", swatch, "BOTTOMRIGHT", -2, 2)
  fill:SetTexture(1, 1, 1, 1)
  f.swatch, f.fill = swatch, fill
  function f:SetValue(v)
    if type(v) ~= "table" then return end
    current = { v[1], v[2], v[3] }
    fill:SetVertexColor(current[1], current[2], current[3])
  end
  function f:GetValue() return current end
  swatch:SetScript("OnClick", function()
    local picker = ColorPickerFrame
    if not picker then return end
    picker:Hide()
    local before = { current[1], current[2], current[3] }
    picker.hasOpacity, picker.opacityFunc = false, nil
    picker.func = function()
      local r, g, b = picker:GetColorRGB()
      f:SetValue({ r, g, b })
      onChange({ r, g, b })
    end
    picker.cancelFunc = function()
      f:SetValue(before)
      onChange(before)
    end
    picker:SetColorRGB(before[1], before[2], before[3])
    picker:SetFrameStrata("FULLSCREEN_DIALOG")
    picker:Show()
  end)
  return f
end

-- Rows are shared by every menu, so each open repaints all of them: previews on, the rest cleared.
local paintPreviews
function paintPreviews(previews)
  local menu = _G.BetterMoPFramesMenu
  if menu and not menu.bmfPreviewHook then
    menu.bmfPreviewHook = true
    menu:HookScript("OnHide", function() paintPreviews({}) end)
  end
  for _, b in ipairs(menu and menu.buttons or {}) do
    local p = b:IsShown() and b.entry and previews[b.entry.text]
    if p and p.font then
      local _, size, flags = b.text:GetFont()
      b.text:SetFont(p.font, size or 12, flags)
    end
    if p and p.bar then
      if not b.bmfPreview then
        b.bmfPreview = b:CreateTexture(nil, "BACKGROUND")
        b.bmfPreview:SetPoint("TOPLEFT", b, "TOPLEFT", 0, -2)
        b.bmfPreview:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 2)
        b.bmfPreview:SetVertexColor(0.35, 0.55, 0.85, 0.9)
      end
      b.bmfPreview:SetTexture(p.bar)
      b.bmfPreview:Show()
    elseif b.bmfPreview then
      b.bmfPreview:Hide()
    end
  end
end

-- choices = { { value, label, font?, bar? }, ... }, or a function returning that list, re-read on each open.
-- font / bar: a file path the list row is drawn in (font) or over (bar texture), as a preview.
function W.Select(parent, text, choices, onChange)
  local f = row(parent, text)
  local previews = {}
  local function items()
    local list = type(choices) == "function" and choices() or choices
    local out = {}
    previews = {}
    for i, c in ipairs(list) do
      out[i] = { value = c.value, text = c.label }
      if c.font or c.bar then previews[c.label] = { font = c.font, bar = c.bar } end
    end
    return out
  end
  f.dropdown = FUI.CreateDropdown(f, { width = CONTROL_W, builder = items, set = onChange, placeholder = "" })
  local open = f.dropdown.OpenMenu
  function f.dropdown:OpenMenu()
    open(self)
    paintPreviews(previews)
  end
  f.dropdown:SetPoint("LEFT", f, "LEFT", LABEL_W, 0)
  function f:SetValue(value) self.dropdown:SetSelection(value) end
  function f:GetValue() return self.dropdown:GetSelection() end
  return f
end

function W.EditBox(parent, w, h)
  return FUI.CreateEditBox(parent, w, h or 22)
end

local LIST_LINES, LINE_H = 7, 24

local function copyList(list)
  local out = {}
  for k, v in pairs(type(list) == "table" and list or {}) do
    if type(v) == "table" then
      local e = {}
      for fk, fv in pairs(v) do e[fk] = fv end
      out[k] = e
    end
  end
  return out
end

-- An editable spell list: a box for a name or spell ID, then one line per entry with a box per flag and
-- a remove button. flags = { { key, label } }; parse(text) -> key, entry. onChange gets a fresh copy.
function W.List(parent, text, flags, onChange, parse)
  local f = row(parent, text)
  f:SetHeight(ROW_H + LIST_LINES * LINE_H + 12)
  f.label:ClearAllPoints()
  f.label:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -9)
  f.input = W.EditBox(f, CONTROL_W, 22)
  f.input:SetPoint("TOPLEFT", f, "TOPLEFT", LABEL_W, -5)
  local function change(mutate)
    local copy = copyList(f.value)
    mutate(copy)
    onChange(copy)
  end
  local function add()
    local key, entry = parse(f.input:GetText())
    if key == nil then return end
    f.input:SetText("")
    change(function(list) list[key] = list[key] or entry end)
  end
  f.add = W.Button(f, "Add", add, 70, 22)
  f.add:SetPoint("LEFT", f.input, "RIGHT", 8, 0)
  f.input:SetScript("OnEnterPressed", add)

  local holder = CreateFrame("Frame", nil, f)
  holder:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -ROW_H - 4)
  holder:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -26, 0)
  FUI.AttachBoxBorder(holder, { 0, 0, 0, 0.35 })
  local scroll = CreateFrame("ScrollFrame", nil, holder)
  scroll:SetPoint("TOPLEFT", holder, "TOPLEFT", 6, -4)
  scroll:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -6, 4)
  local child = CreateFrame("Frame", nil, scroll)
  child:SetSize(LABEL_W + 360, 1)
  scroll:SetScrollChild(child)
  FUI.CreateScrollBar(holder, { scrollFrame = scroll })
  f.lines = {}

  local function lineAt(i)
    local line = f.lines[i]
    if line then return line end
    line = CreateFrame("Frame", nil, child)
    line:SetHeight(LINE_H)
    line:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -(i - 1) * LINE_H)
    line:SetPoint("RIGHT", child, "RIGHT", 0, 0)
    line.text = line:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    line.text:SetPoint("LEFT", line, "LEFT", 0, 0)
    line.text:SetWidth(LABEL_W - 10)
    line.text:SetJustifyH("LEFT")
    line.flags = {}
    local x = LABEL_W
    for _, flag in ipairs(flags) do
      local box = FUI.CreateCheckbox(line, flag.label, function(checked)
        change(function(list)
          if list[line.key] then list[line.key][flag.key] = checked and true or nil end
        end)
      end)
      box:SetPoint("LEFT", line, "LEFT", x, 0)
      line.flags[flag.key] = box
      x = x + 82
    end
    line.remove = W.Button(line, "x", function()
      change(function(list) list[line.key] = nil end)
    end, 22, 20)
    line.remove:SetPoint("LEFT", line, "LEFT", x, 0)
    f.lines[i] = line
    return line
  end

  function f:SetValue(list)
    self.value = list
    local keys = {}
    for k, v in pairs(type(list) == "table" and list or {}) do
      if type(v) == "table" then keys[#keys + 1] = k end
    end
    local function label(k)
      local name = list[k].name
      return type(name) == "string" and name or tostring(k)
    end
    table.sort(keys, function(x, y) return label(x):lower() < label(y):lower() end)
    for i, k in ipairs(keys) do
      local line = lineAt(i)
      line.key = k
      line.text:SetText(type(k) == "number" and (label(k) .. " (" .. k .. ")") or label(k))
      for fk, box in pairs(line.flags) do box:SetChecked(list[k][fk] == true) end
      line:Show()
    end
    for i = #keys + 1, #self.lines do self.lines[i]:Hide() end
    child:SetHeight(math.max(#keys * LINE_H, 1))
  end
  function f:GetValue() return self.value end
  return f
end

-- Multi-line text in a boxed, scrolling area; returns the edit box.
function W.TextArea(parent, w, h)
  local holder = CreateFrame("Frame", nil, parent)
  holder:SetSize(w, h)
  FUI.AttachBoxBorder(holder, { 0, 0, 0, 0.5 })
  local scroll = CreateFrame("ScrollFrame", nil, holder)
  scroll:SetPoint("TOPLEFT", holder, "TOPLEFT", 8, -8)
  scroll:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -30, 8)
  local box = CreateFrame("EditBox", nil, scroll)
  box:SetMultiLine(true)
  box:SetAutoFocus(false)
  box:SetFontObject(ChatFontNormal)
  box:SetWidth(w - 40)
  box:SetHeight(h - 16)
  box:SetScript("OnEscapePressed", box.ClearFocus)
  scroll:SetScrollChild(box)
  FUI.CreateScrollBar(holder, { scrollFrame = scroll })
  box.holder = holder
  return box
end

-- A scrolling page: returns the child to put rows on; call child:SetHeight once filled.
function W.ScrollPage(parent)
  local scroll = CreateFrame("ScrollFrame", nil, parent)
  scroll:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
  scroll:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -26, 0)
  local child = CreateFrame("Frame", nil, scroll)
  child:SetSize(parent:GetWidth() - 26, 1)
  scroll:SetScrollChild(child)
  FUI.CreateScrollBar(parent, { scrollFrame = scroll })
  child.scroll = scroll
  return child
end

-- The category list (Settings style): banners with rows under them. It scrolls, and rows and banners
-- end LIST_ROOM in, so the scroll bar has its own gutter instead of covering them.
local LIST_ROOM = 176

-- A ForeverUI tab sized to its text; the window selects one at a time.
function W.Tab(parent, text, onClick)
  local tab = FUI.CreateTab(parent)
  tab:SetTabText(text)
  tab:SetScript("OnClick", onClick)
  return tab
end

-- The kit's search box (magnifier, hint, clear button); onChange(text) on every edit.
function W.Search(parent, width, hint, onChange)
  local box = FUI.CreateSearchBox(parent, width, hint)
  box:HookScript("OnTextChanged", function(self) onChange(self:GetText() or "") end)
  return box
end

function W.CategoryList(parent)
  local list = CreateFrame("ScrollFrame", nil, parent)
  local child = CreateFrame("Frame", nil, list)
  child:SetSize(LIST_ROOM, 1)
  list:SetScrollChild(child)
  FUI.CreateScrollBar(parent, { scrollFrame = list, x = -SCROLL_W })
  list.y, list.buttons, list.headers, list.headerFrames, list.contentWidth = 0, {}, 0, {}, LIST_ROOM
  local function grow(self, by)
    self.y = self.y - by
    child:SetHeight(-self.y)
  end
  function list:AddHeader(text)
    self.headers = self.headers + 1
    local h = FUI.CreateCategoryHeader(child)
    h:SetPoint("TOPLEFT", child, "TOPLEFT", 0, self.y)
    h:SetIndex(self.headers)
    h:SetWidth(LIST_ROOM)
    h.Background:SetWidth(LIST_ROOM)
    h:SetLabel(text)
    self.headerFrames[#self.headerFrames + 1] = h
    grow(self, 34)
    return h
  end
  function list:AddItem(text, onSelect)
    local b = FUI.CreateCategoryButton(child)
    b:SetSize(LIST_ROOM - 7, 20)
    b:SetPoint("TOPLEFT", child, "TOPLEFT", 7, self.y)
    b:SetText(text)
    b:SetScript("OnClick", function()
      for _, other in ipairs(self.buttons) do other:SetSelected(other == b) end
      onSelect()
    end)
    self.buttons[#self.buttons + 1] = b
    grow(self, 20)
    return b
  end
  function list:Gap() grow(self, 12) end
  return list
end
