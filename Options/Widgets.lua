-- The options widget kit: every control the options window and the editor panel use,
-- dressed in Blizzard's "WoW Forever" bronze art from DragonUI's ForeverUI sheets.
local _, ns = ...

local W = {}
ns.W = W

-- name = { sheet, display width, display height, left, right, top, bottom }.
-- Coordinates from DragonUI's atlas (MIT, NeticSoul), which packed these sheets.
local ATLAS = {
  ["_minimal_sliderbar_middle"] = { "controls-basic", 1, 17, 0.171875, 0.1796875, 0.4609375, 0.52734375 },
  ["checkbox-minimal"] = { "controls-basic", 30, 29, 0.5, 0.734375, 0.015625, 0.12890625 },
  ["checkmark-minimal"] = { "controls-basic", 30, 29, 0.03125, 0.265625, 0.203125, 0.31640625 },
  ["checkmark-minimal-disabled"] = { "controls-basic", 30, 29, 0.328125, 0.5625, 0.203125, 0.31640625 },
  ["common-dropdown-bg-b"] = { "controls-dropdown", 2, 20, 0.875, 0.8828125, 0.51953125, 0.59765625 },
  ["common-dropdown-bg-bl"] = { "controls-dropdown", 20, 20, 0.40625, 0.484375, 0.51953125, 0.59765625 },
  ["common-dropdown-bg-br"] = { "controls-dropdown", 20, 20, 0.5, 0.578125, 0.51953125, 0.59765625 },
  ["common-dropdown-bg-c"] = { "controls-dropdown", 2, 2, 0.8125, 0.8203125, 0.63671875, 0.64453125 },
  ["common-dropdown-bg-l"] = { "controls-dropdown", 20, 2, 0.625, 0.703125, 0.63671875, 0.64453125 },
  ["common-dropdown-bg-r"] = { "controls-dropdown", 20, 2, 0.71875, 0.796875, 0.63671875, 0.64453125 },
  ["common-dropdown-bg-t"] = { "controls-dropdown", 2, 20, 0.8984375, 0.90625, 0.51953125, 0.59765625 },
  ["common-dropdown-bg-tl"] = { "controls-dropdown", 20, 20, 0.59375, 0.671875, 0.51953125, 0.59765625 },
  ["common-dropdown-bg-tr"] = { "controls-dropdown", 20, 20, 0.6875, 0.765625, 0.51953125, 0.59765625 },
  ["common-dropdown-c-button-disabled-slice-left"] = { "controls-dropdown", 12, 39, 0.17578125, 0.22265625, 0.18359375, 0.3359375 },
  ["common-dropdown-c-button-disabled-slice-middle"] = { "controls-dropdown", 2, 39, 0.92578125, 0.93359375, 0.18359375, 0.3359375 },
  ["common-dropdown-c-button-disabled-slice-right"] = { "controls-dropdown", 12, 39, 0.23828125, 0.28515625, 0.18359375, 0.3359375 },
  ["common-dropdown-c-button-hover-1-slice-left"] = { "controls-dropdown", 12, 39, 0.30078125, 0.34765625, 0.18359375, 0.3359375 },
  ["common-dropdown-c-button-hover-1-slice-middle"] = { "controls-dropdown", 2, 39, 0.94921875, 0.95703125, 0.18359375, 0.3359375 },
  ["common-dropdown-c-button-hover-1-slice-right"] = { "controls-dropdown", 12, 39, 0.36328125, 0.41015625, 0.18359375, 0.3359375 },
  ["common-dropdown-c-button-hover-arrow"] = { "controls-dropdown", 12, 5, 0.328125, 0.375, 0.63671875, 0.65625 },
  ["common-dropdown-c-button-open-slice-left"] = { "controls-dropdown", 12, 39, 0.42578125, 0.47265625, 0.18359375, 0.3359375 },
  ["common-dropdown-c-button-open-slice-middle"] = { "controls-dropdown", 2, 39, 0.97265625, 0.98046875, 0.18359375, 0.3359375 },
  ["common-dropdown-c-button-open-slice-right"] = { "controls-dropdown", 12, 39, 0.48828125, 0.53515625, 0.18359375, 0.3359375 },
  ["common-dropdown-c-button-slice-left"] = { "controls-dropdown", 12, 39, 0.80078125, 0.84765625, 0.18359375, 0.3359375 },
  ["common-dropdown-c-button-slice-middle"] = { "controls-dropdown", 2, 39, 0.0546875, 0.0625, 0.3515625, 0.50390625 },
  ["common-dropdown-c-button-slice-right"] = { "controls-dropdown", 12, 39, 0.86328125, 0.91015625, 0.18359375, 0.3359375 },
  ["common-search-border-left"] = { "controls-basic", 8, 20, 0.03125, 0.15625, 0.015625, 0.171875 },
  ["common-search-border-middle"] = { "controls-basic", 2, 20, 0.40625, 0.4375, 0.015625, 0.171875 },
  ["common-search-border-right"] = { "controls-basic", 8, 20, 0.21875, 0.34375, 0.015625, 0.171875 },
  ["minimal_sliderbar_button"] = { "controls-basic", 20, 19, 0.25, 0.40625, 0.3515625, 0.42578125 },
  ["minimal_sliderbar_button_left"] = { "controls-basic", 11, 19, 0.46875, 0.5546875, 0.3515625, 0.42578125 },
  ["minimal_sliderbar_button_right"] = { "controls-basic", 9, 18, 0.03125, 0.1015625, 0.4609375, 0.53125 },
  ["minimal_sliderbar_left"] = { "controls-basic", 11, 17, 0.625, 0.7109375, 0.3515625, 0.41796875 },
  ["minimal_sliderbar_right"] = { "controls-basic", 11, 17, 0.78125, 0.8671875, 0.3515625, 0.41796875 },
  ["!optionsframe-nineslice-edgeleft"] = { "chrome-dialog", 32, 32, 0.5390625, 0.6015625, 0.5390625, 0.6015625 },
  ["!optionsframe-nineslice-edgeright"] = { "chrome-dialog", 32, 32, 0.6171875, 0.6796875, 0.5390625, 0.6015625 },
  ["_optionsframe-nineslice-edgebottom"] = { "chrome-dialog", 32, 32, 0.6953125, 0.7578125, 0.5390625, 0.6015625 },
  ["_optionsframe-nineslice-edgetop"] = { "chrome-dialog", 32, 32, 0.7734375, 0.8359375, 0.5390625, 0.6015625 },
  ["optionsframe-nineslice-cornerbottomleft"] = { "chrome-dialog", 32, 32, 0.8515625, 0.9140625, 0.5390625, 0.6015625 },
  ["optionsframe-nineslice-cornerbottomright"] = { "chrome-dialog", 32, 32, 0.9296875, 0.9921875, 0.5390625, 0.6015625 },
  ["optionsframe-nineslice-cornertopleft"] = { "chrome-dialog", 32, 32, 0.0078125, 0.0703125, 0.8046875, 0.8671875 },
  ["optionsframe-nineslice-cornertopright"] = { "chrome-dialog", 32, 32, 0.0859375, 0.1484375, 0.8046875, 0.8671875 },
  ["!options_innerframe_edgeleft"] = { "chrome-options", 212, 8, 0.00390625, 0.2109375, 0.859375, 0.890625 },
  ["!options_innerframe_edgeright"] = { "chrome-options", 40, 8, 0.21875, 0.2578125, 0.859375, 0.890625 },
  ["_options_innerframe_edgebottom"] = { "chrome-options", 8, 168, 0.265625, 0.2734375, 0.015625, 0.671875 },
  ["_options_innerframe_edgetop"] = { "chrome-options", 8, 88, 0.54296875, 0.55078125, 0.015625, 0.359375 },
  ["options_categoryheader_1"] = { "chrome-options", 199, 32, 0.55859375, 0.752929688, 0.015625, 0.140625 },
  ["options_horizontaldivider"] = { "chrome-options", 630, 1, 0.28125, 0.896484375, 0.859375, 0.86328125 },
  ["options_innerframe_center"] = { "chrome-options", 8, 8, 0.265625, 0.2734375, 0.859375, 0.890625 },
  ["options_innerframe_cornerbottomleft"] = { "chrome-options", 212, 168, 0.00390625, 0.2109375, 0.015625, 0.671875 },
  ["options_innerframe_cornerbottomright"] = { "chrome-options", 40, 168, 0.21875, 0.2578125, 0.015625, 0.671875 },
  ["options_innerframe_cornertopleft"] = { "chrome-options", 212, 88, 0.28125, 0.48828125, 0.015625, 0.359375 },
  ["options_innerframe_cornertopright"] = { "chrome-options", 40, 88, 0.49609375, 0.53515625, 0.015625, 0.359375 },
  ["options_list_active"] = { "chrome-options", 187, 21, 0.388671875, 0.571289062, 0.703125, 0.78515625 },
  ["options_list_hover"] = { "chrome-options", 187, 21, 0.580078125, 0.762695312, 0.703125, 0.78515625 },
  ["options_tab_active_left"] = { "chrome-options", 7, 26, 0.296875, 0.303710938, 0.703125, 0.8046875 },
  ["options_tab_active_middle"] = { "chrome-options", 1, 26, 0.337890625, 0.338867188, 0.703125, 0.8046875 },
  ["options_tab_active_right"] = { "chrome-options", 7, 26, 0.3125, 0.319335938, 0.703125, 0.8046875 },
  ["options_tab_left"] = { "chrome-options", 7, 23, 0.34765625, 0.354492188, 0.703125, 0.79296875 },
  ["options_tab_middle"] = { "chrome-options", 1, 23, 0.37890625, 0.379882812, 0.703125, 0.79296875 },
  ["options_tab_right"] = { "chrome-options", 7, 23, 0.36328125, 0.370117188, 0.703125, 0.79296875 },
  ["128-redbutton-exit"] = { "chrome-buttons", 128, 128, 0.609375, 0.734375, 0.1484375, 0.2734375 },
  ["128-redbutton-exit-disabled"] = { "chrome-buttons", 128, 128, 0.75, 0.875, 0.1484375, 0.2734375 },
  ["128-redbutton-exit-pressed"] = { "chrome-buttons", 128, 128, 0.0078125, 0.1328125, 0.2890625, 0.4140625 },
  ["128-redbutton-highlight"] = { "chrome-buttons", 441, 128, 0.0078125, 0.4375, 0.0078125, 0.1328125 },
  ["128-redbutton-left"] = { "chrome-buttons", 114, 128, 0.1484375, 0.259765625, 0.4296875, 0.5546875 },
  ["128-redbutton-left-disabled"] = { "chrome-buttons", 114, 128, 0.27734375, 0.388671875, 0.4296875, 0.5546875 },
  ["128-redbutton-left-pressed"] = { "chrome-buttons", 114, 128, 0.40625, 0.517578125, 0.4296875, 0.5546875 },
  ["128-redbutton-refresh"] = { "chrome-buttons", 128, 128, 0.1484375, 0.2734375, 0.2890625, 0.4140625 },
  ["128-redbutton-refresh-disabled"] = { "chrome-buttons", 128, 128, 0.2890625, 0.4140625, 0.2890625, 0.4140625 },
  ["128-redbutton-refresh-pressed"] = { "chrome-buttons", 128, 128, 0.4296875, 0.5546875, 0.2890625, 0.4140625 },
  ["128-redbutton-right"] = { "chrome-buttons", 292, 128, 0.453125, 0.73828125, 0.0078125, 0.1328125 },
  ["128-redbutton-right-disabled"] = { "chrome-buttons", 292, 128, 0.0078125, 0.29296875, 0.1484375, 0.2734375 },
  ["128-redbutton-right-pressed"] = { "chrome-buttons", 292, 128, 0.30859375, 0.59375, 0.1484375, 0.2734375 },
  ["_128-redbutton-center"] = { "chrome-buttons", 64, 128, 0.53515625, 0.59765625, 0.4296875, 0.5546875 },
  ["_128-redbutton-center-disabled"] = { "chrome-buttons", 64, 128, 0.61328125, 0.67578125, 0.4296875, 0.5546875 },
  ["_128-redbutton-center-pressed"] = { "chrome-buttons", 64, 128, 0.69140625, 0.75390625, 0.4296875, 0.5546875 },
  ["redbutton-exit"] = { "chrome-buttons", 32, 32, 0.5703125, 0.6953125, 0.2890625, 0.4140625 },
  ["redbutton-exit-disabled"] = { "chrome-buttons", 32, 32, 0.7109375, 0.8359375, 0.2890625, 0.4140625 },
  ["redbutton-exit-pressed"] = { "chrome-buttons", 32, 32, 0.8515625, 0.9765625, 0.2890625, 0.4140625 },
}

