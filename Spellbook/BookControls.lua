-- Ported from DragonUI (NeticSoul, MIT): modules/spellbook/book_controls.lua (tabs, search, pager, page corner).
-- Tab faces draw; the secure catchers over them (BookSecure.lua) take the clicks, so tabs work in combat.
local _, ns = ...
local Book = ns.SpellbookBook
local SpellbookUI = ns.SpellbookUI

local TAB_LEFT, TAB_BOTTOM, TAB_MIN, TAB_PAD = 70, -83, 64, 32
local SEARCH_W = 220
local CORNER_SPEED = 32
-- Left to right on screen; the category ids behind them (and the secure data) keep their numbers.
Book.TAB_ORDER = { Book.GENERAL, Book.CLASS, Book.PET }
local TAB_BINDINGS = { [Book.CLASS] = "TOGGLESPELLBOOK", [Book.GENERAL] = "TOGGLESPELLBOOK",
  [Book.PET] = "TOGGLEPETBOOK" }

local faces = {}
Book.faces = faces
local drawn = {}
local pager, pageText, emptyText
local cornerAt = 1

-- Redraw from the secure state ------------------------------------------------------------------------------------

function Book.Sync(withSound)
  if not Book.IsOpen() then return end
  local root = Book.root
  local cat = root:GetAttribute("cat")
  local page = root:GetAttribute("page-" .. cat) or 1
  if withSound and drawn.cat then
    if cat ~= drawn.cat then
      PlaySound("igCharacterInfoTab")
    elseif page ~= drawn.page then
      PlaySound("igAbiliityPageTurn")
    end
  end
  drawn.cat, drawn.page = cat, page
  Book.DrawSpread(cat, page)
  local model = Book.models[cat]
  pageText:SetFormattedText(PAGE_NUMBER, page)
  local empty = model and model.total == 0 and Book.query ~= nil
  emptyText:SetText(empty and "No spells match your search" or "")
  Book.PaintTabs(cat)
  Book.RefreshHover()
  Book.Animate("corner", Book.CornerStep)
end

-- CallMethod targets: controls redraw with sounds, plain-code layout passes redraw silently.
Book.SyncLoud = function() Book.Sync(true) end
Book.SyncQuiet = function() Book.Sync(false) end

-- Page corner: the 4 x 2 flipbook of spellbook-corner-flipbook-evergreen ------------------------------------------

local function showCorner(frame)
  local atlas = SpellbookUI.ATLAS["spellbook-corner-flipbook-evergreen"]
  local width, height = (atlas[5] - atlas[4]) / 4, (atlas[7] - atlas[6]) / 2
  local column, row = (frame - 1) % 4, math.floor((frame - 1) / 4)
  Book.corner:SetTexCoord(atlas[4] + column * width, atlas[4] + (column + 1) * width,
    atlas[6] + row * height, atlas[6] + (row + 1) * height)
end

-- Disabled arrows send no OnLeave, so while tracking the step itself asks where the pointer is.
function Book.CornerStep(elapsed)
  local over = pager:IsMouseOver()
  local goal = over and 8 or 1
  if cornerAt < goal then
    cornerAt = math.min(goal, cornerAt + elapsed * CORNER_SPEED)
  elseif cornerAt > goal then
    cornerAt = math.max(goal, cornerAt - elapsed * CORNER_SPEED)
  end
  showCorner(math.floor(cornerAt + 0.5))
  return over or cornerAt > 1
end

function Book.PagerEnter()
  Book.Animate("corner", Book.CornerStep)
end

function Book.ForgetDrawn()
  drawn.cat, drawn.page = nil, nil
  cornerAt = 1
  showCorner(1)
end

-- Tabs: retail tab cells from Spellbook.lua, turned over because they hang from the wood strip --------------------

local SETS = { { "Left", "Right", "Middle" }, { "LeftDisabled", "RightDisabled", "MiddleDisabled" } }

