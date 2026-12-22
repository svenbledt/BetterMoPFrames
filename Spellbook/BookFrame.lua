-- Ported from DragonUI (NeticSoul, MIT): modules/spellbook/book_frame.lua, book_layout.lua (window, paper, scale).
-- The secure root is scaled as a whole, so cards and secure slots share one unit (DragonUI keeps chrome at 1).
local _, ns = ...
local Book = ns.SpellbookBook
local SpellbookUI = ns.SpellbookUI

Book.INK = SpellbookUI.INK
Book.SCREEN_MARGIN = 16

-- Overlapping pieces get their own frame level, as DragonUI does for its client.
Book.LEVEL = { paper = 1, corner = 2, header = 2, content = 3, cardSweep = 4, cardRing = 5, cardGlow = 7, slot = 8,
  catcher = 10, chrome = 11, title = 12, buttons = 13 }

function Book.Level(name)
  return Book.root:GetFrameLevel() + Book.LEVEL[name]
end

function Book.Sheet(parent, layer, atlas)
  local tex = parent:CreateTexture(nil, layer)
  SpellbookUI.SetAtlas(tex, atlas)
  return tex
end

local art = {}

local function buildPaper(root)
  local paper = CreateFrame("Frame", nil, root)
  paper:SetAllPoints(root)
  paper:SetFrameLevel(Book.Level("paper"))
  art.left = Book.Sheet(paper, "BACKGROUND", "spellbook-background-evergreen-left")
  art.left:SetPoint("TOPLEFT", root, "TOPLEFT", 2, -82)
  art.left:SetPoint("BOTTOMRIGHT", root, "BOTTOM", -1, 2)
  art.right = Book.Sheet(paper, "BACKGROUND", "spellbook-background-evergreen-right")
  art.ribbon = Book.Sheet(paper, "BORDER", "spellbook-background-evergreen-ribbon")
  art.ribbon:SetWidth(102)
  art.ribbon:SetPoint("TOP", root, "TOP", 0, -82)
  art.ribbon:SetPoint("BOTTOM", root, "BOTTOM", 0, 2)
  -- The wide strip is two halves: past texel column 1024 the client draws nothing.
  art.wood = Book.Sheet(paper, "ARTWORK", "spellbook-header-left-half")
  art.wood:SetHeight(58)
  art.woodRight = Book.Sheet(paper, "ARTWORK", "spellbook-header-right-half")
  art.woodRight:SetHeight(58)
  art.woodRight:SetPoint("TOPLEFT", root, "TOP", 0, -26)
  art.woodRight:SetPoint("TOPRIGHT", root, "TOPRIGHT", -8, -26)
  local fold = CreateFrame("Frame", nil, root)
  fold:SetAllPoints(root)
  fold:SetFrameLevel(Book.Level("corner"))
  Book.corner = Book.Sheet(fold, "ARTWORK", "spellbook-corner-flipbook-evergreen")
  Book.corner:SetSize(150, 155)
  Book.corner:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -15, 6)
end

-- Retail metal frame from ns.Chrome; the portrait stays Blizzard's spellbook icon (docs/2026-12-22-spellbook.md).
local function buildChrome(root)
  local chrome = CreateFrame("Frame", nil, root)
  chrome:SetAllPoints(root)
  chrome:SetFrameLevel(Book.Level("chrome"))
  ns.Chrome.ApplyLayout(chrome, "PortraitFrameTemplate")
  local portrait = chrome:CreateTexture(nil, "ARTWORK")
  portrait:SetSize(56, 56)
  portrait:SetPoint("TOPLEFT", root, "TOPLEFT", -2, 4)
  SetPortraitToTexture(portrait, "Interface\\Spellbook\\Spellbook-Icon")
  local band = CreateFrame("Frame", nil, root)
  band:SetAllPoints(root)
  band:SetFrameLevel(Book.Level("title"))
  local title = band:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOPLEFT", root, "TOPLEFT", 58, -6)
  title:SetPoint("TOPRIGHT", root, "TOPRIGHT", -24, -6)
  title:SetJustifyH("CENTER")
  title:SetText(SPELLBOOK)
end

