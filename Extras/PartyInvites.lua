-- Accepts party invites from friends or guild members: DragonUI's autoaccept.lua (MIT, (c) NeticSoul).
-- Accepted through the popup's own OnAccept, since its OnHide declines a bare AcceptGroup().
local _, ns = ...

local PartyInvites = ns.Extras.Module("PartyInvites", true)
local DIALOGS = { "PARTY_INVITE", "PARTY_INVITE_XREALM" }

ns.UF:RegisterSkin({ key = "partyInvites", module = "PartyInvites", label = "Party invites",
  defaults = { options = { friends = false, guild = false } } })
ns.Settings:Register("partyInvites", {
  { key = "options.friends", kind = "check", label = "Accept invites from friends", group = "features", scope = "look" },
  { key = "options.guild", kind = "check", label = "Accept invites from guild members", group = "features",
    scope = "look" },
})
local function opt(key) return ns.UF:Get("partyInvites", "options." .. key) end

-- Names cannot hold "-", so anything from the first one on is the realm.
local function baseName(name)
  if type(name) ~= "string" then return nil end
  return (name:match("^([^%-]+)") or name):lower()
end

local function isFriend(name)
  for i = 1, GetNumFriends() do
    if baseName(GetFriendInfo(i)) == name then return true end
  end
  return false
end

local function inGuild(name)
  if not IsInGuild() then return false end
  for i = 1, GetNumGuildMembers() do
    if baseName(GetGuildRosterInfo(i)) == name then return true end
  end
  return false
end

local function acceptVisible()
  for _, which in ipairs(DIALOGS) do
    local info = StaticPopupDialogs[which]
    local popup = info and StaticPopup_FindVisible(which)
    if popup then
      info.OnAccept(popup)
      popup:Hide()
      return true
    end
  end
  return false
end

-- UIParent may show the popup after this handler runs, so a miss retries on the next frame.
PartyInvites.later = ns.Extras.After(0, acceptVisible)

ns:RegisterEvent("PARTY_INVITE_REQUEST", function(_, inviter)
  local name = baseName(inviter)
  if not (PartyInvites:Active() and name) then return end
  if not ((opt("friends") and isFriend(name)) or (opt("guild") and inGuild(name))) then return end
  if not acceptVisible() then PartyInvites.later:Start() end
end)

-- The friend and guild lists are empty until asked for.
function PartyInvites:FillCaches()
  if not self:Active() then return end
  if opt("friends") then ShowFriends() end
  if opt("guild") and IsInGuild() then GuildRoster() end
end

ns:RegisterEvent("PLAYER_LOGIN", function() PartyInvites:FillCaches() end)
ns.Extras.OnChange("partyInvites", function() PartyInvites:FillCaches() end)
