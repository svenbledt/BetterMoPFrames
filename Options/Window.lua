-- The /bmf options window: tabs along the top, each with its own list of pages on the left;
-- the chosen page's rows show on the right.
local _, ns = ...

local Options = {}
ns.Options = Options

local WIDTH, HEIGHT, LIST_W, LIST_GAP, HEADER_H = 920, 640, 197, 16, 54
local SEARCH_ROOM, RESULT_H, MAX_RESULTS = 30, 22, 60

local function isCastbar(skinKey)
  for _, entry in ipairs(ns.Settings:For(skinKey)) do
    if entry.group == "castbar" then return true end
  end
  return false
end

local function listedSkins(castbars, section)
  local _, class = UnitClass("player")
  local out = {}
  for _, key in ipairs(ns.Settings:Keys()) do
    local skin = ns.UF.byKey[key]
    if skin.label and (not skin.class or skin.class == class) and isCastbar(key) == castbars
      and (skin.module or "unit") == (section or "unit") then
      out[#out + 1] = skin
    end
  end
  return out
end

-- Interface modules with an on/off switch on the General page; each lists its own section.
local MODULES = {
  { key = "ActionBars", label = "Action bars", field = "actionBars", section = "Action bars", tab = "bars" },
  { key = "MinimapUI", label = "Minimap", field = "minimap", section = "Minimap", tab = "ui" },
  { key = "ChatUI", label = "Chat", field = "chat", section = "Chat", tab = "ui" },
  { key = "TooltipUI", label = "Tooltip", field = "tooltip", section = "Tooltip", tab = "ui" },
  { key = "BuffsUI", label = "Buffs", field = "buffs", section = "Buffs", tab = "ui" },
  { key = "TrackerUI", label = "Quest tracker", field = "tracker", section = "Quest tracker", tab = "ui" },
  { key = "Nameplates", label = "Nameplates", field = "nameplates", section = "Nameplates", tab = "plates" },
  { key = "WindowsUI", label = "Windows", field = "windows", section = "Windows", tab = "windows" },
  { key = "ItemQuality", label = "Item quality borders", field = "itemQuality", section = "Item quality", tab = "ui" },
  { key = "ItemLevel", label = "Item level", field = "itemLevel", section = "Item level", tab = "ui" },
  { key = "EquipmentCompare", label = "Compare gear without Shift", field = "equipmentCompare",
    section = "Gear comparison", tab = "ui" },
  { key = "ItemOwnership", label = "Item counts on alts", field = "itemOwnership", section = "Item counts",
    tab = "ui" },
  { key = "Bags", label = "Bags", field = "bags", section = "Bags", tab = "windows" },
  { key = "LootUI", label = "Loot window and rolls", field = "loot", section = "Loot", tab = "windows" },
  { key = "PartyInvites", label = "Party invites", field = "partyInvites", section = "Utilities", tab = "ui" },
  { key = "Camera", label = "Camera", field = "camera", section = "Utilities", tab = "ui" },
  { key = "LowHealth", label = "Low health alert", field = "lowHealth", section = "Utilities", tab = "ui" },
  { key = "AltMoney", label = "Alt gold", field = "altMoney", section = "Utilities", tab = "ui" },
  { key = "AuraTimers", label = "Aura timers", field = "auraTimers", section = "Utilities", tab = "ui" },
  { key = "PersonalResource", label = "Personal resource", field = "personalResource", section = "Utilities", tab = "ui" },
  { key = "SwingTimer", label = "Swing timer", field = "swingTimer", section = "Utilities", tab = "ui" },
  { key = "KeyBind", label = "Keybinding mode (/bmf kb)", field = "keyBind", section = "Utilities", tab = "ui" },
  { key = "QueueTimer", label = "Queue timer", field = "queueTimer", section = "Utilities", tab = "ui" },
  { key = "LossOfControl", label = "Loss of control tweaks", field = "lossOfControl", section = "Utilities", tab = "ui" },
  { key = "HideErrors", label = "Hide red error messages", field = "hideErrors", section = "Utilities", tab = "ui" },
  { key = "CharacterUI", label = "Character window", field = "character", section = "Character window", tab = "windows" },
  { key = "WorldMapUI", label = "World map", field = "worldMap", section = "World map", tab = "windows" },
  { key = "CollectionsUI", label = "Collections", field = "collections", section = "Collections", tab = "windows" },
  { key = "ProfessionsUI", label = "Professions", field = "professions", section = "Professions", tab = "windows" },
  { key = "SpellbookUI", label = "Spellbook", field = "spellbook", section = "Spellbook", tab = "windows" },
  { key = "DialogsUI", label = "Dialogs", field = "dialogs", section = "Dialogs", tab = "windows" },
  { key = "DarkMode", label = "Dark mode", field = "darkMode", section = "Dark mode", tab = "ui" },
}

-- Owner 2026-12-22: one list grew too long; a module's `tab` picks where its section goes.
local TABS = { { key = "general", label = "General" }, { key = "unit", label = "Unit frames" },
  { key = "bars", label = "Action bars" }, { key = "ui", label = "Interface" }, { key = "plates", label = "Nameplates" },
  { key = "windows", label = "Windows" }, { key = "extras", label = "Extras" } }
local TAB_LABEL = {}
for _, t in ipairs(TABS) do TAB_LABEL[t.key] = t.label end

local function generalPage(page)
  local open = ns.W.Button(page, "Open editor mode", function()
    if ns.Editor then ns.Editor:Toggle() end
  end, 180, 24)
  open:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -8)
  local version = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  version:SetPoint("TOPLEFT", open, "BOTTOMLEFT", 0, -16)
  version:SetText("BetterMoPFrames " .. tostring(GetAddOnMetadata("BetterMoPFrames", "Version")))
  local help = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  help:SetPoint("TOPLEFT", version, "BOTTOMLEFT", 0, -8)
  help:SetText("/bmf opens this window, /bmf edit the editor mode, /bmf kb the keybinding mode.")
  -- The switches scroll: with the extras there are more than the page holds.
  local area = CreateFrame("Frame", nil, page)
  area:SetPoint("TOPLEFT", help, "BOTTOMLEFT", 0, -16)
  area:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 0)
  area:SetSize(page:GetWidth(), page:GetHeight() - 90)
  local child = ns.W.ScrollPage(area)
  local y = 0
  for _, m in ipairs(MODULES) do
    local mod = ns[m.key]
    local check = ns.W.Check(child, m.label .. " (needs /reload)", function(on) mod.db.enabled = on end)
    check:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -y)
    check:SetPoint("RIGHT", child, "RIGHT", 0, 0)
    check:SetChecked(mod.db.enabled)
    page[m.field] = check
    y = y + check:GetHeight()
    local blocker = mod:Blocker()
    if blocker then
      local why = child:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      why:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -y - 4)
      why:SetTextColor(1, 0.3, 0.3)
      why:SetText(m.label .. " is off while " .. blocker .. " is loaded.")
      y = y + 22
    end
  end
  child:SetHeight(math.max(y, 1))
