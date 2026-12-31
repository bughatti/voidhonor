----------------------------------------------------------------------
-- VoidHonor Honor shop (the user, 2026-11-27: "a section to the pvp area showing whats available to that person
-- based on honor points").
--
-- Where the items come from: the vendors themselves. Blizzard's item data has no Honor prices, so when you open a
-- vendor that sells for Honor (currency 1792), every item it offers is recorded: the item, its Honor cost, any other
-- cost (marks...), and the "Requires ..." lines of its tooltip (rank, level, reputation). Account-wide
-- (VoidHonorDB.shop[npc id]), so every character sees what any of them has seen. Nothing is bought or clicked.
--
-- What you see (VoidHub > PvP rank > Honor shop): the items your class can use, grouped
--   Can buy now      affordable with your Honor, and your rank and level are enough
--   Save up          rank and level are enough, N more Honor needed
--   Needs a rank     the rank it asks for (rank names or "Rank N" in its requirement line)
--   Already yours    items you have (bags or bank): never offered as something to buy or save for
-- with the slot, the cost and the vendor.
----------------------------------------------------------------------
local ADDON, ns = ...
if ns.pvpOff == true then return end   -- VoidHonor Parts.lua: the PvP part is off
local H = _G.VoidHonorHub
if not H then return end

local HONOR = 1792
local function secret(v) return issecretvalue and issecretvalue(v) or false end
local function DB() VoidHonorDB = VoidHonorDB or {}; VoidHonorDB.shop = VoidHonorDB.shop or {}; return VoidHonorDB.shop end
H.ShopDB = DB

----------------------------------------------------------------------
-- recording a vendor
----------------------------------------------------------------------
local function npcKey()
    local g = UnitGUID and UnitGUID("npc")
    if type(g) ~= "string" or secret(g) then return nil end
    return g:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)")
end

-- the PvP vendors VoidDB knows (VendorData.lua), by name: some sell only for gold behind a reputation (Jekyll
-- Flandring, Frostwolf Supply Officer: the Frostwolf horn is 200g at Exalted). The user, 2026-11-30: "i opened Jekyll
-- and it didnt update" - only vendors with an Honor price were recorded, so he stayed under "Vendors to open once".
local function KnownVendor(name)
    if type(name) ~= "string" or secret(name) then return false end
    for _, v in ipairs(ns.PVP_VENDORS or {}) do if v[1] == name then return true end end
    return false
end

