-- The smaller Blizzard windows in DragonUI's look (modules/gamemenu, questdialog, taxiframe, dressupframe,
-- inspectframe, mail, merchant; MIT, (c) NeticSoul), with DragonflightUI's MoP fixes for the quest log and
-- trade window (Mixin/UI.mixin.lua, MIT, (c) Karl-Heinz Schneider). One check per window; chrome is ns.Chrome.
-- Each Dialogs/<Window>.lua sets DialogsUI.handlers[key] = function(ledger, frame) that styles the window and
-- records how to undo it in the ledger, so a check turned off puts the stock window back.
local _, ns = ...

local DialogsUI = ns:NewModule("DialogsUI", { enabled = true })
ns.DialogsUI = DialogsUI
DialogsUI.handlers = {}
-- refreshers[key](frame): re-reads a styled window's options after a settings change.
DialogsUI.refreshers = {}

local BLOCKERS = { "ElvUI", "Tukui", "Aurora" }
function DialogsUI:Blocker()
  for _, name in ipairs(BLOCKERS) do
    if IsAddOnLoaded(name) then return name end
  end
end
function DialogsUI:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end

-- addon: the load-on-demand Blizzard addon that builds the frame (FrameXML-18414).
-- Mail and merchant already get their chrome from WindowsUI; these checks cover only what is inside.
local WINDOWS = {
  { key = "gameMenu", frame = "GameMenuFrame", label = "Game menu" },
  { key = "quest", frame = "QuestFrame", label = "Quest and gossip windows" },
  { key = "questLog", frame = "QuestLogFrame", label = "Quest log" },
  { key = "taxi", frame = "TaxiFrame", label = "Flight map" },
  { key = "dressUp", frame = "DressUpFrame", label = "Dressing room" },
  { key = "inspect", frame = "InspectFrame", label = "Inspect window", addon = "Blizzard_InspectUI" },
  { key = "trade", frame = "TradeFrame", label = "Trade window" },
  { key = "mail", frame = "MailFrame", label = "Mail: Open All button" },
  { key = "merchant", frame = "MerchantFrame", label = "Merchant: sell junk button and buyback undo" },
}
DialogsUI.WINDOWS = WINDOWS