local ROW_H, LABEL_W = 32, 140

local function sheetPath(sheet)
  return ns.UF.Media("ForeverUI\\" .. sheet)
end

function W.Tex(parent, name, layer, sublevel)
  local a = assert(ATLAS[name], "no atlas entry " .. tostring(name))
  local tex = parent:CreateTexture(nil, layer or "ARTWORK", nil, sublevel)
  tex:SetTexture(sheetPath(a[1]))
  tex:SetTexCoord(a[4], a[5], a[6], a[7])
  tex:SetSize(a[2], a[3])
  return tex, a[2], a[3]
end

local function setAtlas(tex, name)
  local a = ATLAS[name]
  tex:SetTexture(sheetPath(a[1]))
  tex:SetTexCoord(a[4], a[5], a[6], a[7])
end

-- Three-slice (left, stretched middle, right) at height h; returns the three textures.
local function threeSlice(frame, left, middle, right, h, layer)
  local l, lw, lh = W.Tex(frame, left, layer)
  local r, rw, rh = W.Tex(frame, right, layer)
  local m = W.Tex(frame, middle, layer)
  l:SetSize(lw * h / lh, h)
  r:SetSize(rw * h / rh, h)
  l:SetPoint("LEFT", frame, "LEFT", 0, 0)
  r:SetPoint("RIGHT", frame, "RIGHT", 0, 0)
  m:SetHeight(h)
  m:SetPoint("LEFT", l, "RIGHT", 0, 0)
  m:SetPoint("RIGHT", r, "LEFT", 0, 0)
  return l, m, r
