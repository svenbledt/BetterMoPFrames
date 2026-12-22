local _, ns = ...

-- Chat conveniences on Blizzard's own chat frames; feature list from DragonUI's chatmods.lua (MIT).
local ChatUI = ns:NewModule("ChatUI", { enabled = true })
ns.ChatUI = ChatUI

local BLOCKERS = { "Prat-3.0", "Chatter", "ElvUI" }
function ChatUI:Blocker()
  for _, name in ipairs(BLOCKERS) do
    if IsAddOnLoaded(name) then return name end
  end
end
function ChatUI:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end

ns.UF:RegisterSkin({
  key = "chat", module = "ChatUI", label = "Chat",
  defaults = { options = { skin = true, classColors = true, urls = true, copy = true, wheel = true, editTop = false } },
})
ns.Settings:Register("chat", {
  { key = "options.skin", kind = "check", label = "Retail look (needs /reload)", group = "features", scope = "look" },
  { key = "options.classColors", kind = "check", label = "Class-coloured names", group = "features", scope = "look" },
  { key = "options.urls", kind = "check", label = "Clickable links to copy", group = "features", scope = "look" },
  { key = "options.copy", kind = "check", label = "Double-click a tab to copy it", group = "features", scope = "look" },
  { key = "options.wheel", kind = "check", label = "Shift + wheel jumps to top or bottom", group = "features",
    scope = "look" },
  { key = "options.editTop", kind = "check", label = "Edit box above the chat", group = "features", scope = "look" },
})

local function opt(key) return ns.UF:Get("chat", "options." .. key) end
local HISTORY = 300
local URL_EVENTS = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_PARTY",
  "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_INSTANCE_CHAT",
  "CHAT_MSG_INSTANCE_CHAT_LEADER", "CHAT_MSG_CHANNEL", "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM",
  "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM" }
local TLDS = { com = 1, net = 1, org = 1, de = 1, uk = 1, fr = 1, eu = 1, gg = 1, io = 1, tv = 1, ru = 1,
  es = 1, it = 1, nl = 1, be = 1, us = 1, info = 1, me = 1, co = 1, pl = 1, ch = 1, at = 1 }

local function isUrl(word)
  if word:find("^%a[%w+.-]*://%w") or word:find("^www%.%w") then return true end
  local host = word:match("^[%w%-%.]+")
  local tld = host and host:match("%w%.(%a+)$")
  return tld ~= nil and TLDS[tld:lower()] ~= nil
end