local function tabFace(parent)
  local face = CreateFrame("Frame", nil, parent)
  face:SetHeight(32)
  face.sets = {}
  for index, keys in ipairs(SETS) do
    local set = {}
    for i, key in ipairs(keys) do
      local spec = SpellbookUI.TAB_ART[key]
      local tex = face:CreateTexture(nil, "BACKGROUND")
      tex:SetTexture(SpellbookUI.TAB_FILE)
      tex:SetTexCoord(spec[3], spec[4], spec[6], spec[5])
      tex:SetSize(spec[1], spec[2])
      set[i] = tex
    end
    set[1]:SetPoint("BOTTOMLEFT", face, "BOTTOMLEFT", SpellbookUI.TAB_ART[keys[1]][8], 0)
    set[2]:SetPoint("BOTTOMRIGHT", face, "BOTTOMRIGHT", SpellbookUI.TAB_ART[keys[2]][8], 0)
    set[3]:SetPoint("BOTTOMLEFT", set[1], "BOTTOMRIGHT", 0, 0)
    set[3]:SetPoint("BOTTOMRIGHT", set[2], "BOTTOMLEFT", 0, 0)
    face.sets[index] = set
  end
  face.text = face:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  face.text:SetPoint("CENTER", face, "CENTER", 0, -3)
  return face
end

local function paintFace(face, selected, lit)
  for index, set in ipairs(face.sets) do
    local on = (index == 2) == selected
    for _, tex in ipairs(set) do SpellbookUI.Show(tex, on) end
  end
  if selected or lit then face.text:SetTextColor(1, 1, 1) else face.text:SetTextColor(1, 0.82, 0) end
end

local function sizeFace(face, label)
  face.text:SetText(label)
  face:SetWidth(math.max(TAB_MIN, face.text:GetStringWidth() + TAB_PAD))
end