end

local function nineSlice(frame, corner, edgeH, edgeV, inset)
  local parts = {}
  local function c(name, point)
    local t = W.Tex(frame, corner .. name, "BORDER")
    t:SetPoint(point, frame, point, 0, 0)
    parts[name] = t
  end
  c("cornertopleft", "TOPLEFT")
  c("cornertopright", "TOPRIGHT")
  c("cornerbottomleft", "BOTTOMLEFT")
  c("cornerbottomright", "BOTTOMRIGHT")
  local top = W.Tex(frame, edgeH .. "top", "BORDER")
  top:SetPoint("TOPLEFT", parts.cornertopleft, "TOPRIGHT", 0, 0)
  top:SetPoint("TOPRIGHT", parts.cornertopright, "TOPLEFT", 0, 0)
  local bottom = W.Tex(frame, edgeH .. "bottom", "BORDER")
  bottom:SetPoint("BOTTOMLEFT", parts.cornerbottomleft, "BOTTOMRIGHT", 0, 0)
  bottom:SetPoint("BOTTOMRIGHT", parts.cornerbottomright, "BOTTOMLEFT", 0, 0)
  local left = W.Tex(frame, edgeV .. "left", "BORDER")
  left:SetPoint("TOPLEFT", parts.cornertopleft, "BOTTOMLEFT", 0, 0)
  left:SetPoint("BOTTOMLEFT", parts.cornerbottomleft, "TOPLEFT", 0, 0)
  local right = W.Tex(frame, edgeV .. "right", "BORDER")
  right:SetPoint("TOPRIGHT", parts.cornertopright, "BOTTOMRIGHT", 0, 0)
  right:SetPoint("BOTTOMRIGHT", parts.cornerbottomright, "TOPRIGHT", 0, 0)
  local bg = frame:CreateTexture(nil, "BACKGROUND")
  bg:SetTexture(0.05, 0.04, 0.03, 0.94)
  bg:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -inset)
  bg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -inset, inset)
  return parts
