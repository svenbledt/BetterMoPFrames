local _, ns = ...

local order, jobs = {}, {}

ns.Secure = {}

-- Changes to protected frames throw in combat; queue them by key so only the
-- latest request per key runs once combat ends.
function ns.Secure:Run(key, fn)
  if not InCombatLockdown() then
    fn()
    return true
  end
  if not jobs[key] then order[#order + 1] = key end
  jobs[key] = fn
  return false
end

function ns.Secure:Pending()
  return #order
end

ns:RegisterEvent("PLAYER_REGEN_ENABLED", function()
  local keys, queued = order, jobs
  order, jobs = {}, {}
  for _, key in ipairs(keys) do
    local ok, err = pcall(queued[key])
    if not ok then geterrorhandler()(err) end
  end
end)