local defaults, entries = {}, {}
for _, w in ipairs(WINDOWS) do
  defaults[w.key] = true
  entries[#entries + 1] = { key = "windows." .. w.key, kind = "check", label = w.label, group = "features", scope = "look" }
end
entries[#entries + 1] = { key = "options.dressUpBackdrop", kind = "select", label = "Dressing room backdrop",
  group = "features", scope = "look",
  choices = { { value = "race", label = "By race (5.4.8)" }, { value = "class", label = "By class (retail)" } } }
for _, o in ipairs({ { "autoSellJunk", "Sell junk at merchants" }, { "autoRepair", "Repair at merchants" },
  { "autoRepairGuild", "Repair with guild funds first" },
  { "skipGossip", "Skip gossip when there is only one option (hold Shift to stop)" } }) do
  entries[#entries + 1] = { key = "options." .. o[1], kind = "check", label = o[2], group = "features", scope = "look" }
end
ns.UF:RegisterSkin({ key = "dialogs", module = "DialogsUI", label = "Dialogs", defaults = { windows = defaults,
  options = { dressUpBackdrop = "race", autoSellJunk = false, autoRepair = false, autoRepairGuild = false,
    skipGossip = false } } })
ns.Settings:Register("dialogs", entries)

function DialogsUI:Option(key) return ns.UF:Get("dialogs", "options." .. key) end
function DialogsUI:On(key)
  return self:Active() and self.ledgers[key] ~= nil
end

-- Undo log for one window: what it saves first is what Run puts back.
local Ledger = {}
Ledger.__index = Ledger

function DialogsUI.NewLedger()
  return setmetatable({ steps = {}, alphas = {}, points = {}, sizes = {} }, Ledger)
end

function Ledger:Undo(fn) self.steps[#self.steps + 1] = fn end

-- Hidden by alpha: Blizzard Show()s its own regions but never sets their alpha.
function Ledger:Alpha(region, alpha)
  if not region then return end
  if self.alphas[region] == nil then self.alphas[region] = region:GetAlpha() end
  region:SetAlpha(alpha)
end

function Ledger:Keep(region)
  if region and not self.points[region] then
    local saved = {}
    for i = 1, region:GetNumPoints() do saved[i] = { region:GetPoint(i) } end
    self.points[region] = saved
  end
  return region
end

function Ledger:Point(region, ...)
  if not region then return end
  self:Keep(region)
  region:ClearAllPoints()
  region:SetPoint(...)
end

function Ledger:AddPoint(region, ...)
  self:Keep(region)
  region:SetPoint(...)
end

function Ledger:Size(region, w, h)
  if not region then return end
  if not self.sizes[region] then self.sizes[region] = { region:GetWidth(), region:GetHeight() } end
  region:SetSize(w, h)
end

-- One of our own regions: shown now, hidden again on undo.
function Ledger:Own(region)
  region:Show()
  self:Undo(function() region:Hide() end)
  return region
end

function Ledger:Run()
  for i = #self.steps, 1, -1 do self.steps[i]() end
  for region, alpha in pairs(self.alphas) do region:SetAlpha(alpha) end
  for region, saved in pairs(self.points) do
    region:ClearAllPoints()
    for _, p in ipairs(saved) do region:SetPoint(unpack(p)) end
  end
  for region, size in pairs(self.sizes) do region:SetSize(size[1], size[2]) end
end

DialogsUI.ledgers = {}

local function run(frame, key, fn)
  if frame:IsProtected() then ns.Secure:Run("dialogs:" .. key, fn) else fn() end
end

function DialogsUI:Refresh(w)
  local frame, handler = _G[w.frame], self.handlers[w.key]
  if not (frame and handler) then return end
  run(frame, w.key, function()
    local want = self:Active() and ns.UF:Get("dialogs", "windows." .. w.key)
    local ledger = self.ledgers[w.key]
    if want and not ledger then
      ledger = DialogsUI.NewLedger()
      self.ledgers[w.key] = ledger
      handler(ledger, frame)
    elseif not want and ledger then
      self.ledgers[w.key] = nil
      ledger:Run()
    elseif want and self.refreshers[w.key] then
      self.refreshers[w.key](frame)
    end
  end)
end

function DialogsUI:RefreshAll()
  if not self.ready then return end
  for _, w in ipairs(WINDOWS) do
    if not w.addon or IsAddOnLoaded(w.addon) then self:Refresh(w) end
  end
end

-- C_Timer does not exist on 5.4.8: one hidden frame runs every pending delay.
local timer = CreateFrame("Frame")
timer:Hide()
DialogsUI.timer = timer
local pending = {}
timer:SetScript("OnUpdate", function(self, elapsed)
  local due = {}
  for i = #pending, 1, -1 do
    local p = pending[i]
    p.left = p.left - elapsed
    if p.left <= 0 then
      table.remove(pending, i)
      due[#due + 1] = p.fn
    end
  end
  if #pending == 0 then self:Hide() end
  for i = #due, 1, -1 do due[i]() end
end)

function DialogsUI:After(seconds, fn)
  pending[#pending + 1] = { left = seconds, fn = fn }
  timer:Show()
end

function DialogsUI:Print(text)
  DEFAULT_CHAT_FRAME:AddMessage("|cff3fc7ebBetterMoPFrames|r: " .. text)
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  DialogsUI.ready = true
  DialogsUI:RefreshAll()
end)
ns:RegisterEvent("ADDON_LOADED", function(_, addon)
  if not DialogsUI.ready then return end
  for _, w in ipairs(WINDOWS) do
    if w.addon == addon then DialogsUI:Refresh(w) end
  end
end)

-- GossipFrame_OnEvent (build 18414) already takes a lone non-talk option; this adds the lone talk option.
ns:RegisterEvent("GOSSIP_SHOW", function()
  if not (DialogsUI:Active() and DialogsUI:Option("skipGossip")) or IsShiftKeyDown() or ForceGossip() then return end
  if GetNumGossipAvailableQuests() > 0 or GetNumGossipActiveQuests() > 0 or GetNumGossipOptions() ~= 1 then return end
  if select(2, GetGossipOptions()) == "gossip" then SelectGossipOption(1) end
end)

hooksecurefunc(ns.UF, "Restyle", function(_, key)
  if key == "dialogs" then DialogsUI:RefreshAll() end
end)
hooksecurefunc(ns.UF, "OnProfileChanged", function() DialogsUI:RefreshAll() end)
