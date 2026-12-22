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
  defaults = { options = { classColors = true, urls = true, copy = true, wheel = true, editTop = false } },
})
ns.Settings:Register("chat", {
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
  local text = msg:gsub("|H.-|h.-|h", function(link)
    kept[#kept + 1] = link
    return "\001" .. #kept .. "\002"
  end)
  text = text:gsub("[^%s|\001\002]+", function(word)
    local url, tail = word:match("^(.-)([%.,!%?%)]*)$")
    if url == "" or not isUrl(url) then return nil end
    changed = true
    return ("|cff3fa7ff|Hurl:%s|h[%s]|h|r%s"):format(url, url, tail)
  end)
  if not changed then return nil end
  return (text:gsub("\001(%d+)\002", function(i) return kept[tonumber(i)] end))
end

local function urlFilter(_, _, msg, ...)
  if not opt("urls") then return end
  local out = ChatUI.Linkify(msg)
  if out then return false, out, ... end
end

function ChatUI:CopyBox()
  if self.copy then return self.copy end
  local box = CreateFrame("Frame", "BetterMoPFramesChatCopy", UIParent)
  box:SetSize(520, 360)
  box:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  box:SetFrameStrata("DIALOG")
  box:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 } })
  local scroll = CreateFrame("ScrollFrame", "BetterMoPFramesChatCopyScroll", box, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", box, "TOPLEFT", 12, -28)
  scroll:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -32, 12)
  local edit = CreateFrame("EditBox", nil, scroll)
  edit:SetMultiLine(true)
  edit:SetAutoFocus(false)
  edit:SetFontObject(_G["ChatFontNormal"])
  edit:SetWidth(470)
  edit:SetScript("OnEscapePressed", function() box:Hide() end)
  scroll:SetScrollChild(edit)
  local close = CreateFrame("Button", nil, box, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", box, "TOPRIGHT", 0, 0)
  table.insert(_G["UISpecialFrames"], "BetterMoPFramesChatCopy")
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
  -- The client raises "Unknown link type" on url: links, so they are taken before Blizzard's handler.
  local blizzard = frame:GetScript("OnHyperlinkClick")
  frame:SetScript("OnHyperlinkClick", function(self, link, text, button)
    if type(link) == "string" and link:sub(1, 4) == "url:" then
      ChatUI:ShowCopy(link:sub(5))
      return
    end
    if blizzard then return blizzard(self, link, text, button) end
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

local function tellTarget(msg)
  if not UnitIsPlayer("target") then
    print("|cff3fa7ffBetterMoPFrames|r: /tt needs a player target.")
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
  local addFilter = _G["ChatFrame_AddMessageEventFilter"]
  for _, event in ipairs(URL_EVENTS) do addFilter(event, urlFilter) end
  SLASH_BETTERMOPFRAMESTT1 = "/tt"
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
