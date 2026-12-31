----------------------------------------------------------------------
-- VoidHonor core: the WoW Forever PvP season, read from the game and logged.
--
-- Where the numbers come from (measured with VoidDev's HonorProbe, 2026-11-27, the PvP tab's own calls):
--   Rank        = the renown faction 2800 "PvP Rank Points": C_MajorFactions.GetMajorFactionProgressionInfo(2800)
--                 -> renownLevel (rank), renownReputationEarned, renownLevelThreshold, currentWeekProgressiveMaxLevel
--                 (the highest rank this week allows), previousWeekProgressiveMaxLevel, maxLevel (14), weekNumber.
--                 GetTotalReputationForRenownLevel(2800, L) = the Rank Points rank L needs in all (7 = 8400, 14 = 24750),
--                 so this week's cap = that of currentWeekProgressiveMaxLevel. GetRenownRewardsForLevel = the rewards.
--   Honor       = currency 1792 (cap 25,000).
--   Field of Honor = the weekly quests "Field of Honor: Week N" (96912 = week 1 ...). An earlier week can still be
--                 done later (week 1 turned in during week 3: +500 Rank Points, +300 Honor, measured).
-- Rank Points per battleground are NOT known from the game: every match is logged (map, result, Rank Points, Honor)
-- and the planner uses the player's own average once there is one; until then it says "guide number".
--
-- Light by design: no combat log, no timers that poll. Everything is read when an event says something changed
-- (one read per burst), and the hub page reads on show.
----------------------------------------------------------------------
local ADDON, ns = ...
if ns.pvpOff == true then return end   -- VoidHonor Parts.lua: the PvP part is off
local H = {}
_G.VoidHonorHub = H

