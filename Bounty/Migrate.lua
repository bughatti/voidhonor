----------------------------------------------------------------------
-- VoidBounty lives in VoidHonor now (the user, 2026-11-27: "fold it in, migrate the data").
--
-- Which copy runs: the old full VoidBounty addon (0.4.x) still carries this code. While it is loaded, it runs and
-- VoidHonor's copy stays off (ns.bountyOff: every Bounty/*.lua returns at its first line), so nothing runs twice
-- (two alert boxes, two network members). VoidBounty 0.5.0 is a stub: it only keeps its saved data and says where
-- things went (VoidBountyStub = true). With the stub, or with no VoidBounty at all, VoidHonor's copy runs.
-- VoidBounty loads first (## OptionalDeps: VoidBounty), so this is known here.
--
-- The data: VoidBounty's saved file (VoidBountyDB, VoidBountyCharDB) can only be read while VoidBounty is installed
-- and on. The first time both load, VoidHonor copies it into its own (VoidHonorBountyDB, VoidHonorBountyCharDB),
-- once per account and once per character, and marks the old data as moved (the stub then stops telling the player).
-- Anything VoidHonor already has is kept; lists keyed by player (sightings, blood debts, tracked) are merged.
----------------------------------------------------------------------
local ADDON, ns = ...

if ns.bountyOff == nil then ns.bountyOff = rawget(_G, "VoidBountyHub") ~= nil and not rawget(_G, "VoidBountyStub") end   -- (Parts.lua decides it since 12-30)
if ns.bountyOff == true then return end   -- VoidHonor Parts.lua: the Bounties part is off, or the full VoidBounty runs it

local function copy(v, seen)
    if type(v) ~= "table" then return v end
    seen = seen or {}
    if seen[v] then return seen[v] end
    local t = {}
    seen[v] = t
    for k, x in pairs(v) do t[copy(k, seen)] = copy(x, seen) end
    return t
end

-- old -> new: missing keys copied; tables keyed by player merged one level down
local MERGE = { seen = true, marked = true, track = true }
local function merge(new, old)
    for k, v in pairs(old) do
        if new[k] == nil then
            new[k] = copy(v)
        elseif MERGE[k] and type(new[k]) == "table" and type(v) == "table" then
            for pk, pv in pairs(v) do if new[k][pk] == nil then new[k][pk] = copy(pv) end end
        end
    end
end

local function migrate()
    local moved = false
    local old = rawget(_G, "VoidBountyDB")
    if type(old) == "table" then
        VoidHonorBountyDB = type(VoidHonorBountyDB) == "table" and VoidHonorBountyDB or {}
        if not VoidHonorBountyDB.migratedAt then
            merge(VoidHonorBountyDB, old)
            VoidHonorBountyDB.migratedAt = time()
            VoidHonorBountyDB.movedToHonor = nil   -- the marker below belongs to the old data
            old.movedToHonor = time()
            moved = true
        end
    end
    local oldC = rawget(_G, "VoidBountyCharDB")
    if type(oldC) == "table" then
        VoidHonorBountyCharDB = type(VoidHonorBountyCharDB) == "table" and VoidHonorBountyCharDB or {}
        if not VoidHonorBountyCharDB.migratedAt then
            merge(VoidHonorBountyCharDB, oldC)
            VoidHonorBountyCharDB.migratedAt = time()
            VoidHonorBountyCharDB.movedToHonor = nil
            oldC.movedToHonor = time()
            moved = true
        end
    end
    ns.migrated = moved
end
ns.MigrateBounty = migrate   -- the test calls it

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent", function(self, _, name)
    if name ~= ADDON then return end
    self:UnregisterAllEvents()
    if ns.bountyOff then return end   -- the full VoidBounty runs and keeps writing its own data: not yet
    migrate()
    if ns.migrated then
        C_Timer.After(8, function()
            print("|cff00c7ffVoidHonor|r: VoidBounty's blood debts, sightings and settings for this character are now in"
                .. " VoidHonor (World PvP). Blood debts are kept per character: log in once on each character that used"
                .. " VoidBounty, then you can remove VoidBounty.")
        end)
    end
end)