-- Existing links (|H...|h[...]|h) are set aside first so their text is never rewritten.
function ChatUI.Linkify(msg)
  if type(msg) ~= "string" or not msg:find(".", 1, true) then return nil end
  local kept, changed = {}, false
  local function keep(code)
    kept[#kept + 1] = code
    return "\001" .. #kept .. "\002"
  end
  local text = msg:gsub("|H.-|h.-|h", keep):gsub("|c%x%x%x%x%x%x%x%x", keep):gsub("|r", keep)
  text = text:gsub("[^%s|\001\002]+", function(word)
    local url, tail = word:match("^(.-)([%.,!%?%)]*)$")
    if url == "" or not isUrl(url) then return nil end
    changed = true
    return ("|cff3fa7ff|Hurl:%s|h[%s]|h|r%s"):format(url, url, tail)
  end)
  if not changed then return nil end
  return (text:gsub("\001(%d+)\002", function(i) return kept[tonumber(i)] end))
end

-- The client raises "Unknown link type" when SetItemRef hands a url: link to ItemRefTooltip, so the url is
-- caught there; the chat frames' own link handler stays Blizzard's, keeping player menus untainted.
local function catchUrls()
  local ref = _G["ItemRefTooltip"]
  if not ref then return end
  local setHyperlink = ref.SetHyperlink
  ref.SetHyperlink = function(self, link, ...)
    if type(link) == "string" and link:sub(1, 4) == "url:" then
      self:Hide()
      ChatUI:ShowCopy(link:sub(5))
      return
    end
    return setHyperlink(self, link, ...)
  end
end

local function urlFilter(_, _, msg, ...)
  if not opt("urls") then return end
  local out = ChatUI.Linkify(msg)
  if out then return false, out, ... end
end

-- Same window chrome as /bmf (ns.W loads after this file; the box is built on first use).
function ChatUI:CopyBox()
  if self.copy then return self.copy end
  local box = ns.W.Window("BetterMoPFramesChatCopy", "Copy text (Ctrl+C)", 560, 380)
  local edit = ns.W.TextArea(box.Content, 520, 300)
  edit.holder:SetPoint("TOPLEFT", box.Content, "TOPLEFT", 0, 0)
  edit.holder:SetPoint("BOTTOMRIGHT", box.Content, "BOTTOMRIGHT", 0, 0)
  edit:SetScript("OnEscapePressed", function() box:Hide() end)
  box.edit = edit
  box:Hide()
  self.copy = box
  return box
end

function ChatUI:ShowCopy(text)
  local box = self:CopyBox()
  box:Show()
  box.edit:SetText(text)
  box.edit:SetFocus()
  box.edit:HighlightText()
end

local function setupFrame(i)
  local frame = _G["ChatFrame" .. i]
  if not frame then return end
  local lines = {}
  ChatUI.history[frame] = lines
  hooksecurefunc(frame, "AddMessage", function(_, text)
    lines[#lines + 1] = tostring(text)
    if #lines > HISTORY then table.remove(lines, 1) end
  end)
  frame:HookScript("OnMouseWheel", function(self, delta)
    if not opt("wheel") or not IsShiftKeyDown() then return end
    if delta > 0 then self:ScrollToTop() else self:ScrollToBottom() end
  end)
  local tab = _G["ChatFrame" .. i .. "Tab"]
  if tab then
    tab:HookScript("OnDoubleClick", function()
      if opt("copy") then ChatUI:ShowCopy(table.concat(lines, "\n")) end
    end)
  end
end

function ChatUI:ApplyClassColors()
  local toggle = _G["ToggleChatColorNamesByClassGroup"]
  if not opt("classColors") or not toggle then return end
  for _, entry in ipairs(_G["CHAT_CONFIG_CHAT_LEFT"] or {}) do
    if not entry.noClassColor then toggle(true, entry.type) end
  end
  for i = 1, 10 do toggle(true, "CHANNEL" .. i) end
end

function ChatUI:ApplyEditBoxes()
  local top = opt("editTop")
  if not top and not self.editMoved then return end
  self.editMoved = top
  for i = 1, _G["NUM_CHAT_WINDOWS"] do
    local frame, box = _G["ChatFrame" .. i], _G["ChatFrame" .. i .. "EditBox"]
    if frame and box then
      box:ClearAllPoints()
      if top then
        box:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", -5, 24)
        box:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 5, 24)
      else
        box:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", -5, -2)
        box:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", 5, -2)
      end
    end
  end
end

function ChatUI:Refresh()
  if not self.history then return end
  self:ApplyClassColors()
  self:ApplyEditBoxes()
end

-- Retail-like look drawn in code (no reference has chat art): stock edges cleared, dark background,
-- flat tabs with a gold line under the selected one. Clearing the texture survives Blizzard's alpha fades.
local FRAME_ART = { "TopLeftTexture", "BottomLeftTexture", "TopRightTexture", "BottomRightTexture",
  "LeftTexture", "RightTexture", "BottomTexture", "TopTexture" }
local TAB_ART = { "Left", "Middle", "Right", "SelectedLeft", "SelectedMiddle", "SelectedRight",
  "HighlightLeft", "HighlightMiddle", "HighlightRight" }
local EDIT_ART = { "Left", "Mid", "Right", "FocusLeft", "FocusMid", "FocusRight" }
local GOLD = { 1, 0.82, 0 }

local function clear(name)
  local t = _G[name]
  if t and t.SetTexture then t:SetTexture(nil) end
end

local function skinTab(tab)
  for _, part in ipairs(TAB_ART) do clear(tab:GetName() .. part) end
  local bg = tab:CreateTexture(nil, "BACKGROUND")
  bg:SetTexture(0, 0, 0, 0.45)
  bg:SetPoint("TOPLEFT", tab, "TOPLEFT", 3, -8)
  bg:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -3, 0)
  local line = tab:CreateTexture(nil, "ARTWORK")
  line:SetTexture(GOLD[1], GOLD[2], GOLD[3], 1)
  line:SetHeight(2)
  line:SetPoint("BOTTOMLEFT", bg, "BOTTOMLEFT", 0, 0)
  line:SetPoint("BOTTOMRIGHT", bg, "BOTTOMRIGHT", 0, 0)
  line:Hide()
  tab.bmfLine = line