-- Out of combat only: the catchers and the professions tab are protected.
function Book.LayoutTabs()
  local root = Book.root
  local x = TAB_LEFT
  local order = {}
  for _, cat in ipairs(Book.TAB_ORDER) do order[#order + 1] = cat end
  order[#order + 1] = "professions"
  for _, key in ipairs(order) do
    local face, catcher = faces[key], Book.catchers[key]
    local label = key == "professions" and TRADE_SKILLS or Book.labels[key]
    SpellbookUI.Show(face, label ~= nil)
    if label then
      sizeFace(face, label)
      face:ClearAllPoints()
      face:SetPoint("BOTTOMLEFT", root, "TOPLEFT", x, TAB_BOTTOM)
    end
    if not Book.Locked() then
      SpellbookUI.Show(catcher, label ~= nil)
      catcher:ClearAllPoints()
      catcher:SetPoint("BOTTOMLEFT", root, "TOPLEFT", x, TAB_BOTTOM)
      catcher:SetSize(face:GetWidth(), face:GetHeight())
    end
    if label then x = x + face:GetWidth() + 1 end
  end
end

function Book.PaintTabs(cat)
  for key, face in pairs(faces) do paintFace(face, key == cat, false) end
end

function Book.TabEnter(catcher)
  local key = catcher.bookKey
  local face = faces[key]
  paintFace(face, key == Book.root:GetAttribute("cat"), true)
  local label = key == "professions" and TRADE_SKILLS or Book.labels[key]
  if not label then return end
  GameTooltip:SetOwner(catcher, "ANCHOR_RIGHT")
  local binding = TAB_BINDINGS[key] or "TOGGLEPROFESSIONBOOK"
  GameTooltip:SetText(MicroButtonTooltipText(label, binding), 1, 1, 1)
  GameTooltip:Show()
end

function Book.TabLeave(catcher)
  local key = catcher.bookKey
  paintFace(faces[key], key == Book.root:GetAttribute("cat"), false)
  if GameTooltip:IsOwned(catcher) then GameTooltip:Hide() end
end

-- Search box -----------------------------------------------------------------------------------------------------

function Book.RestartFromFirstPage()
  Book.backToFirstPage = true
  Book.MarkAllDirty()
end

local function buildSearch(deck)
  local finder = CreateFrame("EditBox", nil, deck)
  finder:SetSize(SEARCH_W, 22)
  finder:SetPoint("RIGHT", Book.root, "TOPRIGHT", -35, -55)
  finder:SetAutoFocus(false)
  finder:EnableMouse(true)
  finder:SetFontObject(ChatFontNormal)
  finder:SetTextInsets(18, 20, 0, 0)
  -- Swallows the wheel so scrolling over the search box never turns the page underneath.
  finder:EnableMouseWheel(true)
  finder:SetScript("OnMouseWheel", function() end)
  local border = "Interface\\Common\\Common-Input-Border"
  local capLeft = finder:CreateTexture(nil, "BACKGROUND")
  capLeft:SetTexture(border)
  capLeft:SetTexCoord(0, 0.0625, 0, 0.625)
  capLeft:SetSize(8, 20)
  capLeft:SetPoint("LEFT", finder, "LEFT", -5, 0)
  local capRight = finder:CreateTexture(nil, "BACKGROUND")
  capRight:SetTexture(border)
  capRight:SetTexCoord(0.9375, 1, 0, 0.625)
  capRight:SetSize(8, 20)
  capRight:SetPoint("RIGHT", finder, "RIGHT", 0, 0)
  local span = finder:CreateTexture(nil, "BACKGROUND")
  span:SetTexture(border)
  span:SetTexCoord(0.0625, 0.9375, 0, 0.625)
  span:SetHeight(20)
  span:SetPoint("TOPLEFT", capLeft, "TOPRIGHT", 0, 0)
  span:SetPoint("BOTTOMRIGHT", capRight, "BOTTOMLEFT", 0, 0)
  local glass = finder:CreateTexture(nil, "OVERLAY")
  glass:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
  glass:SetSize(14, 14)
  glass:SetPoint("LEFT", finder, "LEFT", 2, -1.5)
  local hint = finder:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  hint:SetPoint("LEFT", finder, "LEFT", 20, 0)
  hint:SetText(SEARCH)
  local clear = CreateFrame("Button", nil, finder)
  clear:SetSize(16, 16)
  clear:SetPoint("RIGHT", finder, "RIGHT", -3, 0)
  clear:Hide()
  local cross = clear:CreateTexture(nil, "ARTWORK")
  cross:SetTexture("Interface\\FriendsFrame\\ClearBroadcastIcon")
  cross:SetAllPoints(clear)
  cross:SetAlpha(0.6)
  clear:SetScript("OnEnter", function() cross:SetAlpha(1) end)
  clear:SetScript("OnLeave", function() cross:SetAlpha(0.6) end)
  clear:SetScript("OnClick", function()
    if Book.RefuseInCombat() then return end
    finder:SetText("")
    finder:ClearFocus()
  end)
  local function syncHints()
    local text = finder:GetText() or ""
    SpellbookUI.Show(clear, text ~= "")
    SpellbookUI.Show(hint, text == "" and not finder.focused)
  end
  -- A new search rebuilds the secure pages, which waits for the end of combat.
  finder:SetScript("OnEditFocusGained", function()
    if Book.RefuseInCombat() then return finder:ClearFocus() end
    finder.focused = true
    syncHints()
  end)
  finder:SetScript("OnEditFocusLost", function()
    finder.focused = false
    syncHints()
  end)
  -- The first Esc only empties the box and drops focus; the next one reaches the window.
  finder:SetScript("OnEscapePressed", function()
    if (finder:GetText() or "") ~= "" then finder:SetText("") end
    finder:ClearFocus()
  end)
  finder:SetScript("OnEnterPressed", function() finder:ClearFocus() end)
  finder:SetScript("OnTextChanged", function(self)
    syncHints()
    local query = Book.NormalizeQuery(self:GetText())
    if query == Book.query or Book.Locked() then return end
    Book.query = query
    Book.RestartFromFirstPage()
  end)
  Book.search = finder
end

-- Pager and empty line -------------------------------------------------------------------------------------------

local function buildPager(deck)
  pager = CreateFrame("Frame", nil, deck)
  pager:SetSize(146, 32)
  pager:EnableMouse(true)
  pager:SetScript("OnEnter", Book.PagerEnter)
  pager:SetPoint("BOTTOMRIGHT", Book.root, "BOTTOMRIGHT", -75, 40)
  pageText = pager:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  -- Ends just left of the back arrow, so longer translations grow leftwards.
  pageText:SetPoint("RIGHT", pager, "RIGHT", -76, 0)
  pageText:SetJustifyH("RIGHT")
  pageText:SetTextColor(0, 0, 0)
  pageText:SetShadowOffset(0, 0)
end

function Book.BuildControls()
  local root = Book.root
  local deck = CreateFrame("Frame", nil, root)
  deck:SetAllPoints(root)
  deck:SetFrameLevel(Book.Level("content"))
  for _, key in ipairs({ Book.GENERAL, Book.CLASS, Book.PET, "professions" }) do
    faces[key] = tabFace(deck)
    faces[key]:Hide()
  end
  buildSearch(deck)
  buildPager(deck)
  local grid = Book.GRID
  emptyText = Book.InkLabel(deck, "ARTWORK", "GameFontHighlightLarge", 16)
  emptyText:SetJustifyH("CENTER")
  emptyText:SetPoint("CENTER", root, "TOPLEFT", Book.PageLeft(1) + grid.viewW / 2, grid.viewTop - grid.viewH / 2)
  showCorner(1)
end
