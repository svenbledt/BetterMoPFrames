-- Ported from DragonUI (NeticSoul, MIT): modules/spellbook/book_secure.lua, book_access.lua, book_core.lua.
-- Restricted snippets open, page, switch tabs, cast and drag in combat; attributes are written only out of combat.
local _, ns = ...
local Book = ns.SpellbookBook
local SpellbookUI = ns.SpellbookUI

-- Snippets: restricted code rejects any body naming the closure keyword; @PET@/@SLOTS@ are filled.
local LAYOUT = [[
local cat = root:GetAttribute("cat")
local pages = root:GetAttribute("pages-" .. cat) or 1
local page = root:GetAttribute("page-" .. cat) or 1
if page > pages then page = pages end
if page < 1 then page = 1 end
root:SetAttribute("page-" .. cat, page)
for slot = 1, @SLOTS@ do
  local seat = root:GetFrameRef("slot" .. slot)
  local key = cat .. "-" .. page .. "-" .. slot
  local x = root:GetAttribute("x-" .. key)
  if x then
    seat:ClearAllPoints()
    seat:SetPoint("TOPLEFT", root, "TOPLEFT", x, root:GetAttribute("y-" .. key))
    seat:Show()
  else
    seat:Hide()
  end
end
local back, forward = root:GetFrameRef("back"), root:GetFrameRef("forward")
if page > 1 then back:Enable() else back:Disable() end
if page < pages then forward:Enable() else forward:Disable() end
]]

local TOGGLE = [[
local root = self:GetFrameRef("root")
local cat = root:GetAttribute("cat")
if wantPet then
  if not root:GetAttribute("has-@PET@") then return end
  if root:IsShown() and cat == @PET@ then
    root:Hide()
    return
  end
  cat = @PET@
else
  if root:IsShown() and cat ~= @PET@ then
    root:Hide()
    return
  end
  cat = root:GetAttribute("cat-book")
end
root:SetAttribute("cat", cat)
]] .. LAYOUT .. [[
if root:IsShown() then
  control:CallMethod("BMFSync")
else
  root:Show()
end
]]

local STEP = [[
local root = self:GetFrameRef("root")
local cat = root:GetAttribute("cat")
local page = (root:GetAttribute("page-" .. cat) or 1) + self:GetAttribute("step")
if page < 1 or page > (root:GetAttribute("pages-" .. cat) or 1) then return end
root:SetAttribute("page-" .. cat, page)
]] .. LAYOUT .. [[
control:CallMethod("BMFSync")
]]

local WHEEL = [[
local root = self
local cat = root:GetAttribute("cat")
local page = root:GetAttribute("page-" .. cat) or 1
if delta > 0 then page = page - 1 else page = page + 1 end
if page < 1 or page > (root:GetAttribute("pages-" .. cat) or 1) then return end
root:SetAttribute("page-" .. cat, page)
]] .. LAYOUT .. [[
control:CallMethod("BMFSync")
]]

local TAB = [[
local root = self:GetFrameRef("root")
local cat = self:GetID()
if root:GetAttribute("cat") == cat then return end
root:SetAttribute("cat", cat)
if cat ~= @PET@ then root:SetAttribute("cat-book", cat) end
]] .. LAYOUT .. [[
control:CallMethod("BMFSync")
]]

-- Resolved at click time from what the current page holds, like an action button's action.
local PRE_CLICK = [[
local cat = owner:GetAttribute("cat")
local key = cat .. "-" .. (owner:GetAttribute("page-" .. cat) or 1) .. "-" .. self:GetID()
local cast = owner:GetAttribute("c-" .. key)
if not cast then return false end
local kind = owner:GetAttribute("t-" .. key) or "spell"
local auto = owner:GetAttribute("a-" .. key)
self:SetAttribute("type1", kind)
self:SetAttribute("self-type*", kind)
self:SetAttribute("spell", cast)
self:SetAttribute("macrotext", auto)
if cat ~= @PET@ then
  self:SetAttribute("type2", kind)
elseif auto then
  self:SetAttribute("type2", "macro")
else
  self:SetAttribute("type2", nil)
end
]]