end

local function skinFrame(i)
  local name = "ChatFrame" .. i
  local frame = _G[name]
  if not frame then return end
  for _, part in ipairs(FRAME_ART) do
    clear(name .. part)
    clear(name .. "ButtonFrame" .. part)
  end
  clear(name .. "ButtonFrameBackground")
  local bg = _G[name .. "Background"]
  if bg then bg:SetVertexColor(0, 0, 0) end
  for _, b in ipairs({ "ButtonFrameUpButton", "ButtonFrameDownButton" }) do
    local button = _G[name .. b]
    if button then
      button:Hide()
      hooksecurefunc(button, "Show", button.Hide)
    end
  end
  local tab = _G[name .. "Tab"]
  if tab then skinTab(tab) end
  local box = _G[name .. "EditBox"]
  if box then
    for _, part in ipairs(EDIT_ART) do clear(name .. "EditBox" .. part) end
    box:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8",
      edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
    box:SetBackdropColor(0, 0, 0, 0.6)
    box:SetBackdropBorderColor(0.35, 0.35, 0.35, 1)
  end
end

function ChatUI:ApplySkin()
  for i = 1, _G["NUM_CHAT_WINDOWS"] do skinFrame(i) end
  if _G["FCF_SetWindowColor"] then
    hooksecurefunc("FCF_SetWindowColor", function(frame)
      local bg = frame and _G[(frame:GetName() or "") .. "Background"]
      if bg then bg:SetVertexColor(0, 0, 0) end
    end)
  end
  if _G["FCFTab_UpdateColors"] then
    hooksecurefunc("FCFTab_UpdateColors", function(tab, selected)
      if tab and tab.bmfLine then
        if selected then tab.bmfLine:Show() else tab.bmfLine:Hide() end
      end
    end)
  end
end

local function tellTarget(msg)
  if not UnitIsPlayer("target") then
    print("|cff3fa7ffBetterMoPFrames|r: /wtarget needs a player target.")
    return
  end
  local name, realm = UnitName("target")
  if realm and realm ~= "" then name = name .. "-" .. realm end
  SendChatMessage(msg, "WHISPER", nil, name)
end

function ChatUI:Build()
  if self.history then return end
  self.history = {}
  for i = 1, _G["NUM_CHAT_WINDOWS"] do setupFrame(i) end
  if opt("skin") then self:ApplySkin() end
  local addFilter = _G["ChatFrame_AddMessageEventFilter"]
  for _, event in ipairs(URL_EVENTS) do addFilter(event, urlFilter) end
  catchUrls()
  SLASH_BETTERMOPFRAMESTT1 = "/wtarget"
  SlashCmdList.BETTERMOPFRAMESTT = tellTarget
  self:Refresh()
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  if ChatUI:Active() then ChatUI:Build() end
end)
for _, method in ipairs({ "Set", "Reset" }) do
  hooksecurefunc(ns.UF, method, function(_, key) if key == "chat" then ChatUI:Refresh() end end)
end
hooksecurefunc(ns.UF, "OnProfileChanged", function() ChatUI:Refresh() end)
