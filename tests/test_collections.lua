local T = {}

local INACTIVE = "Interface\\PaperDollInfoFrame\\UI-Character-InActiveTab"
local ACTIVE = "Interface\\PaperDollInfoFrame\\UI-Character-ActiveTab"
local STOCK_GLOW = "Interface\\PaperDollInfoFrame\\UI-Character-Tab-RealHighlight"

-- CharacterFrameTabButtonTemplate (CharacterFrameTemplates.xml, build 18414).
local function tab(a, name, parent)
  local G = a.G
  local t = G.CreateFrame("Button", name, parent)
  t:SetSize(10, 32)
  for _, part in ipairs({ "Left", "Middle", "Right" }) do
    local tex = t:CreateTexture(name .. part, "BACKGROUND")
    tex:SetTexture(INACTIVE)
    tex:SetSize(part == "Middle" and 88 or 20, 32)
    local d = t:CreateTexture(name .. part .. "Disabled", "BACKGROUND")
    d:SetTexture(ACTIVE)
    d:SetSize(part == "Middle" and 88 or 20, 35)
  end
  G[name .. "Left"]:SetPoint("TOPLEFT", t, "TOPLEFT", 0, -1)
  local text = t:CreateFontString(name .. "Text")
  text:SetText(name)
  t:SetHighlightTexture(STOCK_GLOW)
  return t
end

-- PetJournalParent (Blizzard_PetJournal.xml, build 18414) with its Mounts and Pet Journal tabs.
local function journal(a)
  local G = a.G
  local f = a.world:MakeFrame("PetJournalParent")
  local t1 = tab(a, "PetJournalParentTab1", f)
  t1:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 11, 2)
  local t2 = tab(a, "PetJournalParentTab2", f)
  t2:SetPoint("LEFT", t1, "RIGHT", -16, 0)
  G.PanelTemplates_TabResize = function(t, padding, _, minWidth)
    t:SetWidth(math.max(minWidth or 0, 40 + (padding or 0)) + 2 * G[t:GetName() .. "Left"]:GetWidth())
  end
  G.PanelTemplates_SelectTab = function(t)
    t:Disable()
    for _, p in ipairs({ "Left", "Middle", "Right" }) do
      G[t:GetName() .. p]:Hide()
      G[t:GetName() .. p .. "Disabled"]:Show()
    end
  end
  G.PanelTemplates_DeselectTab = function(t)
    t:Enable()
    for _, p in ipairs({ "Left", "Middle", "Right" }) do
      G[t:GetName() .. p]:Show()
      G[t:GetName() .. p .. "Disabled"]:Hide()
    end
  end
  return f
end

local function boot(load, opts)
  opts = opts or {}
  local a = load()
  local loaded = opts.loaded or {}
  a.G.IsAddOnLoaded = function(n) return loaded[n] == true end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  if opts.after then opts.after(a) end
  a.world:Fire("PLAYER_LOGIN")
  a.loaded = loaded
  return a
end

local function openJournal(a)
  journal(a)
  a.loaded.Blizzard_PetJournal = true
  a.world:Fire("ADDON_LOADED", "Blizzard_PetJournal")
end

local function retail(a, name)
  return a.G[name .. "Left"]:GetTexture():find("Windows\\uiframetabs", 1, true) ~= nil
end

function T.journal_tabs_get_retail_art(load)
  local a = boot(load)
  openJournal(a)
  for _, name in ipairs({ "PetJournalParentTab1", "PetJournalParentTab2" }) do
    assert(retail(a, name), name .. " kept stock tab art")
    assert(a.G[name .. "MiddleDisabled"]:GetTexture():find("uiframetabs", 1, true), name .. " selected art stock")
  end
  local p, rel, rp, x = a.G.PetJournalParentTab2:GetPoint(1)
  assert(a.G.PetJournalParentTab2:GetNumPoints() == 1 and p == "TOPLEFT" and rel == a.G.PetJournalParentTab1
    and rp == "TOPRIGHT" and x == 1, "tabs not chained retail-style")
end

