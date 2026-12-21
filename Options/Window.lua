-- The /bmf options window: General, Unit frames, Castbars and Profiles tabs. Frame tabs
-- list the frames on the left and show the chosen frame's rows on the right.
local _, ns = ...

local Options = {}
ns.Options = Options

local WIDTH, HEIGHT, LIST_W = 680, 560, 160

local function isCastbar(skinKey)
  for _, entry in ipairs(ns.Settings:For(skinKey)) do
    if entry.group == "castbar" then return true end
  end
  return false
end

local function listedSkins(castbars)
  local _, class = UnitClass("player")
  local out = {}
  for _, key in ipairs(ns.Settings:Keys()) do
    local skin = ns.UF.byKey[key]
    if skin.label and (not skin.class or skin.class == class) and isCastbar(key) == castbars then
      out[#out + 1] = skin
    end
  end
  return out
end

local function listButton(list, skin, i)
  local b = CreateFrame("Button", nil, list)
  b:SetSize(LIST_W - 8, 24)
  b:SetPoint("TOPLEFT", list, "TOPLEFT", 4, -4 - (i - 1) * 26)
  b.hover = ns.W.Tex(b, "options_list_hover", "BACKGROUND")
  b.hover:SetAllPoints(b)
  b.hover:Hide()
  b.active = ns.W.Tex(b, "options_list_active", "BACKGROUND")
  b.active:SetAllPoints(b)
  b.active:Hide()
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.text:SetPoint("LEFT", b, "LEFT", 8, 0)
  b.text:SetText(skin.label)
  b:SetScript("OnEnter", function() b.hover:Show() end)
  b:SetScript("OnLeave", function() b.hover:Hide() end)
  return b
end

-- A frames tab: list on the left, rows of the selected frame on the right.
local function framesTab(content, castbars)
  local list = CreateFrame("Frame", nil, content)
  list:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
  list:SetPoint("BOTTOMLEFT", content, "BOTTOMLEFT", 0, 0)
  list:SetWidth(LIST_W)
  local detail = CreateFrame("Frame", nil, content)
  detail:SetPoint("TOPLEFT", list, "TOPRIGHT", 12, 0)
  detail:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", 0, 0)
  list.buttons, list.cache, list.rows = {}, {}, {}
  local groups = not castbars and { position = true, text = true, color = true, visibility = true } or nil
  function list:Select(skin)
    for _, b in ipairs(self.buttons) do
      if b.skin == skin then b.active:Show() else b.active:Hide() end
    end
    for _, cached in pairs(self.cache) do cached.holder:Hide() end
    local cached = self.cache[skin.key]
    if not cached then
      local holder = CreateFrame("Frame", nil, detail)
      holder:SetAllPoints(detail)
      cached = { holder = holder, rows = ns.Rows.Build(holder, skin.key, groups) }
      self.cache[skin.key] = cached
    end
    cached.holder:Show()
    self.rows = cached.rows
  end
  for i, skin in ipairs(listedSkins(castbars)) do
    local b = listButton(list, skin, i)
    b.skin = skin
    b:SetScript("OnClick", function() list:Select(skin) end)
    list.buttons[i] = b
  end
  if list.buttons[1] then list:Select(list.buttons[1].skin) end
  return list
end

local function generalTab(content)
  local open = ns.W.Button(content, "Open editor mode", function()
    if ns.Editor then ns.Editor:Toggle() end
  end)
  open:SetSize(180, 26)
  open:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -8)
  local version = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  version:SetPoint("TOPLEFT", open, "BOTTOMLEFT", 0, -16)
  version:SetText("BetterMoPFrames " .. tostring(GetAddOnMetadata("BetterMoPFrames", "Version")))
end

function Options:Build()
  local win = ns.W.Window("BetterMoPFramesOptions", "BetterMoPFrames", WIDTH, HEIGHT)
  self.window = win
  local pages = {}
  local names = { "General", "Unit frames", "Castbars", "Profiles" }
  for i in ipairs(names) do
    local page = CreateFrame("Frame", nil, win)
    page:SetPoint("TOPLEFT", win, "TOPLEFT", 18, -70)
    page:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -18, 18)
    page:Hide()
    pages[i] = page
  end
  generalTab(pages[1])
  win.lists = { units = framesTab(pages[2], false), castbars = framesTab(pages[3], true) }
  if self.BuildProfiles then self:BuildProfiles(pages[4]) end
  win.tabs = ns.W.Tabs(win, names, function(i)
    for j, page in ipairs(pages) do
      if j == i then page:Show() else page:Hide() end
    end
  end)
  win.tabs:SetPoint("TOPLEFT", win, "TOPLEFT", 18, -36)
  win.tabs:SetPoint("RIGHT", win, "RIGHT", -18, 0)
  win.tabs:Select(1)
  return win
end

function Options:Toggle()
  local win = self.window or self:Build()
  if win:IsShown() then win:Hide() else win:Show() end
end