end

local function label(parent, text, font)
  local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
  fs:SetText(text)
  return fs
end

local function row(parent, text)
  local f = CreateFrame("Frame", nil, parent)
  f:SetHeight(ROW_H)
  f.label = label(f, text)
  f.label:SetPoint("LEFT", f, "LEFT", 4, 0)
  f.label:SetWidth(LABEL_W)
  f.label:SetJustifyH("LEFT")
  return f
end

function W.CloseButton(parent, onClick)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(22, 22)
  b.normal = W.Tex(b, "redbutton-exit", "ARTWORK")
  b.normal:SetAllPoints(b)
  b:SetScript("OnMouseDown", function() setAtlas(b.normal, "redbutton-exit-pressed") end)
  b:SetScript("OnMouseUp", function() setAtlas(b.normal, "redbutton-exit") end)
  b:SetScript("OnClick", onClick)
  return b
end

function W.Window(name, title, w, h)
  local f = CreateFrame("Frame", name, UIParent)
  f:SetSize(w, h)
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  f:SetFrameStrata("DIALOG")
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  nineSlice(f, "optionsframe-nineslice-", "_optionsframe-nineslice-edge", "!optionsframe-nineslice-edge", 6)
  f.title = label(f, title, "GameFontNormal")
  f.title:SetPoint("TOP", f, "TOP", 0, -10)
  f.close = W.CloseButton(f, function() f:Hide() end)
  f.close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -6)
  table.insert(UISpecialFrames, name)
  f:Hide()
  return f
