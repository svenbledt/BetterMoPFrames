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
