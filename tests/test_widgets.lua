local T = {}

local MEDIA = "Interface\\AddOns\\BetterMoPFrames\\Media\\ForeverUI\\"

local function boot(load)
  local a = load({ skins = false })
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a, a.ns.W
end

local function texturesUnder(frame, out)
  out = out or {}
  for _, t in ipairs(frame.textures or {}) do out[#out + 1] = t end
  for _, child in ipairs(frame.children or {}) do texturesUnder(child, out) end
  return out
end

function T.slider_setvalue_does_not_fire_onchange(load)
  local a, W = boot(load)
  local calls = {}
  local row = W.Slider(a.G.UIParent, "Scale", 0.5, 2, 0.05, function(v) calls[#calls + 1] = v end)
  row:SetValue(1.25)
  assert(#calls == 0, "SetValue fired onChange")
  assert(row:GetValue() == 1.25)
  row.slider.scripts.OnValueChanged(row.slider, 1.5)
  assert(calls[1] == 1.5, "user change not reported")
end

function T.slider_step_buttons_clamp(load)
  local a, W = boot(load)
  local last
  local row = W.Slider(a.G.UIParent, "Size", 0, 10, 1, function(v) last = v end)
  row:SetValue(10)
  row.plus.scripts.OnClick(row.plus)
  assert(row:GetValue() == 10, "plus went past max")
  row.minus.scripts.OnClick(row.minus)
  assert(row:GetValue() == 9 and last == 9, "minus did not step down")
end

function T.slider_zero_label(load)
  local a, W = boot(load)
  local row = W.Slider(a.G.UIParent, "Text size", 0, 18, 1, function() end, { zeroLabel = "Default" })
  row:SetValue(0)
  assert(row.valueText:GetText() == "Default", tostring(row.valueText:GetText()))
  row:SetValue(12)
  assert(row.valueText:GetText() == "12")
end

function T.check_click_fires_onchange(load)
  local a, W = boot(load)
  local got
  local row = W.Check(a.G.UIParent, "Hide name", function(v) got = v end)
  row:SetChecked(false)
  row.box:Click()
  assert(got == true and row:GetChecked() == true, "click did not check")
  row:SetChecked(false)
  assert(got == true, "SetChecked fired onChange")
  assert(row:GetChecked() == false)
end

function T.select_reports_chosen_value(load)
  local a, W = boot(load)
  local got
  local row = W.Select(a.G.UIParent, "Health text",
    { { value = "short", label = "Short" }, { value = "full", label = "Full" } }, function(v) got = v end)
  row:SetValue("short")
  assert(row.dropdown:GetText() == "Short", tostring(row.dropdown:GetText()))
  assert(got == nil, "SetValue fired onChange")
  row.dropdown:Choose("full")
  assert(got == "full" and row:GetValue() == "full" and row.dropdown:GetText() == "Full")
end

function T.select_rereads_choice_function(load)
  local a, W = boot(load)
  local list = { { value = "a", label = "A" } }
  local row = W.Select(a.G.UIParent, "Profile", function() return list end, function() end)
  list = { { value = "b", label = "B" } }
  row:SetValue("b")
  assert(row.dropdown:GetText() == "B", "choices not re-read")
end

-- Owner 2026-12-23: font and texture lists show each choice in its own font or texture before it is picked.
function T.media_choices_preview_in_the_list(load)
  local a, W = boot(load)
  local choices = { { value = "", label = "Default" },
    { value = "Serif", label = "Serif", font = "Fonts\\SERIF.TTF" },
    { value = "Glass", label = "Glass", bar = "Interface\\Glass" } }
  local row = W.Select(a.G.UIParent, "Font", choices, function() end)
  row.dropdown:OpenMenu()
  local rows = {}
  for _, b in ipairs(a.G.BetterMoPFramesMenu.buttons) do
    if b:IsShown() and b.entry then rows[b.entry.text] = b end
  end
  assert(rows.Serif and (rows.Serif.text:GetFont()) == "Fonts\\SERIF.TTF", "font row not drawn in its font")
  local strip = rows.Glass.bmfPreview
  assert(strip and strip:IsShown() and strip:GetTexture() == "Interface\\Glass", "texture row has no strip")
  assert(not (rows.Default.bmfPreview and rows.Default.bmfPreview:IsShown()), "plain row got a strip")
  a.G.BetterMoPFramesMenu:Hide()
  local plain = W.Select(a.G.UIParent, "Other", { { value = "x", label = "X" }, { value = "y", label = "Y" },
    { value = "z", label = "Z" } }, function() end)
  plain.dropdown:OpenMenu()
  for _, b in ipairs(a.G.BetterMoPFramesMenu.buttons) do
    assert(not (b.bmfPreview and b.bmfPreview:IsShown()), "strip left on a reused row")
  end
end

function T.widgets_use_media_textures(load)
  local a, W = boot(load)
  local parent = a.G.UIParent
  local made = {
    W.Window("BetterMoPFramesTestWindow", "Test", 300, 200), W.Slider(parent, "s", 0, 1, 0.1, function() end),
    W.Check(parent, "c", function() end), W.Select(parent, "d", {}, function() end),
    W.Button(parent, "b", function() end), W.EditBox(parent, 100, 20), W.TextArea(parent, 300, 100),
  }
  local count = 0
  for _, w in ipairs(made) do
    for _, t in ipairs(texturesUnder(w)) do
      local path = t:GetTexture()
      if type(path) == "string" then
        assert(not path:find("DragonUI"), "texture still points into DragonUI: " .. path)
        if path:sub(1, #MEDIA) == MEDIA then count = count + 1 end
      end
    end
  end
  assert(count > 20, "too few ForeverUI textures found: " .. count)
end

function T.window_closes_on_escape(load)
  local a, W = boot(load)
  W.Window("BetterMoPFramesTestWindow", "Test", 300, 200)
  local found = false
  for _, n in ipairs(a.G.UISpecialFrames) do found = found or n == "BetterMoPFramesTestWindow" end
  assert(found, "window not in UISpecialFrames")
end

-- A colour row: a swatch that opens 5.4.8's ColorPickerFrame and reports {r, g, b}.
function T.color_swatch_opens_the_picker(load)
  local a, W = boot(load)
  local picker = a.world:MakeFrame("ColorPickerFrame")
  picker:Hide()
  function picker:SetColorRGB(r, g, b) self.rgb = { r, g, b } end
  function picker:GetColorRGB() return unpack(self.rgb) end
  local got
  local row = W.Color(a.G.UIParent, "Hostile", function(v) got = v end)
  row:SetValue({ 1, 0, 0 })
  row.swatch:Click()
  assert(picker:IsShown() and picker.rgb[1] == 1, "picker not opened on the current colour")
  picker.rgb = { 0, 0.5, 1 }
  picker.func()
  assert(got and got[2] == 0.5 and got[3] == 1, "picked colour not reported")
  picker.cancelFunc()
  assert(got[1] == 1 and got[2] == 0, "cancel did not give the old colour back")
end

return T