end

function W.Header(parent, text)
  local f = CreateFrame("Frame", nil, parent)
  f:SetHeight(ROW_H)
  local tex = W.Tex(f, "options_categoryheader_1", "BACKGROUND")
  tex:SetPoint("LEFT", f, "LEFT", 0, 0)
  f.text = label(f, text, "GameFontNormal")
  f.text:SetPoint("LEFT", f, "LEFT", 10, 0)
  return f
end

function W.Button(parent, text, onClick)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(120, 24)
  b.l, b.m, b.r = threeSlice(b, "128-redbutton-left", "_128-redbutton-center", "128-redbutton-right", 24)
  b.text = label(b, text, "GameFontNormal")
  b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
  local function look(state)
    local suffix = state and ("-" .. state) or ""
    setAtlas(b.l, "128-redbutton-left" .. suffix)
    setAtlas(b.m, "_128-redbutton-center" .. suffix)
    setAtlas(b.r, "128-redbutton-right" .. suffix)
  end
  b:SetScript("OnMouseDown", function() if b:IsEnabled() then look("pressed") end end)
  b:SetScript("OnMouseUp", function() look(b:IsEnabled() and nil or "disabled") end)
  b:SetScript("OnClick", function() if b:IsEnabled() then onClick(b) end end)
  function b:SetEnabled(on)
    if on then self:Enable() else self:Disable() end
    look(not on and "disabled" or nil)
  end
  return b
end

-- onChange(value) fires on user changes only; SetValue is silent.
function W.Slider(parent, text, min, max, step, onChange, opts)
  local f = row(parent, text)
  opts = opts or {}
  local s = CreateFrame("Slider", nil, f)
  f.slider = s
  s:SetOrientation("HORIZONTAL")
  s:SetSize(140, 17)
  s:SetPoint("LEFT", f, "LEFT", LABEL_W + 22, 0)
  s:SetMinMaxValues(min, max)
  s:SetValueStep(step)
  threeSlice(s, "minimal_sliderbar_left", "_minimal_sliderbar_middle", "minimal_sliderbar_right", 17, "BACKGROUND")
  s:SetThumbTexture(sheetPath("controls-basic"))
  local thumb = s:GetThumbTexture()
  local a = ATLAS.minimal_sliderbar_button
  thumb:SetTexCoord(a[4], a[5], a[6], a[7])
  thumb:SetSize(a[2], a[3])
  f.valueText = label(f, "")
  f.valueText:SetPoint("LEFT", s, "RIGHT", 26, 0)
  local silent = false
  local function snap(v)
    v = math.floor((v - min) / step + 0.5) * step + min
    v = math.max(min, math.min(max, v))
    return tonumber(string.format("%.4f", v))
  end
  local function show(v)
    f.value = v
    f.valueText:SetText((v == 0 and opts.zeroLabel) or tostring(v))
  end
  s:SetScript("OnValueChanged", function(_, v)
    v = snap(v)
    show(v)
    if not silent then onChange(v) end
  end)
  local function stepper(atlasName, dir)
    local b = CreateFrame("Button", nil, f)
    b.tex = W.Tex(b, atlasName, "ARTWORK")
    b.tex:SetAllPoints(b)
    b:SetSize(ATLAS[atlasName][2], ATLAS[atlasName][3])
    b:SetScript("OnClick", function() s:SetValue(snap((f.value or min) + dir * step)) end)
    return b
  end
  f.minus = stepper("minimal_sliderbar_button_left", -1)
  f.minus:SetPoint("RIGHT", s, "LEFT", -4, 0)
  f.plus = stepper("minimal_sliderbar_button_right", 1)
  f.plus:SetPoint("LEFT", s, "RIGHT", 4, 0)
  function f:SetValue(v)
    silent = true
    s:SetValue(v)
    silent = false
    show(v)
  end
  function f:GetValue() return self.value end
  return f
end