function Book.LayoutMode()
  local wide, root = Book.Wide(), Book.root
  SpellbookUI.Show(art.left, wide)
  SpellbookUI.Show(art.ribbon, wide)
  SpellbookUI.Show(art.woodRight, wide)
  art.right:ClearAllPoints()
  if wide then
    art.right:SetPoint("TOPLEFT", root, "TOP", 1, -82)
    art.right:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -2, 2)
  else
    art.right:SetPoint("TOPLEFT", root, "TOPLEFT", 2, -82)
    art.right:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", 0, 2)
  end
  art.wood:ClearAllPoints()
  art.wood:SetPoint("TOPLEFT", root, "TOPLEFT", 8, -26)
  art.wood:SetPoint("TOPRIGHT", root, wide and "TOP" or "TOPRIGHT", wide and 0 or -8, -26)
end

-- Two pages that overflow the screen drop to one at the chosen scale; only then does the book shrink.
function Book.FitWindow(wantWide, scale, screenW, screenH)
  local roomW, roomH = screenW - 2 * Book.SCREEN_MARGIN, screenH - 2 * Book.SCREEN_MARGIN
  local wide = wantWide
  if wide and (Book.WIDE_W * scale > roomW or Book.HEIGHT * scale > roomH) then wide = false end
  local width = wide and Book.WIDE_W or Book.NARROW_W
  return wide, math.min(scale, roomW / width, roomH / Book.HEIGHT)
end

-- Out of combat only: the root is protected. Its place is kept for the session, in UIParent units.
function Book.ApplyScale()
  local root = Book.root
  if not root or Book.Locked() then return end
  local wanted = math.min(1.2, math.max(0.5, tonumber(Book.Option("bookScale")) or 0.8))
  local wide, scale = not Book.Option("onePage"), wanted
  local screenW, screenH = UIParent:GetWidth(), UIParent:GetHeight()
  if screenW > 0 and screenH > 0 then wide, scale = Book.FitWindow(wide, wanted, screenW, screenH) end
  if wide ~= Book.shownWide then
    Book.shownWide = wide
    Book.MarkAllDirty()
  end
  root:SetSize(wide and Book.WIDE_W or Book.NARROW_W, Book.HEIGHT)
  root:SetScale(scale)
  Book.LayoutMode()
  root:ClearAllPoints()
  local spot = Book.position
  if spot then
    root:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", spot[1] / scale, spot[2] / scale)
  else
    root:SetPoint("CENTER", UIParent, "CENTER", 0, 20 / scale)
  end
end

local function rememberPlace()
  local root = Book.root
  local left, top, scale = root:GetLeft(), root:GetTop(), root:GetScale()
  if left and top then Book.position = { left * scale, top * scale } end
end

function Book.StopDrag()
  Book.dragging = false
  Book.root:StopMovingOrSizing()
  -- A named movable frame would otherwise land in layout-local.txt; the position is session-only.
  Book.root:SetUserPlaced(false)
  rememberPlace()
end

local function dragStart(root)
  if Book.RefuseInCombat() then return end
  Book.dragging = true
  root:StartMoving()
end

local function dragStop()
  if Book.dragging then Book.StopDrag() end
end

function Book.BuildWindow()
  local root = CreateFrame("Frame", "BetterMoPFramesSpellbook", UIParent,
    "SecureHandlerShowHideTemplate,SecureHandlerMouseWheelTemplate")
  Book.root = root
  root:Hide()
  root:SetSize(Book.WIDE_W, Book.HEIGHT)
  root:SetFrameStrata("HIGH")
  -- Toplevel: the client raises it on click by itself, combat included.
  root:SetToplevel(true)
  root:EnableMouse(true)
  root:SetMovable(true)
  root:SetClampedToScreen(true)
  root:RegisterForDrag("LeftButton")
  root:SetScript("OnDragStart", dragStart)
  root:SetScript("OnDragStop", dragStop)
  root:EnableMouseWheel(true)
  root:SetAttribute("cat", Book.CLASS)
  root:SetAttribute("cat-book", Book.CLASS)
  local fill = root:CreateTexture(nil, "BACKGROUND")
  fill:SetTexture(0.03, 0.04, 0.03, 1)
  fill:SetPoint("TOPLEFT", root, "TOPLEFT", 2, -21)
  fill:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -2, 2)
  buildPaper(root)
  buildChrome(root)
  Book.shownWide = not Book.Option("onePage")
  Book.LayoutMode()
end