-- 18414's PickupAny turns "spell" into PickupSpell(id); out of combat Blizzard's own PickupSpellBookItem runs.
local DRAG = [[
if not PlayerInCombat() then return end
local root = self:GetFrameRef("root")
local cat = root:GetAttribute("cat")
local id = root:GetAttribute("d-" .. cat .. "-" .. (root:GetAttribute("page-" .. cat) or 1) .. "-" .. self:GetID())
if id then return "spell", id end
]]

local ESCAPE_ON = [[
for position = 1, select("#", GetBindingKey("TOGGLEGAMEMENU")) do
  local key = select(position, GetBindingKey("TOGGLEGAMEMENU"))
  self:SetBindingClick(true, key, "BetterMoPFramesSpellbookClose")
end
]]

-- Not re-shown here: the micro buttons may have moved; out-of-combat placement brings it back.
local VEHICLE = [[
if newstate == "hide" then self:Hide() end
]]
local NO_MICRO = "[vehicleui][petbattle] hide; show"

local function fill(body)
  return (body:gsub("@PET@", Book.PET):gsub("@SLOTS@", Book.SLOTS))
end

local KEYS = fill('local wantPet = button == "RightButton"\n' .. TOGGLE)
local MICRO = fill("local wantPet = false\n" .. TOGGLE)
local APPLY_NOW = fill("local root = self\n" .. LAYOUT .. 'control:CallMethod("BMFQuietSync")')
local OPEN = fill("local root = self\n" .. LAYOUT
  .. 'if root:IsShown() then control:CallMethod("BMFQuietSync") else root:Show() end')

-- Publishing the models ------------------------------------------------------------------------------------------

local published = {}

-- Only castable slots get a position, so a hidden secure slot leaves the card to the mouse (tooltips).
function Book.Publish(cat)
  local root = Book.root
  local wanted = {}
  local model = Book.models[cat]
  if model then
    wanted["has-" .. cat] = true
    wanted["pages-" .. cat] = #model.spreads
    for page, spread in ipairs(model.spreads) do
      for slot, cell in ipairs(spread.cards) do
        local entry = cell.entry
        if entry.cast then
          local key = cat .. "-" .. page .. "-" .. slot
          wanted["c-" .. key] = entry.cast
          wanted["t-" .. key] = entry.action
          wanted["a-" .. key] = entry.autocast
          wanted["d-" .. key] = entry.drag
          wanted["x-" .. key] = cell.x
          wanted["y-" .. key] = cell.y - Book.GRID.iconDrop
        end
      end
    end
  end
  local previous = published[cat] or {}
  for name in pairs(previous) do
    if wanted[name] == nil then root:SetAttribute(name, nil) end
  end
  for name, value in pairs(wanted) do
    if previous[name] ~= value then root:SetAttribute(name, value) end
  end
  published[cat] = wanted
end

function Book.ApplySecure()
  SecureHandlerExecute(Book.root, APPLY_NOW)
end

