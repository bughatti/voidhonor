----------------------------------------------------------------------
-- VoidHonor battleground box (the user, 2026-11-27): "some form of a pop-up that's constantly up when you're in a
-- battleground ... basic strategies for different battlegrounds ... buttons ... incoming lumber mill, incoming
-- blacksmith ... so people don't have to sit and type". Decided: one fixed plan per battleground per faction, "Inc 3+"
-- is the only count, it starts as a thin strip that opens to the call buttons, and the player's OWN voice link (never
-- built in) goes out from a Voice button.
--
-- What the game allows, measured with VoidDev's BgProbe in a live Darkspear Islands match (2026-11-27):
--   * chat from a CLICK-RUN MACRO goes out; chat sent by addon code is silently dropped; addon-to-addon messages are
--     locked (11 AddOnMessageLockdown); teammates' chat is secret to addons. So every call here is a secure macro
--     button (SecureActionButtonTemplate, type "macro") the player clicks: the click is them typing it. Nothing is
--     ever sent by itself, nothing is read from chat, and other players' addons can't be signalled (no flashing box).
--   * the map's points (C_AreaPoiInfo) give the base names and owner ("Horde Controlled" ...) during a match.
-- Secure buttons can't be built or changed in combat, so every button for the map is set up when you zone in (out of
-- combat, synchronously, never on a timer; a setup that meets combat waits for it to end). Opening and closing the
-- call panel uses Blizzard's secure toggle (SecureHandlerClickTemplate), so it works mid-fight. Scores, base colors
-- and the cooldown shading are plain textures and text, changed any time.
--
-- Plans are our own wording from the research (reports/WoW Forever battleground strategies.md); each fits in one
-- macro (255 characters, checked by tools/cmd/vhonor-bgbox-test). With lead or assist the first plan line goes out
-- as a raid warning (/rw), else everything goes to /i.
----------------------------------------------------------------------
local ADDON, ns = ...
if ns.pvpOff == true then return end   -- VoidHonor Parts.lua: the PvP part is off
local H = _G.VoidHonorHub
if not H then return end

local COOLDOWN = 10          -- seconds a call button stays shaded after a click (shading only: secure buttons can't be
                             -- switched off in combat; it tells you, and everyone else, you just said it)
local W, ROW = 460, 20   -- 330 was too narrow: the score ran under Shout plan (seen in game 2026-11-27); 460 with Join VC

-- Call groups (the user, 2026-11-28, Warsong Gulch: "how can we make gulch plan box better" -> "do all of them"):
-- each group starts its own row and has its own color, so the right call is found by color mid-fight.
--   e = their flag carrier (red), d = our flag room / defense (blue), t = team (green), o = objectives you attack (orange). No group = the plain look.
local GROUP_BG = { e = { 0.30, 0.07, 0.07 }, d = { 0.07, 0.13, 0.30 }, t = { 0.07, 0.22, 0.09 }, p = { 0.20, 0.10, 0.28 },
    o = { 0.30, 0.16, 0.05 } }
