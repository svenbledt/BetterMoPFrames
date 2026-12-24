-- Minimal 5.4.8 client stand-in. Grow it only with API the addon actually calls,
-- and only with behaviour verified in game.
local M = {}

function M.newWorld()
  local world = { frames = {}, solid = setmetatable({}, { __mode = "k" }) }
  local G = setmetatable({}, { __index = _G })
  G._G = G
  world.G = G

  local aliases = {
    strmatch = string.match, strfind = string.find, strsub = string.sub, strlen = string.len,
    strlower = string.lower, strupper = string.upper, strrep = string.rep, strbyte = string.byte,
    strchar = string.char, format = string.format, gsub = string.gsub, gmatch = string.gmatch,
    tinsert = table.insert, tremove = table.remove, sort = table.sort,
    floor = math.floor, ceil = math.ceil, abs = math.abs, min = math.min, max = math.max,
  }
  for k, v in pairs(aliases) do G[k] = v end
  G.wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
  -- world.secureCaller models Blizzard's own secure code, which may move protected frames in combat.
  local function blockedInCombat(self, method)
    if self.protected and world.inCombat and not world.secureCaller then
      error("ADDON_ACTION_BLOCKED " .. tostring(self.name) .. ":" .. method, 2)
    end
  end

  local function newRegion(kind, name)
    local r = { kind = kind, name = name, globalName = name, points = {}, alpha = 1, shown = true }
    function r:SetPoint(...) blockedInCombat(self, "SetPoint") self.points[#self.points + 1] = { ... } end
    function r:ClearAllPoints() blockedInCombat(self, "ClearAllPoints") self.points = {} end
    function r:GetPoint(i) return unpack(self.points[i or 1] or {}) end
    function r:SetSize(w, h) blockedInCombat(self, "SetSize") self.width, self.height = w, h end
    function r:GetSize() return self.width, self.height end
    function r:SetWidth(w) self.width = w end
    function r:SetHeight(h) self.height = h end
    function r:SetAllPoints(rel) self.points = { { "TOPLEFT", rel }, { "BOTTOMRIGHT", rel } } end
    function r:SetJustifyH(j) self.justify = j end
    -- Cosmetic calls of the options kit: accepted, not modelled.
    for _, m in ipairs({ "SetJustifyV", "SetDesaturated", "SetBlendMode", "SetShadowColor", "SetShadowOffset",
      "SetWordWrap", "SetNonSpaceWrap", "SetSpacing", "SetHorizTile", "SetVertTile", "SetGradient",
      "SetGradientAlpha", "SetRotation", "SetMaxLines", "SetIndentedWordWrap" }) do
      r[m] = r[m] or function() end
    end
    function r:GetWidth() return self.width or 0 end
    function r:GetHeight() return self.height or 0 end
    -- Tests that need geometry set rect = { left, bottom, width, height } on the object.
    function r:GetLeft() return self.rect and self.rect[1] or 0 end
    function r:GetBottom() return self.rect and self.rect[2] or 0 end
    function r:GetRight() return self.rect and self.rect[1] + self.rect[3] or (self.width or 0) end
    function r:GetTop() return self.rect and self.rect[2] + self.rect[4] or (self.height or 0) end
    function r:GetCenter() return 0, 0 end
    function r:GetNumPoints() return #self.points end
    function r:IsVisible() return self.shown end
    function r:SetShown(on) if on then self:Show() else self:Hide() end end
    function r:IsMouseOver() return false end
    function r:GetObjectType() return self.kind end
    function r:SetParent(p) self.parent = p end
    function r:GetEffectiveScale() return 1 end
    function r:SetAlpha(a) self.alpha = a end
    function r:GetAlpha() return self.alpha end
    -- Frames fire OnShow/OnHide on a change of state, as in game.
    function r:Show()
      blockedInCombat(self, "Show")
      local was = self.shown
      self.shown = true
      if not was and self.scripts and self.scripts.OnShow then self.scripts.OnShow(self) end
    end
    function r:Hide()
      blockedInCombat(self, "Hide")
      local was = self.shown
      self.shown = false
      if was and self.scripts and self.scripts.OnHide then self.scripts.OnHide(self) end
    end
    function r:IsShown() return self.shown end
    -- A C method in game, so a Blizzard parentKey "name" (UnitFrame name text) does not shadow it.
    function r:GetName() return self.globalName end
    function r:GetParent() return self.parent end
    function r:IsProtected() return self.protected and true or false end
    if name then G[name] = r end
    return r
  end

  local function newTexture(name)
    local t = newRegion("Texture", name)
    function t:SetTexture(path, g, b, a)
      self.texture = path
      world.solid[self] = type(path) == "number" and { path, g, b, a } or nil
    end
    function t:GetTexture() return self.texture end
    function t:SetTexCoord(...) self.texcoord = { ... } end
    function t:GetTexCoord() return unpack(self.texcoord or {}) end
    function t:SetDrawLayer(layer, sub) self.layer, self.sublevel = layer, sub end
    function t:GetDrawLayer() return self.layer, self.sublevel end
    function t:SetVertexColor(r, g, b) self.vertex = { r, g, b } end
    function t:GetVertexColor() return unpack(self.vertex or { 1, 1, 1 }) end
    function t:SetRotation(radians) self.rotation = radians end
    function t:SetDesaturated(on) self.desaturated = on and true or false end
    return t
  end

  local function newFontString(name)
    local fs = newRegion("FontString", name)
    function fs:SetFont(path, size, flags) self.font = { path, size, flags } end
    function fs:GetFont() return unpack(self.font or {}) end
    function fs:SetText(text) self.text = text end
    function fs:SetTextColor(r, g, b) self.textColor = { r, g, b } end
    function fs:GetTextColor() return unpack(self.textColor or { 1, 1, 1 }) end
    function fs:GetText() return self.text end
    function fs:SetFontObject(obj) self.fontObject = obj end
    function fs:GetFontObject() return self.fontObject end
    function fs:GetStringWidth() return #(tostring(self.text or "")) * 6 end
    function fs:GetStringHeight() return 12 end
    function fs:SetFormattedText(fmt, ...) self.text = string.format(fmt, ...) end
    return fs
  end

  local function newFrame(kind, name)
    local f = newRegion(kind, name)
    f.scripts, f.events, f.textures, f.children, f.scale = {}, {}, {}, {}, 1
    function f:SetScript(script, fn) self.scripts[script] = fn end
    function f:GetScript(script) return self.scripts[script] end
    function f:HookScript(script, fn)
      local prev = self.scripts[script]
      self.scripts[script] = function(...)
        if prev then prev(...) end
        fn(...)
      end
    end
    function f:SetID(id) self.id = id end
    function f:SetAttribute(k, v)
      blockedInCombat(self, "SetAttribute")
      self.attributes = self.attributes or {}
      self.attributes[k] = v
    end
    function f:GetAttribute(k) return self.attributes and self.attributes[k] end
    function f:GetID() return self.id or 0 end
    function f:RegisterEvent(event) self.events[event] = true end
    function f:UnregisterEvent(event) self.events[event] = nil end
    function f:IsEventRegistered(event) return self.events[event] == true end
    function f:SetScale(s) blockedInCombat(self, "SetScale") self.scale = s end
    function f:GetScale() return self.scale end
    function f:SetMovable(m) blockedInCombat(self, "SetMovable") self.movable = m end
    function f:IsMovable() return self.movable end
    function f:SetUserPlaced(p)
      blockedInCombat(self, "SetUserPlaced")
      -- Measured in game 2026-12-21: "Frame PlayerFrame is not movable or resizable".
      if not self.movable then error("Frame " .. tostring(self.name) .. " is not movable or resizable", 2) end
      self.userPlaced = p
    end
    function f:IsUserPlaced() return self.userPlaced end
    function f:SetStatusBarTexture(path) self.statusBarTexture = path end
    function f:SetCooldown(start, duration) self.cooldown = { start, duration } end
    function f:GetStatusBarTexture()
      self.fill = self.fill or self:CreateTexture(nil, "ARTWORK")
      return self.fill
    end
    function f:SetStatusBarColor(r, g, b) self.statusBarColor = { r, g, b } end
    function f:GetStatusBarColor() return unpack(self.statusBarColor or { 1, 1, 1 }) end
    function f:CreateTexture(texName, layer, _, sublevel)
      local t = newTexture(texName)
      t.parent = self
      t:SetDrawLayer(layer, sublevel)
      self.textures[#self.textures + 1] = t
      return t
    end
    function f:CreateFontString(fsName)
      local fs = newFontString(fsName)
      fs.parent = self
      return fs
    end
    -- Widget methods the options UI calls; only state the tests read is kept.
    for _, m in ipairs({ "SetFrameStrata", "SetFrameLevel", "RegisterForDrag", "RegisterForClicks",
      "SetHitRectInsets", "SetAutoFocus", "SetMultiLine", "SetFontObject",
      "SetTextInsets", "SetMaxLetters", "HighlightText", "SetFocus", "ClearFocus", "SetOrientation",
      "SetJustifyH", "EnableKeyboard", "SetPropagateKeyboardInput", "SetToplevel", "LockHighlight", "UnlockHighlight" }) do
      f[m] = f[m] or function() end
    end
    function f:SetClampedToScreen(on) self.clamped = on and true or false end
    function f:IsClampedToScreen() return self.clamped == true end
    function f:EnableMouse(on) self.mouse = on end
    function f:IsMouseEnabled() return self.mouse and true or false end
    function f:StartMoving() self.moving = true end
    function f:StopMovingOrSizing() self.moving = false end
    function f:Enable() self.enabled = true end
    function f:Disable() self.enabled = false end
    function f:IsEnabled() return self.enabled ~= false end
    function f:SetText(text) self.text = text end
    function f:GetText() return self.text end
    function f:SetWidth(w) self.width = w end
    function f:SetHeight(h) self.height = h end
    function f:GetWidth() return self.width or 0 end
    function f:GetHeight() return self.height or 0 end
    function f:SetMinMaxValues(lo, hi) self.min, self.max = lo, hi end
    function f:GetMinMaxValues() return self.min, self.max end
    function f:SetValueStep(step) self.step = step end
    -- Like 5.4.8, a programmatic SetValue fires OnValueChanged.
    function f:SetValue(v)
      if self.min then v = math.max(self.min, math.min(self.max, v)) end
      self.value = v
      if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, v) end
    end
    function f:GetValue() return self.value end
    function f:SetThumbTexture(path)
      self.thumb = self.thumb or self:CreateTexture()
      self.thumb:SetTexture(path)
    end
    function f:GetThumbTexture() return self.thumb end
    function f:SetFrameLevel(level) self.level = level end
    function f:GetFrameLevel() return self.level or 1 end
    function f:GetFrameStrata() return self.strata or "MEDIUM" end
    function f:SetFrameStrata(strata) self.strata = strata end
    for _, kind in ipairs({ "Normal", "Pushed", "Disabled", "Highlight", "Checked", "DisabledChecked" }) do
      f["Set" .. kind .. "Texture"] = function(self, tex)
        if type(tex) == "table" then self[kind] = tex return end
        -- In game a button's highlight texture draws on the HIGHLIGHT layer.
        self[kind] = self[kind] or self:CreateTexture(nil, kind == "Highlight" and "HIGHLIGHT" or nil)
        self[kind]:SetTexture(tex)
      end
      f["Get" .. kind .. "Texture"] = function(self) return self[kind] end
    end
    function f:SetChecked(on) self.checked = on and true or false end
    function f:GetChecked() return self.checked and 1 or nil end
    function f:SetScrollChild(child) self.scrollChild = child end
    function f:GetScrollChild() return self.scrollChild end
    function f:GetVerticalScrollRange() return 0 end
    function f:GetVerticalScroll() return self.vscroll or 0 end
    function f:SetVerticalScroll(v) self.vscroll = v end
    function f:EnableMouseWheel(on) self.wheel = on end
    function f:SetResizable(on) self.resizable = on end
    function f:SetMinResize() end
    function f:SetMaxResize() end
    function f:SetBackdrop(b) self.backdrop = b end
    function f:SetBackdropColor(r, g, b, a) self.backdropColor = { r, g, b, a } end
    function f:GetBackdropColor() return unpack(self.backdropColor or { 1, 1, 1, 1 }) end
    function f:SetBackdropBorderColor(r, g, b, a) self.backdropBorder = { r, g, b, a } end
    function f:GetBackdropBorderColor() return unpack(self.backdropBorder or { 1, 1, 1, 1 }) end
    function f:GetButtonState() return self.buttonState or "NORMAL" end
    function f:GetNumRegions() return #self.textures end
    function f:GetRegions() return unpack(self.textures) end
    function f:GetNumChildren() return #self.children end
    function f:GetChildren() return unpack(self.children) end
    function f:HasFocus() return self.focus end
    function f:SetCursorPosition() end
    function f:GetCursorPosition() return 0 end
    function f:SetBlinkSpeed() end
    function f:GetTextInsets() return 0, 0, 0, 0 end
    function f:SetNormalFontObject(o) self.normalFont = o end
    function f:SetHighlightFontObject(o) self.highlightFont = o end
    function f:SetDisabledFontObject(o) self.disabledFont = o end
    function f:GetFontString() return self.fontString end
    function f:SetFontString(fs) self.fontString = fs end
    function f:SetPushedTextOffset() end
    function f:SetHitRectInsets(l, r, t, b) self.hitRect = { l, r, t, b } end
    function f:GetHitRectInsets() return unpack(self.hitRect or { 0, 0, 0, 0 }) end
    -- A CheckButton flips its own state before OnClick runs, as in the client.
    function f:Click()
      if self.kind == "CheckButton" then self.checked = not self.checked end
      if self.scripts.OnClick then self.scripts.OnClick(self, "LeftButton") end
    end
    world.frames[#world.frames + 1] = f
    return f
  end

  G.CreateFrame = function(kind, name, parent, template)
    local f = newFrame(kind, name)
    f.parent, f.template = parent, template
    -- SecureFrameTemplate is protected="true" (SecureTemplates.xml, build 18414); every Secure* template inherits it.
    if type(template) == "string" and template:find("Secure") then f.protected = true end
    if parent and parent.children then parent.children[#parent.children + 1] = f end
    return f
  end
  -- SecureHandlers.lua (build 18414): refs, wraps and state drivers are recorded; tests run the snippets.
  G.SecureHandlerSetFrameRef = function(frame, label, ref)
    frame.frameRefs = frame.frameRefs or {}
    frame.frameRefs[label] = ref
  end
  G.SecureHandlerExecute = function() end
  G.SecureHandlerWrapScript = function(frame, script, header, pre, post)
    frame.wraps = frame.wraps or {}
    frame.wraps[script] = { header = header, pre = pre, post = post }
  end
  G.RegisterStateDriver = function(frame, state, values)
    frame.stateDrivers = frame.stateDrivers or {}
    frame.stateDrivers[state] = values
  end
  G.SecureCmdOptionParse = function(text) return (text:match(";%s*(%S+)%s*$")) end
  world.bindings, world.overrides = {}, {}
  G.GetBindingKey = function(action) return unpack(world.bindings[action] or {}) end
  G.SetOverrideBindingClick = function(owner, _, key, name, button)
    if world.inCombat then error("ADDON_ACTION_BLOCKED SetOverrideBindingClick", 2) end
    world.overrides[key] = { owner = owner, name = name, button = button }
  end
  G.ClearOverrideBindings = function(owner)
    if world.inCombat then error("ADDON_ACTION_BLOCKED ClearOverrideBindings", 2) end
    for key, o in pairs(world.overrides) do
      if o.owner == owner then world.overrides[key] = nil end
    end
  end
  G.GetNumSpellTabs = function() return 0 end
  G.HasPetSpells = function() return nil end
  G.CloseAllWindows = function() end
  G.UpdateMicroButtons = function() end
  G.UISpecialFrames = {}
  local function newFont(name)
    local font = { name = name }
    function font:SetFont(path, size, flags) self.font = { path, size, flags } end
    function font:GetFont() return unpack(self.font or { "Fonts\\FRIZQT__.TTF", 12 }) end
    function font:SetFontObject(o) self.parentFont = o end
    function font:CopyFontObject(o) self.parentFont = o end
    function font:SetTextColor(r, g, b) self.textColor = { r, g, b } end
    function font:GetTextColor() return unpack(self.textColor or { 1, 1, 1 }) end
    function font:SetShadowColor() end
    function font:SetShadowOffset() end
    function font:SetJustifyH() end
    function font:GetName() return self.name end
    if name then G[name] = font end
    return font
  end
  G.CreateFont = newFont
  for _, n in ipairs({ "GameFontNormal", "GameFontHighlight", "GameFontDisable", "GameFontNormalSmall",
    "GameFontHighlightSmall", "GameFontHighlightLarge", "GameFontNormalLarge", "GameFontDisableSmall",
    "ChatFontNormal", "GameFontNormalHuge" }) do
    newFont(n)
  end
  G.PlaySound = function() end
  G.GetScreenWidth = function() return 1920 end
  G.IsShiftKeyDown = function() return world.shift end
  G.GetScreenHeight = function() return 1080 end
  G.GetTime = function() return world.time or 0 end
  G.UnitGUID = function() return nil end
  G.UnitAura = function() return nil end
  G.GetSpellTexture = function() return nil end
  G.GetSpellInfo = function() return nil end
  G.GetComboPoints = function() return 0 end
  G.GetNumQuestLogEntries = function() return 0 end
  G.GetQuestLogTitle = function() return nil end
  G.GetNumQuestLeaderBoards = function() return 0 end
  G.GetQuestLogLeaderBoard = function() return nil end
  G.GetMouseFocus = function() return nil end
  G.MouseIsOver = function() return false end
  G.SEARCH = "Search"
  G.SLASH_CLICK1 = "/click"
  G.FOREIGN_SERVER_LABEL = " (*)"
  G.TOOLTIP_DEFAULT_COLOR = { r = 1, g = 1, b = 1 }
  G.TOOLTIP_DEFAULT_BACKGROUND_COLOR = { r = 0, g = 0, b = 0 }
  G.SlashCmdList = {}
  G.StaticPopupDialogs = {}
  G.StaticPopup_Show = function() end
  G.UIDropDownMenu_Initialize = function() end
  G.UIDropDownMenu_CreateInfo = function() return {} end
  G.UIDropDownMenu_AddButton = function() end
  G.ToggleDropDownMenu = function() end
  world.optionPanels = {}
  G.InterfaceOptions_AddCategory = function(panel) world.optionPanels[#world.optionPanels + 1] = panel end
  G.GetAddOnMetadata = function(_, field) if field == "Version" then return "0.1.0" end end
  G.UnitClass = function() return "Warrior", "WARRIOR" end
  G.UnitFactionGroup = function() return "Alliance", "Alliance" end
  G.SetPortraitToTexture = function(texture, path) texture.portrait = path end
  G.CalendarGetDate = function() return 1, 1, 1, 2026 end
  G.UnitExists = function(unit) return unit == "player" end
  G.UnitIsPlayer = function(unit) return unit == "player" end
  G.UnitHasVehicleUI = function() return false end
  G.IsAddOnLoaded = function() return false end
  G.GetAddOnInfo = function(name) return name, nil, nil, nil, nil, "MISSING" end
  G.GetNumShapeshiftForms = function() return 0 end
  G.GetShapeshiftFormInfo = function() return nil end
  G.GetMacroInfo = function() return nil end
  G.IsUsableAction = function() return true, false end
  G.HasAction = function() return true end
  G.IsActionInRange = function() return 1 end
  G.GetSpellCooldown = function() return 0, 0, 1 end
  G.UnitCastingInfo = function() return nil end
  G.UnitChannelInfo = function() return nil end
  G.UnitCanAttack = function() return false end
  G.UnitIsPossessed = function() return false end
  G.IsSpellKnown = function() return false end
  G.IsSpellInRange = function() return nil end
  -- CastingBarFrame.lua (18414): OnLoad stores the unit and flags and enables the bar.
  G.CastingBarFrame_OnLoad = function(bar, unit, showTradeSkills, showShield)
    bar.unit, bar.showTradeSkills, bar.showShield, bar.showCastbar = unit, showTradeSkills, showShield, true
  end
  G.CastingBarFrame_OnEvent = function() end
  world.cvars = {}
  G.SetCVar = function(name, value) world.cvars[name] = tostring(value) end
  G.GetCVar = function(name) return world.cvars[name] end
  G.GetCVarBool = function(name) if world.cvars[name] == "1" then return 1 end end
  G.UIParent = newFrame("Frame", "UIParent")

  -- Blizzard objects for tests; `protected` frames refuse geometry changes in combat.
  function world:MakeFrame(name, protected)
    local f = newFrame("Frame", name)
    f.protected = protected
    return f
  end
  function world:MakeTexture(name) return newTexture(name) end
  function world:MakeFontString(name) return newFontString(name) end

  G.UnitIsDeadOrGhost = function() return false end
  G.UnitHealth = function() return 1 end
  G.UnitHealthMax = function() return 1 end
  G.GetGuildInfo = function() return nil end
  G.UnitLevel = function() return 90 end
  G.UnitIsTapped = function() return false end
  G.UnitIsTappedByPlayer = function() return false end
  G.IsInInstance = function() return nil, "none" end
  G.IsActiveBattlefieldArena = function() return nil end
  G.geterrorhandler = function() return function(err) error(err, 0) end end
  G.GetLocale = function() return "enUS" end
  G.CloseDropDownMenus = G.CloseDropDownMenus or function() end
  G.IsMouseButtonDown = G.IsMouseButtonDown or function() return false end
  -- 5.4.8's bitlib; LibSharedMedia reads it through getfenv(0), the harness's own globals.
  local function bitwise(test)
    return function(x, y)
      local out, place = 0, 1
      while x > 0 or y > 0 do
        if test(x % 2, y % 2) then out = out + place end
        x, y, place = math.floor(x / 2), math.floor(y / 2), place * 2
      end
      return out
    end
  end
  G.bit = { band = bitwise(function(a, b) return a == 1 and b == 1 end),
    bor = bitwise(function(a, b) return a == 1 or b == 1 end) }
  rawset(getfenv(0), "bit", G.bit)
  G.hooksecurefunc = function(a, b, c)
    local tbl, name, fn = G, a, b
    if type(a) == "table" then tbl, name, fn = a, b, c end
    local orig = tbl[name]
    assert(type(orig) == "function", "hooksecurefunc on non-function " .. tostring(name))
    tbl[name] = function(...)
      local results = { orig(...) }
      fn(...)
      return unpack(results)
    end
  end

  world.player, world.realm, world.inCombat = "Tester", "TestRealm", false
  G.UnitName = function(unit)
    if unit == "player" then return world.player end
  end
  G.GetRealmName = function() return world.realm end
  G.InCombatLockdown = function() return world.inCombat end
  G.UnitAffectingCombat = function() return world.inCombat end
  world.specGroup = 1
  G.GetActiveSpecGroup = function() return world.specGroup end
  G.GetNumSpecGroups = function() return 2 end
  G.time = os.time
  G.LoadAddOn = function() end

  function world:Fire(event, ...)
    for _, f in ipairs(self.frames) do
      if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
  end

  return world
end

return M