end

-- Owner 2026-12-23: long frame pages split into sub-tabs; a group missing here gets a tab of its own.
local SUBTABS = {
  { key = "look", label = "Look", groups = { position = true, size = true, color = true, colors = true, style = true } },
  { key = "text", label = "Text", groups = { text = true } },
  { key = "features", label = "Indicators", groups = { features = true } },
  { key = "visibility", label = "Visibility", groups = { visibility = true } },
  { key = "auras", label = "Auras", groups = { bigdebuffs = true, filter = true, sort = true, glow = true, lists = true } },
  { key = "keys", label = "Key presses", groups = { keys = true } },
  { key = "tweaks", label = "Icon tweaks", groups = { tweaks = true } },
}
local TAB_OF = {}
for _, t in ipairs(SUBTABS) do
  for g in pairs(t.groups) do TAB_OF[g] = t.key end
end
local SUBTAB_H, MIN_ROWS_FOR_TABS = 34, 12

-- The sub-tabs a skin's options fill, in SUBTABS order; castbar rows only on castbar pages.
local function tabsFor(skinKey, castbars, keep)
  local used, extra = {}, {}
  for _, e in ipairs(ns.Settings:For(skinKey)) do
    if (castbars or e.group ~= "castbar") and keep(e) then
      local k = TAB_OF[e.group]
      if k then used[k] = true elseif not extra[e.group] then
        extra[e.group] = true
        extra[#extra + 1] = e.group
      end
    end
  end
  local out = {}
  for _, t in ipairs(SUBTABS) do
    if used[t.key] then out[#out + 1] = t end
  end
  for _, g in ipairs(extra) do
    out[#out + 1] = { key = g, label = ns.Rows.GROUP_TITLES[g] or g, groups = { [g] = true } }
  end
  return out
end
Options.TabOf = function(group) return TAB_OF[group] or group end

local function fillTab(holder, skinKey, groups, keep)
  local child = ns.W.ScrollPage(holder)
  local rows, height = ns.Rows.Build(child, skinKey, groups, true, keep)
  child:SetHeight(math.max(height, 1))
  return rows
end

-- One page per frame: its rows under section headers, scrolling; long pages split into sub-tabs.
-- Owner 2026-12-22: BetterBlizzFrames' options list on the Extras tab; `extras` picks which half a page shows.
local function keeper(skinKey, extras)
  return function(e) return ns.Extras.Is(skinKey, e.key) == extras end
end

local function framePage(page, skin, castbars, extras)
  local keep = keeper(skin.key, extras == true)
  local specs = tabsFor(skin.key, castbars, keep)
  local count = 0
  for _, e in ipairs(ns.Settings:For(skin.key)) do
    if keep(e) then count = count + 1 end
  end
  page.tabs, page.tabsByKey, page.rows = {}, {}, {}
  if #specs <= 1 or count < MIN_ROWS_FOR_TABS then
    local groups = {}
    for _, t in ipairs(specs) do
      for g in pairs(t.groups) do groups[g] = true end
    end
    if castbars then groups = nil end
    page.rows = fillTab(page, skin.key, groups, keep)
  else
    for i, spec in ipairs(specs) do
      local holder = CreateFrame("Frame", nil, page)
      holder:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -SUBTAB_H)
      holder:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 0)
      holder:SetSize(page:GetWidth(), page:GetHeight() - SUBTAB_H)
      local rows = fillTab(holder, skin.key, spec.groups, keep)
      local tab = { key = spec.key, label = spec.label, holder = holder, rows = rows }
      tab.button = ns.W.Tab(page, spec.label, function() page:SelectTab(spec.key) end)
      if i == 1 then
        tab.button:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
      else
        tab.button:SetPoint("LEFT", page.tabs[i - 1].button, "RIGHT", 2, 0)
      end
      for _, r in ipairs(rows) do page.rows[#page.rows + 1] = r end
      page.tabs[i], page.tabsByKey[spec.key] = tab, tab
    end
    function page:SelectTab(key)
      if not self.tabsByKey[key] then key = self.tabs[1].key end
      for _, t in ipairs(self.tabs) do
        t.button:SetSelected(t.key == key)
        if t.key == key then t.holder:Show() else t.holder:Hide() end
      end
      self.current = key
    end
    page:SelectTab(specs[1].key)
  end
  local blocker = skin.key == "buttons" and ns.Buttons:SkinBlocked()
  if blocker then
    page.note = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    page.note:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 0, 4)
    page.note:SetTextColor(1, 0.82, 0)
    page.note:SetText("Button art is off while " .. blocker .. " is loaded; text and cooldowns still apply.")
  end
end

function Options:Build()
  local win = ns.W.Window("BetterMoPFramesOptions", "BetterMoPFrames", WIDTH, HEIGHT, true)
  self.window = win
  local inset = win.Inset
  local content = CreateFrame("Frame", nil, inset)
  content:SetPoint("TOPLEFT", inset, "TOPLEFT", 1 + LIST_W + LIST_GAP, -12)
  content:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -20, 12)
  content:SetSize(WIDTH - 2 * 17 - LIST_W - LIST_GAP - 21, HEIGHT - 64 - 42 - 24)
  local title = content:CreateFontString(nil, "ARTWORK")
  title:SetFontObject(ns.ForeverUI.Fonts.HighlightHuge)
  title:SetJustifyH("LEFT")
  title:SetPoint("TOPLEFT", content, "TOPLEFT", 7, -22)
  local divider = ns.ForeverUI.CreateDivider(content)
  divider:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -HEADER_H)
  divider:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, -HEADER_H)
  divider:SetHeight(1)

  local pages, current = {}, nil
  local function show(key, text, build)
    if current then current:Hide() end
    local page = pages[key]
    if not page then
      page = CreateFrame("Frame", nil, content)
      page:SetPoint("TOPLEFT", content, "TOPLEFT", 7, -HEADER_H - 12)
      page:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", 0, 0)
      page:SetSize(content:GetWidth() - 7, content:GetHeight() - HEADER_H - 12)
      build(page)
      pages[key] = page
    end
    title:SetText(text)
    page:Show()
    current = page
    win.page = page
    if key ~= "search" then win.lastShown = { key = key, text = text, build = build } end
  end
  win.pages = pages

  -- One list per tab, each in its own holder (the kit's scroll bar sits on the list's parent).
  win.tabs, win.list = {}, { buttons = {} }
  local byKey, tabOf = {}, {}
  local function pick(tab)
    for _, t in ipairs(win.tabs) do
      t:SetSelected(t == tab)
      if t == tab then t.holder:Show() else t.holder:Hide() end
    end
  end
  for i, spec in ipairs(TABS) do
    local holder = CreateFrame("Frame", nil, inset)
    holder:SetAllPoints(inset)
    local list = ns.W.CategoryList(holder)
    list:SetPoint("TOPLEFT", inset, "TOPLEFT", 1, -12 - SEARCH_ROOM)
    list:SetPoint("BOTTOMLEFT", inset, "BOTTOMLEFT", 1, 12)
    list:SetWidth(LIST_W)
    local tab
    tab = ns.W.Tab(win, spec.label, function()
      pick(tab)
      local b = tab.list.buttons[1]
      if b then b:GetScript("OnClick")(b) end
    end)
    tab:SetPoint("BOTTOMLEFT", inset, "TOPLEFT", i == 1 and 8 or 0, 0)
    if i > 1 then tab:SetPoint("BOTTOMLEFT", win.tabs[i - 1], "BOTTOMRIGHT", 2, 0) end
    tab.list, tab.holder = list, holder
    win.tabs[i] = tab
    byKey[spec.key] = tab
  end
  local function add(tabKey, key, text, build, skinKey, extras)
    local tab = byKey[tabKey]
    local b = tab.list:AddItem(text, function()
      pick(tab)
      show(key, text, build)
    end)
    b.key, b.skinKey, b.extras = key, skinKey, extras
    tabOf[key] = tab
    win.list.buttons[#win.list.buttons + 1] = b
    return b
  end
  -- A page's BetterBlizzFrames half waits here, under the name of the tab it came from.
  local extraPages, extraOrder = {}, {}
  local function has(skin, extras)
    for _, e in ipairs(ns.Settings:For(skin.key)) do
      if ns.Extras.Is(skin.key, e.key) == extras then return true end
    end
    return false
  end
  local function normal(skins)
    local out = {}
    for _, skin in ipairs(skins) do
      if has(skin, false) then out[#out + 1] = skin end
    end
    return out
  end
  local function addSkin(tabKey, skin, castbars)
    add(tabKey, skin.key, skin.label, function(page) framePage(page, skin, castbars, false) end, skin.key, false)
  end
  local function queueExtras(skins, castbars, from)
    for _, skin in ipairs(skins) do
      if has(skin, true) then
        if not extraPages[from] then
          extraPages[from] = {}
          extraOrder[#extraOrder + 1] = from
        end
        table.insert(extraPages[from], { skin = skin, castbars = castbars })
      end
    end
  end
  local first = add("general", "general", "General", generalPage)
  add("general", "media", "Fonts and textures", function(page) framePage(page, ns.UF.byKey.media, false, false) end,
    "media", false)
  add("general", "profiles", "Profiles", function(page) Options:BuildProfiles(page) end)
  queueExtras({ ns.UF.byKey.media }, false, "General")
  byKey.unit.list:AddHeader("Unit frames")
  for _, skin in ipairs(normal(listedSkins(false))) do addSkin("unit", skin, false) end
  queueExtras(listedSkins(false), false, "Unit frames")
  byKey.unit.list:Gap()
  byKey.unit.list:AddHeader("Castbars")
  for _, skin in ipairs(normal(listedSkins(true))) do addSkin("unit", skin, true) end
  queueExtras(listedSkins(true), true, "Castbars")
  local lastSection = {}
  for _, m in ipairs(MODULES) do
    local all = listedSkins(false, m.key)
    local skins = normal(all)
    if ns[m.key]:Active() then queueExtras(all, false, TAB_LABEL[m.tab]) end
    if ns[m.key]:Active() and skins[1] then
      local list = byKey[m.tab].list
      -- Modules sharing a section (the utilities) list under one header.
      if lastSection[m.tab] ~= m.section then
        if lastSection[m.tab] then list:Gap() end
        list:AddHeader(m.section)
        lastSection[m.tab] = m.section
      end
      for _, skin in ipairs(skins) do addSkin(m.tab, skin, false) end
    end
  end
  for i, from in ipairs(extraOrder) do
    if i > 1 then byKey.extras.list:Gap() end
    byKey.extras.list:AddHeader(from)
    for _, x in ipairs(extraPages[from]) do
      local skin, castbars = x.skin, x.castbars
      add("extras", "extras:" .. skin.key, skin.label, function(page) framePage(page, skin, castbars, true) end,
        skin.key, true)
    end
  end
  for _, tab in ipairs(win.tabs) do
    if not tab.list.buttons[1] then tab:Hide() end
  end
  self:BuildSearch(win, inset, show)
  first:GetScript("OnClick")(first)
  return win
end

-- Search: every listed page's options whose label holds the text; a result opens its page and tab.
function Options:BuildSearch(win, inset, show)
  local results, before = {}, nil
  win.results = results
  local function jump(r)
    win.search:SetText("")
    win.search:ClearFocus()
    Options:Select(r.pageKey)
    local page = win.pages[r.pageKey]
    if page and page.SelectTab then page:SelectTab(Options.TabOf(r.entry.group)) end
  end
  local function resultsPage(page)
    page.child = ns.W.ScrollPage(page)
    page.empty = page.child:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    page.empty:SetPoint("TOPLEFT", page.child, "TOPLEFT", 0, -4)
    page.empty:SetText("No option matches.")
  end
  local function result(i, page)
    local r = results[i]
    if r then return r end
    r = CreateFrame("Button", nil, page.child)
    r:SetHeight(RESULT_H)
    r:SetPoint("TOPLEFT", page.child, "TOPLEFT", 0, -(i - 1) * RESULT_H)
    r:SetPoint("RIGHT", page.child, "RIGHT", 0, 0)
    r.label = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    r.label:SetPoint("LEFT", r, "LEFT", 4, 0)
    r.label:SetJustifyH("LEFT")
    r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    r:SetScript("OnClick", jump)
    results[i] = r
    return r
  end
  local function run(text)
    text = text:lower():gsub("^%s+", ""):gsub("%s+$", "")
    if #text < 2 then
      for _, r in ipairs(results) do r:Hide() end
      if before and win.page == win.pages.search then show(before.key, before.text, before.build) end
      return
    end
    if win.page ~= win.pages.search then before = win.lastShown end
    show("search", "Search results", resultsPage)
    local page = win.pages.search
    local n = 0
    for _, b in ipairs(win.list.buttons) do
      local skin = b.skinKey and ns.UF.byKey[b.skinKey]
      for _, e in ipairs(skin and ns.Settings:For(skin.key) or {}) do
        if n < MAX_RESULTS and ns.Extras.Is(skin.key, e.key) == b.extras
          and tostring(e.label):lower():find(text, 1, true) then
          n = n + 1
          local r = result(n, page)
          r.skinKey, r.pageKey, r.entry = skin.key, b.key, e
          local tab = Options.TabOf(e.group)
          local tabLabel = tab
          for _, t in ipairs(SUBTABS) do if t.key == tab then tabLabel = t.label end end
          r.text = ("%s  >  %s%s  >  %s"):format(skin.label or skin.key, b.extras and "Extras  >  " or "", tabLabel,
            e.label)
          r.label:SetText(r.text)
          r:Show()
        end
      end
    end
    for i = n + 1, #results do results[i]:Hide() end
    if n == 0 then page.empty:Show() else page.empty:Hide() end
    page.child:SetHeight(math.max(n * RESULT_H, 1))
  end
  win.search = ns.W.Search(inset, LIST_W - 12, "Search options", run)
  win.search:SetPoint("TOPLEFT", inset, "TOPLEFT", 8, -10)
end

-- Opens the window on a list entry by key ("general", "profiles" or a skin key).
-- A page that is BetterBlizzFrames' throughout lives only on the Extras tab, as "extras:<key>".
function Options:Select(key)
  local win = self.window or self:Build()
  for _, want in ipairs({ key, "extras:" .. tostring(key) }) do
    for _, b in ipairs(win.list.buttons) do
      if b.key == want then return b:GetScript("OnClick")(b) end
    end
  end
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

-- A row: name on the left, an edit box, and a button acting on its text.
local function nameRow(parent, label, buttonText, onOK)
  local f = CreateFrame("Frame", nil, parent)
  f:SetHeight(ns.W.ROW_H)
  f.label = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  f.label:SetPoint("LEFT", f, "LEFT", 0, 0)
  f.label:SetText(label)
  f.box = ns.W.EditBox(f, 220, 22)
  f.box:SetPoint("LEFT", f, "LEFT", ns.W.LABEL_W, 0)
  f.ok = ns.W.Button(f, buttonText, function() onOK(f.box:GetText()) end, 100, 22)
  f.ok:SetPoint("LEFT", f.box, "RIGHT", 10, 0)
  return f
end

local function besideSelect(select, text, onClick)
  local b = ns.W.Button(select, text, onClick, 100, 22)
  b:SetPoint("LEFT", select.dropdown, "RIGHT", 10, 0)
  return b
end

function Options:BuildProfiles(page)
  local P = ns.W.ScrollPage(page)
  self.window.profiles = P
  local y = 0
  local function put(f, gap)
    y = y + (gap or 0)
    f:SetPoint("TOPLEFT", P, "TOPLEFT", 0, -y)
    f:SetPoint("RIGHT", P, "RIGHT", 0, 0)
    y = y + f:GetHeight()
  end
  local function header(text) put(ns.W.Header(P, text), y > 0 and 12 or 0) end

  header("Active profile")
  function P.onProfile(name) Options:Run(ns.SetProfile, ns, name) end
  P.profile = ns.W.Select(P, "Profile", profileChoices(), P.onProfile)
  put(P.profile)
  local new = nameRow(P, "New profile", "Create", function(name) Options:Run(ns.SetProfile, ns, name) end)
  put(new)

  header("Manage")
  P.copyFrom = ns.W.Select(P, "Copy settings from", otherProfiles, function() end)
  put(P.copyFrom)
  P.copy = besideSelect(P.copyFrom, "Copy", function() Options:Run(ns.CopyProfile, ns, P.copyFrom:GetValue()) end)
  P.deleteTarget = ns.W.Select(P, "Delete profile", otherProfiles, function() end)
  put(P.deleteTarget)
  P.delete = besideSelect(P.deleteTarget, "Delete", function()
    local name = P.deleteTarget:GetValue()
    if name then StaticPopup_Show("BETTERMOPFRAMES_DELETE", name, nil, name) end
  end)
  local resetRow = CreateFrame("Frame", nil, P)
  resetRow:SetHeight(ns.W.ROW_H)
  P.reset = ns.W.Button(resetRow, "Reset current profile", function()
    StaticPopup_Show("BETTERMOPFRAMES_RESET", ns:GetProfileName())
  end, 180, 22)
  P.reset:SetPoint("LEFT", resetRow, "LEFT", ns.W.LABEL_W, 0)
  put(resetRow)

  header("Per specialization")
  P.bySpec = ns.W.Check(P, "Profile per spec", function(on) Options:Run(ns.SetSpecProfilesEnabled, ns, on) end)
  put(P.bySpec)
  P.spec = {}
  for group = 1, 2 do
    P.spec[group] = ns.W.Select(P, (group == 1 and "Primary" or "Secondary") .. " spec", profileChoices(),
      function(name) Options:Run(ns.SetSpecProfile, ns, group, name) end)
    put(P.spec[group])
  end

  header("Share")
  local exportRow = CreateFrame("Frame", nil, P)
  exportRow:SetHeight(ns.W.ROW_H)
  P.export = ns.W.Button(exportRow, "Export current profile", function()
    local text, err = ns:ExportProfile()
    P.status:SetText(text and "" or tostring(err))
    P.box:SetText(text or "")
    P.box:HighlightText()
    P.box:SetFocus()
  end, 180, 22)
  P.export:SetPoint("LEFT", exportRow, "LEFT", 0, 0)
  local hint = exportRow:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  hint:SetPoint("LEFT", P.export, "RIGHT", 12, 0)
  hint:SetText("Ctrl+C copies the string; paste one below and press Import.")
  put(exportRow)
  P.box = ns.W.TextArea(P, 560, 110)
  P.box.holder:SetPoint("TOPLEFT", P, "TOPLEFT", 0, -y - 4)
  y = y + 118
  local import = nameRow(P, "Import as", "Import", function(name)
    if Options:Run(ns.ImportProfile, ns, P.box:GetText(), name) then P.box:SetText("") end
  end)
  put(import, 4)
  P.importName, P.import = import.box, import.ok

  P.status = P:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  P.status:SetPoint("TOPLEFT", P, "TOPLEFT", 0, -y - 6)
  P.status:SetTextColor(1, 0.25, 0.25)
  P:SetHeight(y + 30)

  function P:Refresh()
    self.profile:SetValue(ns:GetProfileName())
    self.copyFrom:SetValue(nil)
    self.deleteTarget:SetValue(nil)
    local bySpec, first, second = ns:GetSpecProfiles()
    self.bySpec:SetChecked(bySpec)
    self.spec[1]:SetValue(first)
    self.spec[2]:SetValue(second)
  end
  page:SetScript("OnShow", function() P:Refresh() end)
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
  elseif msg == "kb" then
    ns.KeyBind:Toggle()
  else
    print("BetterMoPFrames: /bmf opens the options, /bmf edit the editor mode, /bmf kb the keybinding mode.")
  end
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  local panel = CreateFrame("Frame", "BetterMoPFramesInterfacePanel", UIParent)
  panel.name = "BetterMoPFrames"
  local open = ns.W.Button(panel, "Open options", function() Options:Toggle() end, 140, 22)
  open:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
  InterfaceOptions_AddCategory(panel)
end)