-- Out of combat only; one pass yields both what is drawn and what the secure slots cast.
function Book.Rebuild()
  local root = Book.root
  if not root or Book.Locked() then return end
  local filters = Book.Filters()
  for cat = 1, Book.CATEGORIES do
    if Book.dirty[cat] then
      local exists = Book.CategoryExists(cat)
      Book.models[cat] = exists and Book.BuildModel(cat, filters) or nil
      Book.labels[cat] = exists and Book.CategoryLabel(cat) or nil
      Book.Publish(cat)
      Book.dirty[cat] = nil
    end
  end
  for cat, model in pairs(Book.models) do
    root:SetAttribute("page-" .. cat, Book.ClampPage(root:GetAttribute("page-" .. cat), #model.spreads))
  end
  if Book.backToFirstPage then
    Book.backToFirstPage = nil
    root:SetAttribute("page-" .. root:GetAttribute("cat"), 1)
  end
  if not Book.models[root:GetAttribute("cat")] then root:SetAttribute("cat", Book.CLASS) end
  if not Book.models[root:GetAttribute("cat-book")] then root:SetAttribute("cat-book", Book.CLASS) end
  Book.ForgetBars()
  Book.LayoutTabs()
  Book.ApplySecure()
end

-- Coalesced work: bursts of events collapse into one pass on the next frame ------------------------------------

local jobs = {}

local function flush(self)
  self:Hide()
  local batch = jobs
  jobs = {}
  if batch.reclaim then Book.ReclaimBlizzardBook() end
  if batch.rebuild and next(Book.dirty) and not Book.Locked() then
    Book.Rebuild()
  elseif Book.IsOpen() then
    Book.RefreshVisible(batch)
  end
end

function Book.Queue(job)
  if not Book.ticker or (job ~= "rebuild" and job ~= "reclaim" and not Book.IsOpen()) then return end
  jobs[job] = true
  Book.ticker:Show()
end

function Book.MarkAllDirty()
  for cat = 1, Book.CATEGORIES do Book.dirty[cat] = true end
  Book.Queue("rebuild")
end

-- Open and close (out of combat; in combat the keys, catcher and close button do it securely) -------------------

function Book.OpenBook(pet)
  if Book.Locked() or not Book.root then return end
  if next(Book.dirty) then Book.Rebuild() end
  local root = Book.root
  local cat = root:GetAttribute("cat-book")
  if pet and root:GetAttribute("has-" .. Book.PET) then cat = Book.PET end
  root:SetAttribute("cat", cat)
  SecureHandlerExecute(root, OPEN)
end

function Book.CloseBook()
  if Book.IsOpen() and not Book.Locked() then SecureHandlerExecute(Book.root, "self:Hide()") end
end

-- Blizzard's own book: its spell and pet pages swap for this one; professions and the rest stay Blizzard's.
-- Hiding it inside its own ShowUIPanel would re-enter the panel manager, so the swap waits a frame.
function Book.ReclaimBlizzardBook()
  if not Book.reclaim then return end
  if Book.Locked() then return end
  Book.reclaim = nil
  if not (Book.Enabled() and SpellBookFrame:IsShown()) then return end
  local kind = SpellBookFrame.bookType
  if kind ~= BOOKTYPE_SPELL and kind ~= BOOKTYPE_PET then return end
  HideUIPanel(SpellBookFrame)
  Book.OpenBook(kind == BOOKTYPE_PET)
end

local function blizzardBookShown()
  if not Book.Enabled() then return end
  Book.reclaim = true
  Book.Queue("reclaim")
end

-- Secure pieces --------------------------------------------------------------------------------------------------

local function linked(frame, snippet)
  SecureHandlerSetFrameRef(frame, "root", Book.root)
  frame:SetAttribute("_onclick", snippet)
  frame.BMFSync = Book.SyncLoud
end

-- Chat-link and pickup clicks resolve to no action; PostClick handles them in plain code.
local function armCaster(seat)
  seat:SetAttribute("modifiers", "CHATLINK:link,PICKUPACTION:pick,SELFCAST:self")
  seat:SetAttribute("checkselfcast", true)
  seat:SetAttribute("type1", "spell")
  seat:SetAttribute("self-type*", "spell")
  seat:SetAttribute("flyoutDirection", "RIGHT")
end

local function buildSlot(root, slot)
  local seat = CreateFrame("Button", nil, root, "SecureActionButtonTemplate,SecureHandlerDragTemplate")
  seat:Hide()
  seat:SetID(slot)
  seat:SetSize(Book.GRID.iconButton, Book.GRID.iconButton)
  seat:SetFrameLevel(Book.Level("slot"))
  seat:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  seat:RegisterForDrag("LeftButton")
  armCaster(seat)
  seat:SetScript("OnEnter", Book.SlotEnter)
  seat:SetScript("OnLeave", Book.SlotLeave)
  seat:SetScript("OnMouseDown", Book.SlotPress)
  seat:SetScript("OnMouseUp", Book.SlotRelease)
  seat:SetScript("PostClick", Book.SlotPostClick)
  seat:HookScript("OnDragStart", Book.SlotDragged)
  SecureHandlerSetFrameRef(seat, "root", root)
  seat:SetAttribute("_ondragstart", DRAG)
  SecureHandlerWrapScript(seat, "OnClick", root, fill(PRE_CLICK))
  SecureHandlerSetFrameRef(root, "slot" .. slot, seat)
end

local function buildClose(root)
  local close = CreateFrame("Button", "BetterMoPFramesSpellbookClose", root, "SecureHandlerClickTemplate")
  close:SetFrameLevel(Book.Level("buttons"))
  close:RegisterForClicks("AnyUp")
  close:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
  close:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
  close:SetDisabledTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Disabled")
  close:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")
  ns.Chrome.SkinCloseButton(close, root, 1, 0)
  SecureHandlerSetFrameRef(close, "root", root)
  close:SetAttribute("_onclick", [[self:GetFrameRef("root"):Hide()]])
  Book.close = close
end

local function buildArrow(root, direction, step, x)
  local turner = CreateFrame("Button", nil, root, "SecureHandlerClickTemplate")
  turner:SetSize(32, 32)
  turner:SetFrameLevel(Book.Level("catcher"))
  turner:RegisterForClicks("LeftButtonUp")
  local path = "Interface\\Buttons\\UI-SpellbookIcon-" .. direction .. "Page-"
  turner:SetNormalTexture(path .. "Up")
  turner:SetPushedTexture(path .. "Down")
  turner:SetDisabledTexture(path .. "Disabled")
  turner:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
  turner:SetAttribute("step", step)
  turner:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", x, 40)
  linked(turner, fill(STEP))
  turner:SetScript("OnEnter", Book.PagerEnter)
  return turner
end

local function hoverable(catcher, key)
  catcher.bookKey = key
  catcher:SetScript("OnEnter", Book.TabEnter)
  catcher:SetScript("OnLeave", Book.TabLeave)
end

local function buildTabCatcher(root, cat)
  local catcher = CreateFrame("Button", nil, root, "SecureHandlerClickTemplate")
  catcher:Hide()
  catcher:SetID(cat)
  catcher:SetFrameLevel(Book.Level("catcher"))
  catcher:RegisterForClicks("LeftButtonUp")
  linked(catcher, fill(TAB))
  hoverable(catcher, cat)
  return catcher
end

-- Blizzard's own buttons open its professions page, so SpellBookFrame.bookType is set by secure code only.
local function buildProfessionsTab(root)
  local tab = CreateFrame("Button", nil, root, "SecureActionButtonTemplate")
  tab:Hide()
  tab:SetFrameLevel(Book.Level("catcher"))
  tab:RegisterForClicks("LeftButtonUp")
  tab:SetAttribute("type1", "macro")
  tab:SetAttribute("macrotext", SLASH_CLICK1 .. " SpellbookMicroButton\n" .. SLASH_CLICK1 .. " SpellBookFrameTabButton2")
  SecureHandlerWrapScript(tab, "OnClick", root, "owner:Hide()")
  hoverable(tab, "professions")
  return tab
end

function Book.BuildSecure()
  local root = Book.root
  root.BMFSync, root.BMFQuietSync = Book.SyncLoud, Book.SyncQuiet
  root:SetAttribute("_onshow", ESCAPE_ON)
  root:SetAttribute("_onhide", "self:ClearBindings()")
  root:SetAttribute("_onmousewheel", fill(WHEEL))
  for slot = 1, Book.SLOTS do buildSlot(root, slot) end
  buildClose(root)
  Book.forward = buildArrow(root, "Next", 1, -75)
  Book.back = buildArrow(root, "Prev", -1, -75 - 40)
  SecureHandlerSetFrameRef(root, "forward", Book.forward)
  SecureHandlerSetFrameRef(root, "back", Book.back)
  Book.catchers = {}
  for cat = 1, Book.CATEGORIES do Book.catchers[cat] = buildTabCatcher(root, cat) end
  Book.professions = buildProfessionsTab(root)
  Book.catchers.professions = Book.professions
end

-- Keys and the micro button --------------------------------------------------------------------------------------

local keyOwner, lastKeys

local function bindKeys()
  if not keyOwner then return end
  local bookKeys, petKeys = { GetBindingKey("TOGGLESPELLBOOK") }, { GetBindingKey("TOGGLEPETBOOK") }
  local signature = table.concat(bookKeys, " ") .. "/" .. table.concat(petKeys, " ")
  if not Book.Enabled() then signature = "" end
  if signature == lastKeys then return end
  lastKeys = signature
  ClearOverrideBindings(keyOwner)
  if signature == "" then return end
  for _, key in ipairs(bookKeys) do
    SetOverrideBindingClick(keyOwner, false, key, "BetterMoPFramesSpellbookToggle", "LeftButton")
  end
  for _, key in ipairs(petKeys) do
    SetOverrideBindingClick(keyOwner, false, key, "BetterMoPFramesSpellbookToggle", "RightButton")
  end
end

function Book.QueueBindings()
  ns.Secure:Run("spellbook:book-keys", bindKeys)
end

-- Never anchored to the micro button: that would make the button and its bar protected.
function Book.PlaceMicroCatcher()
  local catcher = Book.micro
  if not catcher or Book.Locked() then return end
  -- The vehicle or pet battle bar owns the micro buttons for now; the state driver already hid the catcher.
  if SecureCmdOptionParse(NO_MICRO) == "hide" then return end
  local button = SpellbookMicroButton
  local left, bottom = button and button:GetLeft(), button and button:GetBottom()
  if not (Book.Enabled() and left and bottom and button:IsVisible()) then
    catcher:Hide()
    return
  end
  local ratio = button:GetEffectiveScale() / UIParent:GetEffectiveScale()
  catcher:ClearAllPoints()
  catcher:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left * ratio, bottom * ratio)
  catcher:SetSize(button:GetWidth() * ratio, button:GetHeight() * ratio)
  catcher:SetFrameStrata(button:GetFrameStrata())
  catcher:SetFrameLevel(button:GetFrameLevel() + 5)
  catcher:Show()
end

-- A stale catcher corrects itself before its first click, when the pointer reaches it.
local function microEnter(self)
  Book.PlaceMicroCatcher()
  if not self:IsShown() or not self:IsMouseOver() then return end
  local text = MicroButtonTooltipText(SPELLBOOK_ABILITIES_BUTTON, "TOGGLESPELLBOOK")
  GameTooltip_AddNewbieTip(self, text, 1, 1, 1, NEWBIE_TOOLTIP_SPELLBOOK)
  SpellbookMicroButton:LockHighlight()
end

local function microLeave()
  SpellbookMicroButton:UnlockHighlight()
  GameTooltip_Hide()
end

function Book.InstallAccess()
  keyOwner = CreateFrame("Frame")
  local toggle = CreateFrame("Button", "BetterMoPFramesSpellbookToggle", UIParent, "SecureHandlerClickTemplate")
  toggle:Hide()
  toggle:RegisterForClicks("AnyUp")
  SecureHandlerSetFrameRef(toggle, "root", Book.root)
  toggle:SetAttribute("_onclick", KEYS)
  toggle.BMFSync = Book.SyncLoud
  Book.toggle = toggle
  local catcher = CreateFrame("Button", "BetterMoPFramesSpellbookMicroCatcher", UIParent,
    "SecureHandlerClickTemplate,SecureHandlerStateTemplate")
  catcher:Hide()
  catcher:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  SecureHandlerSetFrameRef(catcher, "root", Book.root)
  catcher:SetAttribute("_onclick", MICRO)
  catcher:SetAttribute("_onstate-vehicle", VEHICLE)
  catcher.BMFSync = Book.SyncLoud
  catcher:SetScript("OnEnter", microEnter)
  catcher:SetScript("OnLeave", microLeave)
  RegisterStateDriver(catcher, "vehicle", NO_MICRO)
  Book.micro = catcher
  -- Reaching the real button means the catcher is not over it, so it is moved there.
  local button = SpellbookMicroButton
  if button then
    for _, script in ipairs({ "OnEnter", "OnShow", "OnHide" }) do button:HookScript(script, Book.PlaceMicroCatcher) end
  end
  SpellBookFrame:HookScript("OnShow", blizzardBookShown)
  hooksecurefunc("CloseAllWindows", function()
    if Book.Enabled() then Book.CloseBook() end
  end)
  hooksecurefunc("UpdateMicroButtons", function()
    Book.PlaceMicroCatcher()
    if Book.Enabled() and Book.IsOpen() and SpellbookMicroButton then
      SpellbookMicroButton:SetButtonState("PUSHED", 1)
    end
  end)
end

-- Window visibility ----------------------------------------------------------------------------------------------

local function windowShown()
  Book.ForgetDrawn()
  if not Book.Locked() then
    Book.ApplyScale()
    if next(Book.dirty) then Book.Rebuild() end
  end
  Book.ForgetBars()
  Book.Sync(false)
  PlaySound(Book.root:GetAttribute("cat") == Book.PET and "igAbilityOpen" or "igSpellBookOpen")
  UpdateMicroButtons()
end

local function windowHidden()
  PlaySound(Book.root:GetAttribute("cat") == Book.PET and "igAbilityClose" or "igSpellBookClose")
  Book.ForgetDrawn()
  Book.search:ClearFocus()
  local owner = GameTooltip:GetOwner()
  for _, card in ipairs(Book.cards) do
    if owner == card then GameTooltip:Hide() end
  end
  UpdateMicroButtons()
end

-- Lifecycle ------------------------------------------------------------------------------------------------------

function Book.Build()
  if Book.built or Book.Locked() then return end
  Book.BuildWindow()
  Book.BuildCards()
  Book.BuildControls()
  Book.BuildSecure()
  Book.InstallAccess()
  Book.root:HookScript("OnShow", windowShown)
  Book.root:HookScript("OnHide", windowHidden)
  Book.ticker = CreateFrame("Frame", nil, UIParent)
  Book.ticker:Hide()
  Book.ticker:SetScript("OnUpdate", flush)
  Book.built = true
  Book.ApplyScale()
  Book.MarkAllDirty()
  Book.Rebuild()
end

-- Every hook checks Book.Enabled(), so off (keys and catcher released) the built book is inert.
function Book.Refresh()
  if not (SpellbookUI.ready and SpellBookFrame) then return end
  if Book.Enabled() then
    if not Book.built then
      ns.Secure:Run("spellbook:book-build", Book.Build)
    else
      ns.Secure:Run("spellbook:book-scale", Book.ApplyScale)
      Book.MarkAllDirty()
    end
  elseif Book.built then
    ns.Secure:Run("spellbook:book-close", Book.CloseBook)
  end
  Book.QueueBindings()
  ns.Secure:Run("spellbook:book-micro", Book.PlaceMicroCatcher)
end

local function on(event, fn)
  ns:RegisterEvent(event, function(...)
    if Book.built then fn(...) end
  end)
end

local function contentChanged() Book.MarkAllDirty() end
local function queue(job) return function() Book.Queue(job) end end

-- The lock is not on yet during PLAYER_REGEN_DISABLED: the last moment the secure tables can change.
local function combatStarts()
  if Book.dragging then Book.StopDrag() end
  Book.search:ClearFocus()
  if next(Book.dirty) and not Book.Locked() then Book.Rebuild() end
end

local function combatEnds()
  if next(Book.dirty) then Book.Rebuild() end
  Book.ReclaimBlizzardBook()
  Book.PlaceMicroCatcher()
end

local function rescale()
  ns.Secure:Run("spellbook:book-scale", Book.ApplyScale)
  ns.Secure:Run("spellbook:book-micro", Book.PlaceMicroCatcher)
end

local function vehicleChanged(unit)
  if unit == "player" then Book.PlaceMicroCatcher() end
end

for _, event in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "PLAYER_LEVEL_UP", "PLAYER_TALENT_UPDATE",
  "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_SPECIALIZATION_CHANGED" }) do
  on(event, contentChanged)
