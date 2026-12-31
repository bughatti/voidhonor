----------------------------------------------------------------------
-- VoidHonor PvP quests (the user, 2026-11-27: "next step is adding quests for pvp").
--
-- The list (QuestData.lua, generated): every WoW Forever PvP quest from Blizzard's own quest data, givers and
-- spots from our captures and VoidDB. Here: what each one means for THIS character, read live from the game:
--   done           handed in (one-time quests), from any of its level-bracket copies
--   in your log    with where to turn it in
--   repeatable     turn-ins you can do again (marks, armor scraps...)
--   locked         the reputation it asks for, or the Field of Honor week before it
--   open           you can take it: who gives it and where (click: the way there)
-- plus your battleground marks, the currency most turn-ins take.
----------------------------------------------------------------------
local ADDON, ns = ...
if ns.pvpOff == true then return end   -- VoidHonor Parts.lua: the PvP part is off
local H = _G.VoidHonorHub
if not H then return end

-- the battleground marks (items): what the turn-ins and the Honor shop take
local MARKS = { { 20558, "Warsong Gulch" }, { 20559, "Arathi Basin" }, { 20560, "Alterac Valley" }, { 274895, "Darkspear Islands" } }
H.MARKS = MARKS

-- reputation standing names by raw value (Classic thresholds: 3000 Friendly, 9000 Honored, 21000 Revered, 42000 Exalted)
local STANDING = { { 42000, "Exalted" }, { 21000, "Revered" }, { 9000, "Honored" }, { 3000, "Friendly" }, { 0, "Neutral" } }
local function StandingName(raw)
    for _, s in ipairs(STANDING) do if raw >= s[1] then return s[2] end end
    return "Unfriendly"
end

local function FactionName(id)
    local n = ns.PVP_FACTION_NAMES and ns.PVP_FACTION_NAMES[id]
    if n and n ~= "" then return n end
    local f = C_Reputation and C_Reputation.GetFactionDataByID and C_Reputation.GetFactionDataByID(id)
    return f and f.name or ("faction " .. id)
end

local function Standing(id)
    local f = C_Reputation and C_Reputation.GetFactionDataByID and C_Reputation.GetFactionDataByID(id)
    return f and f.currentStanding
end

local function Done(id) return C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(id) or false end
local function InLog(id)
    local i = C_QuestLog and C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(id)
    return i ~= nil and i ~= 0
end