local function Record()
    local n = GetMerchantNumItems and GetMerchantNumItems() or 0
    if n == 0 then return false end
    local items, honorAny = {}, false
    local known = KnownVendor(UnitName and UnitName("npc"))
    -- a currency cost comes back with its name as the 4th value; the link may not be a currency link (Blizzard's
    -- MerchantFrame reads it that way), so Honor is matched on the currency id OR on Honor's own name (Codex 11-27)
    local hc = C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo and C_CurrencyInfo.GetCurrencyInfo(HONOR)
    local honorName = hc and hc.name
    for i = 1, n do
        local link = GetMerchantItemLink and GetMerchantItemLink(i)
        local id = type(link) == "string" and tonumber((link:match("item:(%d+)")))
        if id then
            local info = C_MerchantFrame and C_MerchantFrame.GetItemInfo and C_MerchantFrame.GetItemInfo(i)
            local it = { id = id, name = info and info.name or nil, stack = info and info.stackCount or nil }
            -- the gold price (copper), when there is one
            local price = info and info.price
            if price == nil and GetMerchantItemInfo then price = select(3, GetMerchantItemInfo(i)) end
            if type(price) == "number" and not secret(price) and price > 0 then it.gold = price end
            local costs = GetMerchantItemCostInfo and GetMerchantItemCostInfo(i) or 0
            for k = 1, costs do
                local _, value, clink, cname = GetMerchantItemCostItem(i, k)
                local cid = type(clink) == "string" and tonumber((clink:match("currency:(%d+)")))
                if cid == HONOR or (cname and honorName and cname == honorName) then
                    it.honor = value; honorAny = true
                else
                    it.other = it.other or {}
                    it.other[#it.other + 1] = { name = cname or (type(clink) == "string" and clink:match("%[(.-)%]")) or "?",
                        value = value, currency = cid, item = type(clink) == "string" and tonumber((clink:match("item:(%d+)"))) or nil }
                end
            end
            local tip = C_TooltipInfo and C_TooltipInfo.GetMerchantItem and C_TooltipInfo.GetMerchantItem(i)
            for _, l in ipairs(tip and tip.lines or {}) do
                local t = l.leftText
                if type(t) == "string" and not secret(t) then
                    if t:find("^Requires") then
                        it.req = it.req or {}
                        it.req[#it.req + 1] = t
                    elseif t:find("^Classes:") then   -- class-only PvP sets ("Classes: Priest")
                        it.classes = t:gsub("^Classes:%s*", "")
                    end
                end
            end
            items[#items + 1] = it
        end
    end
    if not (honorAny or known) then return false end
    -- the window can be filtered (a narrower view lists fewer items): merge with what was seen before, never shrink
    local key = npcKey() or (UnitName and UnitName("npc")) or "?"
    local old = DB()[key]
    if old and old.items then
        local now = {}
        for _, it in ipairs(items) do now[it.id] = true end
        for _, it in ipairs(old.items) do if not now[it.id] then items[#items + 1] = it end end
    end
    -- where the vendor stands (you're next to them): VoidDB doesn't know every Forever vendor (the Hall of Legends
    -- rank vendors were missing, seen 11-27), so the measured spot goes into tools/cmd/vhonor-vendors/measured.lua
    local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local pos = map and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(map, "player")
    local px, py
    if pos and pos.GetXY then px, py = pos:GetXY() end
    if secret(px) or secret(py) then px, py = nil, nil end
    DB()[key] = { name = UnitName and UnitName("npc") or "?", zone = GetRealZoneText and GetRealZoneText() or "",
        sub = GetSubZoneText and GetSubZoneText() or "", side = H.Side(), at = time(), items = items,
        map = map, x = px and math.floor(px * 10000 + 0.5) or nil, y = py and math.floor(py * 10000 + 0.5) or nil }
    return true
end
H.ShopRecord = Record

----------------------------------------------------------------------
-- reading it for this character
----------------------------------------------------------------------
-- what each class can wear / wield on WoW Forever (Classic rules): armor subclass (4.x) and weapon subclass (2.x)
local ARMOR = { cloth = 1, leather = 2, mail = 3, plate = 4 }
local CLASS = {
    WARRIOR = { armor = 4, shield = true, w = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18 } },
    PALADIN = { armor = 4, shield = true, relic = 7, w = { 0, 1, 4, 5, 6, 7, 8 } },
    HUNTER = { armor = 3, w = { 0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 16, 18 } },
    ROGUE = { armor = 2, w = { 2, 3, 4, 7, 13, 15, 16, 18 } },
    PRIEST = { armor = 1, w = { 4, 10, 15, 19 } },
    SHAMAN = { armor = 3, shield = true, relic = 9, w = { 0, 1, 4, 5, 10, 13, 15 } },
    MAGE = { armor = 1, w = { 7, 10, 15, 19 } },
    WARLOCK = { armor = 1, w = { 7, 10, 15, 19 } },
    DRUID = { armor = 2, relic = 8, w = { 4, 5, 10, 13, 15 } },
}
local function Usable(id)
    local _, _, _, equipLoc, _, classID, subID = C_Item.GetItemInfoInstant(id)
    if not classID then return true end
    local _, cls = UnitClass("player")
    local c = CLASS[cls]
    if not c then return true end
    if classID == 4 then   -- armor
        if subID == 0 or equipLoc == "INVTYPE_CLOAK" then return true end      -- rings, necks, trinkets, cloaks
        if subID == 6 then return c.shield == true end                         -- shields
        if subID >= 7 and subID <= 11 then return c.relic == subID end          -- librams, idols, totems
        return subID <= c.armor
    end
    if classID == 2 then   -- weapons
        for _, s in ipairs(c.w) do if s == subID then return true end end
        return false
    end
    return true            -- tabards, mounts, consumables...
end
H.ShopUsable = Usable

-- the rank an item asks for: "Rank N" or a rank name in a "Requires" line. The LONGEST name that fits wins:
-- "Lieutenant General" (11) also holds "General" (12), "Lieutenant Commander" (10) holds "Commander" (11).
local function RankNeeded(req)
    for _, line in ipairs(req or {}) do
        local n = tonumber((line:match("[Rr]ank (%d+)")))
        if n then return n end
        local best, bestLen
        for r = 1, 14 do
            for _, side in ipairs({ "Horde", "Alliance" }) do
                local name = H.RankName(r, side)
                if name and line:find(name, 1, true) and #name > (bestLen or 0) then best, bestLen = r, #name end
            end
        end
        if best then return best end
    end
end
local function LevelNeeded(req)
    for _, line in ipairs(req or {}) do
        local n = tonumber((line:match("Requires Level (%d+)")))
        if n then return n end
    end
end
H.ShopRankNeeded, H.ShopLevelNeeded = RankNeeded, LevelNeeded

-- "Requires Frostwolf Clan - Honored": the standing it asks for against yours (the battleground factions VoidHonor
-- knows; an unknown faction counts as not met). Returns the text to show when it isn't met.
local function RepBlock(req)
    for _, line in ipairs(req or {}) do
        local fac, standing = line:match("^Requires (.+) %- (.+)$")
        if fac then
            local want
            for i = 1, 8 do if _G["FACTION_STANDING_LABEL" .. i] == standing then want = i end end
            local mine
            for _, list in pairs(H.REPS or {}) do
                for _, d in ipairs(list) do
                    if d[2] == fac then
                        local f = C_Reputation and C_Reputation.GetFactionDataByID and C_Reputation.GetFactionDataByID(d[1])
                        mine = f and f.reaction
                    end
                end
            end
            if not (want and mine and mine >= want) then return standing .. " with " .. fac end
        end
    end
end

-- class-only items ("Classes: Priest, Warlock")
local function ClassOK(classes)
    if not classes then return true end
    local mine = UnitClass("player")
    for c in classes:gmatch("[^,]+") do if c:gsub("^%s+", ""):gsub("%s+$", "") == mine then return true end end
    return false
end
H.ShopClassOK = ClassOK

-- the other costs (marks...) you don't have enough of: { "2 more Warsong Gulch Mark of Honor" }
local function Short(other)
    local out
    for _, o in ipairs(other or {}) do
        local have
        if o.currency then
            local c = C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo and C_CurrencyInfo.GetCurrencyInfo(o.currency)
            have = c and c.quantity
        elseif o.item then
            have = C_Item.GetItemCount and C_Item.GetItemCount(o.item, true) or 0
        end
        if have and o.value and have < o.value then
            out = out or {}
            out[#out + 1] = ("%d more %s"):format(o.value - have, o.name or "?")
        end
    end
    return out
end

local SLOT = { INVTYPE_HEAD = "Head", INVTYPE_NECK = "Neck", INVTYPE_SHOULDER = "Shoulder", INVTYPE_CLOAK = "Back",
    INVTYPE_CHEST = "Chest", INVTYPE_ROBE = "Chest", INVTYPE_WRIST = "Wrist", INVTYPE_HAND = "Hands", INVTYPE_WAIST = "Waist",
    INVTYPE_LEGS = "Legs", INVTYPE_FEET = "Feet", INVTYPE_FINGER = "Ring", INVTYPE_TRINKET = "Trinket",
    INVTYPE_WEAPON = "One-hand", INVTYPE_WEAPONMAINHAND = "Main hand", INVTYPE_WEAPONOFFHAND = "Off hand",
    INVTYPE_2HWEAPON = "Two-hand", INVTYPE_SHIELD = "Shield", INVTYPE_HOLDABLE = "Off hand", INVTYPE_RANGED = "Ranged",
    INVTYPE_RANGEDRIGHT = "Ranged", INVTYPE_THROWN = "Thrown", INVTYPE_RELIC = "Relic", INVTYPE_TABARD = "Tabard" }

-- the shop for this character: { now = {...}, save = {...}, rank = {...}, vendors = n, names = {...} }
function H.Shop()
    local have = (H.Honor() or {}).have or 0
    local r = H.Rank()
    local myRank = r and r.rank or 0
    local myLevel = UnitLevel("player") or 0
    local money = GetMoney and GetMoney() or 0
    if secret(money) then money = 0 end
    local out = { up = {}, now = {}, save = {}, rank = {}, owned = {}, vendors = 0, names = {}, have = have, myRank = myRank }
    local VG = _G.VoidGear and _G.VoidGear.ForeverUI   -- scores items against what you wear (optional)
    local seen = {}
    for _, v in pairs(DB()) do
        if not v.side or v.side == H.Side() then
            out.vendors = out.vendors + 1
            out.names[#out.names + 1] = v.name
            for _, it in ipairs(v.items or {}) do
                -- priced in Honor, gold or marks (a PvP vendor that sells only for gold is recorded too: KnownVendor)
                if (it.honor or it.gold or it.other) and not seen[it.id] and Usable(it.id) and ClassOK(it.classes) then
                    seen[it.id] = true
                    local _, _, _, equipLoc = C_Item.GetItemInfoInstant(it.id)
                    local e = { id = it.id, name = it.name, honor = it.honor or 0, gold = it.gold, other = it.other, vendor = v.name,
                        where = v.sub ~= "" and v.sub or v.zone, slot = SLOT[equipLoc or ""] or "",
                        owned = (C_Item.GetItemCount and C_Item.GetItemCount(it.id, true) or 0) > 0,
                        rankNeed = RankNeeded(it.req), levelNeed = LevelNeeded(it.req), req = it.req }
                    -- what blocks it, the first that isn't met: rank, then level, then reputation
                    if e.rankNeed and e.rankNeed > myRank then
                        e.block = ("Rank %d %s"):format(e.rankNeed, H.RankName(e.rankNeed))
                    elseif e.levelNeed and e.levelNeed > myLevel then
                        e.block = ("Level %d"):format(e.levelNeed)
                    else
                        e.block = RepBlock(it.req)
                    end
                    e.short = Short(it.other)
                    -- does it beat what you wear? (VoidGear's own scoring, when it's loaded)
                    if not e.owned and VG and VG.Gain then
                        local ok, g = pcall(VG.Gain, VG, it.id)
                        if ok and g then e.gain, e.pct, e.upSlot, e.setNote = g.gain, g.pct, g.slotName, g.setNote end
                    end
                    -- something you already have isn't a thing to buy or save for (seen 2026-11-28: the owned Greater
                    -- Insignia sat under Save up, "3,384 more Honor"): its own group at the bottom
                    if e.owned then
                        e.state = "owned"; out.owned[#out.owned + 1] = e
                    elseif e.block then
                        e.state = "locked"; out.rank[#out.rank + 1] = e
                    elseif e.honor <= have and (e.gold or 0) <= money and not e.short then
                        e.state = "now"; out.now[#out.now + 1] = e
                    else
                        e.more = math.max(0, e.honor - have)
                        e.moreGold = math.max(0, (e.gold or 0) - money)
                        e.state = "save"; out.save[#out.save + 1] = e
                    end
                    -- upgrades also get their own group on top, best first (the user, 2026-11-30: a Revered dagger
                    -- that was an upgrade got lost among dozens of potions, tabards and staves)
                    if e.gain then out.up[#out.up + 1] = e end
                end
            end
        end
    end
    local function byCost(a, b)
        if a.honor ~= b.honor then return a.honor < b.honor end
        if (a.gold or 0) ~= (b.gold or 0) then return (a.gold or 0) < (b.gold or 0) end
        return (a.name or "") < (b.name or "")
    end
    table.sort(out.now, byCost); table.sort(out.save, byCost); table.sort(out.owned, byCost)
    -- reachable first (seen in game 2026-11-30: nine Rank 14 weapons sat above the Revered dagger the user was after, at
    -- rank 4): can buy now, then saving up, then a reputation or level away, then a rank away; biggest upgrade first
    local function tier(e)
        if e.state == "now" then return 1 elseif e.state == "save" then return 2 end
        return (e.rankNeed and e.rankNeed > myRank) and 4 or 3
    end
    table.sort(out.up, function(a, b)
        local ta, tb = tier(a), tier(b)
        if ta ~= tb then return ta < tb end
        if a.gain ~= b.gain then return a.gain > b.gain end
        return byCost(a, b)
    end)
    table.sort(out.rank, function(a, b) if (a.rankNeed or 0) ~= (b.rankNeed or 0) then return (a.rankNeed or 0) < (b.rankNeed or 0) end return byCost(a, b) end)
    table.sort(out.names)
    -- the vendors nobody has opened yet (VendorData.lua, from VoidDB): who and where, and how many of their items
    -- your class can use. Opening one records its prices and it moves up into the lists above.
    out.unseen = {}
    local opened = {}
    for _, v in pairs(DB()) do opened[v.name or ""] = true end
    for _, v in ipairs(ns.PVP_VENDORS or {}) do
        local name, title, map, x, y, side = v[1], v[2], v[3], v[4], v[5], v[6]
        if (side == H.Side():sub(1, 1) or side == "AH") and not opened[name] and #v.items > 0 then
            local usable = 0
            for _, it in ipairs(v.items) do if Usable(it[1]) then usable = usable + 1 end end
            local zone = C_Map and C_Map.GetMapInfo and (C_Map.GetMapInfo(map) or {}).name or ""
            out.unseen[#out.unseen + 1] = { name = name, title = title, map = map, x = x / 10000, y = y / 10000, zone = zone,
                items = #v.items, usable = usable }
        end
    end
    table.sort(out.unseen, function(a, b) return a.usable > b.usable end)
    return out
end

-- show the way to a vendor (the shared router: the pin, through portals if needed)
function H.ShopGo(u)
    if not (ns.Route and u and u.map) then return false end
    return ns.Route:Go({ map = u.map, x = u.x, y = u.y, name = u.name, zone = u.zone }, { arrive = 8 })
end

----------------------------------------------------------------------
-- events: record while a vendor is open (names can arrive a moment later: once more on the first update)
----------------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "MERCHANT_SHOW", "MERCHANT_UPDATE", "MERCHANT_CLOSED" }) do pcall(ev.RegisterEvent, ev, e) end
local open, queued = false, false
ev:SetScript("OnEvent", function(_, e)
    if e == "MERCHANT_CLOSED" then open = false return end
    if e == "MERCHANT_SHOW" then open = true end
    if not open or queued then return end
    queued = true
    C_Timer.After(0.5, function()
        queued = false
        if open and Record() and H.Notify then H.Notify("shop") end
    end)
end)