end
on("UNIT_PET", function(unit)
  if unit == "player" then contentChanged() end
end)
on("SPELL_UPDATE_COOLDOWN", queue("cooldown"))
on("PET_BAR_UPDATE", queue("autocast"))
on("UPDATE_SHAPESHIFT_FORM", queue("icons"))
on("CURRENT_SPELL_CAST_CHANGED", queue("selection"))
on("ACTIONBAR_SLOT_CHANGED", queue("glow"))
on("UPDATE_MACROS", queue("glow"))
on("UPDATE_BINDINGS", Book.QueueBindings)
on("UI_SCALE_CHANGED", rescale)
on("DISPLAY_SIZE_CHANGED", rescale)
on("PLAYER_REGEN_DISABLED", combatStarts)
on("PLAYER_REGEN_ENABLED", combatEnds)
on("PLAYER_ENTERING_WORLD", Book.PlaceMicroCatcher)
on("UNIT_ENTERED_VEHICLE", vehicleChanged)
on("UNIT_EXITED_VEHICLE", vehicleChanged)

-- After SpellbookUI's own login handler (TOC order), which sets SpellbookUI.ready.
ns:RegisterEvent("PLAYER_LOGIN", Book.Refresh)
hooksecurefunc(ns.UF, "Restyle", function(_, key)
  if key == "spellbook" then Book.Refresh() end
end)
hooksecurefunc(ns.UF, "OnProfileChanged", function() Book.Refresh() end)
