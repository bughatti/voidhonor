----------------------------------------------------------------------
-- VoidHonor capture timers (the user, 2026-11-29: "add capture timers to voidhonor", after seeing another player's
-- "Capping: 0:13 - Dun Baldar North Bunker (Horde)" in Alterac Valley).
--
-- Under the battleground box: one bar per base / tower / bunker / graveyard being captured, in the colour of the side
-- taking it, counting down to when it falls. How: the map's own icons (C_AreaPoiInfo, AREA_POIS_UPDATED). An icon
-- that turns to a faction's "being captured" picture starts that map's capture time (WoW Forever: Arathi Basin and
-- Darkspear Islands 60 s, Alterac Valley 300 s; MAPS[].capTime in BgBox.lua). The icon numbers and times are facts
-- of the game, checked against the long-running Capping addon (research, memory reference-capping-bg-timers).
-- Zoned in mid-capture (a /reload, a late join): the game's own seconds-left for the icon when it gives one, else the
-- bar says "being taken" with no countdown: never a guessed time.
--
-- Click a bar: "/i LM: Horde caps in 0:42" in instance chat. The click is you typing it (an action button running a
-- macro). Out of combat only: the game blocks changing what a click says during a fight (same as Capping).
----------------------------------------------------------------------
local ADDON, ns = ...
if ns.pvpOff == true then return end   -- VoidHonor Parts.lua: the PvP part is off
local H = _G.VoidHonorHub
if not H then return end

-- the map icon (textureIndex) of a point being captured -> the side taking it
local CONFLICT = {
    [4] = "A", [14] = "H",       -- graveyard
    [9] = "A", [12] = "H",       -- tower / bunker
    [17] = "A", [19] = "H",      -- mine
    [22] = "A", [24] = "H",      -- lumber mill
    [27] = "A", [29] = "H",      -- blacksmith
    [32] = "A", [34] = "H",      -- farm
    [37] = "A", [39] = "H",      -- stables
    [137] = "A", [139] = "H", [142] = "A", [144] = "H", [147] = "A", [149] = "H", [152] = "A", [154] = "H",
    [208] = "A", [209] = "H", [213] = "A", [214] = "H",   -- market, ruins
    [218] = "A", [219] = "H",                             -- shrine
}
local SIDE_NAME = { A = "Alliance", H = "Horde" }
local SIDE_RGB = { A = { 0.20, 0.45, 0.95 }, H = { 0.85, 0.15, 0.12 } }

local T = { live = {}, calm = {} }   -- calm[name]: read not being captured since zoning in
local rows = {}
T.rows = rows   -- (the test reads the bars)
H.BgTimers = T

local function secret(v) return issecretvalue and issecretvalue(v) end