function W.Check(parent, text, onChange)
  local f = row(parent, text)
  local box = CreateFrame("Button", nil, f)
  f.box = box
  box:SetSize(24, 24)
  box:SetPoint("LEFT", f, "LEFT", LABEL_W + 22, 0)
  local bg = W.Tex(box, "checkbox-minimal", "ARTWORK")
  bg:SetAllPoints(box)
  f.mark = W.Tex(box, "checkmark-minimal", "OVERLAY")
  f.mark:SetAllPoints(box)
  function f:SetChecked(on)
    self.checked = on and true or false
    if self.checked then self.mark:Show() else self.mark:Hide() end
  end
  function f:GetChecked() return self.checked end
  box:SetScript("OnClick", function()
    f:SetChecked(not f.checked)
    onChange(f.checked)
  end)
  f:SetChecked(false)
  return f
end

local menu

-- choices = { { value, label }, ... }, or a function returning that list, re-read on
-- each open; the list itself is Blizzard's dropdown menu.
function W.Select(parent, text, choices, onChange)
  local f = row(parent, text)
  local source = choices
  f.choices = type(source) == "function" and source() or source
  local b = CreateFrame("Button", nil, f)
  f.button = b
  b:SetSize(180, 26)
  b:SetPoint("LEFT", f, "LEFT", LABEL_W + 22, 0)
  threeSlice(b, "common-dropdown-c-button-slice-left", "common-dropdown-c-button-slice-middle",
    "common-dropdown-c-button-slice-right", 26)
  local arrow = W.Tex(b, "common-dropdown-c-button-hover-arrow", "OVERLAY")
  arrow:SetPoint("RIGHT", b, "RIGHT", -10, 0)
  f.text = label(b, "")
  f.text:SetPoint("LEFT", b, "LEFT", 10, 0)
  local function labelFor(value)
    if value == nil then return "" end
    for _, c in ipairs(f.choices) do
      if c.value == value then return c.label end
    end
    return tostring(value)
  end
  function f:SetValue(value)
    self.value = value
    self.text:SetText(labelFor(value))
  end
  function f:GetValue() return self.value end
  function f:SetChoices(list) self.choices = list end
  b:SetScript("OnClick", function()
    if type(source) == "function" then f.choices = source() end
    menu = menu or CreateFrame("Frame", "BetterMoPFramesDropDown", UIParent, "UIDropDownMenuTemplate")
    UIDropDownMenu_Initialize(menu, function()
      for _, c in ipairs(f.choices) do
        local info = UIDropDownMenu_CreateInfo()
        info.text, info.checked = c.label, c.value == f.value
        info.func = function()
          f:SetValue(c.value)
          onChange(c.value)
        end
        UIDropDownMenu_AddButton(info)
      end
    end, "MENU")
    ToggleDropDownMenu(1, nil, menu, b, 0, 0)
  end)
  return f
end

function W.EditBox(parent, w, h, multiline)
  local e = CreateFrame("EditBox", nil, parent)
  e:SetSize(w, h)
  e:SetAutoFocus(false)
  e:SetFontObject(ChatFontNormal)
  e:SetTextInsets(8, 8, 2, 2)
  if multiline then e:SetMultiLine(true) end
  threeSlice(e, "common-search-border-left", "common-search-border-middle", "common-search-border-right",
    multiline and h or 20, "BACKGROUND")
  e:SetScript("OnEscapePressed", e.ClearFocus)
  return e
end

function W.Tabs(parent, names, onSelect)
  local f = CreateFrame("Frame", nil, parent)
  f:SetHeight(26)
  f.buttons = {}
  local prev
  for i, name in ipairs(names) do
    local b = CreateFrame("Button", nil, f)
    b:SetSize(110, 26)
    b.l, b.m, b.r = threeSlice(b, "options_tab_left", "options_tab_middle", "options_tab_right", 26)
    b.text = label(b, name, "GameFontNormal")
    b.text:SetPoint("CENTER", b, "CENTER", 0, -2)
    if prev then b:SetPoint("LEFT", prev, "RIGHT", 2, 0) else b:SetPoint("LEFT", f, "LEFT", 0, 0) end
    b:SetScript("OnClick", function() f:Select(i) end)
    f.buttons[i], prev = b, b
  end
  function f:Select(i)
    self.selected = i
    for j, b in ipairs(self.buttons) do
      local active = j == i and "active_" or ""
      setAtlas(b.l, "options_tab_" .. active .. "left")
      setAtlas(b.m, "options_tab_" .. active .. "middle")
      setAtlas(b.r, "options_tab_" .. active .. "right")
    end
    onSelect(i)
  end
  return f
end