function H.Marks()
    local out = {}
    for _, m in ipairs(MARKS) do
        out[#out + 1] = { id = m[1], bg = m[2], n = C_Item and C_Item.GetItemCount and C_Item.GetItemCount(m[1], true) or 0 }
    end
    return out
end

local GROUPS = { "Field of Honor", "Every battleground", "Warsong Gulch", "Arathi Basin", "Alterac Valley", "Darkspear Islands" }

-- the quests for this character: { groups = { { name, rows = {...} } }, marks = {...}, counts = {open, log, done} }
function H.Quests()
    local side = H.Side():sub(1, 1)
    local level = UnitLevel("player") or 0
    local by = {}
    local counts = { open = 0, log = 0, done = 0, rep = 0, locked = 0 }
    local prevFoH = true   -- Field of Honor: each week asks for the one before it
    for _, q in ipairs(ns.PVP_QUESTS or {}) do
        local qside = q[3]
        if qside == "" or qside == side then
            local r = { q = q, title = q[1], group = q[2] }
            local done, log, logId = false, false, nil
            for _, id in ipairs(q.ids) do
                if Done(id) then done = true end
                if InLog(id) then log, logId = true, id end
            end
            -- repeatable turn-ins are never flagged done; a daily is flagged done until the daily reset (Codex 11-27)
            local repeatable = q.flags:find("r") ~= nil or (q.flags:find("d") ~= nil and not done)
            -- the reputation it asks for
            local lock
            if q.need ~= "" then
                local f, raw = q.need:match("^(%d+):(%d+)")
                f, raw = tonumber(f), tonumber(raw)
                if f and raw then
                    local mine = Standing(f)
                    if not mine or mine < raw then lock = StandingName(raw) .. " with " .. FactionName(f) end
                end
            end
            local foh = q[2] == "Field of Honor"
            if foh then
                if not done and not log and not prevFoH then lock = "the week before it" end
                if not done and not log and prevFoH and level < 60 then lock = "level 60" end
                -- and its calendar week: Week 5 isn't offered before the reset even with Week 4 done (the user,
                -- 2026-11-30: "you show week 5 open, its not, i just went down to him")
                local wk = tonumber((q[1] or ""):match("Week (%d+)"))
                local now = H.FoHWeekNow and H.FoHWeekNow()
                if not done and not log and not lock and wk and now and wk > now then
                    if wk == now + 1 then
                        local s = H.ResetIn and H.ResetIn()
                        lock = s and s > 0 and ("the weekly reset (in %s)"):format(s >= 86400 and (math.floor(s / 86400) .. "d " .. math.floor(s % 86400 / 3600) .. "h")
                            or (math.floor(s / 3600) .. "h " .. math.floor(s % 3600 / 60) .. "m")) or "the weekly reset"
                    else
                        lock = ("%d more weekly resets"):format(wk - now)
                    end
                end
                prevFoH = done
            end
            if log then
                r.state = "log"; r.id = logId
            elseif done and not repeatable then
                r.state = "done"
            elseif lock then
                r.state = "locked"; r.lock = lock
            elseif q.maybeGone then
                -- VoidDB marks every copy hidden and nobody has seen its giver: may not be in WoW Forever (generator note)
                r.state = "gone"
            elseif repeatable then
                r.state = "repeat"
            else
                r.state = "open"
            end
            counts[r.state] = (counts[r.state] or 0) + 1
            by[q[2]] = by[q[2]] or {}
            table.insert(by[q[2]], r)
        end
    end
    local order = { log = 1, open = 2, ["repeat"] = 3, locked = 4, done = 5, gone = 6 }
    local groups = {}
    local seen = {}
    local function add(name)
        local rows = by[name]
        if not rows or seen[name] then return end
        seen[name] = true
        -- Field of Honor stays in week order; the rest: in your log, open, repeatable, locked, done
        if name ~= "Field of Honor" then
            local idx = {}
            for i, r in ipairs(rows) do idx[r] = i end
            table.sort(rows, function(a, b)
                if order[a.state] ~= order[b.state] then return order[a.state] < order[b.state] end
                return idx[a] < idx[b]
            end)
        end
        groups[#groups + 1] = { name = name, rows = rows }
    end
    for _, g in ipairs(GROUPS) do add(g) end
    for name in pairs(by) do add(name) end
    return { groups = groups, marks = H.Marks(), counts = counts }
end

-- what a quest pays, short: "+150 Frostwolf Clan, Frostwolf Insignia Rank 3"
function H.QuestReward(q)
    local parts = {}
    local ids = {}
    for f in pairs(q.reps or {}) do ids[#ids + 1] = f end
    table.sort(ids, function(a, b) return (q.reps[a] or 0) > (q.reps[b] or 0) end)
    for _, f in ipairs(ids) do parts[#parts + 1] = ("+%d %s"):format(q.reps[f], FactionName(f)) end
    if q.reward and q.reward ~= "" then parts[#parts + 1] = q.reward end
    return table.concat(parts, ", ")
end

-- the way to the giver (or, for a quest in your log, to where it's handed in)
function H.QuestGo(r)
    local q = r.q
    if not (ns.Route and q) then return false end
    local inLog = r.state == "log"
    local m, x, y, who = q.m, q.x, q.y, q.giver
    if inLog and q.tm then m, x, y, who = q.tm, q.tx, q.ty, q.turnin end
    if not m then return false end
    local zone = C_Map and C_Map.GetMapInfo and (C_Map.GetMapInfo(m) or {}).name or ""
    return ns.Route:Go({ map = m, x = x, y = y, name = (who ~= "" and who or q[1]), zone = zone }, { arrive = 8 })
end

-- quest log changes: the page redraws
local ev = CreateFrame("Frame")
for _, e in ipairs({ "QUEST_TURNED_IN", "QUEST_ACCEPTED", "QUEST_REMOVED", "BAG_UPDATE_DELAYED" }) do pcall(ev.RegisterEvent, ev, e) end
local queued = false
ev:SetScript("OnEvent", function()
    if queued then return end
    queued = true
    C_Timer.After(1, function() queued = false; if H.Notify then H.Notify("quests") end end)
end)