local RANK_FACTION = 2800
local HONOR = 1792
local FOH_FIRST, FOH_LAST = 96912, 96935   -- the Field of Honor ids are looked up by title in this range, once
local GUIDE = { win = 100, loss = 25, foh = 500, fohHonor = 300 }   -- guide numbers until our own log has some
local KEEP_LOG, KEEP_BGS = 150, 300
local KILL_DAYS, KILL_MAX = 35, 20000   -- world kills: kept 5 weeks (the week's totals need all of them), hard cap

-- the side's PvP reputations: Darkspear Islands, then the battleground factions
local REPS = {
    Horde    = { { 2798, "Darkspear Raiders", "Darkspear Islands" }, { 889, "Warsong Outriders", "Warsong Gulch" },
                 { 510, "The Defilers", "Arathi Basin" }, { 729, "Frostwolf Clan", "Alterac Valley" } },
    Alliance = { { 2799, "Theramore Expeditionary Force", "Darkspear Islands" }, { 890, "Silverwing Sentinels", "Warsong Gulch" },
                 { 509, "The League of Arathor", "Arathi Basin" }, { 730, "Stormpike Guard", "Alterac Valley" } },
}
H.REPS = REPS
-- rank names (rank 0 = "Civilian", as the PvP tab shows it)
local RANK_NAMES = {
    Horde = { [0] = "Civilian", "Scout", "Grunt", "Sergeant", "Senior Sergeant", "First Sergeant", "Stone Guard",
        "Blood Guard", "Legionnaire", "Centurion", "Champion", "Lieutenant General", "General", "Warlord", "High Warlord" },
    Alliance = { [0] = "Civilian", "Private", "Corporal", "Sergeant", "Master Sergeant", "Sergeant Major", "Knight",
        "Knight-Lieutenant", "Knight-Captain", "Knight-Champion", "Lieutenant Commander", "Commander", "Marshal",
        "Field Marshal", "Grand Marshal" },
}

local function call(t, fn, ...)
    local f = t and t[fn]
    if type(f) ~= "function" then return nil end
    local ok, a, b, c = pcall(f, ...)
    if ok then return a, b, c end
end
local function num(v) return type(v) == "number" and v or tonumber(v) end

local function Side() local f = UnitFactionGroup and UnitFactionGroup("player"); return f == "Alliance" and "Alliance" or "Horde" end
H.Side = Side

----------------------------------------------------------------------
-- saved data
--   VoidHonorDB (account):   bgs = every logged match of every character (the averages use all of them)
--   VoidHonorCharDB (char):  log = "did it count" lines, match = the match in progress, last = last snapshot,
--                            chat / chatMatch = settings
----------------------------------------------------------------------
local function DB() VoidHonorDB = VoidHonorDB or {}; VoidHonorDB.bgs = VoidHonorDB.bgs or {}; return VoidHonorDB end
local function Char() VoidHonorCharDB = VoidHonorCharDB or {}; VoidHonorCharDB.log = VoidHonorCharDB.log or {}; return VoidHonorCharDB end
H.DB, H.Char = DB, Char
local function Me() local n, r = UnitName("player"); return n and (n .. "-" .. ((r and r ~= "") and r or (GetRealmName and GetRealmName() or ""))) or "?" end

local listeners = {}
function H.OnChange(fn) listeners[#listeners + 1] = fn end
local function changed(what) for _, fn in ipairs(listeners) do pcall(fn, what) end end
H.Notify = changed   -- other VoidHonor files (Shop.lua) tell the pages something changed

-- "Share my battlegrounds on voidscout.io" (2026-12-02): off until ticked, per character. The VoidScout
-- uploader reads VoidHonorDB.shareBgs from this account's file and sends only the ticked characters'
-- matches; unticking (false) makes it ask the site to delete them.
function H.ShareBgs() local s = DB().shareBgs; return type(s) == "table" and s[Me()] == true end
function H.SetShareBgs(on)
    local d = DB(); d.shareBgs = type(d.shareBgs) == "table" and d.shareBgs or {}
    d.shareBgs[Me()] = on and true or false
    changed("share")
end

-- "Share names of players in my battlegrounds" (2026-12-02): off until ticked, per character. The
-- uploader then sends the Name-Surname of the players its combat logs saw in this character's
-- battlegrounds (both sides) and nothing else, so voidscout.io can read their public record from
-- Blizzard (WoW Forever has no ladders to find players from). Kept in VoidHonorDB.shareNames.
function H.ShareBgNames() local s = DB().shareNames; return type(s) == "table" and s[Me()] == true end
function H.SetShareBgNames(on)
    local d = DB(); d.shareNames = type(d.shareNames) == "table" and d.shareNames or {}
    d.shareNames[Me()] = on and true or false
    changed("share")
end

----------------------------------------------------------------------
-- reads
----------------------------------------------------------------------
local totals = {}   -- rank -> Rank Points it needs in all (fixed for the season: asked once)
local function TotalFor(L)
    if L == nil then return nil end
    if totals[L] == nil then totals[L] = num(call(C_MajorFactions, "GetTotalReputationForRenownLevel", RANK_FACTION, L)) or false end
    return totals[L] or nil
end
H.TotalFor = TotalFor

function H.RankName(rank, side) local t = RANK_NAMES[side or Side()]; return t and t[rank] or ("Rank " .. tostring(rank)) end

-- the rank and this week's room. Retail renown counts renownReputationEarned within the current level; at rank 0
-- that is the total too. If the game turns out to count it in all (threshold = the next rank's total, earned past
-- this rank's total), it is taken as the total.
function H.Rank()
    local p = call(C_MajorFactions, "GetMajorFactionProgressionInfo", RANK_FACTION)
    if type(p) ~= "table" then return nil end
    local rank = num(p.renownLevel) or 0
    local earned = num(p.renownReputationEarned) or 0
    local maxRank = num(p.maxLevel) or 14
    local here, nextAt = TotalFor(rank) or 0, rank < maxRank and TotalFor(rank + 1) or nil
    local th = num(p.renownLevelThreshold)
    local cumulative = rank > 0 and nextAt and th == nextAt and nextAt - here ~= th
    local r = {
        rank = rank, maxRank = maxRank, week = num(p.weekNumber),
        weekRank = num(p.currentWeekProgressiveMaxLevel), prevRank = num(p.previousWeekProgressiveMaxLevel),
        rp = cumulative and earned or (here + earned), nextAt = nextAt, maxRP = TotalFor(maxRank),
    }
    r.cap = TotalFor(r.weekRank)
    r.prevCap = TotalFor(r.prevRank)
    r.rise = (r.cap and r.prevCap) and (r.cap - r.prevCap) or nil
    r.room = r.cap and math.max(0, r.cap - r.rp) or nil
    r.atCap = r.cap ~= nil and r.rp >= r.cap
    r.name = H.RankName(rank)
    r.nextName = nextAt and H.RankName(rank + 1) or nil
    return r
end

function H.Honor()
    local c = call(C_CurrencyInfo, "GetCurrencyInfo", HONOR)
    if type(c) ~= "table" then return nil end
    local q, m = num(c.quantity) or 0, num(c.maxQuantity) or 0
    return { have = q, max = m > 0 and m or 25000, atMax = m > 0 and q >= m }
end

-- the first reward above the current rank (season data: asked once per rank)
local rewards = {}
function H.NextReward(rank)
    for L = (rank or 0) + 1, 14 do
        if rewards[L] == nil then
            local list = call(C_MajorFactions, "GetRenownRewardsForLevel", RANK_FACTION, L)
            local names = {}
            for _, rw in ipairs(type(list) == "table" and list or {}) do
                local d = rw.description or rw.name
                if d and d ~= "" then names[#names + 1] = d end
            end
            rewards[L] = #names > 0 and table.concat(names, ", ") or false
        end
        if rewards[L] then return L, rewards[L] end
    end
end

-- Field of Honor quests: the four measured ones always (96912 = week 1 ... 96915 = week 4), later weeks found by
-- title. A title can be missing until the client has it cached, so the ids not found yet are asked again (at most
-- every 30 s); found ones are kept.
local fohById = {}
for i = 1, 4 do fohById[FOH_FIRST + i - 1] = { id = FOH_FIRST + i - 1, week = i, title = "Field of Honor: Week " .. i, guess = true } end
local fohScan = -1e9
local function FindFoH()
    if GetTime() - fohScan > 30 then
        fohScan = GetTime()
        for id = FOH_FIRST, FOH_LAST do
            local q = fohById[id]
            if not q or q.guess then
                local t = call(C_QuestLog, "GetTitleForQuestID", id)
                local w = type(t) == "string" and tonumber(t:match("^Field of Honor: Week (%d+)"))
                if w then fohById[id] = { id = id, week = w, title = t } end
            end
        end
    end
    local out = {}
    for _, q in pairs(fohById) do out[#out + 1] = q end
    table.sort(out, function(a, b) return a.week < b.week end)
    return out
end
-- The Field of Honor week you can pick up now = the rank's weekNumber + 1 (measured 2026-11-30: weekNumber 3 while
-- Week 4 was the one Wizzik offered and Week 5 wasn't, the reset a day away; the same 3 on 11-27). nil = unknown.
function H.FoHWeekNow()
    local r = H.Rank()
    return r and r.week and (r.week + 1) or nil
end

-- state per week: "done", "log" (in your quest log), "open" (this week or earlier, not taken), "locked" (a later week)
function H.Weeklies()
    local now = H.FoHWeekNow() or 1
    local out = {}
    for _, q in ipairs(FindFoH()) do
        local st
        if call(C_QuestLog, "IsQuestFlaggedCompleted", q.id) then st = "done"
        elseif call(C_QuestLog, "GetLogIndexForQuestID", q.id) then st = "log"
        elseif q.week <= now then st = "open"
        else st = "locked" end
        local obj
        if st == "log" then   -- its objective, as the quest log says it ("3/3 Complete 3 Warsong Gulch Battlegrounds")
            for _, o in ipairs(call(C_QuestLog, "GetQuestObjectives", q.id) or {}) do
                if type(o) == "table" and o.text and o.text ~= "" then obj = (obj and obj .. "\n" or "") .. o.text .. (o.finished and " (done)" or "") end
            end
        end
        out[#out + 1] = { id = q.id, week = q.week, title = q.title, state = st, obj = obj }
    end
    return out
end

function H.Reps()
    local out = {}
    for _, d in ipairs(REPS[Side()]) do
        local f = call(C_Reputation, "GetFactionDataByID", d[1])
        local e = { id = d[1], name = d[2], where = d[3] }
        if type(f) == "table" and f.name then
            e.name = f.name
            e.standing = num(f.currentStanding) or 0
            e.lo, e.hi = num(f.currentReactionThreshold) or 0, num(f.nextReactionThreshold) or 0
            e.reaction = f.reaction
            e.label = f.reaction and _G["FACTION_STANDING_LABEL" .. f.reaction] or ""
        end
        out[#out + 1] = e
    end
    return out
end

function H.ResetIn() return num(call(C_DateAndTime, "GetSecondsUntilWeeklyReset")) end

local function HKs() local hk = call(_G, "GetPVPLifetimeStats"); return num(hk) or 0 end

----------------------------------------------------------------------
-- snapshots and "did it count"
----------------------------------------------------------------------
local function Snap()
    local r, h = H.Rank(), H.Honor()
    if not (r and h) then return nil end
    local s = { rp = r.rp, rank = r.rank, week = r.week, cap = r.cap, honor = h.have, hk = HKs(), reps = {} }
    for _, d in ipairs(REPS[Side()]) do
        local f = call(C_Reputation, "GetFactionDataByID", d[1])
        s.reps[d[1]] = type(f) == "table" and num(f.currentStanding) or nil
    end
    return s
end
H.Snap = Snap

local ctx   -- the latest cause: { what, kind, at }
local function Cause(what, kind) ctx = { what = what, kind = kind, at = GetTime() } end

local function fmtN(n) n = math.floor((n or 0) + 0.5); local s = tostring(math.abs(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""); return (n < 0 and "-" or "") .. s end
H.Num = fmtN

local function say(msg) if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff00c7ffVoidHonor|r " .. msg) end end

local function addLog(e)
    local log = Char().log
    table.insert(log, 1, e)
    for i = #log, KEEP_LOG + 1, -1 do log[i] = nil end
end

-- why a reward that should have given Rank Points gave none
local function WhyZero(r, isAV)
    if isAV then return "Alterac Valley gives Honor, not Rank Points" end
    if r and r.atCap then return ("you are at this week's cap (%s); it rises in the weekly reset"):format(fmtN(r.cap)) end
    return "reason not known (other players report this too); VoidHonor keeps logging it"
end
H.WhyZero = WhyZero

local function RepLine(d)
    local parts = {}
    for _, rd in ipairs(REPS[Side()]) do
        local v = d[rd[1]]
        if v and v ~= 0 then parts[#parts + 1] = ("%+d %s"):format(v, rd[2]) end
    end
    return table.concat(parts, ", ")
end

local last
local pendingZero   -- { what, at, isAV }: a reward expected to give Rank Points; checked on the next reads
local function Check()
    local s = Snap()
    if not s then return end
    local C = Char()
    if not last then last = C.last or s end
    -- a new week: the cap rose
    if s.week and last.week and s.week ~= last.week then
        addLog({ at = time(), kind = "week", what = ("Week %d: this week's cap is %s Rank Points"):format(s.week + 1, fmtN(s.cap)) })   -- the Field of Honor week (counter + 1)
    end
    local d = { rp = s.rp - (last.rp or s.rp), honor = s.honor - (last.honor or s.honor), hk = s.hk - (last.hk or s.hk), reps = {} }
    local repAny = false
    for id, v in pairs(s.reps) do
        local was = last.reps and last.reps[id]
        if was and v ~= was then d.reps[id] = v - was; repAny = true end
    end
    if C.match and not C.match.s0 then C.match.s0 = last end   -- the match began before the data was readable
    -- reputation that came in the same read as an honorable kill (the user, 2026-12-03: "how many points for
    -- reputation for each battle, kill, bg win/loss"): kept per match, so "per kill" is measured, not assumed
    if C.match and repAny and d.hk > 0 then
        local t = 0
        for _, v in pairs(d.reps) do t = t + v end
        C.match.repKill = (C.match.repKill or 0) + t
    end
    last = s
    C.last = s
    if d.rp == 0 and d.honor == 0 and d.hk == 0 and not repAny then return end
    local c = not C.match and ctx and GetTime() - ctx.at < (ctx.kind == "weekly" and 90 or 20) and ctx or nil   -- in a match, the match is the cause
    local what = C.match and C.match.map or c and c.what or (d.hk > 0 and ("%d honorable kill%s"):format(d.hk, d.hk > 1 and "s" or ""))
        or (d.honor < 0 and d.rp == 0 and "spent") or nil
    local e = { at = time(), rp = d.rp, honor = d.honor, hk = d.hk, rep = repAny and RepLine(d.reps) or nil, what = what or "", kind = C.match and "match" or c and c.kind or (d.honor < 0 and "spent") or "other" }
    if pendingZero and d.rp > 0 and c and c.what == pendingZero.what then pendingZero = nil end
    -- the Rank Points came after all, later than the check: the "no Rank Points" line was wrong, this one replaces it
    local log = C.log
    if d.rp > 0 and c and log[1] and log[1].kind == "zero" and log[1].what == c.what and time() - (log[1].at or 0) < 90 then
        table.remove(log, 1)
    end
    -- an honorable kill in the open world (in a battleground it belongs to the match record)
    if d.hk > 0 and not C.match then
        local kills = C.kills or {}
        C.kills = kills
        table.insert(kills, 1, { at = time(), n = d.hk, honor = d.honor > 0 and d.honor or 0,
            zone = (GetRealZoneText and GetRealZoneText()) or "?", sub = (GetSubZoneText and GetSubZoneText()) or "" })
        local old = time() - KILL_DAYS * 86400
        for i = #kills, 1, -1 do
            if i > KILL_MAX or (kills[i].at or 0) < old then kills[i] = nil else break end
        end
    end
    addLog(e)
    if C.chat ~= false and (d.rp ~= 0 or d.honor > 0) and e.kind ~= "spent" and not C.match then
        local r = H.Rank()
        local bits = {}
        if d.rp ~= 0 then bits[#bits + 1] = ("|cffffd27a%+d Rank Points|r"):format(d.rp) end
        if d.honor > 0 then bits[#bits + 1] = ("%+d Honor"):format(d.honor) end
        local tail = r and r.room and (r.atCap and "  (at this week's cap)" or ("  (%s to this week's cap)"):format(fmtN(r.room))) or ""
        say(table.concat(bits, ", ") .. (what and what ~= "" and (" - " .. what) or "") .. tail)
    end
    changed("log")
end
H.Check = Check

-- a quest that should give Rank Points (Field of Honor) handed in: if none came within a few reads, say why
local function ExpectRP(what, isAV)
    local at = GetTime()
    pendingZero = { what = what, at = at, isAV = isAV }
    C_Timer.After(4, function()
        Check()
        if pendingZero and pendingZero.at == at then
            pendingZero = nil
            local why = WhyZero(H.Rank(), isAV)
            addLog({ at = time(), rp = 0, honor = 0, hk = 0, what = what, kind = "zero", why = why })
            if Char().chat ~= false then say(("|cffff8866no Rank Points|r from %s: %s"):format(what, why)) end
            changed("log")
        end
    end)
end

----------------------------------------------------------------------
-- battlegrounds: a record per match (what it gave from entering to leaving, so a /reload inside changes nothing)
----------------------------------------------------------------------
local AV_MAPS = { [30] = true }   -- instance id of Alterac Valley
local function InstanceNow()
    local name, typ, _, _, _, _, _, id = GetInstanceInfo()
    return name, typ, id
end

local function StartMatch()
    local C = Char()
    if C.match then return end
    ctx = nil   -- a quest handed in just before isn't this match's cause
    local name, _, id = InstanceNow()
    -- the baseline: now, else the last good read (nothing changed since), else the first read that works (Check)
    C.match = { map = name or "Battleground", mapID = id, start = time(), s0 = Snap() or C.last, level = UnitLevel("player") }
    changed("match")
end

local function MatchResult()
    local C = Char()
    if not C.match or C.match.won ~= nil then return end
    if time() - (C.match.start or 0) < 60 then return end   -- no match ends this fast: a winner now is the last one's
    local w = num(call(_G, "GetBattlefieldWinner"))
    if w == nil then return end
    local mine = Side() == "Horde" and 0 or 1
    C.match.won = (w == mine)
    C.match.done = time()
    changed("match")
end

local function FinishMatch()
    local C = Char()
    if not C.match then return end
    -- a burst not read yet (a kill and its reputation in the last moment) is read while the match is still open, so
    -- its reputation counts "with kills" too (Sol 12-03: else the kill was counted, its reputation not)
    Check()
    local m = C.match
    if not m then return end
    C.match = nil
    local s = Snap() or C.last   -- not readable right now: the last good read
    local s0 = m.s0 or s
    if not s then changed("match") return end
    local rec = {
        who = Me(), map = m.map, mapID = m.mapID, won = m.won, at = m.start, mins = math.floor(((m.done or time()) - m.start) / 60 + 0.5),
        rp = s.rp - (s0.rp or s.rp), honor = s.honor - (s0.honor or s.honor), hk = s.hk - (s0.hk or s.hk),
        level = m.level, atCap = s0.cap ~= nil and (s0.rp or 0) >= s0.cap,
        -- reached the cap during the match: its Rank Points were cut short (kept out of the averages)
        capped = s.cap ~= nil and s.rp >= s.cap,
    }
    -- reputation from entering to leaving, per faction (the battleground's own is the one that moves)
    local repBy, repTotal = {}, 0
    for id, v in pairs(s.reps or {}) do
        local was = s0.reps and s0.reps[id]
        if was and v ~= was then repBy[id] = v - was; repTotal = repTotal + (v - was) end
    end
    rec.repTotal = repTotal
    rec.repKill = m.repKill or 0
    if next(repBy) then rec.rep = RepLine(repBy) end
    if rec.won == nil then rec.result = "left" end
    local bgs = DB().bgs
    table.insert(bgs, 1, rec)
    for i = #bgs, KEEP_BGS + 1, -1 do bgs[i] = nil end
    local res = rec.won == true and "|cff55ff55won|r" or rec.won == false and "|cffff5555lost|r" or "left early"
    if rec.rp == 0 and rec.won ~= nil then
        rec.why = WhyZero(rec.atCap and { atCap = true, cap = s0.cap } or nil, AV_MAPS[rec.mapID or -1])
    end
    addLog({ at = time(), kind = "bg", rp = rec.rp, honor = rec.honor, hk = rec.hk, what = ("%s (%s)"):format(rec.map, rec.won == true and "won" or rec.won == false and "lost" or "left"), why = rec.why })
    if C.chatMatch ~= false then
        local r = H.Rank()
        local tail = r and r.room and (r.atCap and "  At this week's cap." or ("  %s to this week's cap."):format(fmtN(r.room))) or ""
        say(("%s %s: |cffffd27a%+d Rank Points|r, %+d Honor%s, %d kills.%s%s"):format(rec.map, res, rec.rp, rec.honor,
            rec.rep and (", " .. rec.rep) or "", rec.hk, rec.why and ("  No Rank Points: " .. rec.why .. ".") or "", tail))
    end
    changed("match")
end

-- isLogin / isReload: PLAYER_ENTERING_WORLD's own arguments. Entering a battleground by a loading screen (not a
-- login, not a /reload) while a match is open means that match is over: straight from one battleground into the next,
-- or back in within the few seconds the last one waits for late rewards.
local function ZoneCheck(e, isLogin, isReload)
    local C = Char()
    local _, typ, id = InstanceNow()
    if typ == "pvp" then
        local m = C.match
        if m and (m.left or (e == "PLAYER_ENTERING_WORLD" and not isLogin and not isReload) or (m.mapID and id and m.mapID ~= id)) then
            FinishMatch()
        end
        StartMatch()
        MatchResult()   -- a /reload after the end: the winner is still there to read
    elseif C.match then
        local m = C.match
        m.left = m.left or time()
        -- rewards can land just after the loading screen: one read a moment later
        C_Timer.After(3, function()
            local _, t = InstanceNow()
            if t ~= "pvp" and Char().match == m then FinishMatch() end
        end)
    end
end

-- my averages per map and result (every character, the current season's matches only = this account's log)
function H.Measured(map)
    local w, wn, l, ln = 0, 0, 0, 0
    for _, b in ipairs(DB().bgs) do
        if (not map or b.map == map) and not b.atCap and not b.capped and not AV_MAPS[b.mapID or -1] then
            if b.won == true then w, wn = w + (b.rp or 0), wn + 1 elseif b.won == false then l, ln = l + (b.rp or 0), ln + 1 end
        end
    end
    return { win = wn > 0 and w / wn or nil, wins = wn, loss = ln > 0 and l / ln or nil, losses = ln }
end
-- my reputation per match on a map: average per win, per loss, and per honorable kill (reputation that came in the
-- same moment as a kill, over every kill). Only matches logged since VoidHonor 0.3.15 have it (repTotal).
function H.MeasuredRep(map)
    local w, wn, l, ln, rk, k = 0, 0, 0, 0, 0, 0
    for _, b in ipairs(DB().bgs) do
        if (not map or b.map == map) and b.repTotal ~= nil then
            if b.won == true then w, wn = w + b.repTotal, wn + 1 elseif b.won == false then l, ln = l + b.repTotal, ln + 1 end
            rk, k = rk + (b.repKill or 0), k + (b.hk or 0)
        end
    end
    return { win = wn > 0 and w / wn or nil, wins = wn, loss = ln > 0 and l / ln or nil, losses = ln,
        perKill = k > 0 and rk / k or nil, kills = k }
end
function H.Matches(all)
    local me, out = Me(), {}
    for _, b in ipairs(DB().bgs) do if all or b.who == me then out[#out + 1] = b end end
    return out
end
function H.Log() return Char().log end

-- World PvP: honorable kills today / this week (since the weekly reset) / lifetime, the zones they came from this
-- week, battleground kills this week (from the match records), and a Field of Honor weekly that asks for kills
function H.WeekStart()
    local left = H.ResetIn()
    if not left then return nil end
    return time() - (7 * 86400 - left)
end
function H.Kills()
    local now = time()
    local t = date("*t", now)
    local dayStart = time({ year = t.year, month = t.month, day = t.day, hour = 0, min = 0, sec = 0 })   -- local midnight (DST-safe)
    local weekStart = H.WeekStart() or (now - 7 * 86400)
    local out = { today = 0, week = 0, weekHonor = 0, lifetime = HKs(), zones = {}, recent = {}, bgWeek = 0 }
    local byZone = {}
    for _, k in ipairs(Char().kills or {}) do
        if k.at >= weekStart then
            out.week = out.week + (k.n or 0)
            out.weekHonor = out.weekHonor + (k.honor or 0)
            local z = byZone[k.zone]
            if not z then z = { zone = k.zone, n = 0, honor = 0, last = k.at }; byZone[k.zone] = z; out.zones[#out.zones + 1] = z end
            z.n, z.honor = z.n + (k.n or 0), z.honor + (k.honor or 0)
        end
        if k.at >= dayStart then out.today = out.today + (k.n or 0) end
        if #out.recent < 60 then out.recent[#out.recent + 1] = k end
    end
    table.sort(out.zones, function(a, b) return a.n > b.n end)
    local me = Me()
    for _, b in ipairs(DB().bgs) do
        if b.who == me and (b.at or 0) >= weekStart then out.bgWeek = out.bgWeek + (b.hk or 0) end
    end
    -- a weekly in the log that asks for kills ("Kill 25 players ...")
    for _, q in ipairs(H.Weeklies()) do
        if q.state == "log" and q.obj and q.obj:lower():find("kill") then out.weekly = q break end
    end
    return out
end
function H.InMatch() return Char().match end
H.GUIDE = GUIDE

----------------------------------------------------------------------
-- the planner: this week's room in weeklies and wins, and one line on what to do next
----------------------------------------------------------------------
function H.Plan()
    local r = H.Rank()
    if not r then return nil end
    local p = { rank = r, weeklies = H.Weeklies(), honor = H.Honor(), resetIn = H.ResetIn(), level = UnitLevel("player") or 0 }
    local ms = H.Measured()
    p.winRP, p.winMeasured = ms.win or GUIDE.win, ms.win ~= nil
    p.wins = ms.wins
    local open, inLog = 0, nil
    for _, q in ipairs(p.weeklies) do
        if q.state == "open" or q.state == "log" then open = open + 1 end
        if q.state == "log" and not inLog then inLog = q end
    end
    p.openWeeklies = open
    local room = r.room or 0
    local fromWeeklies = math.min(room, open * GUIDE.foh)
    p.winsNeeded = p.winRP > 0 and math.ceil(math.max(0, room - fromWeeklies) / p.winRP) or nil
    local firstOpen
    for _, q in ipairs(p.weeklies) do if q.state == "open" then firstOpen = firstOpen or q end end
    if r.atCap then
        p.next = ("You're at this week's cap (%s). More Rank Points won't count until it rises%s. Battlegrounds still give Honor.")
            :format(fmtN(r.cap), p.resetIn and (" in " .. H.Duration(p.resetIn)) or "")
    elseif inLog then
        p.next = ("Turn in %s (it's in your quest log): about +%d Rank Points."):format(inLog.title, GUIDE.foh)
    elseif firstOpen and p.level >= 60 then
        p.next = ("Pick up %s from Wizzik Dustfizz in Gadgetzan: about +%d Rank Points, +%d Honor."):format(firstOpen.title, GUIDE.foh, GUIDE.fohHonor)
    elseif firstOpen then
        p.next = ("The Field of Honor weeklies need level 60 (Wizzik Dustfizz, Gadgetzan). Until then: battlegrounds.")
    elseif p.winsNeeded and p.winsNeeded > 0 then
        p.next = ("Battlegrounds: about %d wins to this week's cap (%s per win, %s)."):format(p.winsNeeded, fmtN(p.winRP),
            p.winMeasured and ("your average of " .. p.wins .. " wins") or "guide number until you have a win logged")
    end
    return p
end

function H.Duration(sec)
    sec = math.max(0, math.floor(sec or 0))
    local d, h, m = math.floor(sec / 86400), math.floor(sec % 86400 / 3600), math.floor(sec % 3600 / 60)
    if d > 0 then return ("%dd %dh"):format(d, h) end
    if h > 0 then return ("%dh %dm"):format(h, m) end
    return ("%dm"):format(m)
end

----------------------------------------------------------------------
-- events (no combat log). Bursts (rep + currency + renown fire together) are read once, 0.5 s later.
----------------------------------------------------------------------
local ev = CreateFrame("Frame")
local queued
local function Soon()
    if queued then return end
    queued = true
    C_Timer.After(0.5, function() queued = false; Check() end)
end

for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "QUEST_TURNED_IN", "QUEST_ACCEPTED",
    "CURRENCY_DISPLAY_UPDATE", "UPDATE_FACTION", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED", "PLAYER_PVP_KILLS_CHANGED",
    "PVP_MATCH_COMPLETE", "UPDATE_BATTLEFIELD_STATUS", "UPDATE_BATTLEFIELD_SCORE" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, e, a1, a2)
    if e == "PLAYER_LOGIN" then
        DB(); Char()
        return
    end
    if e == "PLAYER_ENTERING_WORLD" or e == "ZONE_CHANGED_NEW_AREA" then
        ZoneCheck(e, a1, a2)
        Soon()
    elseif e == "QUEST_TURNED_IN" then
        local id = num(a1)
        FindFoH()
        local q = id and fohById[id]
        if q then
            Cause(q.title, "weekly")
            ExpectRP(q.title)
        else
            local t = id and call(C_QuestLog, "GetTitleForQuestID", id)
            Cause(t or "a quest", "quest")
        end
        Soon()
        changed("weekly")
    elseif e == "QUEST_ACCEPTED" then
        changed("weekly")
    elseif e == "PVP_MATCH_COMPLETE" or e == "UPDATE_BATTLEFIELD_STATUS" or e == "UPDATE_BATTLEFIELD_SCORE" then
        MatchResult()
    else
        Soon()
    end
end)

----------------------------------------------------------------------
-- opening it: the hub button's drawer, /vhonor
----------------------------------------------------------------------
local function Open(section)
    if _G.VoidHub_Open then _G.VoidHub_Open("VoidHonor", section) return end
    say("the VoidHub window isn't loaded.")
end
H.Open = Open
VoidHubLaunchers = VoidHubLaunchers or {}
VoidHubLaunchers.VoidHonor = { icon = "Interface\\Icons\\INV_BannerPVP_02", onClick = function() Open() end }

SLASH_VOIDHONOR1, SLASH_VOIDHONOR2 = "/vhonor", "/voidhonor"
SlashCmdList.VOIDHONOR = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if H.BgSlash and H.BgSlash(msg) then return end   -- /vhonor voice, /vhonor box on|off (BgBox.lua)
    if msg == "log" then Open("log") elseif msg == "bg" then Open("bgs") else Open() end
end
