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

-- choices = { { value, label }, ... }, or a function returning that list, re-read on each open.
function W.Select(parent, text, choices, onChange)
  local f = row(parent, text)
  local function items()
    local list = type(choices) == "function" and choices() or choices
    local out = {}
    for i, c in ipairs(list) do out[i] = { value = c.value, text = c.label } end
    return out
  end
  f.dropdown = FUI.CreateDropdown(f, { width = CONTROL_W, builder = items, set = onChange, placeholder = "" })
  f.dropdown:SetPoint("LEFT", f, "LEFT", LABEL_W, 0)
  function f:SetValue(value) self.dropdown:SetSelection(value) end
  function f:GetValue() return self.dropdown:GetSelection() end
  return f
end

function W.EditBox(parent, w, h)
  return FUI.CreateEditBox(parent, w, h or 22)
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