local function profileChoices(except)
  return function()
    local out = {}
    for _, name in ipairs(ns:GetProfileNames()) do
      if name ~= except then out[#out + 1] = { value = name, label = name } end
    end
    return out
  end
end

local function otherProfiles()
  return profileChoices(ns:GetProfileName())()
end

StaticPopupDialogs.BETTERMOPFRAMES_RESET = {
  text = "Reset profile %s to defaults?", button1 = "Yes", button2 = "No",
  OnAccept = function() Options:Run(ns.ResetProfile, ns) end,
  timeout = 0, whileDead = 1, hideOnEscape = 1,
}
StaticPopupDialogs.BETTERMOPFRAMES_DELETE = {
  text = "Delete profile %s?", button1 = "Yes", button2 = "No",
  OnAccept = function(_, name) Options:Run(ns.DeleteProfile, ns, name) end,
  timeout = 0, whileDead = 1, hideOnEscape = 1,
}

-- Runs a profile API call; a refusal shows its reason in the status line.
function Options:Run(fn, ...)
  local ok, err = fn(...)
  local P = self.window and self.window.profiles
  if P then
    P.status:SetText(ok and "" or tostring(err or "failed"))
    P:Refresh()
  end
  return ok
end

local function nameBox(parent, label, buttonText, onOK)
  local f = CreateFrame("Frame", nil, parent)
  f:SetHeight(32)
  f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.label:SetPoint("LEFT", f, "LEFT", 4, 0)
  f.label:SetText(label)
  f.box = ns.W.EditBox(f, 180, 24)
  f.box:SetPoint("LEFT", f, "LEFT", 162, 0)
  f.ok = ns.W.Button(f, buttonText, function() onOK(f.box:GetText()) end)
  f.ok:SetSize(90, 24)
  f.ok:SetPoint("LEFT", f.box, "RIGHT", 8, 0)
  return f
end

function Options:BuildProfiles(page)
  local P = CreateFrame("Frame", nil, page)
  P:SetAllPoints(page)
  self.window.profiles = P
  local y = 0
  local function place(f, height)
    f:SetPoint("TOPLEFT", P, "TOPLEFT", 0, -y)
    f:SetWidth(440)
    y = y + (height or 32)
  end
  function P.onProfile(name) Options:Run(ns.SetProfile, ns, name) end
  P.profile = ns.W.Select(P, "Profile", profileChoices(), P.onProfile)
  place(P.profile)
  local new = nameBox(P, "New profile", "Create", function(name) Options:Run(ns.SetProfile, ns, name) end)
  place(new)
  P.copyFrom = ns.W.Select(P, "Copy from", otherProfiles, function() end)
  place(P.copyFrom)
  P.copy = ns.W.Button(P, "Copy", function() Options:Run(ns.CopyProfile, ns, P.copyFrom:GetValue()) end)
  P.copy:SetSize(90, 24)
  P.copy:SetPoint("LEFT", P.copyFrom.button, "RIGHT", 8, 0)
  P.deleteTarget = ns.W.Select(P, "Delete profile", otherProfiles, function() end)
  place(P.deleteTarget)
  P.delete = ns.W.Button(P, "Delete", function()
    local name = P.deleteTarget:GetValue()
    if name then StaticPopup_Show("BETTERMOPFRAMES_DELETE", name, nil, name) end
  end)
  P.delete:SetSize(90, 24)
  P.delete:SetPoint("LEFT", P.deleteTarget.button, "RIGHT", 8, 0)
  P.reset = ns.W.Button(P, "Reset current profile", function()
    StaticPopup_Show("BETTERMOPFRAMES_RESET", ns:GetProfileName())
  end)
  P.reset:SetSize(180, 24)
  place(P.reset, 36)
  P.bySpec = ns.W.Check(P, "Profile per spec", function(on) Options:Run(ns.SetSpecProfilesEnabled, ns, on) end)
  place(P.bySpec)
  P.spec = {}
  for group = 1, 2 do
    P.spec[group] = ns.W.Select(P, (group == 1 and "Primary" or "Secondary") .. " spec", profileChoices(),
      function(name) Options:Run(ns.SetSpecProfile, ns, group, name) end)
    place(P.spec[group])
  end
  P.export = ns.W.Button(P, "Export current", function()
    local text, err = ns:ExportProfile()
    P.status:SetText(text and "" or tostring(err))
    P.box:SetText(text or "")
    P.box:HighlightText()
    P.box:SetFocus()
  end)
  P.export:SetSize(140, 24)
  place(P.export, 30)
  P.box = ns.W.EditBox(P, 600, 90, true)
  place(P.box, 96)
  local import = nameBox(P, "Import as", "Import", function(name)
    if Options:Run(ns.ImportProfile, ns, P.box:GetText(), name) then P.box:SetText("") end
  end)
  place(import)
  P.importName, P.import = import.box, import.ok
  P.status = P:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  P.status:SetPoint("TOPLEFT", P, "TOPLEFT", 4, -y - 4)
  P.status:SetTextColor(1, 0.25, 0.25)
  function P:Refresh()
    self.profile:SetValue(ns:GetProfileName())
    self.copyFrom:SetValue(nil)
    self.deleteTarget:SetValue(nil)
    local bySpec, first, second = ns:GetSpecProfiles()
    self.bySpec:SetChecked(bySpec)
    self.spec[1]:SetValue(first)
    self.spec[2]:SetValue(second)
  end
  P:SetScript("OnShow", function() P:Refresh() end)
  hooksecurefunc(ns.UF, "OnProfileChanged", function() P:Refresh() end)
  P:Refresh()
end

SLASH_BETTERMOPFRAMES1 = "/bmf"
SlashCmdList.BETTERMOPFRAMES = function(msg)
  msg = (msg or ""):lower():match("^%s*(.-)%s*$")
  if msg == "" then
    Options:Toggle()
  elseif msg == "edit" then
    if ns.Editor and ns.Editor.Toggle then ns.Editor:Toggle() end
  else
    print("BetterMoPFrames: /bmf opens the options, /bmf edit the editor mode.")
  end
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  local panel = CreateFrame("Frame", "BetterMoPFramesInterfacePanel", UIParent)
  panel.name = "BetterMoPFrames"
  local open = ns.W.Button(panel, "Open options", function() Options:Toggle() end)
  open:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
  InterfaceOptions_AddCategory(panel)
end)