local GROUP_NAME = { e = "their flag carrier", d = "our flag room", t = "team", p = "pings", o = "objectives" }
-- Pings (the user, 2026-12-01: "if im hovering and i select a person far away i can hit a button ... i am seeing these
-- guys do it quick"). Blizzard's /ping takes [@mouseover] (SlashCommandsOverrides.lua, C_Ping.SendMacroPing): with a
-- KEY set on the call it pings the person under your mouse; clicking the button (no unit under the mouse then) pings
-- your target. The game refuses it itself when the leader turned pings off ("disabled by leader").
-- All six unit pings, by the numbers /ping takes in every language (1 attack, 2 warning, 3 on my way, 4 assist,
-- 5 not a threat, 6 threat: SlashCommandsOverrides.lua pingNameToTypeTable).
local function Ping(label, n, what)
    return { label, nil, "p", macro = ("/ping [@mouseover,exists][@target,exists] %d"):format(n),
        say = ("ping %s (mouseover, else target)"):format(what) }
end
local PING_CALLS = { Ping("Attack", 1, "Attack"), Ping("Warning", 2, "Warning"), Ping("On my way", 3, "On my way"),
    Ping("Assist", 4, "Assist"), Ping("Threat", 6, "Threat"), Ping("Not threat", 5, "Not a threat") }
-- With lead or assist, "Kill EFC" also puts a skull on your target (raid marks need lead or assist).
local SKULL_KILL = { "Skull EFC", "/tm [harm,nodead] 8\n/i Kill EFC, it has the skull!" }

----------------------------------------------------------------------
-- the maps: battleground by instance id or name; bases = { map point name, short label for buttons and chat }
----------------------------------------------------------------------
-- "Go" (the user, 2026-12-01: "buttons next to each for go, like to be able to tell me to go to st or lm")
local BASE_CALLS = { { "Inc", "Inc %s" }, { "Inc 3+", "Inc %s 3+" }, { "Help", "Need help %s" }, { "Safe", "%s safe" },
    { "Go", "Go %s" }, { "At", "Enemies at %s" } }
-- the At call carries the enemies-near-you count ("At 3" -> "/i 3 at Farm"); Inc / Inc 3+ stay fixed (the user,
-- 2026-12-01: "lets just go back to the normal inc, 3+ inc", the hover-sweep count on Inc was too fiddly mid-fight)
local COUNT_CALLS = { At = { "At %d", "%d at %s" } }

local MAPS = {
    {
        key = "DI", name = "Darkspear Islands", short = "Darkspear", inst = {}, uiMap = { [2524] = true },
        capTime = 60,   -- seconds a base takes to capture (WoW Forever; capture timers, BgTimers.lua)
        bases = { { "Camp", "Camp" }, { "Ruins", "Ruins" }, { "Abandoned Tower", "Tower" }, { "Shipwreck Cove", "Cove" } },
        calls = { { "Kill EFC", "Kill EFC!", "e", lead = SKULL_KILL }, { "EFC W", "EFC west bridge", "e" }, { "EFC E", "EFC east bridge", "e" },
            { "Flag up", "Flag up!", "t" }, { "Our FC", "Our FC, peel for them", "t" }, { "Hold 3", "Hold 3, don't chase a 4th", "t" } },
        plan = {
            Horde = { "Plan: 3 guard Camp, 3 guard Ruins, the rest cross the west bridge and take Cove together.",
                "Flag only once we hold 2+ bases, run it to Camp. At 3 bases hold, don't chase a 4th." },
            Alliance = { "Plan: 3 guard Cove, 3 guard Tower (from the top), the rest cross the east bridge and take Ruins.",
                "Flag only once we hold 2+ bases, run it to our closest base. At 3 bases hold, don't chase a 4th." },
        },
    },
    {
        key = "AB", name = "Arathi Basin", short = "Arathi Basin", inst = { [529] = true }, uiMap = { [1461] = true },
        capTime = 60,
        bases = { { "Stables", "ST" }, { "Farm", "Farm" }, { "Blacksmith", "BS" }, { "Lumber Mill", "LM" }, { "Gold Mine", "GM" } },
        calls = { { "N bridge", "Fight at the north bridge" }, { "S bridge", "Fight at the south bridge" },
            { "Hold 3", "Hold 3, don't overextend" }, { "No chase", "Don't chase on the roads" } },
        plan = {
            -- the user's own Horde opening
            Horde = { "Plan: first fast mount caps Farm and stays. 3-4 go LM. Everyone else runs PAST BS to the north bridge and fights there.",
                "1 player caps BS behind the fight. Farm + LM + BS wins: 1 guard per base, call inc + count, no chasing." },
            Alliance = { "Plan: 1 caps Stables and stays. 5 go LM. Everyone else runs PAST BS to the south bridge and fights there.",
                "1 player caps BS behind the fight. ST + LM + BS wins: 1 guard per base, call inc + count, no chasing." },
        },
    },
    {
        key = "WSG", name = "Warsong Gulch", short = "Warsong Gulch", inst = { [489] = true }, uiMap = { [1460] = true },
        bases = {},
        calls = {
            -- their flag carrier (red)
            { "EFC tun", "EFC tunnel", "e" }, { "EFC ramp", "EFC ramp", "e" }, { "EFC roof", "EFC roof", "e" }, { "EFC GY", "EFC at their GY", "e" },
            { "EFC mid", "EFC mid", "e" }, { "Kill EFC", "Kill EFC!", "e", lead = SKULL_KILL }, { "EFC low", "EFC low, burst them!", "e" },
            { "EFC slowed", "EFC slowed, catch them!", "e" },
            -- our flag room (blue)
            { "Inc tun", "Inc tunnel", "d" }, { "Inc ramp", "Inc ramp", "d" }, { "Inc roof", "Inc roof", "d" },
            { "Flag taken", "Our flag is taken!", "d" }, { "Flag back", "Flag back", "d" }, { "Need D", "Need D at our flag", "d" },
            { "I'm on D", "I'm on D", "d" },
            -- team (green)
            { "FC low", "FC low, heal!", "t" }, { "All O", "All O, push their room", "t" } },
        -- the top bar shows flag captures as two "n/3" counters (Alliance first, like every bar there: unverified)
        captures = true,
        plan = {
            Horde = { "Plan: 2 stay on D. The rest go mid together; FC + 2 healers into their flag room, out by the ramp, hug the east wall.",
                "Both flags out: kill the EFC away from their GY. They turtle? All 10 go in together, there's no timer." },
            Alliance = { "Plan: 2 stay on D. The rest go mid together; FC + 2 healers into their flag room, out by the ramp, hug the west wall.",
                "Both flags out: kill the EFC away from their GY. They turtle? All 10 go in together, there's no timer." },
        },
    },
    {
        key = "AV", name = "Alterac Valley", short = "Alterac Valley", inst = { [30] = true }, uiMap = { [1459] = true },
        capTime = 300,  -- towers, bunkers and graveyards: 5 minutes on WoW Forever (4 min on retail)
        bases = {},
        -- a live status block (17 objectives: no Inc/Help/Safe rows each), from the map's own names and owners (measured 2026-11-27)
        status = {
            { "Alliance bunkers", { { "Dun Baldar North Bunker", "DBN" }, { "Dun Baldar South Bunker", "DBS" }, { "Icewing Bunker", "IW" }, { "Stonehearth Bunker", "SH" } } },
            { "Horde towers", { { "Iceblood Tower", "IB" }, { "Tower Point", "TP" }, { "East Frostwolf Tower", "EFW" }, { "West Frostwolf Tower", "WFW" } } },
            { "Graveyards", { { "Stormpike Aid Station", "Aid" }, { "Stormpike Graveyard", "SP" }, { "Stonehearth Graveyard", "SH" }, { "Snowfall Graveyard", "SF" },
                { "Iceblood Graveyard", "IB" }, { "Frostwolf Graveyard", "FW" }, { "Frostwolf Relief Hut", "RH" } } },
            { "Mines", { { "Irondeep Mine", "Irondeep" }, { "Coldtooth Mine", "Coldtooth" } } },
        },
        -- one "Help" button per objective you attack (a player, 2026-12-09: missing IWB, SHB, North and South Bunker);
        -- group "o" puts them on a row of their own, first
        callsBy = {
            Horde = { { "Help IWB", "Need help at IWB", "o" }, { "Help SHB", "Need help at SHB", "o" },
                { "Help DBN", "Need help at DB North Bunker", "o" }, { "Help DBS", "Need help at DB South Bunker", "o" },
                { "Inc IBGY", "Inc IBGY" }, { "Inc FWGY", "Inc FWGY" }, { "Inc RH", "Inc Relief Hut" }, { "Inc IB/TP", "Inc IB/TP" },
                { "Bal dead", "Balinda dead" }, { "Vann pull", "Vann pull, all in!" } },
            Alliance = { { "Help IBT", "Need help at IBT", "o" }, { "Help TP", "Need help at TP", "o" },
                { "Help EFW", "Need help at East FW Tower", "o" }, { "Help WFW", "Need help at West FW Tower", "o" },
                { "Inc SHGY", "Inc SHGY" }, { "Inc SPGY", "Inc SPGY" }, { "Inc Aid", "Inc Aid Station" }, { "Inc bridge", "Inc bridge" },
                { "Galv dead", "Galvangar dead" }, { "Drek pull", "Drek pull, all in!" } },
        },
        calls = { { "Tower hit", "Our tower is hit, re-click it!" }, { "Burned", "Tower burned" }, { "Stacks 0", "Stacks 0, pull now" },
            { "Don't stop", "Don't stop mid, keep riding" }, { "Cap GY", "Cap the GY" }, { "Kill heals", "Kill their healers" } },
        plan = {
            Horde = { "Plan: ride north, don't stop. Burn SH + IW bunkers (2-3 stay on each flag), 5 kill Balinda, cap SHGY + SPGY.",
                "Burn DB N + S, cap Aid Station. No Vann pull while his buff has stacks; pull him INSIDE his room, all together." },
            Alliance = { "Plan: ride south, don't stop. Burn IB + TP (2-3 stay on each flag), 5 kill Galvangar, cap IBGY + FWGY.",
                "Burn the Frostwolf towers, cap the Relief Hut. No Drek pull while his buff has stacks; pull him INSIDE, all together." },
        },
    },
}
H.BG_MAPS = MAPS

local function Side() return H.Side() end

local function MapNow()
    local name, typ, _, _, _, _, _, inst = GetInstanceInfo()
    if typ ~= "pvp" then return nil end
    local ok, ui = pcall(C_Map.GetBestMapForUnit, "player")
    for _, m in ipairs(MAPS) do
        if (inst and m.inst[inst]) or (ok and ui and m.uiMap[ui]) or name == m.name then return m end
    end
    return { key = "?", name = name or "Battleground", short = name or "Battleground", bases = {}, calls = {}, plan = {} }
end
H.BgMapNow = MapNow

-- the plan as one macro: line 1 as a raid warning when you lead or assist, the rest to /i
function H.BgPlanMacro(m, side, lead)
    local lines = m and m.plan and m.plan[side]
    if not lines or #lines == 0 then return nil end
    local out = {}
    for i, l in ipairs(lines) do out[#out + 1] = ((i == 1 and lead) and "/rw " or "/i ") .. l end
    return table.concat(out, "\n")
end

----------------------------------------------------------------------
-- the voice link: the player's own, validated (Discord invites only), account-wide
----------------------------------------------------------------------
local function DB() VoidHonorDB = VoidHonorDB or {}; VoidHonorDB.bgbox = VoidHonorDB.bgbox or {}; return VoidHonorDB.bgbox end
function H.VoiceLinkCheck(s)
    s = (s or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if s == "" then return "" end
    local code = s:match("^https?://discord%.gg/([%w%-_]+)$") or s:match("^discord%.gg/([%w%-_]+)$")
        or s:match("^https?://discord%.com/invite/([%w%-_]+)$") or s:match("^discord%.com/invite/([%w%-_]+)$")
    if not code then return nil end
    return "https://discord.gg/" .. code
end
local function VoiceMacro()
    local l = DB().voice
    if not l or l == "" then return nil end
    return "/i Voice for this BG: " .. l .. " (calls only, join if you want)"
end
H.BgVoiceMacro = VoiceMacro

-- The game's own battleground voice channel (the user, 2026-12-04: "blizz has a default ... voice channel for anyone
-- joining a bg, but i cant see how to get to it ... just a click to join"). It is the "Instance" voice channel
-- (Enum.ChatChannelType.PublicParty, Blizzard_Channels VoiceUtils: LE_PARTY_CATEGORY_INSTANCE). Blizzard's own way in is
-- the "/voice instance" command (SlashCommands.lua VOICECHAT: logs in to voice if needed, joins and turns it on); in
-- the voice channel already, "/voice leave" turns it off. The button is a click-run macro of that command, so it is the
-- player typing it: nothing addon-made touches voice. It hides when the game says this account can't use voice chat.
local VC_PUBLIC = Enum and Enum.ChatChannelType and Enum.ChatChannelType.PublicParty or 3
local function VcSlash() return _G.SLASH_VOICECHAT1 or "/voice" end
local function VcActive()
    if not (C_VoiceChat and C_VoiceChat.GetActiveChannelType) then return false end
    local ok, t = pcall(C_VoiceChat.GetActiveChannelType)
    return ok and t == VC_PUBLIC and not (issecretvalue and issecretvalue(t))
end
local function VcUsable()
    if not (C_VoiceChat and C_VoiceChat.CanPlayerUseVoiceChat) then return false end
    local ok, can = pcall(C_VoiceChat.CanPlayerUseVoiceChat)
    return ok and can == true
end
-- the macro and label for now: join, or leave when you're in it
function H.BgVcMacro()
    if not VcUsable() then return nil end
    if VcActive() then return VcSlash() .. " " .. ((VOICE_LEAVE_COMMAND or "leave"):lower()), "In VC", true end
    return VcSlash() .. " " .. ((INSTANCE or "instance"):lower()), "Join VC", false
end

----------------------------------------------------------------------
-- the box
----------------------------------------------------------------------
local box, strip, calls, toggle, planBtn, voiceBtn, vcBtn, titleFS, scoreFS, prep, bigPlan
local callBtns, baseRows = {}, {}

-- the box's size (its scale), dragged with the corner grip
local SCALE_MIN, SCALE_MAX = 0.6, 1.6
function H.BgScale()
    local s = tonumber(DB().scale) or 1
    return math.max(SCALE_MIN, math.min(SCALE_MAX, s))
end
-- out of combat only (secure buttons inside); the top-left corner stays where it is on screen. dragging = the grip
-- saves the spot once, when the drag ends
function H.BgSetScale(s, dragging)
    if not box or InCombatLockdown() then return end
    s = math.max(SCALE_MIN, math.min(SCALE_MAX, math.floor(s * 100 + 0.5) / 100))
    local old = box:GetScale()
    if math.abs(s - old) < 0.005 then return end
    local left, top = box:GetLeft(), box:GetTop()
    box:SetScale(s)
    if left and top then
        -- GetLeft / GetTop are in the box's units at the old scale: the same screen spot at the new one
        box:ClearAllPoints()
        box:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * old / s, top * old / s)
    end
    DB().scale = s ~= 1 and s or nil
    if not dragging and ns.MoveSave then ns.MoveSave(box) end
end
local pending                          -- a setup that met combat
local current                          -- the map it is set up for

local function flat(f, r, g, b, a)
    local t = f:CreateTexture(nil, "BACKGROUND"); t:SetAllPoints(); t:SetColorTexture(r, g, b, a)
    return t
end
local function edge(f)
    for _, p in ipairs({ { "TOPLEFT", "TOPRIGHT", true }, { "BOTTOMLEFT", "BOTTOMRIGHT", true }, { "TOPLEFT", "BOTTOMLEFT", false }, { "TOPRIGHT", "BOTTOMRIGHT", false } }) do
        local t = f:CreateTexture(nil, "BORDER")
        t:SetColorTexture(0, 0.78, 1, 0.45)
        t:SetPoint(p[1]); t:SetPoint(p[2])
        if p[3] then t:SetHeight(1) else t:SetWidth(1) end
    end
end

-- a secure macro button (built out of combat; its text and macro are set at zone-in)
local made = 0
local function SecureButton(parent, w)
    made = made + 1
    local b = CreateFrame("Button", "VoidHonorBgBtn" .. made, parent, "SecureActionButtonTemplate")
    -- left click only: a right-click (turning the camera over the box) must not send a call (Codex 2026-11-27)
    b:RegisterForClicks("LeftButtonUp", "LeftButtonDown")
    b:SetSize(w, ROW - 3)
    b.bg = flat(b, 0.08, 0.09, 0.12, 1)
    b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetColorTexture(0, 0.78, 1, 0.18)
    b.fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.fs:SetPoint("CENTER")
    -- its key (Set keys in the gear menu), small in the corner
    b.keyFS = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); b.keyFS:SetPoint("TOPRIGHT", -1, -1)
    b.keyFS:SetTextColor(0.75, 0.75, 0.8)
    b.cd = b:CreateTexture(nil, "OVERLAY"); b.cd:SetAllPoints(); b.cd:SetColorTexture(0, 0, 0, 0.6); b.cd:Hide()
    -- what it says (and its key) on hover
    b:HookScript("OnEnter", function(s)
        if not s.say then return end
        GameTooltip:SetOwner(s, "ANCHOR_TOP")
        GameTooltip:AddLine(s.fs:GetText() or "")
        GameTooltip:AddLine("Says: " .. s.say, 0.85, 0.85, 0.85, true)
        if s.groupName then GameTooltip:AddLine(s.groupName, 0.6, 0.6, 0.65) end
        if s.keyName then GameTooltip:AddLine("Key: " .. s.keyName, 0.4, 0.8, 1) end
        GameTooltip:Show()
    end)
    b:HookScript("OnLeave", function(s) if s.say then GameTooltip:Hide() end end)
    b:SetAttribute("type1", "macro")
    -- shading after a click (texture only: allowed in combat). The secure template acts on press or release
    -- (ActionButtonUseKeyDown): shade on the same one, once.
    b:HookScript("OnClick", function(s, _, down)
        if (down and true or false) ~= (GetCVarBool and GetCVarBool("ActionButtonUseKeyDown") or false) then return end
        if not s:GetAttribute("macrotext") then return end
        s.cd:Show()
        s.cdAt = GetTime()
        local at = s.cdAt
        C_Timer.After(COOLDOWN, function() if s.cdAt == at then s.cd:Hide() end end)
    end)
    return b
end

local function Build()
    if box then return box end
    box = CreateFrame("Frame", "VoidHonorBgBox", UIParent, "SecureFrameTemplate")
    box:SetSize(W, ROW + 6)
    box:SetPoint("TOP", UIParent, "TOP", 0, -120)
    box:SetFrameStrata("MEDIUM")
    box:SetClampedToScreen(true)
    box:Hide()

    strip = CreateFrame("Frame", nil, box)
    strip:SetPoint("TOPLEFT"); strip:SetPoint("TOPRIGHT"); strip:SetHeight(ROW + 6)
    flat(strip, 0.04, 0.04, 0.07, 0.92); edge(strip)
    titleFS = strip:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    titleFS:SetPoint("LEFT", 8, 0)
    scoreFS = strip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    scoreFS:SetPoint("LEFT", titleFS, "RIGHT", 8, 0)
    scoreFS:SetJustifyH("LEFT"); scoreFS:SetWordWrap(false)

    -- the call panel, opened and closed by Blizzard's secure toggle (works in combat)
    calls = CreateFrame("Frame", nil, box, "SecureFrameTemplate")
    calls:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, 1); calls:SetPoint("TOPRIGHT", strip, "BOTTOMRIGHT", 0, 1)
    calls:SetHeight(ROW)
    flat(calls, 0.04, 0.04, 0.07, 0.92); edge(calls)
    calls:Hide()

    toggle = CreateFrame("Button", "VoidHonorBgToggle", strip, "SecureHandlerClickTemplate")
    toggle:SetSize(22, ROW - 3)
    toggle:SetPoint("RIGHT", -29, 0)   -- the size grip sits right of it
    flat(toggle, 0.08, 0.09, 0.12, 1)
    toggle.fs = toggle:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); toggle.fs:SetPoint("CENTER")
    toggle.fs:SetText("+")
    toggle:SetFrameRef("calls", calls)
    toggle:SetAttribute("_onclick", [=[
        local c = self:GetFrameRef("calls")
        if c:IsShown() then c:Hide() else c:Show() end
    ]=])
    toggle:HookScript("OnClick", function()
        local open = calls:IsShown()
        DB().open = open
        toggle.fs:SetText(open and "-" or "+")
    end)

    -- the gear: the voice link (not secure: opens a window)
    local gear = CreateFrame("Button", nil, strip)
    gear:SetSize(18, ROW - 3)
    gear:SetPoint("RIGHT", toggle, "LEFT", -3, 0)
    gear.icon = gear:CreateTexture(nil, "ARTWORK"); gear.icon:SetSize(14, 14); gear.icon:SetPoint("CENTER")
    gear.icon:SetTexture("Interface\\Icons\\INV_Misc_Gear_01"); gear.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    gear:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    gear:SetScript("OnClick", function(s)
        if not (MenuUtil and MenuUtil.CreateContextMenu) then H.AskVoiceLink() return end
        MenuUtil.CreateContextMenu(s, function(_, root)
            root:CreateButton("Set keys for the calls", function() H.BgBindStart() end)
            root:CreateButton("Clear this map's keys", function() H.BgClearKeys() end)
            root:CreateButton("Your voice link", function() H.AskVoiceLink() end)
        end)
    end)
    gear:SetScript("OnEnter", function(s) GameTooltip:SetOwner(s, "ANCHOR_BOTTOM"); GameTooltip:AddLine("Keys and voice link"); GameTooltip:AddLine("Set keys: hover a call and press a key; it then works in combat, only in battlegrounds. Voice link: your own Discord invite, posted by the Voice button.", 0.8, 0.8, 0.8, true); GameTooltip:Show() end)
    gear:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- size grip (the user, 2026-12-08: "can we set a resize to it"): drag the corner to scale the whole box, kept in
    -- VoidHonorDB.bgbox.scale; right-click = normal size. The box holds secure buttons, so out of combat only. The
    -- top-left corner stays put while it scales.
    box:SetScale(H.BgScale())
    -- (a button like the others in the bar: the bare 11 px corner grip was too small to see, the user 12-08)
    local grip = CreateFrame("Button", nil, strip)
    grip:SetSize(22, ROW - 3)
    grip:SetPoint("RIGHT", -4, 0)
    flat(grip, 0.08, 0.09, 0.12, 1)
    grip.icon = grip:CreateTexture(nil, "ARTWORK"); grip.icon:SetSize(14, 14); grip.icon:SetPoint("CENTER")
    grip.icon:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    grip:RegisterForClicks("RightButtonUp")
    grip:SetScript("OnClick", function() H.BgSetScale(1) end)
    grip:SetScript("OnMouseDown", function(s, btn)
        if btn ~= "LeftButton" or InCombatLockdown() then return end
        local x = GetCursorPosition()
        s.drag = { x = x, scale = box:GetScale() }
        s:SetScript("OnUpdate", function()
            if InCombatLockdown() then s.drag = nil; s:SetScript("OnUpdate", nil) return end
            local cx = GetCursorPosition()
            local d = s.drag
            -- the cursor's move in UIParent units widens (or narrows) the box by that much
            local grow = (cx - d.x) / UIParent:GetEffectiveScale()
            H.BgSetScale((W * d.scale + grow) / W, true)
        end)
    end)
    grip:SetScript("OnMouseUp", function(s)
        s:SetScript("OnUpdate", nil)
        if s.drag then s.drag = nil; if ns.MoveSave then ns.MoveSave(box) end end
    end)
    grip:SetScript("OnEnter", function(s)
        GameTooltip:SetOwner(s, "ANCHOR_BOTTOMRIGHT")
        GameTooltip:AddLine("Size")
        GameTooltip:AddLine(("Drag to make the box bigger or smaller (now %d%%). Right-click: normal size. Not in combat."):format(math.floor(box:GetScale() * 100 + 0.5)), 0.85, 0.85, 0.85, true)
        GameTooltip:Show()
    end)
    grip:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- Join VC: the game's own battleground voice channel (see VC_JOIN below)
    vcBtn = SecureButton(strip, 56)
    vcBtn:SetPoint("RIGHT", gear, "LEFT", -3, 0)
    vcBtn.fs:SetText("Join VC")
    voiceBtn = SecureButton(strip, 44)
    voiceBtn:SetPoint("RIGHT", vcBtn, "LEFT", -3, 0)
    voiceBtn.fs:SetText("Voice")
    planBtn = SecureButton(strip, 64)
    planBtn:SetPoint("RIGHT", voiceBtn, "LEFT", -3, 0)
    planBtn.fs:SetText("Shout plan")
    scoreFS:SetPoint("RIGHT", planBtn, "LEFT", -6, 0)
    planBtn:HookScript("OnEnter", function(s)
        local m = current
        local lines = m and m.plan and m.plan[Side()]
        if not lines then return end
        GameTooltip:SetOwner(s, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(m.short .. ": the plan (" .. Side() .. ")")
        for _, l in ipairs(lines) do GameTooltip:AddLine(l, 0.85, 0.85, 0.85, true) end
        GameTooltip:Show()
    end)
    planBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    vcBtn:HookScript("OnEnter", function(s)
        GameTooltip:SetOwner(s, "ANCHOR_BOTTOM")
        GameTooltip:AddLine("Battleground voice")
        GameTooltip:AddLine(s.on and "You're in it. Click to leave." or "The game's voice channel for everyone in this battleground. Click to join.", 0.85, 0.85, 0.85, true)
        if s.keyName then GameTooltip:AddLine("Key: " .. s.keyName, 0.4, 0.8, 1) end
        GameTooltip:Show()
    end)
    vcBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)

    -- the prep minute before the gates open: the plan to read, and a big button to shout it (secure: shown and hidden
    -- only out of combat, which the prep minute is)
    prep = CreateFrame("Frame", nil, box, "SecureFrameTemplate")
    prep:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, 1); prep:SetPoint("TOPRIGHT", strip, "BOTTOMRIGHT", 0, 1)
    prep:SetHeight(ROW * 4)
    flat(prep, 0.04, 0.04, 0.07, 0.92); edge(prep)
    prep.head = prep:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    prep.head:SetPoint("TOPLEFT", 8, -6)
    prep.head:SetText("Before the gates open: the plan")
    prep.text = prep:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    prep.text:SetPoint("TOPLEFT", prep.head, "BOTTOMLEFT", 0, -4)
    prep.text:SetWidth(W - 16); prep.text:SetJustifyH("LEFT"); prep.text:SetWordWrap(true)
    bigPlan = SecureButton(prep, 160)
    bigPlan:SetHeight(ROW + 4)
    bigPlan:SetPoint("BOTTOM", 0, 6)
    bigPlan.fs:SetFontObject("GameFontNormal")
    bigPlan.fs:SetText("Shout the plan")
    bigPlan.bg:SetColorTexture(0.07, 0.22, 0.09, 1)
    prep:Hide()

    -- base rows: a dot, the name, Inc / Inc 3+ / Help / Safe
    for i = 1, 5 do
        local r = { btn = {} }
        r.dot = calls:CreateTexture(nil, "ARTWORK"); r.dot:SetSize(8, 8)
        r.dot:SetPoint("TOPLEFT", 8, -6 - (i - 1) * ROW)
        r.name = calls:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.name:SetPoint("LEFT", r.dot, "RIGHT", 5, 0); r.name:SetWidth(56); r.name:SetJustifyH("LEFT")
        for j = 1, #BASE_CALLS do
            local b = SecureButton(calls, 48)   -- 6 calls: 48 wide, 52 apart (5 were 56 / 61)
            b:SetPoint("TOPLEFT", 80 + (j - 1) * 52, -2 - (i - 1) * ROW)
            r.btn[j] = b
        end
        baseRows[i] = r
    end
    -- status lines (AV): plain text, colored per owner, any time
    calls.status = {}
    for i = 1, 4 do
        local fs = calls:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetJustifyH("LEFT"); fs:SetWordWrap(false); fs:SetWidth(W - 16)
        calls.status[i] = fs
    end
    -- map-wide calls, 5 a row
    for i = 1, 28 do   -- 20 + the ping row (2026-12-01)
        callBtns[i] = SecureButton(calls, 61)
    end

    return box
