-- Minimal 5.4.8 client stand-in. Grow it only with API the addon actually calls,
-- and only with behaviour verified in game.
local M = {}

function M.newWorld()
  local world = { frames = {} }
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
    local r = { kind = kind, name = name, points = {}, alpha = 1, shown = true }
    function r:SetPoint(...) blockedInCombat(self, "SetPoint") self.points[#self.points + 1] = { ... } end
    function r:ClearAllPoints() blockedInCombat(self, "ClearAllPoints") self.points = {} end
    function r:GetPoint(i) return unpack(self.points[i or 1] or {}) end
    function r:SetSize(w, h) blockedInCombat(self, "SetSize") self.width, self.height = w, h end
    function r:GetSize() return self.width, self.height end
    function r:SetWidth(w) self.width = w end
    function r:SetHeight(h) self.height = h end
    function r:SetAllPoints(rel) self.points = { { "TOPLEFT", rel }, { "BOTTOMRIGHT", rel } } end
    function r:SetJustifyH(j) self.justify = j end
    function r:SetAlpha(a) self.alpha = a end
    function r:GetAlpha() return self.alpha end
    function r:Show() blockedInCombat(self, "Show") self.shown = true end
    function r:Hide() blockedInCombat(self, "Hide") self.shown = false end
    function r:IsShown() return self.shown end
    function r:GetName() return self.name end
    function r:GetParent() return self.parent end
    function r:IsProtected() return self.protected and true or false end
    if name then G[name] = r end
    return r
  end

  local function newTexture(name)
    local t = newRegion("Texture", name)
    function t:SetTexture(path) self.texture = path end
    function t:GetTexture() return self.texture end
    function t:SetTexCoord(...) self.texcoord = { ... } end
    function t:GetTexCoord() return unpack(self.texcoord or {}) end
    function t:SetDrawLayer(layer, sub) self.layer, self.sublevel = layer, sub end
    function t:GetDrawLayer() return self.layer, self.sublevel end
    function t:SetVertexColor(r, g, b) self.vertex = { r, g, b } end
    function t:GetVertexColor() return unpack(self.vertex or { 1, 1, 1 }) end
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
    function f:SetStatusBarColor(r, g, b) self.statusBarColor = { r, g, b } end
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
      "SetClampedToScreen", "SetHitRectInsets", "SetAutoFocus", "SetMultiLine", "SetFontObject",
      "SetTextInsets", "SetMaxLetters", "HighlightText", "SetFocus", "ClearFocus", "SetOrientation",
      "SetJustifyH", "EnableKeyboard", "SetPropagateKeyboardInput", "SetToplevel" }) do
      f[m] = f[m] or function() end
    end
    function f:EnableMouse(on) self.mouse = on end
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
    world.frames[#world.frames + 1] = f
    return f
  end

  G.CreateFrame = function(kind, name, parent, template)
    local f = newFrame(kind, name)
    f.parent, f.template = parent, template
    if parent and parent.children then parent.children[#parent.children + 1] = f end
    return f
  end
  G.UISpecialFrames = {}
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
  G.geterrorhandler = function() return function(err) error(err, 0) end end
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

  world.player, world.realm, world.inCombat = "Tester", "Whitemane", false
  G.UnitName = function(unit)
    if unit == "player" then return world.player end
  end
  G.GetRealmName = function() return world.realm end
  G.InCombatLockdown = function() return world.inCombat end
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
