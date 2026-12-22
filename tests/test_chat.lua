local T = {}

local function boot(load, before)
  local a = load()
  local G = a.G
  G.NUM_CHAT_WINDOWS = 2
  for i = 1, 2 do
    local frame = a.world:MakeFrame("ChatFrame" .. i)
    frame.lines = {}
    function frame:AddMessage(text) self.lines[#self.lines + 1] = text end
    function frame:ScrollToTop() self.at = "top" end
    function frame:ScrollToBottom() self.at = "bottom" end
    frame:SetScript("OnHyperlinkClick", function(_, link) a.blizzardLink = link end)
    if i == 1 then
      local ref = a.world:MakeFrame("ItemRefTooltip")
      function ref:SetHyperlink(link)
        if link:sub(1, 4) == "url:" then error("Unknown link type") end
        self.hyperlink = link
      end
    end
    frame:SetScript("OnMouseWheel", function() a.blizzardWheel = true end)
    a.world:MakeFrame("ChatFrame" .. i .. "Tab")
    for _, part in ipairs({ "Background", "TopLeftTexture", "BottomTexture", "TabLeft", "TabMiddle",
      "TabSelectedMiddle", "TabHighlightMiddle", "ButtonFrameBackground", "EditBoxLeft", "EditBoxMid",
      "EditBoxFocusMid" }) do
      a.world:MakeTexture("ChatFrame" .. i .. part):SetTexture("Interface\\ChatFrame\\" .. part)
    end
    for _, b in ipairs({ "ButtonFrameUpButton", "ButtonFrameDownButton", "ButtonFrameBottomButton" }) do
      a.world:MakeFrame("ChatFrame" .. i .. b):Show()
    end
    local box = a.world:MakeFrame("ChatFrame" .. i .. "EditBox")
    box:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", -5, -2)
  end
  a.filters, a.classColor, a.sent = {}, {}, {}
  G.FCFTab_UpdateColors = function() end
  G.FCF_SetWindowColor = function(frame, r, g, b) G[frame:GetName() .. "Background"]:SetVertexColor(r, g, b) end
  G.ChatFrame_AddMessageEventFilter = function(event, fn) a.filters[event] = fn end
  G.ToggleChatColorNamesByClassGroup = function(on, group) a.classColor[group] = on end
  G.CHAT_CONFIG_CHAT_LEFT = { { type = "SAY" }, { type = "GUILD" }, { type = "SYSTEM", noClassColor = 1 } }
  G.SendChatMessage = function(msg, kind, _, target) a.sent[#a.sent + 1] = { msg, kind, target } end
  G.UnitIsPlayer = function(unit) return unit == "target" and a.targetName ~= nil end
  local unitName = G.UnitName
  G.UnitName = function(unit)
    if unit == "target" then return a.targetName, a.targetRealm end
    return unitName(unit)
  end
  if before then before(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

local function filtered(a, msg)
  local blocked, out = a.filters.CHAT_MSG_SAY(nil, "CHAT_MSG_SAY", msg, "Someone")
  assert(not blocked, "filter blocked a message")
  return out
end

function T.class_colours_turned_on(load)
  local a = boot(load)
  assert(a.classColor.SAY and a.classColor.GUILD and a.classColor.CHANNEL1, "class colours not switched on")
  assert(a.classColor.SYSTEM == nil, "a type without class colours was touched")
end

function T.url_filter_wraps_urls(load)
  local a = boot(load)
  local out = filtered(a, "see https://example.com/a?b=1 now")
  assert(out and out:find("|Hurl:https://example.com/a?b=1|h", 1, true), "scheme url not linked: " .. tostring(out))
  out = filtered(a, "go to www.wowhead.com.")
  assert(out and out:find("|Hurl:www.wowhead.com|h", 1, true), "www url not linked or kept the dot: " .. tostring(out))
end

function T.url_filter_leaves_plain_text(load)
  local a = boot(load)
  local coloured = filtered(a, "|cffff0000www.foo.com|r")
  assert(coloured == "|cffff0000|cff3fa7ff|Hurl:www.foo.com|h[www.foo.com]|h|r|r", "colour code mangled: " .. tostring(coloured))
  for _, msg in ipairs({ "lol...ok", "3.5 dps", "|cffa335ee|Hitem:19019:0|h[Thunderfury.Blessed]|h|r", "" }) do
    assert(filtered(a, msg) == nil, "changed a message without a url: " .. msg)
  end
  local out = filtered(a, "|cffa335ee|Hitem:1:0|h[Sword]|h|r on www.wowhead.com")
  assert(out:find("|Hitem:1:0|h[Sword]|h", 1, true), "item link damaged")
  a.ns.UF:Set("chat", "options.urls", false, "look")
  assert(filtered(a, "www.wowhead.com") == nil, "url linked with the option off")
end

-- Review 2026-12-22: wrapping the chat frame's OnHyperlinkClick tainted player-name menus, so the
-- url is caught at ItemRefTooltip:SetHyperlink, where the client would raise "Unknown link type".
function T.url_click_opens_copy_box(load)
  local a = boot(load)
  local frame = a.G.ChatFrame1
  local blizzard = frame:GetScript("OnHyperlinkClick")
  local G = a.G
  G.SetItemRef = function(link)
    if link:sub(1, 7) == "player:" then a.blizzardLink = link return end
    G.ItemRefTooltip:Show()
    G.ItemRefTooltip:SetHyperlink(link)
  end
  assert(frame:GetScript("OnHyperlinkClick") == blizzard, "chat frame link handler replaced")
  G.SetItemRef("url:www.wowhead.com", "[www.wowhead.com]", "LeftButton")
  local box = a.ns.ChatUI.copy
  assert(box and box:IsShown() and box.edit.text == "www.wowhead.com", "copy box not shown with the url")
  assert(box.Content, "copy box lacks the options window chrome")
  assert(not G.ItemRefTooltip:IsShown(), "empty item tooltip left open")
  G.SetItemRef("item:1:0", "[Sword]", "LeftButton")
  assert(G.ItemRefTooltip.hyperlink == "item:1:0", "item link lost")
end

function T.copy_window_collects_lines(load)
  local a = boot(load)
  local frame = a.G.ChatFrame1
  frame:AddMessage("one")
  frame:AddMessage("two")
  a.G.ChatFrame1Tab:GetScript("OnDoubleClick")(a.G.ChatFrame1Tab)
  local box = a.ns.ChatUI.copy
  assert(box:IsShown() and box.edit.text == "one\ntwo", "copy window text wrong: " .. tostring(box.edit.text))
end

function T.shift_wheel_jumps(load)
  local a = boot(load)
  local frame = a.G.ChatFrame1
  a.world.shift = true
  frame:GetScript("OnMouseWheel")(frame, 1)
  assert(frame.at == "top", "shift + wheel up did not jump to the top")
  frame:GetScript("OnMouseWheel")(frame, -1)
  assert(frame.at == "bottom", "shift + wheel down did not jump to the bottom")
  assert(a.blizzardWheel, "Blizzard's scroll lost")
end

function T.edit_box_above(load)
  local a = boot(load)
  a.ns.UF:Set("chat", "options.editTop", true, "look")
  local p, rel, rp = a.G.ChatFrame1EditBox:GetPoint(1)
  assert(p == "BOTTOMLEFT" and rel == a.G.ChatFrame1 and rp == "TOPLEFT", "edit box not above the chat")
  a.ns.UF:Set("chat", "options.editTop", false, "look")
  p, rel, rp = a.G.ChatFrame1EditBox:GetPoint(1)
  assert(p == "TOPLEFT" and rp == "BOTTOMLEFT", "edit box not back below the chat")
end

function T.tt_whispers_target(load)
  local a = boot(load)
  a.targetName, a.targetRealm = "Friend", "Other"
  assert(a.G.SLASH_BETTERMOPFRAMESTT1 == "/wtarget", "command not /wtarget (Details' TinyThreat owns /tt)")
  a.G.SlashCmdList.BETTERMOPFRAMESTT("hi there")
  local s = a.sent[1]
  assert(s and s[1] == "hi there" and s[2] == "WHISPER" and s[3] == "Friend-Other", "/tt did not whisper the target")
end

function T.chat_untouched_when_module_off(load)
  local a = boot(load, function(a) a.G.IsAddOnLoaded = function(n) return n == "Prat-3.0" end end)
  assert(next(a.filters) == nil, "filters added with Prat loaded")
  assert(next(a.classColor) == nil, "class colours changed with Prat loaded")
end

local SKINNED = { "TopLeftTexture", "BottomTexture", "TabLeft", "TabMiddle", "TabSelectedMiddle",
  "TabHighlightMiddle", "ButtonFrameBackground", "EditBoxLeft", "EditBoxMid", "EditBoxFocusMid" }

function T.chat_skin_clears_stock_art(load)
  local a = boot(load)
  for _, part in ipairs(SKINNED) do
    assert(a.G["ChatFrame1" .. part]:GetTexture() == nil, "stock art kept: " .. part)
  end
  assert(not a.G.ChatFrame1ButtonFrameUpButton:IsShown(), "scroll up button shown")
  assert(not a.G.ChatFrame1ButtonFrameDownButton:IsShown(), "scroll down button shown")
  assert(a.G.ChatFrame1ButtonFrameBottomButton:IsShown(), "jump-to-bottom button hidden")
  assert(a.G.ChatFrame1EditBox.backdrop, "edit box has no frame")
end

function T.chat_skin_background_stays_dark(load)
  local a = boot(load)
  a.G.FCF_SetWindowColor(a.G.ChatFrame1, 1, 0, 0)
  local r, g, b = a.G.ChatFrame1Background:GetVertexColor()
  assert(r == 0 and g == 0 and b == 0, "background not dark")
end

function T.chat_skin_underlines_selected_tab(load)
  local a = boot(load)
  local tab = a.G.ChatFrame1Tab
  a.G.FCFTab_UpdateColors(tab, true)
  assert(tab.bmfLine and tab.bmfLine:IsShown(), "selected tab not underlined")
  a.G.FCFTab_UpdateColors(tab, false)
  assert(not tab.bmfLine:IsShown(), "unselected tab underlined")
end

function T.chat_skin_left_alone_when_module_off(load)
  local a = boot(load, function(a) a.G.IsAddOnLoaded = function(n) return n == "Prat-3.0" end end)
  assert(a.G.ChatFrame1TopLeftTexture:GetTexture() ~= nil, "skinned with Prat loaded")
end

-- BetterBlizzFrames spam filters and chat buttons (package E) ------------------------------------

local function spamBoot(load, extra)
  return boot(load, function(a)
    a.all = {}
    a.G.ChatFrame_AddMessageEventFilter = function(event, fn)
      a.all[event] = a.all[event] or {}
      table.insert(a.all[event], fn)
      a.filters[event] = a.filters[event] or fn
    end
    a.G.ERR_LEARN_SPELL_S = "You have learned a new spell: %s."
    a.G.ERR_GROUP_DISBANDED = "Your group has been disbanded."
    a.G.CHAT_YELL_UNKNOWN = "yells at his team members."
    a.G.DURABILITYDAMAGE_DEATH = "Your equipped items suffer a %d%% durability loss."
    a.G.IsActiveBattlefieldArena = function() return a.arena end
    for _, name in ipairs({ "ChatFrameMenuButton", "FriendsMicroButton" }) do a.world:MakeFrame(name):Show() end
    if extra then extra(a) end
  end)
end

local function blocked(a, event, msg)
  for _, fn in ipairs(a.all[event] or {}) do
    if fn(a.G.ChatFrame1, event, msg, "Someone") == true then return true end
  end
  return false
end

function T.spam_filters_off_by_default(load)
  local a = spamBoot(load)
  assert(not blocked(a, "CHAT_MSG_SYSTEM", "You have learned a new spell: Fireball."), "filtered by default")
end

function T.spam_filters_each_kind(load)
  local a = spamBoot(load)
  for _, k in ipairs({ "talent", "system", "emote", "gladius", "arenaNpc", "durability" }) do
    a.ns.UF:Set("chat", "filters." .. k, true, "look")
  end
  assert(blocked(a, "CHAT_MSG_SYSTEM", "You have learned a new spell: Fireball."), "talent spam kept")
  assert(blocked(a, "CHAT_MSG_SYSTEM", "Your group has been disbanded."), "system spam kept")
  assert(not blocked(a, "CHAT_MSG_SYSTEM", "Welcome to the realm."), "plain system text filtered")
  assert(blocked(a, "CHAT_MSG_TEXT_EMOTE", "Orc yells at his team members."), "emote spam kept")
  assert(blocked(a, "CHAT_MSG_PARTY", "LOW HEALTH: Bob"), "Gladius spam kept")
  assert(not blocked(a, "CHAT_MSG_PARTY", "low health on me, heal pls"), "party talk filtered")
  assert(not blocked(a, "CHAT_MSG_MONSTER_SAY", "Fight!"), "NPC talk filtered outside arena")
  a.arena = 1
  assert(blocked(a, "CHAT_MSG_MONSTER_SAY", "Fight!"), "arena NPC talk kept")
  assert(blocked(a, "CHAT_MSG_COMBAT_MISC_INFO", "Your equipped items suffer a 10% durability loss."),
    "durability line kept")
end

function T.spam_pattern_from_format(load)
  local a = spamBoot(load)
  local p = a.ns.ChatUI.Pattern("You have learned a new spell: %s.")
  assert(("You have learned a new spell: Arcane Blast."):find(p), "pattern does not match: " .. p)
  assert(not ("You have learned a new spell: X!"):find(p), "dot not literal")
end

function T.chat_buttons_hide_and_show_on_hover(load)
  local a = spamBoot(load)
  a.ns.UF:Set("chat", "options.hideButtons", true, "look")
  local menu = a.G.ChatFrameMenuButton
  assert(menu:GetAlpha() == 0, "menu button shown")
  assert(a.G.ChatFrame1ButtonFrameBottomButton:GetAlpha() == 0, "bottom button shown")
  menu:GetScript("OnEnter")(menu)
  assert(menu:GetAlpha() == 1, "not shown on hover")
  menu:GetScript("OnLeave")(menu)
  assert(menu:GetAlpha() == 0, "not hidden after hover")
  a.ns.UF:Set("chat", "options.hideButtons", false, "look")
  assert(a.G.FriendsMicroButton:GetAlpha() == 1, "friends button not back")
end

-- BBF easyDarnassian.lua: /d speaks in Darnassian (language 2) on the edit box's channel.
function T.slash_d_speaks_darnassian(load)
  local a = boot(load, function(a)
    a.sent = {}
    a.G.SendChatMessage = function(...) a.sent[#a.sent + 1] = { ... } end
    a.G.GetNumLanguages = function() return 2 end
    a.G.GetLanguageByIndex = function(i) if i == 1 then return "Common", 7 end return "Darnassian", 2 end
    a.G.SubstituteChatMessageBeforeSend = function(m) return m end
    a.G.ChatEdit_SetLastToldTarget = function() end
  end)
  local box = a.world:MakeFrame(nil)
  box:SetAttribute("chatType", "WHISPER")
  box:SetAttribute("tellTarget", "Elune")
  local handler = a.G.SlashCmdList.BETTERMOPFRAMESDARNASSIAN
  assert(a.G.SLASH_BETTERMOPFRAMESDARNASSIAN1 == "/d" and handler, "no /d command")
  handler("Ishnu-alah", box)
  assert(#a.sent == 0, "spoke with the option off")
  a.ns.UF:Set("chat", "options.darnassian", true, "look")
  handler("Ishnu-alah", box)
  local m = a.sent[1]
  assert(m and m[1] == "Ishnu-alah" and m[2] == "WHISPER" and m[3] == 2 and m[4] == "Elune", "not a Darnassian whisper")
  a.G.GetNumLanguages = function() return 1 end
  handler("Ishnu-alah", box)
  assert(#a.sent == 1, "spoke a language the character does not know")
end

return T