end
-- built while the addon loads: the game allows secure frames then, even in a fight (a /reload mid-battle)
Build()
local moveSet = false

-- base owner from the map point's description ("Horde Controlled", "Alliance Controlled", "Neutral", "... In Conflict")
local OWNER = { H = { 1, 0.33, 0.27 }, A = { 0.33, 0.65, 1 }, C = { 1, 0.82, 0.25 }, N = { 0.55, 0.55, 0.62 }, D = { 0.3, 0.3, 0.32 } }
local OWNER_HEX = { H = "ff5544", A = "55a7ff", C = "ffd23f", N = "8c8c9e", D = "4d4d52" }
local function OwnerOf(desc)
    if type(desc) ~= "string" or (issecretvalue and issecretvalue(desc)) then return "N" end
    local d = desc:lower()
    if d:find("destroy") then return "D" end   -- a burned tower (wording not measured yet: AV 2026-11-27 read only the start)
    if d:find("conflict") or d:find("assault") or d:find("contest") then return "C" end
    if d:find("horde") then return "H" end
    if d:find("alliance") then return "A" end
    return "N"
end
H.BgOwnerOf = OwnerOf

local function PointsNow()
    local out = {}
    local ok, ui = pcall(C_Map.GetBestMapForUnit, "player")
    if not (ok and ui) then return out end
    local okA, ids = pcall(C_AreaPoiInfo.GetAreaPOIForMap, ui)
    for _, id in ipairs(okA and type(ids) == "table" and ids or {}) do
        local okD, p = pcall(C_AreaPoiInfo.GetAreaPOIInfo, ui, id)
        if okD and type(p) == "table" and type(p.name) == "string" and not (issecretvalue and issecretvalue(p.name)) then
            out[p.name] = OwnerOf(p.description)
        end
    end
    return out