-- Alterac Valley's points in a bubble: names that can't be mixed up. The box's status lines say "SH" for both
-- Stonehearth Bunker and Stonehearth Graveyard (their group heading tells them apart there; two "SH" bubbles side by
-- side didn't, seen in AV 2026-11-29). The usual call names: GY for graveyards, B for bunkers.
local BUBBLE_NAME = {
    ["Dun Baldar North Bunker"] = "DBN", ["Dun Baldar South Bunker"] = "DBS", ["Icewing Bunker"] = "IWB",
    ["Stonehearth Bunker"] = "SHB", ["Iceblood Tower"] = "IBT", ["Tower Point"] = "TP",
    ["East Frostwolf Tower"] = "EFW", ["West Frostwolf Tower"] = "WFW",
    ["Stormpike Aid Station"] = "Aid", ["Stormpike Graveyard"] = "SPGY", ["Stonehearth Graveyard"] = "SHGY",
    ["Snowfall Graveyard"] = "SFGY", ["Iceblood Graveyard"] = "IBGY", ["Frostwolf Graveyard"] = "FWGY",
    ["Frostwolf Relief Hut"] = "RH",
}

-- the short name the box uses for a point ("LM", "DBN"), else its own name
local function shortOf(m, name)
    if BUBBLE_NAME[name] then return BUBBLE_NAME[name] end
    for _, b in ipairs(m.bases or {}) do if b[1] == name then return b[2] end end
    for _, g in ipairs(m.status or {}) do
        for _, o in ipairs(g[2]) do if o[1] == name then return o[2] end end
    end
    return name
end

-- read the map's points: start a bar for each newly contested one, drop the ones that aren't any more
function T.Scan(now)
    now = now or GetTime()
    local _, m = H.BgState()
    if not (m and m.capTime) or (H.BgMatchOver and H.BgMatchOver()) then wipe(T.live); return end
    local ok, ui = pcall(C_Map.GetBestMapForUnit, "player")
    if not (ok and ui) then return end
    local okA, ids = pcall(C_AreaPoiInfo.GetAreaPOIForMap, ui)
    -- a failed read keeps what we have (else every bar would go, and come back at the full time, Sol)
    if not (okA and type(ids) == "table") then return end
    local seen, owner = {}, {}
    for _, id in ipairs(ids) do
        local okD, p = pcall(C_AreaPoiInfo.GetAreaPOIInfo, ui, id)
        -- (a point we can't read this time stays as it was: see the end pass)
        if okD and type(p) == "table" and type(p.name) == "string" and not secret(p.name)
            and type(p.textureIndex) == "number" and not secret(p.textureIndex) then
            local side = CONFLICT[p.textureIndex]
            owner[p.name] = H.BgOwnerOf and H.BgOwnerOf(p.description) or "N"
            -- seen calm since we came in: a capture that starts after this is one we saw start
            if not side then T.calm[p.name] = true end
            if side then
                seen[p.name] = true
                local t = T.live[p.name]
                -- the game's own time left, when it has one for this point
                local function gameLeft()
                    if not C_AreaPoiInfo.GetAreaPOISecondsLeft then return nil end
                    local okL, s = pcall(C_AreaPoiInfo.GetAreaPOISecondsLeft, id)
                    if okL and type(s) == "number" and not secret(s) and s > 0 and s <= m.capTime + 5 then return s end
                end
                -- a bar with no time yet: the game may give one later (Sol)
                if t and t.side == side and not t.ends then
                    local s = gameLeft()
                    if s then t.ends = now + s end
                end
                if not t or t.side ~= side or t.done then
                    local left = gameLeft()
                    -- a capture we didn't see start (it was already running when we first read this point, since
                    -- zoning in): no start time. Seen calm before, or seen switching sides: we saw it start. Per
                    -- point, so a first read that came back empty can't make later ones look new (Sol)
                    local unknown = (left == nil) and not (T.calm[p.name] or t)
                    T.live[p.name] = { side = side, short = shortOf(m, p.name), name = p.name, total = m.capTime,
                        ends = (not unknown) and (now + (left or m.capTime)) or nil,
                        -- no time known: it falls within capTime of when we first saw it (an upper limit, not a guess)
                        latest = unknown and (now + m.capTime) or nil }
                end
            end
        end
    end
    -- a capture that ended: the bubble goes dark and stays DONE_SECS, saying how it ended (the user, 2026-11-29:
    -- "when its done that bar goes to black or a darker color showing its done"): taken by the side that assaulted
    -- it, or held by the other side (they took it back in time)
    -- only a point read this time and no longer contested has ended: one we couldn't read (or that left the list)
    -- keeps its bubble running (Sol: a failed read marked it done, then the next read restarted it at the full time)
    for name, t in pairs(T.live) do
        local o = owner[name]
        if not seen[name] and not t.done and o ~= nil then
            t.done = now
            -- a tower or bunker the attackers held to the end is burned (the map says destroyed), not taken (AV 2026-11-29)
            t.result = (o == "D") and "burned" or (o == t.side) and "taken" or ((o == "A" or o == "H") and "held" or "done")
            t.heldBy = (o == "A" or o == "H") and o or nil
        end
    end
end
T.DONE_SECS = 45

-- "1:05", "0:42"
local function mmss(s)
    s = math.max(0, math.floor(s + 0.5))
    return ("%d:%02d"):format(math.floor(s / 60), s % 60)
end

-- what a click says
function T.Message(t, now)
    local side = SIDE_NAME[t.side] or "?"
    if t.done then
        if t.result == "taken" then return ("%s: taken by the %s"):format(t.short, side) end
        if t.result == "burned" then return ("%s: burned by the %s"):format(t.short, side) end
        if t.result == "held" then return ("%s: held by the %s"):format(t.short, SIDE_NAME[t.heldBy] or "?") end
        return ("%s: over"):format(t.short)
    end
    if not t.ends then
        if t.latest then return ("%s: %s is taking it, falls within %s"):format(t.short, side, mmss(t.latest - (now or GetTime()))) end
        return ("%s: %s is taking it"):format(t.short, side)
    end
    return ("%s: %s caps in %s"):format(t.short, side, mmss(t.ends - (now or GetTime())))
end

----------------------------------------------------------------------
-- the bars
----------------------------------------------------------------------
----------------------------------------------------------------------
-- the bubbles: small rounded pills, three to a row under the box (the user, 2026-11-29: "a bunch of smaller
-- elongated bubbles that show a bar countdown and when its done that bar goes to black or a darker color showing
-- its done"). Each: the short name on the left, the time on the right, the side's colour draining left as the
-- time runs out. Done: dark, with how it ended ("taken" / "held"), for DONE_SECS.
----------------------------------------------------------------------
local COLS, PILL_H, PILL_GAP = 3, 20, 4
local BUBBLE = { bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } }
local holder = nil
local function row(i)
    local r = rows[i]
    if r then return r end
    -- an action button running a macro: the click is the player typing the line (set in PreClick, out of combat)
    r = CreateFrame("Button", nil, holder, "InsecureActionButtonTemplate,BackdropTemplate")
    r:SetHeight(PILL_H)
    r:RegisterForClicks("AnyUp")
    r:SetAttribute("type", "macro")
    -- WoW Forever turns ActionButtonUseKeyDown on by default: an up-click alone would run nothing (Sol)
    r:SetAttribute("useOnKeyDown", false)
    if r.SetBackdrop then r:SetBackdrop(BUBBLE) end
    r.fill = r:CreateTexture(nil, "BORDER")
    r.fill:SetPoint("TOPLEFT", 3, -3); r.fill:SetPoint("BOTTOMLEFT", 3, 3)
    r.label = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.label:SetPoint("LEFT", 7, 0)
    r.label:SetJustifyH("LEFT")
    r.label:SetWordWrap(false)
    r.label:SetShadowOffset(1, -1)
    r.time = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.time:SetPoint("RIGHT", -7, 0)
    r.time:SetShadowOffset(1, -1)
    r.label:SetPoint("RIGHT", r.time, "LEFT", -3, 0)
    r:SetScript("PreClick", function(self)
        if InCombatLockdown() then
            self:SetAttribute("macrotext", nil)
            print("|cff00c7ffVoidHonor|r: a capture timer can't be called out during a fight (the game blocks it); the box's call buttons still work.")
            return
        end
        local t = self.t and T.live[self.t.name]
        self:SetAttribute("macrotext", t and ("/i " .. T.Message(t)) or nil)
    end)
    r:SetScript("PostClick", function(self) if not InCombatLockdown() then self:SetAttribute("macrotext", nil) end end)
    r:SetScript("OnEnter", function(self)
        local t = self.t
        if not t then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(t.name)
        local now = GetTime()
        if t.done then
            GameTooltip:AddLine(("%s %s ago"):format(T.Message(t):gsub("^[^:]+: ", ""):gsub("^%l", string.upper), mmss(now - t.done)), 1, 1, 1, true)
        elseif t.ends then
            GameTooltip:AddLine(("%s capture it in %s"):format(SIDE_NAME[t.side], mmss(t.ends - now)), 1, 1, 1, true)
        else
            GameTooltip:AddLine(("%s are taking it: it started before you came in, so it falls within %s (the longest a capture takes)")
                :format(SIDE_NAME[t.side], mmss((t.latest or now) - now)), 1, 1, 1, true)
        end
        GameTooltip:AddLine("Click: say it in instance chat (out of combat).", 0.6, 0.6, 0.65)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rows[i] = r
    return r
end

function T.Draw()
    local box, m = H.BgState()
    if not (holder and box and box:IsShown() and m and m.capTime) then if holder then holder:Hide() end return end
    -- the game is won: nothing is being captured any more
    if H.BgMatchOver and H.BgMatchOver() then
        wipe(T.live)
        for _, r in ipairs(rows) do r.t = nil; r:Hide() end
        holder:Hide()
        return
    end
    local now = GetTime()
    local list = {}
    for name, t in pairs(T.live) do
        -- the time ran out but the map hasn't changed yet: done (taken, the usual end); an upper limit that ran out: over
        if not t.done and t.ends and now > t.ends + 3 then t.done, t.result = now, "taken" end
        if not t.done and t.latest and now > t.latest + 3 then t.done, t.result = now, "done" end
        if t.done and now - t.done > T.DONE_SECS then T.live[name] = nil else list[#list + 1] = t end
    end
    -- running first (soonest to fall first), then the ones just done (newest first)
    table.sort(list, function(a, b)
        if (a.done ~= nil) ~= (b.done ~= nil) then return a.done == nil end
        if a.done then return a.done > b.done end
        local ea, eb = a.ends or a.latest or 0, b.ends or b.latest or 0
        if ea ~= eb then return ea < eb end
        return a.name < b.name
    end)
    -- under whatever hangs lowest: the open call panel, else the prep panel, else the strip (under the strip alone,
    -- the open call panel covered the first bars: Alterac Valley, 2026-11-29)
    local _, _, calls, prep = H.BgState()
    local under = (calls and calls:IsShown() and calls) or (prep and prep:IsShown() and prep) or box
    holder:ClearAllPoints()
    holder:SetPoint("TOPLEFT", under, "BOTTOMLEFT", 0, -3)
    holder:SetPoint("TOPRIGHT", under, "BOTTOMRIGHT", 0, -3)
    local rowsN = math.ceil(#list / COLS)
    holder:SetHeight(math.max(1, rowsN * (PILL_H + PILL_GAP)))
    local pw = math.max(40, ((holder:GetWidth() or 0) - (COLS - 1) * PILL_GAP) / COLS)
    for i, t in ipairs(list) do
        local r = row(i)
        local col, line = (i - 1) % COLS, math.floor((i - 1) / COLS)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", col * (pw + PILL_GAP), -line * (PILL_H + PILL_GAP))
        r:SetWidth(pw)
        -- a bubble now showing another point: its open tooltip would describe the old one (Sol)
        if r.t ~= t and GameTooltip:GetOwner() == r then GameTooltip:Hide() end
        r.t = t
        local c = SIDE_RGB[t.side] or { 0.5, 0.5, 0.5 }
        local inner = math.max(1, pw - 6)
        if t.done then
            -- done: dark, and how it ended
            if r.SetBackdropColor then r:SetBackdropColor(0.03, 0.03, 0.04, 0.95); r:SetBackdropBorderColor(0.25, 0.25, 0.28, 1) end
            r.fill:SetColorTexture(0.10, 0.10, 0.12, 1)
            r.fill:SetWidth(inner)
            r.label:SetText("|cff8c8c9e" .. t.short .. "|r")
            r.time:SetText((t.result == "taken" or t.result == "burned") and ("|cff%s%s|r"):format(t.side == "H" and "b36b62" or "6b86b3", t.result)
                or t.result == "held" and ("|cff%s%s|r"):format(t.heldBy == "H" and "b36b62" or "6b86b3", "held")
                or "|cff6c6c78over|r")
        else
            if r.SetBackdropColor then r:SetBackdropColor(0.05, 0.05, 0.07, 0.92); r:SetBackdropBorderColor(c[1], c[2], c[3], 0.9) end
            if t.ends then
                local left = math.max(0, t.ends - now)
                r.fill:SetColorTexture(c[1], c[2], c[3], 0.75)
                r.fill:SetWidth(math.max(1, inner * (left / t.total)))
                -- the last 30 seconds in gold
                r.time:SetText((left <= 30 and "|cffffd200" or "|cffffffff") .. mmss(left) .. "|r")
            else
                -- no exact time: a fainter full bubble with the upper limit ("< 4:12")
                r.fill:SetColorTexture(c[1], c[2], c[3], 0.35)
                r.fill:SetWidth(inner)
                r.time:SetText(t.latest and ("|cffbbbbbb<%s|r"):format(mmss(t.latest - now)) or "|cffbbbbbb?|r")
            end
            r.label:SetText(t.short)
        end
        r:Show()
    end
    for i = #list + 1, #rows do rows[i].t = nil; rows[i]:Hide() end
    holder:SetShown(#list > 0)
end

local function build()
    if holder then return end
    holder = CreateFrame("Frame", nil, UIParent)
    holder:SetSize(10, 10)
    holder:Hide()
    -- the clock runs on its own always-shown frame: a hidden holder would stop it, and the bars wouldn't come back
    -- when the box shows again (Sol)
    local clock = CreateFrame("Frame", nil, UIParent)
    clock:SetSize(1, 1)
    clock:Show()
    local acc = 0
    clock:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.2 then return end
        acc = 0
        T.Draw()
    end)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("AREA_POIS_UPDATED")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
ev:SetScript("OnEvent", function(_, e)
    if e ~= "AREA_POIS_UPDATED" then
        -- a new battleground (or out of one): nothing carries over, and the first look can't know start times
        wipe(T.live)
        wipe(T.calm)
        C_Timer.After(1, function() build(); T.Scan(); T.Draw() end)
        return
    end
    build()
    T.Scan()
    T.Draw()
end)