-- Our glow pieces: the tab's own HIGHLIGHT-layer textures cut from the retail sheet.
local function glow(t)
  local out = {}
  for _, r in ipairs({ t:GetRegions() }) do
    if r.GetDrawLayer and r:GetDrawLayer() == "HIGHLIGHT" and tostring(r:GetTexture()):find("uiframetabs", 1, true) then
      out[#out + 1] = r
    end
  end
  return out
end

function T.hover_lights_the_tab_shape_not_the_stock_rectangle(load)
  local a = boot(load)
  openJournal(a)
  local t = a.G.PetJournalParentTab1
  local function check(alpha, why)
    local pieces = glow(t)
    assert(#pieces == 3, "expected 3 glow pieces, got " .. #pieces)
    for _, r in ipairs(pieces) do assert(r:IsShown() and r:GetAlpha() == alpha, why) end
  end
  assert(t:GetHighlightTexture():GetAlpha() == 0, "stock tab highlight kept")
  a.G.PanelTemplates_DeselectTab(t)
  check(0.4, "tab shape not lit on hover")
  a.G.PanelTemplates_SelectTab(t)
  check(0, "selected tab still lights on hover")
  a.G.PanelTemplates_DeselectTab(t)
  check(0.4, "deselected tab lost its glow")
  a.ns.UF:Set("collections", "options.tabs", false, "look")
  assert(t:GetHighlightTexture():GetAlpha() == 1, "stock highlight not restored")
  for _, r in ipairs(glow(t)) do assert(not r:IsShown(), "retail glow left on a stock tab") end
  a.ns.UF:Set("collections", "options.tabs", true, "look")
  assert(t:GetHighlightTexture():GetAlpha() == 0, "stock highlight back after re-skinning")
  check(0.4, "retail glow not back")
end

function T.tab_resize_keeps_retail_width(load)
  local a = boot(load)
  openJournal(a)
  local t = a.G.PetJournalParentTab1
  a.G.PanelTemplates_TabResize(t, 0, nil, 36, 88)
  assert(t:GetWidth() >= 62, "Blizzard's resize left the tab narrower than its caps")
end

function T.journal_loaded_before_login(load)
  local a = boot(load, { loaded = { Blizzard_PetJournal = true }, after = function(a) journal(a) end })
  assert(retail(a, "PetJournalParentTab1"), "journal loaded before login not styled")
end

function T.tabs_off_restores_stock(load)
  local a = boot(load)
  openJournal(a)
  a.ns.UF:Set("collections", "options.tabs", false, "look")
  local left = a.G.PetJournalParentTab1Left
  assert(left:GetTexture() == INACTIVE and left:GetWidth() == 20, "stock tab art not restored")
  local p, rel, rp, x = a.G.PetJournalParentTab2:GetPoint(1)
  assert(p == "LEFT" and rp == "RIGHT" and x == -16, "stock tab chain not restored")
  a.ns.UF:Set("collections", "options.tabs", true, "look")
  assert(retail(a, "PetJournalParentTab1"), "retail art not back")
end

-- The server adds WMCollectionsTab3-5 (Toy Box, Heirlooms, Appearances) after the journal loads,
-- chained the stock way, LEFT to the previous tab's RIGHT at -16 (in-game probe 2026-12-22).
local function serverTabs(a)
  local prev = a.G.PetJournalParentTab2
  for i = 3, 5 do
    local t = tab(a, "WMCollectionsTab" .. i, a.G.PetJournalParent)
    t:SetPoint("LEFT", prev, "RIGHT", -16, 0)
    prev = t
  end
end

function T.server_tabs_join_the_retail_strip(load)
  local a = boot(load)
  openJournal(a)
  serverTabs(a)
  a.G.PetJournalParent:Show()
  a.G.PetJournalParent:GetScript("OnShow")(a.G.PetJournalParent)
  for i = 3, 5 do
    local name = "WMCollectionsTab" .. i
    assert(retail(a, name), name .. " kept stock tab art")
    local p, rel, rp, x = a.G[name]:GetPoint(1)
    local prev = i == 3 and a.G.PetJournalParentTab2 or a.G["WMCollectionsTab" .. (i - 1)]
    assert(a.G[name]:GetNumPoints() == 1 and p == "TOPLEFT" and rel == prev and rp == "TOPRIGHT" and x == 1,
      name .. " not chained retail-style")
  end
  -- numTabs stays 2: PanelTemplates_UpdateTabs never deselects them, so the template's selected art stays up.
  local mid, sel = a.G.WMCollectionsTab4Middle, a.G.WMCollectionsTab4MiddleDisabled
  assert(mid:IsShown() and not sel:IsShown(), "unselected server tab drawn as selected")
  a.G.PanelTemplates_SelectTab(a.G.WMCollectionsTab5)
  a.G.PetJournalParent:GetScript("OnShow")(a.G.PetJournalParent)
  assert(a.G.WMCollectionsTab5MiddleDisabled:IsShown(), "a server tab the server selected lost its look")
  a.ns.UF:Set("collections", "options.tabs", false, "look")
  assert(not retail(a, "WMCollectionsTab4"), "server tab art not restored")
  local p, rel, rp, x = a.G.WMCollectionsTab4:GetPoint(1)
  assert(p == "LEFT" and rel == a.G.WMCollectionsTab3 and rp == "RIGHT" and x == -16, "server tab chain not restored")
end

function T.elvui_leaves_journal_alone(load)
  local a = boot(load, { loaded = { ElvUI = true } })
  openJournal(a)
  assert(not retail(a, "PetJournalParentTab1"), "tabs styled with ElvUI loaded")
end

return T