end

-- The prep minute: the "Preparation" buff everyone has before the gates open (spell 44521 in Classic; the name is checked
-- too because WoW Forever's id isn't measured yet). Only looked at for the first 150 s after zoning in.
local PREP_IDS = { [44521] = true, [32727] = true, [422621] = true }   -- 422621 = WoW Forever's (PrepProbe 2026-11-28)
-- WoW Forever hides aura names and ids in battlegrounds (VoidDev PrepProbe, live Warsong Gulch 2026-11-28: no aura
-- readable at all), so the gates are read from the game's own countdown instead: START_TIMER, type 0 = the
-- battleground begin timer (Blizzard's Timer.lua draws the bar from it). prepEnds = when it runs out.
local prepEnds = 0
-- the match is over (a winner is known): no plan panel, no capture timers. At the end of Arathi Basin (2026-11-29) the
-- plan panel came back over the score screen and a bubble kept counting with the game already won.
local function MatchOver()
    if not GetBattlefieldWinner then return false end
    local ok, w = pcall(GetBattlefieldWinner)
    return ok and w ~= nil and not (issecretvalue and issecretvalue(w))
end
H.BgMatchOver = MatchOver
local function PrepNow()
    if MatchOver() then return false end
    if GetTime() < prepEnds then return true end
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return false end
    for i = 1, 40 do
        local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
        if not ok or type(a) ~= "table" then break end
        local id, name = a.spellId, a.name
        if not (issecretvalue and (issecretvalue(id) or issecretvalue(name))) then
            if PREP_IDS[id] or name == "Preparation" then return true end
        end
    end
    return false
end
H.BgPrepNow = PrepNow
local lastPrep, zonedAt = false, 0

-- Keys for the calls (gear menu > Set keys): saved per map and call (VoidHonorDB.bgbox.keys["WSG:EFC tun"] = "SHIFT-F";
-- "plan" / "voice" for every map), applied as override bindings on the box while you're in that battleground
-- (out of combat, at zone-in), cleared when you leave. A key clicks the secure button, so it works in combat.
local function KeyDB() local d = DB(); d.keys = d.keys or {}; return d.keys end
local function MapOfId(id) return type(id) == "string" and id:match("^(%w+):") or "*" end
local function ShortKey(k) return (k:gsub("SHIFT%-", "S-"):gsub("CTRL%-", "C-"):gsub("ALT%-", "A-")) end
local function AllButtons()
    local out = { planBtn, voiceBtn, vcBtn }
    for _, r in ipairs(baseRows) do for _, b in ipairs(r.btn) do out[#out + 1] = b end end
    for _, b in ipairs(callBtns) do out[#out + 1] = b end
    return out
end
local function ApplyKeys()   -- out of combat only (Setup / bind mode)
    ClearOverrideBindings(box)
    local keys = KeyDB()
    for _, b in ipairs(AllButtons()) do
        local k = b.bindId and b:IsShown() and keys[b.bindId] or nil
        b.keyName = k and ((GetBindingText and GetBindingText(k)) or k) or nil
        b.keyFS:SetText(k and ShortKey(k) or "")
        if k then SetOverrideBindingClick(box, true, k, b:GetName(), "LeftButton") end
    end
end

-- score + base colors: plain text and textures, any time (also in combat)
----------------------------------------------------------------------
-- Alterac Valley turn-ins (the user, 2026-11-30: "for av you can collect things and turn them in ... can we add that to
-- the box in bg"). AV is the only battleground with things to collect in the match on WoW Forever: Arathi Basin's and
-- Warsong Gulch's old item turn-ins are "maybe gone" in QuestData, Darkspear Islands takes its marks. Each item -> the
-- quest it's handed in for (NorgannonDB objectives); the quest's side, turn-in NPC and "maybe gone" come from
-- QuestData (ns.PVP_QUESTS). A line above the box (nothing secure hangs off it): what you carry, and who takes it.
----------------------------------------------------------------------
local AV_TURNIN = {   -- { itemID, label, quest ids }: the quest row's own side decides who sees it
    { 17422, "Armor Scraps", { 6741, 6781 } },
    { 17306, "Soldier's Blood", { 7385 } },
    { 17423, "Storm Crystals", { 7386 } },
    { 17326, "Soldier's Flesh", { 6825 } }, { 17327, "Lieutenant's Flesh", { 6826 } }, { 17328, "Commander's Flesh", { 6827 } },
    { 17502, "Soldier's Medals", { 6942 } }, { 17503, "Lieutenant's Medals", { 6941 } }, { 17504, "Commander's Medals", { 6943 } },
    { 17642, "Alterac Ram Hides", { 7002 } },
    { 17643, "Frostwolf Hides", { 7026 } },
    { 18148, "Skull of Korrak", { 7381, 7382 } },
}
local questRow   -- [questID] = QuestData row, built on first use
local function RowOf(qid)
    if not questRow then
        questRow = {}
        for _, q in ipairs(ns.PVP_QUESTS or {}) do
            for _, id in ipairs(q.ids or {}) do questRow[id] = q end
        end
    end
    return questRow[qid]
end
-- what you carry for your side: { { n, label, npc } }, biggest pile first
function H.AvTurnIns()
    local side = Side() == "Horde" and "H" or "A"
    local out = {}
    for _, t in ipairs(AV_TURNIN) do
        local row
        for _, qid in ipairs(t[3]) do
            local q = RowOf(qid)
            if q and q[3] == side and not q.maybeGone then row = q break end
        end
        local n = row and C_Item and C_Item.GetItemCount and C_Item.GetItemCount(t[1]) or 0
        if n > 0 then out[#out + 1] = { n = n, label = t[2], npc = row.turnin ~= "" and row.turnin or row.giver, row = row } end
    end
    table.sort(out, function(a, b) return a.n > b.n end)
    return out
end
local turnBar
-- click a pile: the way to the one who takes it (H.QuestGo: VoidGPS's pin and arrow), and the spot in chat too, since a
-- map pin may not be allowed inside a battleground (not measured yet). The user, 2026-11-30: "can we add clicking on the
-- turn in to route to that turn in person".
local function GoTurnIn(t)
    local q = t.row
    if not q then return end
    local m, x, y = q.tm or q.m, q.tx or q.x, q.ty or q.y
    if H.QuestGo then pcall(H.QuestGo, { q = q, state = "log" }) end
    if x and y then
        local zone = m and C_Map and C_Map.GetMapInfo and (C_Map.GetMapInfo(m) or {}).name or ""
        print(("|cff00c7ffVoidHonor|r: %s takes your %s: %.1f, %.1f%s"):format(t.npc or "?", t.label,
            x * 100, y * 100, zone ~= "" and (" (" .. zone .. ")") or ""))
    end
end
local function TurnRow(i)
    local r = turnBar.rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, turnBar)
    r:SetHeight(14)
    r.fs = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.fs:SetPoint("LEFT", 8, 0); r.fs:SetPoint("RIGHT", -8, 0); r.fs:SetJustifyH("LEFT"); r.fs:SetWordWrap(false)
    local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
    r:SetScript("OnClick", function(self) if self.t then GoTurnIn(self.t) end end)
    r:SetScript("OnEnter", function(self)
        if not self.t then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(("%d %s"):format(self.t.n, self.t.label), 1, 1, 1)
        GameTooltip:AddLine("Click: the way to " .. (self.t.npc or "?"), 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    turnBar.rows[i] = r
    return r
end
local function UpdateTurnIns()
    if not box then return end
    local list = (current and current.key == "AV") and H.AvTurnIns() or {}
    if #list == 0 then if turnBar then turnBar:Hide() end return end
    if not turnBar then
        -- anchored by its bottom to the box's top: it grows upward and moves nothing else (nothing secure hangs off it)
        turnBar = CreateFrame("Frame", nil, box)
        turnBar:SetPoint("BOTTOMLEFT", box, "TOPLEFT", 0, 2); turnBar:SetPoint("BOTTOMRIGHT", box, "TOPRIGHT", 0, 2)
        flat(turnBar, 0.04, 0.04, 0.07, 0.85)
        turnBar.rows = {}
    end
    -- one row per pile, the first one titled; each row a button (click: the way there)
    local texts = {}
    for i, t in ipairs(list) do
        local r = TurnRow(i)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", turnBar, "TOPLEFT", 0, -2 - (i - 1) * 14); r:SetPoint("TOPRIGHT", turnBar, "TOPRIGHT", 0, -2 - (i - 1) * 14)
        local s = ("%s|cffffd27a%d|r %s |cff8c8c9e(%s)|r"):format(i == 1 and "|cff00c7ffTurn in:|r " or "", t.n, t.label, t.npc or "?")
        r.fs:SetText(s); r.t = t; r:Show()
        texts[#texts + 1] = s
    end
    for i = #list + 1, #turnBar.rows do turnBar.rows[i]:Hide(); turnBar.rows[i].t = nil end
    turnBar:SetHeight(#list * 14 + 4)
    turnBar.text = table.concat(texts, "  ")   -- the test reads it
    turnBar:Show()
end
H.BgTurnBar = function() return turnBar end

----------------------------------------------------------------------
-- Win predictor (the user, 2026-12-01: "Alliance is 1600 of 2000, we're 1240 of 2000, they have 3, we have 2. What
-- would we need to take to still win the game?"). A line above the box: who reaches the max first if nothing changes,
-- and the smallest change that flips it (take a free base, take 1 / 2 of theirs) or what you can afford to lose.
-- Resources per base count are LEARNED from the score bar (every tick while that side's base count held steady), per
-- map, saved in VoidHonorDB.bgRates; until a count has 3 ticks the Classic Arathi Basin numbers stand in ("guide":
-- 10 every 12 / 9 / 6 / 3 s for 1-4 bases; nobody has measured them on Forever). Every base pays the same in that
-- model, so the line names whose bases, not a "best" one. A contested base pays nobody for its 60 s.
----------------------------------------------------------------------
local GUIDE_RATES = { AB = { 10 / 12, 10 / 9, 10 / 6, 10 / 3 } }
local CONTEST = 60
local adviceBar
local function Rates() local d = DB(); d.rates = d.rates or {}; return d.rates end
local function RateFor(key, c)
    if c <= 0 then return 0, true end
    local L = Rates()[key] and Rates()[key][c]
    if L and L.n >= 3 and L.secs > 0 then return L.pts / L.secs, true end
    local g = GUIDE_RATES[key] and GUIDE_RATES[key][c]
    if g then return g, false end
    return nil
end
H.BgRateFor = RateFor

-- the score bar: Alliance (left), Horde (right), the max
local function ScoreNow()
    local okS, set = pcall(C_UIWidgetManager.GetTopCenterWidgetSetID)
    if not (okS and set) then return nil end
    local okW, ws = pcall(C_UIWidgetManager.GetAllWidgetsBySetID, set)
    for _, w in ipairs(okW and type(ws) == "table" and ws or {}) do
        local okX, vi = pcall(C_UIWidgetManager.GetDoubleStatusBarWidgetVisualizationInfo, w.widgetID)
        if okX and type(vi) == "table" and vi.leftBarMax and not (issecretvalue and (issecretvalue(vi.leftBarValue)
            or issecretvalue(vi.rightBarValue) or issecretvalue(vi.leftBarMax))) then
            return { A = vi.leftBarValue or 0, H = vi.rightBarValue or 0, max = vi.leftBarMax }
        end
    end
end

-- bases each side holds now, and the names
local function Holdings(pts)
    local own = { H = {}, A = {}, free = {} }
    for _, b in ipairs(current and current.bases or {}) do
        local o = pts[b[1]] or "N"
        if o == "H" or o == "A" then own[o][#own[o] + 1] = b[2] else own.free[#own.free + 1] = b[2] end
    end
    return own
end

-- learning: each side's last tick (time, value) and when its base count last changed
local learn = { H = {}, A = {} }
local function LearnTick()
    if not (current and current.key and #current.bases > 0) then return end
    local s = ScoreNow()
    if not s then return end
    local now = GetTime()
    local own
    for _, side in ipairs({ "A", "H" }) do
        local L, v = learn[side], s[side]
        if L.v and v > L.v then
            own = own or Holdings(PointsNow())
            local c = #own[side]
            if L.at and L.c == c and (L.changed or 0) <= L.at then
                local secs, pts = now - L.at, v - L.v
                -- a plain tick only (no flag capture / bonus jump): 0.5-30 s apart, at most 40 points
                if secs >= 0.5 and secs <= 30 and pts <= 40 then
                    local R = Rates()
                    R[current.key] = R[current.key] or {}
                    local e = R[current.key][c] or { n = 0, secs = 0, pts = 0 }
                    e.n, e.secs, e.pts = e.n + 1, e.secs + secs, e.pts + pts
                    R[current.key][c] = e
                end
            end
            if L.c ~= c then L.changed = now end
            L.at, L.c = now, c
        end
        L.v = v
    end
end
local function LearnBases()   -- a base changed hands: the next interval for that side doesn't count
    if not (current and #current.bases > 0) then return end
    local own = Holdings(PointsNow())
    for _, side in ipairs({ "A", "H" }) do
        local c = #own[side]
        if learn[side].c and learn[side].c ~= c then learn[side].changed = GetTime() end
    end
end
local function LearnReset() learn = { H = {}, A = {} } end

-- seconds to the max, and the score at time T, for a side whose rate is r1 for `delay` s and r2 after
local function Finish(s, r1, r2, delay, max)
    local s1 = s + r1 * delay
    if s1 >= max then return (r1 > 0) and (max - s) / r1 or math.huge end
    if r2 <= 0 then return math.huge end
    return delay + (max - s1) / r2
end
local function ScoreAt(s, r1, r2, delay, T, max)
    local v = (T <= delay) and (s + r1 * T) or (s + r1 * delay + r2 * (T - delay))
    return math.min(max, v)
end
-- me / them: score, bases now; after `delay` s the counts become m2 / t2 (m1 / t1 until then)
-- YOUR rate for c bases when c has none yet (5 bases in Arathi Basin): more bases never score slower, so the highest
-- smaller count's rate is a floor, and a win worked out with it is a sure win. Never for THEIR side: a floor there
-- would flatter you, so an unknown rate of theirs stays unknown.
local function RateFloor(key, c)
    local r, ok = RateFor(key, c)
    if r then return r, ok end
    for k = c - 1, 1, -1 do
        r = RateFor(key, k)
        if r then return r, false end
    end
    return nil
end
-- nil = a rate isn't known; win / tie / lose otherwise (a tie is NOT a win: same finish, no winner on points)
local function Project(key, ms, ts, m1, t1, m2, t2, delay, max)
    local a1, ok1 = RateFloor(key, m1); local b1, ok2 = RateFor(key, t1)
    local a2, ok3 = RateFloor(key, m2); local b2, ok4 = RateFor(key, t2)
    if not (a1 and b1 and a2 and b2) then return nil end
    local tm, tt = Finish(ms, a1, a2, delay, max), Finish(ts, b1, b2, delay, max)
    if tm == math.huge and tt == math.huge then return nil end
    local measured = ok1 and ok2 and ok3 and ok4
    if tm < tt then return { win = true, t = tm, other = ScoreAt(ts, b1, b2, delay, tm, max), measured = measured } end
    if tm == tt then return { tie = true, t = tm, other = max, measured = measured } end
    return { win = false, t = tt, other = ScoreAt(ms, a1, a2, delay, tt, max), measured = measured }
end
local function MMSS(t) t = math.max(0, math.floor(t + 0.5)); return ("%d:%02d"):format(math.floor(t / 60), t % 60) end
local function Names(list) return #list > 0 and table.concat(list, ", ") or "?" end

-- the advice: two short lines (nil = nothing to say)
function H.BgAdvice()
    if not (current and current.key and #current.bases > 0) then return nil end
    local s = ScoreNow()
    if not s or (s.A == 0 and s.H == 0) then return nil end
    local own = Holdings(PointsNow())
    local me = Side() == "Horde" and "H" or "A"
    local them = me == "H" and "A" or "H"
    local ms, ts, m, t, free = s[me], s[them], #own[me], #own[them], #own.free
    local now = Project(current.key, ms, ts, m, t, m, t, 0, s.max)
    if not now then return nil end
    local guide = not now.measured
    local l1
    if now.win then
        l1 = ("|cff55ff55Winning|r: you reach %d in %s, they'd have %d"):format(s.max, MMSS(now.t), math.floor(now.other))
    elseif now.tie then
        l1 = ("|cffffd100Even|r: both sides reach %d in %s"):format(s.max, MMSS(now.t))
    else
        l1 = ("|cffff6655Losing|r: they reach %d in %s, you'd have %d"):format(s.max, MMSS(now.t), math.floor(now.other))
    end
    local l2
    if now.win then
        -- what you can afford: lose 1 / 2 of yours (contested 60 s, then theirs)
        local can = 0
        for k = 1, math.min(2, m) do
            local p = Project(current.key, ms, ts, m - k, t, m - k, t + k, CONTEST, s.max)
            if p and p.win then can = k else break end
        end
        if can == 0 then
            l2 = ("Hold all %d (%s): losing any one loses the game"):format(m, Names(own[me]))
        else
            l2 = ("You can lose %d of %s and still win"):format(can, Names(own[me]))
        end
    else
        -- the smallest change that wins: a free base, 1 of theirs, then 2
        local tries = {}
        if free >= 1 then tries[#tries + 1] = { "take a free base (" .. Names(own.free) .. ")", m, t, m + 1, t } end
        if t >= 1 then tries[#tries + 1] = { "take 1 of theirs (" .. Names(own[them]) .. ")", m, t - 1, m + 1, t - 1 } end
        if free >= 1 and t >= 1 then tries[#tries + 1] = { "take a free base and 1 of theirs", m, t - 1, m + 2, t - 1 } end
        if t >= 2 then tries[#tries + 1] = { "take 2 of theirs (" .. Names(own[them]) .. ")", m, t - 2, m + 2, t - 2 } end
        local unknown = false
        for _, tr in ipairs(tries) do
            local p = Project(current.key, ms, ts, tr[2], tr[3], tr[4], tr[5], CONTEST, s.max)
            if p and p.win then
                l2 = ("To win: %s, then hold: you'd win by ~%d"):format(tr[1], math.floor(s.max - p.other))
                guide = guide or not p.measured
                break
            end
            if not p then unknown = true end
        end
        -- only say "not enough" when every try was worked out; an unmeasured rate makes it "can't tell yet"
        l2 = l2 or (unknown and "Not measured enough yet to say which bases win" or "Taking 2 bases now isn't enough to win on points")
    end
    if guide then l2 = l2 .. "  |cff8c8c9e(guide rates, still measuring)|r" end
    return l1, l2
end

----------------------------------------------------------------------
-- Enemies near you (the user, 2026-12-01: "just need to be able to say 3 enemies at farm"). Measured in Arathi Basin
-- with VoidDev's PlateProbe: enemy nameplates (45 yd) say enemy + player (class hidden). The At call sends that count
-- ("3 at Farm"). A mouse-hover sweep count was tried and dropped the same day (the user: "with bgs being so quick
-- oriented i can see it being an issue for new addon users": one wide sweep could send 8 for a group of 2).
----------------------------------------------------------------------
-- your raid by name (the user, 2026-12-01: "we know who is in the raid, so if its not in the raid, we know its an
-- enemy"): the fallback if the game ever hides UnitIsEnemy (readable in every read measured so far)
local roster = {}
local function ReadRoster()
    wipe(roster)
    local me = UnitName("player")
    if type(me) == "string" then roster[me] = true end
    local n = (GetNumGroupMembers and GetNumGroupMembers()) or 0
    for i = 1, n do
        local ok, name = pcall(GetRaidRosterInfo, i)
        if ok and type(name) == "string" and not (issecretvalue and issecretvalue(name)) then
            roster[name] = true
            local short = name:match("^([^-]+)")
            if short then roster[short] = true end
        end
    end
end
H.BgReadRoster = ReadRoster
-- enemy player? the game's answer when it gives one, else "a player not in my raid"
local function IsEnemyPlayer(unit, name)
    local isS = issecretvalue
    local okP, pl = pcall(UnitIsPlayer, unit)
    if not okP or (isS and isS(pl)) or not pl then return false end
    local okE, en = pcall(UnitIsEnemy, "player", unit)
    if okE and not (isS and isS(en)) then return en and true or false end
    if type(name) ~= "string" then return false end
    if not next(roster) then ReadRoster() end
    return not (roster[name] or roster[name:match("^([^-]+)") or name])
end
H.BgIsEnemyPlayer = IsEnemyPlayer
-- enemy players with a nameplate around you now
local function NearCount()
    local near = 0
    local okG, plates = pcall(C_NamePlate.GetNamePlates)
    for _, plate in ipairs(okG and type(plates) == "table" and plates or {}) do
        local u = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
        if u then
            local okN, nm = pcall(UnitName, u)
            if IsEnemyPlayer(u, okN and type(nm) == "string" and not (issecretvalue and issecretvalue(nm)) and nm or nil) then near = near + 1 end
        end
    end
    return near
end
H.BgNearCount = NearCount

local function UpdateAdvice()
    if not box then return end
    local l1, l2
    if current and current.key ~= "AV" and not MatchOver() then l1, l2 = H.BgAdvice() end
    -- the near-you line: any battleground but AV (its turn-in line uses this spot), also before the score moves
    local l3
    if current and current.key ~= "AV" and not MatchOver() then
        local near = NearCount()
        l3 = ("Near you: |cff%s%d|r %s  |cff8c8c9e(At sends it)|r"):format(near >= 3 and "ff6655" or "ffffff", near, near == 1 and "enemy" or "enemies")
    end
    if not l1 and l3 then l1, l2, l3 = l3, nil, nil end
    if not l1 then if adviceBar then adviceBar:Hide() end return end
    if not adviceBar then
        -- above the box like the AV turn-in line (AV never shows this one): grows upward, moves nothing secure
        adviceBar = CreateFrame("Frame", nil, box)
        adviceBar:SetPoint("BOTTOMLEFT", box, "TOPLEFT", 0, 2); adviceBar:SetPoint("BOTTOMRIGHT", box, "TOPRIGHT", 0, 2)
        flat(adviceBar, 0.04, 0.04, 0.07, 0.85)
        adviceBar.l1 = adviceBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        adviceBar.l1:SetPoint("TOPLEFT", 8, -3); adviceBar.l1:SetPoint("TOPRIGHT", -8, -3); adviceBar.l1:SetJustifyH("LEFT")
        adviceBar.l2 = adviceBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        adviceBar.l2:SetPoint("TOPLEFT", adviceBar.l1, "BOTTOMLEFT", 0, -2); adviceBar.l2:SetPoint("RIGHT", -8, 0)
        adviceBar.l2:SetJustifyH("LEFT")
        adviceBar.l3 = adviceBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        adviceBar.l3:SetPoint("TOPLEFT", adviceBar.l2, "BOTTOMLEFT", 0, -2); adviceBar.l3:SetPoint("RIGHT", -8, 0)
        adviceBar.l3:SetJustifyH("LEFT")
    end
    adviceBar.l1:SetText(l1); adviceBar.l2:SetText(l2 or ""); adviceBar.l3:SetText(l3 or "")
    adviceBar:SetHeight(l3 and 48 or (l2 and 34 or 20))
    adviceBar.text = l1 .. " | " .. (l2 or "") .. " | " .. (l3 or "")   -- the test reads it
    adviceBar:Show()
end
H.BgAdviceBar = function() return adviceBar end

-- the near-you count into every base row's At button ("At 3" -> "/i 3 at Farm"): out of combat only (the game blocks
-- changing a secure button in a fight, so in combat At keeps the count it had), and only when it changed
local function UpdateCountButtons()
    if InCombatLockdown() or not current then return end
    local near = NearCount()
    for i, r in ipairs(baseRows) do
        local b = current.bases[i]
        if b then
            for j, spec in ipairs(BASE_CALLS) do
                local cc = COUNT_CALLS[spec[1]]
                local btn = r.btn[j]
                if cc and btn then
                    local label, say
                    if near > 0 then label, say = cc[1]:format(near), cc[2]:format(near, b[2])
                    else label, say = spec[1], spec[2]:format(b[2]) end
                    if btn.say ~= say then
                        btn.fs:SetText(label)
                        btn:SetAttribute("macrotext", "/i " .. say)
                        btn.say = say
                    end
                end
            end
        end
    end
end
H.BgUpdateCountButtons = UpdateCountButtons

local function Refresh()
    if not (box and box:IsShown() and current) then return end
    UpdateTurnIns()
    UpdateAdvice()
    UpdateCountButtons()
    local pts = PointsNow()
    local mine = Side() == "Horde" and "H" or "A"
    local held = 0
    for i, r in ipairs(baseRows) do
        local b = current.bases[i]
        if b then
            local o = pts[b[1]] or "N"
            local c = OWNER[o]
            r.dot:SetColorTexture(c[1], c[2], c[3], 1)
            if o == mine then held = held + 1 end
        end
    end
    -- the top score bar (the double bar widget: left = Alliance, right = Horde)
    local txt = ""
    local okS, set = pcall(C_UIWidgetManager.GetTopCenterWidgetSetID)
    if okS and set then
        local okW, ws = pcall(C_UIWidgetManager.GetAllWidgetsBySetID, set)
        for _, w in ipairs(okW and type(ws) == "table" and ws or {}) do
            local okX, vi = pcall(C_UIWidgetManager.GetDoubleStatusBarWidgetVisualizationInfo, w.widgetID)
            if okX and type(vi) == "table" and vi.leftBarMax and not (issecretvalue and issecretvalue(vi.leftBarValue)) then
                txt = ("|cff55a7ffA %d|r  |cffff5544H %d|r"):format(vi.leftBarValue or 0, vi.rightBarValue or 0)
                break
            end
        end
        -- Warsong Gulch: flag captures, two "n/3" counters (Alliance first: the order isn't measured yet)
        if txt == "" and current.captures then
            local caps = {}
            for _, w in ipairs(okW and type(ws) == "table" and ws or {}) do
                local okI, vi = pcall(C_UIWidgetManager.GetIconAndTextWidgetVisualizationInfo, w.widgetID)
                local t = okI and type(vi) == "table" and vi.text
                if type(t) == "string" and not (issecretvalue and issecretvalue(t)) then
                    local n, of = t:match("(%d+)%s*/%s*(%d+)")
                    if n then caps[#caps + 1] = n .. "/" .. of end
                end
            end
            if #caps >= 2 then txt = ("|cff55a7ffA %s|r  |cffff5544H %s|r  |cff8c8c9eflags|r"):format(caps[1], caps[2]) end
        end
    end
    if #current.bases > 0 then txt = txt .. ("  |cff8c8c9e\194\183 hold %d|r"):format(held) end
    -- AV and other status maps: one colored line per group, and what each side holds in the strip
    if current.status then
        local count = { H = 0, A = 0 }
        for i, g in ipairs(current.status) do
            local parts = {}
            for _, o in ipairs(g[2]) do
                local st = pts[o[1]] or "N"
                if count[st] then count[st] = count[st] + 1 end
                -- burned: an x after the name (dark grey alone looked like neutral; the user, 2026-11-27)
                parts[#parts + 1] = "|cff" .. OWNER_HEX[st] .. o[2] .. (st == "D" and "x" or "") .. "|r"
            end
            calls.status[i]:SetText("|cff8c8c9e" .. g[1] .. ":|r  " .. table.concat(parts, "  "))
        end
        txt = txt .. ("  |cff8c8c9e\194\183 hold|r |cffff5544H %d|r |cff55a7ffA %d|r"):format(count.H, count.A)
    end
    scoreFS:SetText(txt)
    box.scoreText = txt   -- the test reads it
end
H.BgRefresh = Refresh
-- the box and the battleground it is set for (BgTimers.lua hangs the capture timers under it)
function H.BgState() return box, current, calls, prep end

-- the Join VC button for the voice state now (a secure button: out of combat only; a change in a fight waits for its end)
local vcPending
local function SetVc()
    local macro, label, on = H.BgVcMacro()
    -- its text and color follow the voice state even in a fight (they aren't protected); the macro and show/hide wait
    -- for the fight's end (Sol 12-06: joined in combat, it still read "Join VC" until combat ended)
    if macro then
        vcBtn.fs:SetText(label or "Join VC")
        vcBtn.bg:SetColorTexture(on and 0.07 or 0.08, on and 0.22 or 0.09, on and 0.09 or 0.12, 1)
        vcBtn.on = on
    end
    if InCombatLockdown() then vcPending = true return end
    vcPending = nil
    vcBtn:SetAttribute("macrotext", macro)
    vcBtn:SetShown(macro ~= nil)
    vcBtn.bindId = "vc"
end
H.BgSetVc = SetVc

-- set every button for this map and side (out of combat only)
local function Setup(m)
    current = m
    if not moveSet and ns.Move then
        moveSet = true
        -- Ctrl + Alt + wheel sizes it: the same size its corner grip sets (DB().scale, one size, 12-27)
        ns.Move(box, { db = function() return VoidHonorDB end, key = "bgbox", handle = strip, scale = {
            get = H.BgScale, set = function(s) DB().scale = (s and s ~= 1) and s or nil end, min = SCALE_MIN, max = SCALE_MAX } })
    end
    local side = Side()
    titleFS:SetText("|cff00c7ff" .. m.short .. "|r")
    local lead = (UnitIsGroupLeader and UnitIsGroupLeader("player")) or (UnitIsGroupAssistant and UnitIsGroupAssistant("player")) or false
    local plan = H.BgPlanMacro(m, side, lead)
    planBtn:SetAttribute("macrotext", plan)
    planBtn:SetShown(plan ~= nil)
    planBtn.bindId, planBtn.say = "plan", plan and "the plan" or nil
    local v = VoiceMacro()
    voiceBtn:SetAttribute("macrotext", v)
    voiceBtn:SetShown(v ~= nil)
    voiceBtn.bindId, voiceBtn.say = "voice", v and "your voice link" or nil
    -- no voice link: Shout plan sits right next to Join VC
    planBtn:ClearAllPoints()
    planBtn:SetPoint("RIGHT", v and voiceBtn or vcBtn, "LEFT", -3, 0)
    SetVc()
    -- the prep minute: the plan to read and a big button to shout it; the calls go under it
    local inPrep = plan ~= nil and PrepNow()
    lastPrep = inPrep
    bigPlan:SetAttribute("macrotext", inPrep and plan or nil)
    if inPrep then
        local lines = m.plan[side]
        prep.text:SetText(table.concat(lines, "\n\n"))
        local th = prep.text:GetStringHeight() or 0
        prep:SetHeight(math.max(ROW * 4, 12 + 14 + th + 8 + ROW + 12))
    end
    prep:SetShown(inPrep)
    calls:ClearAllPoints()
    local over = inPrep and prep or strip
    calls:SetPoint("TOPLEFT", over, "BOTTOMLEFT", 0, 1); calls:SetPoint("TOPRIGHT", over, "BOTTOMRIGHT", 0, 1)
    -- bases
    local rows = 0
    for i, r in ipairs(baseRows) do
        local b = m.bases[i]
        r.dot:SetShown(b ~= nil); r.name:SetShown(b ~= nil)
        if b then
            rows = i
            r.name:SetText(b[2])
            for j, spec in ipairs(BASE_CALLS) do
                r.btn[j].fs:SetText(spec[1])
                r.btn[j]:SetAttribute("macrotext", "/i " .. spec[2]:format(b[2]))
                r.btn[j].say = spec[2]:format(b[2])
                r.btn[j].bindId = m.key .. ":" .. b[2] .. ":" .. spec[1]
                r.btn[j]:Show()
            end
        else
            for _, x in ipairs(r.btn) do x:SetAttribute("macrotext", nil); x.say, x.bindId = nil, nil; x:Hide() end
        end
    end
    local nStatus = current.status and #current.status or 0
    for i, fs in ipairs(calls.status) do
        fs:ClearAllPoints()
        if i <= nStatus then fs:SetPoint("TOPLEFT", 8, -6 - (rows + i - 1) * ROW); fs:Show() else fs:SetText(""); fs:Hide() end
    end
    rows = rows + nStatus
    -- map-wide calls (the side's own first, then the shared ones)
    local list = {}
    for _, c in ipairs(m.callsBy and m.callsBy[side] or {}) do list[#list + 1] = c end
    for _, c in ipairs(m.calls or {}) do list[#list + 1] = c end
    if #m.bases > 0 or #list > 0 then for _, c in ipairs(PING_CALLS) do list[#list + 1] = c end end
    -- 5 a row; a new group (their FC / our flag room / team) starts a new row in its own color
    local col, row, prevG = 0, 0, nil
    for i, b in ipairs(callBtns) do
        local c = list[i]
        b:ClearAllPoints()
        if c then
            local g = c[3]
            if i > 1 and (col == 5 or g ~= prevG) then col, row = 0, row + 1 end
            prevG = g
            b:SetPoint("TOPLEFT", 8 + col * 63, -4 - (rows * ROW) - row * ROW)
            col = col + 1
            local label, macro, say
            if c.macro then label, macro, say = c[1], c.macro, c.say else label, macro, say = c[1], "/i " .. c[2], c[2] end
            if c.lead and lead then label, macro, say = c.lead[1], c.lead[2], "skull on your target + " .. c[2] end
            b.fs:SetText(label)
            b:SetAttribute("macrotext", macro)
            b.say, b.bindId, b.groupName = say, m.key .. ":" .. c[1], g and GROUP_NAME[g] or nil
            local bg = GROUP_BG[g] or { 0.08, 0.09, 0.12 }
            b.bg:SetColorTexture(bg[1], bg[2], bg[3], 1)
            b:Show()
        else
            b:SetAttribute("macrotext", nil)
            b.say, b.bindId, b.groupName = nil, nil, nil
            b:Hide()
        end
    end
    local callRows = #list > 0 and (row + 1) or 0
    calls:SetHeight(math.max(ROW, (rows + callRows) * ROW + 8))
    -- the panel opens as you left it (starts closed: a thin strip)
    calls:SetShown(DB().open == true and (rows + callRows) > 0)
    toggle:SetShown((rows + callRows) > 0)
    toggle.fs:SetText(calls:IsShown() and "-" or "+")
    box:Show()
    ApplyKeys()
    Refresh()
    return true
end
H.BgSetup = Setup

local cap   -- the key-setting overlay
local function Close()
    current = nil
    if cap then cap:Hide() end
    ClearOverrideBindings(box)   -- your keys do their normal jobs again outside battlegrounds
    box:Hide()
end

-- key-setting mode: hover a call, press a key (Backspace clears it), Esc ends. Out of combat only; ends if a fight starts.
local MODKEYS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, UNKNOWN = true }
function H.BgBindKey(key)
    if MODKEYS[key] then return end
    if key == "ESCAPE" or InCombatLockdown() or not current then if cap then cap:Hide() end return end
    local over
    for _, b in ipairs(AllButtons()) do
        if b.bindId and b:IsVisible() and b:IsMouseOver() then over = b break end
    end
    if not over then return end
    local keys = KeyDB()
    if key == "BACKSPACE" or key == "DELETE" then
        keys[over.bindId] = nil
    else
        local full = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
        -- one key, one call: the same key on this map (or on plan / voice, which every map has) is taken off
        local mine = MapOfId(over.bindId)
        for id, k in pairs(keys) do
            if k == full and id ~= over.bindId and (MapOfId(id) == mine or MapOfId(id) == "*" or mine == "*") then keys[id] = nil end
        end
        keys[over.bindId] = full
        local was = GetBindingAction and GetBindingAction(full)
        if was and was ~= "" then
            print(("|cff00c7ffVoidHonor|r: %s (normally %s) now says \"%s\" while you're in a battleground."):format(
                (GetBindingText and GetBindingText(full)) or full, was, over.say or ""))
        end
    end
    ApplyKeys()
end
function H.BgBindStart()
    if InCombatLockdown() then print("|cff00c7ffVoidHonor|r: leave combat to set keys.") return end
    if not current then print("|cff00c7ffVoidHonor|r: keys are set inside a battleground (each map has its own calls).") return end
    if not cap then
        cap = CreateFrame("Frame", "VoidHonorBgKeys", UIParent)
        cap:SetAllPoints(UIParent)
        cap:SetFrameStrata("FULLSCREEN_DIALOG")
        cap:EnableKeyboard(true)
        cap:EnableMouse(false)   -- the mouse still reaches the call buttons to hover them
        local msg = cap:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
        msg:SetPoint("TOP", 0, -60)
        msg:SetText("|cff00c7ffVoidHonor|r: hover a call and press a key (with Shift / Ctrl / Alt if you like).\n"
            .. "|cffaaaaaaBackspace clears its key. Esc when you're done. Keys work only in battlegrounds.|r")
        cap:SetScript("OnKeyDown", function(_, key) H.BgBindKey(key) end)
    end
    calls:Show(); toggle.fs:SetText("-"); DB().open = true   -- the calls need to be visible to hover them
    cap:Show()
end
function H.BgClearKeys()
    if not current then return end
    local keys = KeyDB()
    for id in pairs(keys) do if MapOfId(id) == current.key then keys[id] = nil end end
    -- in combat the bindings can't change: the setup runs again when combat ends (Codex 2026-11-28)
    if InCombatLockdown() then pending = true else ApplyKeys() end
end

-- 2: every change goes through here: the box's state worked out from scratch (in a battleground? on? which map?).
-- In combat nothing secure may change, so it runs once when combat ends (a group change can't undo a queued close).
local function Apply()
    if InCombatLockdown() then pending = true return end
    pending = nil
    local m = (not DB().off) and MapNow() or nil
    if m then Setup(m) else Close() end
end
H.BgApply = Apply

----------------------------------------------------------------------
-- the voice link window (also /vhonor voice and VoidHonor's Settings)
----------------------------------------------------------------------
-- (never assign the StaticPopupDialogs global itself, not even "= StaticPopupDialogs or {}": that write tainted it,
-- and every Blizzard panel reading it ran "tainted by VoidHonor": character sheet bars, tooltips, action bar layout,
-- the user 2026-11-28 "too many errors in ui")
StaticPopupDialogs.VOIDHONOR_VOICE = {
    text = "Your voice link for battlegrounds (a Discord invite, e.g. discord.gg/abc123). The Voice button posts it to battleground chat when you click it. Empty = no Voice button.",
    button1 = OKAY or "OK", button2 = CANCEL or "Cancel",
    hasEditBox = true, editBoxWidth = 260, maxLetters = 80,
    timeout = 0, whileDead = true, hideOnEscape = true,
    OnShow = function(self) local e = self.editBox or self.EditBox; if e then e:SetText(DB().voice or "") e:HighlightText() end end,
    OnAccept = function(self)
        local e = self.editBox or self.EditBox
        local ok = H.SetVoiceLink(e and e:GetText() or "")
        if not ok then
            print("|cff00c7ffVoidHonor|r: that isn't a Discord invite (discord.gg/... or discord.com/invite/...). Nothing changed.")
        end
    end,
    EditBoxOnEnterPressed = function(self) local p = self:GetParent(); StaticPopupDialogs.VOIDHONOR_VOICE.OnAccept(p); p:Hide() end,
}
function H.AskVoiceLink() StaticPopup_Show("VOIDHONOR_VOICE") end
function H.SetVoiceLink(s)
    local v = H.VoiceLinkCheck(s)
    if v == nil then return false end
    DB().voice = (v ~= "") and v or nil
    Apply()                                    -- the Voice button now (or after combat)
    return true
end
function H.VoiceLink() return DB().voice end

----------------------------------------------------------------------
-- events: set up on zone-in (synchronously), close on leaving, keep score and base colors fresh
----------------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_REGEN_ENABLED", "AREA_POIS_UPDATED",
    "UPDATE_UI_WIDGET", "GROUP_ROSTER_UPDATE", "PARTY_LEADER_CHANGED", "UNIT_AURA", "PLAYER_REGEN_DISABLED",
    "START_TIMER", "STOP_TIMER_OF_TYPE", "BAG_UPDATE_DELAYED",   -- bags: the AV turn-in line
    "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED",   -- the near-you count
    "VOICE_CHAT_CHANNEL_ACTIVATED", "VOICE_CHAT_CHANNEL_DEACTIVATED", "VOICE_CHAT_CHANNEL_REMOVED" }) do   -- Join VC
    pcall(ev.RegisterEvent, ev, e)
end
local lastRefresh = 0
local PVP_BEGIN = (Enum and Enum.StartTimerType and Enum.StartTimerType.PvPBeginTimer) or 0
ev:SetScript("OnEvent", function(_, e, unit, left)
    if e == "PLAYER_ENTERING_WORLD" then prepEnds = 0 end   -- (Blizzard's bar drops its timer here too; the game resends it)
    if e == "PLAYER_ENTERING_WORLD" or e == "ZONE_CHANGED_NEW_AREA" then zonedAt = GetTime(); LearnReset(); Apply() return end
    if e == "START_TIMER" or e == "STOP_TIMER_OF_TYPE" then
        -- the battleground begin countdown: the plan panel while it runs, closed when it ends (one call at its end)
        local kind = unit
        if issecretvalue and (issecretvalue(kind) or issecretvalue(left)) then return end
        if kind ~= PVP_BEGIN then return end
        local secs = (e == "START_TIMER") and tonumber(left) or 0
        prepEnds = (secs and secs > 0) and (GetTime() + secs) or 0
        Apply()
        if prepEnds > 0 then
            local at = prepEnds
            C_Timer.After(secs + 0.5, function() if prepEnds == at and lastPrep then Apply() end end)
        end
        return
    end
    if e == "BAG_UPDATE_DELAYED" then if current and current.key == "AV" then UpdateTurnIns() end return end
    if e == "PLAYER_REGEN_DISABLED" then if cap then cap:Hide() end return end
    if e:find("^VOICE_CHAT") then if current then SetVc() end return end
    if e == "PLAYER_REGEN_ENABLED" then
        if pending then Apply() elseif vcPending and current then SetVc() end
        return
    end
    if e == "UNIT_AURA" then
        -- the gates opening (Preparation gone): the plan panel closes, the calls move up. Only while it can matter.
        if unit == "player" and current and (lastPrep or GetTime() - zonedAt < 150) and PrepNow() ~= lastPrep then Apply() end
        return
    end
    if e == "GROUP_ROSTER_UPDATE" then wipe(roster) end   -- re-read on the next fallback check
    if e == "GROUP_ROSTER_UPDATE" or e == "PARTY_LEADER_CHANGED" then
        -- lead / assist changed: the plan's first line switches between /rw and /i
        if current or pending then Apply() end
        return
    end
    -- the win predictor learns from every score tick (not throttled: a skipped tick would stretch the interval)
    if e == "UPDATE_UI_WIDGET" then LearnTick() elseif e == "AREA_POIS_UPDATED" then LearnBases() end
    -- AREA_POIS_UPDATED / UPDATE_UI_WIDGET: at most once a second
    if not (box and box:IsShown()) then return end
    local now = GetTime()
    if now - lastRefresh < 1 then return end
    lastRefresh = now
    Refresh()
end)

----------------------------------------------------------------------
-- Target pings (the user, 2026-12-01: "if i click on an enemy there can be a ping option to click somewhere around
-- the nameplate"). Not on the nameplate: a ping needs a SECURE button, and nameplates come and go mid-fight when
-- secure frames can't be made or moved (and their regions are restricted). So a strip of the six unit pings under
-- the target frame instead: built once at load (allowed even in a fight), shown by the game's own state driver while
-- you have a target ([@target,exists], works in combat), each button "/ping [@target,exists] N" (1 attack, 2 warning,
-- 3 on my way, 4 assist, 5 not a threat, 6 threat). Icons = Blizzard's own ping atlases (Ping_Marker_Icon_<kit>,
-- C_Ping.GetTextureKitForType). Everywhere you're in a group, not only in battlegrounds. /vhonor pings off|on.
----------------------------------------------------------------------
local TP = { { 1, "Attack", 0 }, { 2, "Warning", 1 }, { 3, "On my way", 3 }, { 4, "Assist", 2 }, { 6, "Threat", 4 }, { 5, "Not a threat", 5 } }
local tpHolder
-- One icon (the user, 2026-12-01: six icons "might be over doing it and take up a lot of screen space"): hovering it
-- fans the six out to its right, leaving them folds them away. Secure enter/leave handlers (restricted snippets) do the
-- show / hide, so it works in combat too.
local function PingIcon(owner, tex, typeEnum, letter)
    local okK, kit = pcall(function() return C_Ping and C_Ping.GetTextureKitForType and C_Ping.GetTextureKitForType(typeEnum) end)
    local ok = okK and type(kit) == "string" and pcall(tex.SetAtlas, tex, ("Ping_Marker_Icon_%s"):format(kit), false)
    if not ok then
        tex:SetColorTexture(0.2, 0.1, 0.28, 0.9)
        local fs = owner:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); fs:SetPoint("CENTER"); fs:SetText(letter)
    end
end
local function BuildTargetPings()
    if tpHolder then return tpHolder end
    local S, GAP = 22, 2
    tpHolder = CreateFrame("Frame", "VoidHonorTargetPings", UIParent, "SecureHandlerStateTemplate")
    tpHolder:SetSize(S, S)
    local anchor = rawget(_G, "TargetFrame")
    -- ABOVE the target frame (the user, 2026-12-01: under it, it covered the target's buffs and debuffs)
    if anchor then tpHolder:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 24, 2) else tpHolder:SetPoint("CENTER", UIParent, "CENTER", 220, -160) end
    -- the one icon
    local trigger = CreateFrame("Frame", "VoidHonorTargetPingOpen", tpHolder, "SecureHandlerEnterLeaveTemplate")
    trigger:SetSize(S, S); trigger:SetPoint("LEFT")
    trigger:EnableMouse(true)
    local tt = trigger:CreateTexture(nil, "ARTWORK"); tt:SetAllPoints()
    PingIcon(trigger, tt, 0, "P")
    -- the six, to its right, touching it (so the mouse can slide from one onto the other)
    local fly = CreateFrame("Frame", "VoidHonorTargetPingFly", tpHolder, "SecureHandlerEnterLeaveTemplate")
    fly:SetSize(#TP * (S + GAP), S + 4)
    fly:SetPoint("LEFT", trigger, "RIGHT", 0, 0)
    fly:EnableMouse(true)
    local bg = fly:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.04, 0.04, 0.07, 0.85)
    fly:Hide()
    for i, d in ipairs(TP) do
        local b = CreateFrame("Button", "VoidHonorTargetPing" .. i, fly, "SecureActionButtonTemplate")
        b:SetSize(S, S)
        b:SetPoint("LEFT", 2 + (i - 1) * (S + GAP), 0)
        b:RegisterForClicks("AnyUp", "AnyDown")
        b:SetAttribute("type", "macro")
        b:SetAttribute("macrotext", ("/ping [@target,exists] %d"):format(d[1]))
        local tex = b:CreateTexture(nil, "ARTWORK"); tex:SetAllPoints()
        PingIcon(b, tex, d[3], d[2]:sub(1, 1))
        local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.15)
        b:SetScript("OnEnter", function(s)
            GameTooltip:SetOwner(s, "ANCHOR_BOTTOM")
            GameTooltip:AddLine("Ping " .. d[2])
            GameTooltip:AddLine("On your target. Pings need a group; a leader can turn them off.", 0.8, 0.8, 0.8, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    -- open on the icon; close when the mouse is over neither
    trigger:SetFrameRef("fly", fly)
    fly:SetFrameRef("trigger", trigger)
    trigger:SetAttribute("_onenter", [=[ self:GetFrameRef("fly"):Show() ]=])
    trigger:SetAttribute("_onleave", [=[
        local f = self:GetFrameRef("fly")
        if not f:IsUnderMouse(true) then f:Hide() end
    ]=])
    fly:SetAttribute("_onleave", [=[
        if not self:IsUnderMouse(true) and not self:GetFrameRef("trigger"):IsUnderMouse(true) then self:Hide() end
    ]=])
    -- the mouse sits on a ping button, not on the flyout, so leaving a button straight out of the strip never fires the
    -- flyout's leave: each button's leave checks too (secure wrap, owner = the flyout; the game only runs a wrapped
    -- leave after a wrapped enter, so the enter is wrapped with an empty body)
    for i = 1, #TP do
        local b = _G["VoidHonorTargetPing" .. i]
        if b and SecureHandlerWrapScript then
            SecureHandlerWrapScript(b, "OnEnter", fly, "")
            SecureHandlerWrapScript(b, "OnLeave", fly, [=[
                if not owner:IsUnderMouse(true) and not owner:GetFrameRef("trigger"):IsUnderMouse(true) then owner:Hide() end
            ]=])
        end
    end
    local function drive()
        -- a slash command mid-fight: the state driver can't change until the fight ends
        if InCombatLockdown() then tpHolder.redrive = true return end
        tpHolder.redrive = nil
        local off = (VoidHonorDB and VoidHonorDB.bgbox and VoidHonorDB.bgbox.targetPingsOff) and true or false
        if RegisterStateDriver then
            if off then RegisterStateDriver(tpHolder, "visibility", "hide") else RegisterStateDriver(tpHolder, "visibility", "[@target,exists] show; hide") end
        end
    end
    tpHolder.drive = drive
    drive()
    return tpHolder
end
H.BgTargetPings = BuildTargetPings
BuildTargetPings()
-- the saved on/off is only readable after login (the frame is built while the addon loads, before the saved data)
do
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_LOGIN")
    f:RegisterEvent("PLAYER_REGEN_ENABLED")
    f:SetScript("OnEvent", function(_, e)
        if not (tpHolder and tpHolder.drive) then return end
        if e == "PLAYER_LOGIN" or tpHolder.redrive then tpHolder.drive() end
    end)
end
-- /vhonor box on|off and /vhonor voice go through Core's slash command (H.BgSlash)
function H.BgSlash(arg)
    if arg == "voice" then H.AskVoiceLink() return true end
    if arg == "pings off" or arg == "pings on" then
        DB().targetPingsOff = (arg == "pings off") or nil
        if tpHolder and tpHolder.drive then tpHolder.drive() end
        print("|cff00c7ffVoidHonor|r: target pings " .. (arg == "pings off" and "off (/vhonor pings on)" or "on")
            .. (InCombatLockdown() and " after this fight" or ""))
        return true
    end
    if arg == "box off" then DB().off = true; Apply(); print("|cff00c7ffVoidHonor|r: battleground box off (/vhonor box on)") return true end
    if arg == "box on" then DB().off = nil; Apply(); print("|cff00c7ffVoidHonor|r: battleground box on") return true end
    return false
end
