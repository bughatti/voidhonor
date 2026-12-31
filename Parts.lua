----------------------------------------------------------------------
-- VoidHonor parts (grouping 5 of 12-20: VoidHonor = PvP rank + Bounties; 2026-12-30). VoidBounty moved in on 11-27, before
-- parts existed, so nothing could be switched off. The user, 12-30: "we can't have the same issue as the sigil, things
-- need to be able to be cut off when needed" -> each part has a checkbox, and an off part runs and shows nothing.
--
--   pvp     Rank, season & battlegrounds: Core.lua (rank, cap, "did it count", match log), the battleground box + timers,
--           the Honor shop, PvP quests, their data. (The box needs Core's match state, so they are one part.)
--   bounty  Bounties (world PvP): Bounty\*.lua, and the network files (only Bounties use them here).
--
-- On / off saved per character (VoidHonorCharDB.parts); a change takes a /reload. The first time (no choice saved yet):
--   pvp     on for someone who already used VoidHonor (VoidHonorDB holds data from before), OFF for a fresh install
--   bounty  on if this character had world PvP before (VoidHonorBountyCharDB or the old VoidBounty on), else OFF
-- WoW Forever only (VoidHonor's TOC is 16001 only).
----------------------------------------------------------------------
local _, ns = ...

local M = {}
ns.Parts = M
VoidHonorParts = M   -- (the Void hub's Parts page reads it)

M.PARTS = {
    { key = "pvp", label = "PvP: rank & battlegrounds", icon = "Interface\\Icons\\INV_BannerPVP_02",
      desc = "Your rank and this week's cap, did it count, the battleground box and timers, the Honor shop, PvP quests." },
    { key = "bounty", label = "Bounties (world PvP)", old = "VoidBounty", icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
      desc = "Enemies nearby, who killed you, blood debts and sightings shared with your side." },
}
M.partRunning, M.partStart = {}, {}

local function me() return (UnitGUID and UnitGUID("player")) or (UnitName and UnitName("player")) end
local function addonEnabled(name)
    if not (C_AddOns and C_AddOns.GetAddOnEnableState) then return false end
    local ok, st = pcall(C_AddOns.GetAddOnEnableState, name, me())
    return ok and (tonumber(st) or 0) > 0
end

local function charParts()
    VoidHonorCharDB = type(VoidHonorCharDB) == "table" and VoidHonorCharDB or {}
    if type(VoidHonorCharDB.parts) ~= "table" then VoidHonorCharDB.parts = {} end
    return VoidHonorCharDB.parts
end

-- the old FULL VoidBounty addon is running (it loads first: OptionalDeps): it runs world PvP, the copy here waits
M.oldBounty = rawget(_G, "VoidBountyHub") ~= nil and not rawget(_G, "VoidBountyStub")
M.OLD_RUNNING = { bounty = M.oldBounty }

function M:PartByKey(key) for _, p in ipairs(M.PARTS) do if p.key == key then return p end end end

function M:PartState(p)
    if M.OLD_RUNNING[p.key] then return { wanted = true, running = true, where = "old" } end
    return { wanted = charParts()[p.key] == true, running = M.partRunning[p.key] and true or false,
             where = "inside", start = M.partStart[p.key] }
end
function M:SetPartWanted(p, on) if not M.OLD_RUNNING[p.key] then charParts()[p.key] = on and true or false end end
function M:PartChanged(s) return s.where == "inside" and s.start ~= nil and s.wanted ~= s.start end
function M:PartsPending()
    local n = 0
    for _, p in ipairs(M.PARTS) do if M:PartChanged(M:PartState(p)) then n = n + 1 end end
    return n
end

local function has(t) return type(t) == "table" and next(t) ~= nil end

function M:OnLoadParts()
    local parts = charParts()
    if parts.pvp == nil then parts.pvp = has(VoidHonorDB) end
    if parts.bounty == nil then parts.bounty = has(VoidHonorBountyCharDB) or addonEnabled("VoidBounty") end
    for _, p in ipairs(M.PARTS) do
        M.partRunning[p.key] = parts[p.key] and not M.OLD_RUNNING[p.key] and true or false
        M.partStart[p.key] = parts[p.key] and true or false
    end
    -- the flags the files read on their first statements
    ns.pvpOff = not M.partRunning.pvp                 -- Core, BgBox, BgTimers, Shop, Quests, VendorData, QuestData
    ns.bountyOff = not M.partRunning.bounty           -- Bounty\*.lua (also true while the old full VoidBounty runs)
    ns.netOff = ns.bountyOff                          -- the shared network files: only Bounties use them here
end
M:OnLoadParts()

-- A fresh install starts with every part off (the VoidBags rule): say once per character where to turn them on
if ns.pvpOff and ns.bountyOff and not M.oldBounty and not VoidHonorCharDB.partsNoticed then
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_LOGIN")
    f:SetScript("OnEvent", function(self)
        self:UnregisterAllEvents()
        C_Timer.After(6, function()
            VoidHonorCharDB.partsNoticed = time and time() or true
            print("|cff00c7ffVoidHonor|r: every part is off on this character. Turn on PvP or Bounties on VoidHonor's Parts page (the Void hub, minimap button), then reload.")
        end)
    end)
end
