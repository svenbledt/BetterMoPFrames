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
  row.box.scripts.OnClick(row.box)
  assert(got == true and row:GetChecked() == true, "click did not check")
  assert(row.mark:IsShown(), "mark hidden while checked")
  row:SetChecked(false)
  assert(got == true, "SetChecked fired onChange")
  assert(not row.mark:IsShown())
end

function T.select_reports_chosen_value(load)
  local a, W = boot(load)
  local items
  a.G.UIDropDownMenu_Initialize = function(menu, fn) menu.init = fn end
  a.G.UIDropDownMenu_CreateInfo = function() return {} end
  a.G.UIDropDownMenu_AddButton = function(info) items[#items + 1] = info end
  a.G.ToggleDropDownMenu = function(_, _, menu) items = {} menu.init(menu, 1) end
  local got
  local row = W.Select(a.G.UIParent, "Health text",
    { { value = "short", label = "Short" }, { value = "full", label = "Full" } }, function(v) got = v end)
  row:SetValue("short")
  assert(row.text:GetText() == "Short")
  row.button.scripts.OnClick(row.button)
  assert(#items == 2 and items[1].checked == true, "menu not built from choices")
  items[2].func()
  assert(got == "full" and row:GetValue() == "full" and row.text:GetText() == "Full")
end

function T.widgets_use_media_textures(load)
  local a, W = boot(load)
  local parent = a.G.UIParent
  local made = {
    W.Window("BetterMoPFramesTestWindow", "Test", 300, 200), W.Slider(parent, "s", 0, 1, 0.1, function() end),
    W.Check(parent, "c", function() end), W.Select(parent, "d", {}, function() end),
    W.Button(parent, "b", function() end), W.EditBox(parent, 100, 20), W.Tabs(parent, { "A", "B" }, function() end),
  }
  local count = 0
  for _, w in ipairs(made) do
    for _, t in ipairs(texturesUnder(w)) do
      local path = t:GetTexture()
      if type(path) == "string" then
        count = count + 1
        assert(path:sub(1, #MEDIA) == MEDIA, "texture outside ForeverUI: " .. path)
      end
    end
  end
  assert(count > 20, "too few textures found: " .. count)
end

function T.window_closes_on_escape(load)
  local a, W = boot(load)
  W.Window("BetterMoPFramesTestWindow", "Test", 300, 200)
  local found = false
  for _, n in ipairs(a.G.UISpecialFrames) do found = found or n == "BetterMoPFramesTestWindow" end
  assert(found, "window not in UISpecialFrames")
end

return T
