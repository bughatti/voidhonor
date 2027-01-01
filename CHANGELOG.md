# VoidHonor Changelog

## 0.5.0 — 2027-01-01

- **One look everywhere:** the battleground box and timers, the bounty window, its alert and pickers have the same rounded navy Void look now.

## 0.4.3 — 2027-01-01

- **Hide the Void hub button if you like:** Alt + click it. To bring it back, type `/vhub button` (on WoW Forever, `/vhub` opens the hub window, which has a Show minimap button switch at the top).
- **Minimap button collectors** such as MinimapButtonButton now pick up the Void hub button by themselves.
- The hub button no longer runs anything every frame; it only follows the mouse while you drag it.
- **Void hub laid out by the six groupings:** Questing and travel, Layers and gathering, Bags gold and professions, Combat, PvP, Groups and raids. Each opens on its main addon.

## 0.4.2 — 2026-12-31

- **Sharing reaches VoidHonor players now:** a sighting or a death was sent to a few random players on the shared Void channel, so tracked players and Most wanted almost never reached anyone. Now a VoidHonor player who gets one first-hand passes it on once (if they share that kind), and each report counts once.
- VoidHonor players now find each other: they swap who they know (each one confirmed by a quick check), so a sighting reaches every VoidHonor player online, and the header counts them.
- A tracked or marked player spotted by another VoidHonor player now also shows in the middle of the screen with the warning sound (chat lines from Void addons sit in VoidChat's Void tab, where it went unseen).
- Deaths carry when they happened, so two deaths to the same player a minute apart count as two.
- Void hub: a page's tabs always fit the window (VoidHonor's ran out on the right).

## 0.4.1 — 2026-12-30

- **Help layer hopping only while you're AFK:** a new switch right under Help Void layer hopping, for players who only want to help while away (WoW Forever). Also in VoidHonor's Settings.
- Void minimap button: each addon is listed once, named by what's inside it, and the list of Void addons says which addon each merged one lives in now.

## 0.4.0 — 2026-12-30

- **Use only the parts you want.** VoidHonor's Parts page (Void hub) has two checkboxes: **PvP** (your rank and cap, did it count, the battleground box and timers, the Honor shop, PvP quests) and **Bounties** (world PvP: enemies nearby, who killed you, blood debts and sightings). A part you switch off runs nothing at all: no box, no tracking, no network. A change takes a reload; its settings are kept.
- If you already use VoidHonor, both stay on. A fresh install starts with both off and says where to turn them on.
- Fixed: the "No player named ... is currently playing" line could show at login on WoW Forever (the Void network's hidden hello to an offline friend); it's hidden again.

## 0.3.34 — 2026-12-28

- **Resize any Void box: hold Ctrl + Alt and roll the mouse wheel over it.** It grows or shrinks around its middle, keeps its size and its spot after a reload, and comes back to the same place when you shrink it again next to the edge of the screen. The plain mouse wheel stays the camera's.
- Boxes that resize: the bounty board and the Players online box.
- **The VoidHub window and its add-on list resize the same way.**

## 0.3.33 — 2026-12-26
- **WoW Forever: the Void network now keeps its trusted keepers up to date by itself.** Players who have shared confirmed data for a month become keepers, and keepers who stop playing drop out, so finding a helper on another layer keeps working as the network grows. Contributions are only recorded on each player's own PC.
- **WoW Forever: zone keepers now work for the Alliance too.**

## 0.3.32 — 2026-12-26
- **WoW Forever: everything you share now also travels over the Void swarm,** not only the shared channel: herb, ore and skinning spots, quest and dungeon finds, rares, layers and the rest. The swarm has no size limit and no channel a griefer can take over, so sharing keeps working as more players join. Each kind of data only goes to players who share that kind (quest data never reaches someone without a quest addon), and a spot still only counts once several different players report it.

## 0.3.31 — 2026-12-26
- **WoW Forever: layer hops between Void players work much better.** Your addon carries the Void layer engine, which now finds helpers through each zone's *keepers*: a few long-time Void players who know which Void players are on which layer. With Help others change layer on (as before), you're one of the players others can find.
- **The next Void network now runs for everyone,** beside the current one: a few short whispers a minute, never in fights, dungeons, raids or battlegrounds.
- If you've shared a lot with other Void players for a month, your addon may also help as a zone keeper. A chat line tells you when it starts; turn off "Help others change layer" to stop.

## 0.3.30 — 2026-12-26
- WoW Forever: after a /reload the Void online count no longer drops to just your hourly channel for a minute or two: the lobby is read again right away and its last count is shown until then.
- Under the hood: groundwork for the next version of the Void network (switched off for now: nothing changes for you).

## 0.3.29 — 2026-12-24
- WoW Forever: while you hold a random hourly channel, the Players online count also counts the players in your half's usual channel, so it shows the whole network again instead of only you.

## 0.3.28 — 2026-12-24
- WoW Forever, fixed (the random hourly channels from December 31): the known Void player who picks the next hour's channel no longer picks a second one after a /reload in the last minutes of the hour. The channel already picked is kept, also when the reload ends after the hour.
- WoW Forever, fixed: right after logging in, the channel a picker had just made could be dropped because the game hadn't shown its member list yet. It now looks again for a few seconds first.

## 0.3.27 — 2026-12-24
- **WoW Forever: the Void sharing network gets much harder to grief.** From December 31 each hour's channel gets a random name, picked by a known Void player who joins it first (so they own it and nobody can ban others there), and the name is passed to every Void player over hidden whispers. Until now anyone could work out the channel names from the public code, sit in them ahead of time and keep players out. Until the 31st nothing changes. After it, older versions stay on the old channels and share with fewer players: update every Void addon.
- A channel name sent by players the addon doesn't know yet is checked before you stay (is its owner a known Void player?), and players who send fake names are ignored for the rest of the hour. Bursts of fake whispers can't pile up or make you hop channels.
- Fixed: on WoW Forever the network read only your first name. It now uses your first name and surname, the way other players see you.

## 0.3.26 — 2026-12-23
- **WoW Forever: the Void sharing network is now two halves.** The shared channel had grown to about 240 players, and the game started turning late joiners away ("blocked" right after logging in, or after the network moved channels). Each player now uses one of two channels, picked from their name, and the two halves tell each other how many are on the other side and who, so the Players online count still covers everyone and shared data still crosses over. Older versions all stay in the first half: update every Void addon.
- **WoW Forever, fixed: kept out of the channel for the rest of the hour.** When the channel won't let you in, the addon now tries again every 5 minutes, and a /reload tries again straight away. The status line no longer says you were banned: the game only says "not allowed", and a full channel is the likely reason.

## 0.3.25 — 2026-12-23
- **WoW Forever, fixed: "Layer helpers" showed 0.** Since the 12-22 update the Players online box and the layer window only counted players heard from since you logged in. They now count the Void players on the shared channel (every one of them can help you hop), less those who turned Help others off.
- **WoW Forever: when the Void sharing channel won't let you in,** the addon asks Void players who are inside. If they are, it stops knocking for the rest of the hour (every try leaves a dead channel entry until you log out), keeps sharing with the players it has heard from, and tries the next hour's channel. The status line says the channel "keeps you out (it may be full, or you were banned)".
- Fewer hidden whispers to players who have logged off: Void players heard from in the last few minutes are asked first, and a player who turned out to be offline is left alone for an hour (was 30 minutes).

## 0.3.24 — 2026-12-22
- **WoW Forever, fixed: Void sharing stuck on "blocked".** Each Void addon also kept its own old channel, and channels the game refused stayed in your list, until every chat channel slot the game allows was full and no channel could be joined. Void addons now use one channel only, leave the old ones and clean up after themselves. Versions before this one only reach each other: update all your Void addons.
- The Void addons panel matches VoidBars 2.0.2 ("Bars & combat" with its parts listed under it).
- Per-character settings are saved for a character new to the addon too.

## 0.3.23 — 2026-12-20
- The Void window shows the server time and your local time on its start page.
- **WoW Forever, fixed: "You aren't in a party." after a layer hop, from other addons too.** When the hop's helper leaves, the game still counts you as "in a group" of one for a while, and any addon that talks to the party then (DBM does) got that line back in chat. While nobody else is in your group it is now hidden; in a real group it still shows.

## 0.3.22 — 2026-12-14
- **WoW Forever, fixed: a "blocked action" error from VoidNet during fights.** When the game turned you away from the Void sharing channel and the retry landed in a fight, the addon tried to leave the channel mid-combat, which the game blocks (BugSack showed `LeaveChannelByName`). It now waits until the fight is over, then rejoins.

## 0.3.21 — 2026-12-12
- **WoW Forever, fixed: a stray "You aren't in a party." in chat.** When a layer hop didn't go through (you accepted the helper's invite but the group never formed), VoidLayer still tried to leave the group as it moved on, and the game answered "You aren't in a party." at what looked like random moments. Now it only leaves a group you're really in. The fix reaches every Void addon you run.
- **WoW Forever, fixed: the players box could say "rejoining..." for minutes after you were back in.** When the game turns you away from the Void sharing channel for a moment (it does that after some loading screens), VoidNet tries again and gets back in, but the box only showed your numbers again at its next 5-minute check. Now it reads the channel as soon as you're back in, so the numbers return within seconds.

## 0.3.20 — 2026-12-09

- **Alterac Valley: Help buttons for the objectives you attack.** The battleground box now has a row of its own for them: Horde gets **Help IWB**, **Help SHB**, **Help DBN** and **Help DBS** (the Alliance bunkers), Alliance gets **Help IBT**, **Help TP**, **Help EFW** and **Help WFW** (the Horde towers). A click says "Need help at IWB" (and so on) in battleground chat; like every call, it can take a key. Thanks to the player who whispered that they were missing.

## 0.3.19 — 2026-12-09

- **WoW Forever, fixed: Void addons no longer take your low chat channel numbers.** The Void sharing channels used to be joined before the game's own, so General or Trade had a different number for you than for everyone else (ask a guildie "what number is General?" and yours didn't match). Now the Void channels are moved behind the game's channels and any you joined yourself, keeping their order, so /1, /2 and the rest match everyone else's. It happens by itself a few seconds after you log in, never in combat or in a battleground.

## 0.3.18 — 2026-12-08

- **Battleground box: make it bigger or smaller.** Drag the new size button at the right end of the box's top bar (right to grow, left to shrink, 60% to 160%); right-click it for the normal size. It keeps its size after a reload. Out of combat only (the box holds buttons the game locks in combat).
- **WoW Forever, fixed: Void sharing no longer shows "blocked" after a loading screen.** Right after a loading screen (entering a dungeon, a battleground, a /reload) the game can turn you away from the sharing channel for a moment. VoidNet read that as a ban and used up every backup channel in seconds, so sharing stayed "blocked" for up to an hour. Now it tries the same channel again (after 20, 40 and 80 seconds) and only moves on if it keeps being refused; a real ban or a changed password still moves on at once. While it tries again, the Players online box says "rejoining..." instead of "blocked".

## 0.3.17 — 2026-12-07

- **WoW Forever: hijackers of the sharing channel are kept out, without hurting innocent players.** Only an act the game itself names (someone kicking or banning a player, or changing the channel password) can mark a player as a hijacker, and only after they were asked and never answered as a Void player over about half an hour; a Void player heard from in the last hour is never marked. Such a mark is shared with other Void players (it counts once 3 of them saw it), and a Void player who owns the channel bans marked hijackers from it. What is only suspected (someone handed moderator powers by hand, a refusal right after someone gained power) stays on your client: that player just isn't handed the channel.
- **WoW Forever, fixed: sharing no longer gets stuck on "blocked".** When VoidNet moved to a backup channel, it joined the new channel before the game had let go of the old one; the game refused that join, it was read as a ban, and every backup of the hour went in seconds: the players box said "blocked" until a /reload. It now leaves first and joins once the old channel is gone, and tries a refused join once more before it counts. When every backup refuses you (someone can take them over, since the names come from public code), it falls back to one of the hour's channels that still lets you in and stays there, instead of showing "blocked" for the rest of the hour; only if all four refuse you does it show "blocked", and it tries again every 5 minutes. A channel owner who doesn't answer now gets 5 checks a minute apart (was 3, 30 seconds apart) before everyone moves, so a Void player busy in a long boss fight isn't taken for a hijacker.

## 0.3.16 — 2026-12-06

- **Join VC.** The battleground box has a Join VC button: one click puts you in the game's own voice channel for everyone in the battleground (the same as typing `/voice instance`). Once you're in, it reads "In VC" and a click leaves. It can take a key like the calls. It's hidden when your account can't use voice chat. Joined or left in a fight, its label follows at once; the click itself switches over when the fight ends.

## 0.3.15 — 2026-12-03

- **Reputation per battleground.** Every match now records the reputation it gave you: it's in the chat line at the end ("Alterac Valley won: ... +952 Frostwolf Clan, 9 kills") and in the Battlegrounds list. The Battlegrounds page adds your average reputation for a win and for a loss on each map, and per kill (the reputation that came in the same moment as your honorable kills, over all your kills there). From your own matches, starting with this version.

## 0.3.14 — 2026-12-03

- **VoidHub window:** VoidDungeon is listed as part of VoidMap now (it moved into VoidMap 0.4.0).

## 0.3.13 — 2026-12-02

- **Share names of players in my battlegrounds** (Settings, under voidscout.io; off until you tick it, per character). WoW Forever has no PvP ladders, so voidscout.io can only list players it has found. With this ticked and the VoidScout uploader running (0.4.9 or newer), the names of the players your combat log saw inside your battlegrounds, both sides, go to voidscout.io, which reads their public PvP record from Blizzard and adds them to the WoW Forever PvP board. Only their names go, with your character's name (the site takes so many a day per character); nothing about the match or what anyone did, and the site doesn't keep who sent which name. Anyone can opt out at voidscout.io/opt-out.

## 0.3.12 — 2026-12-02

- **Share my battlegrounds on voidscout.io** (Settings, off until you tick it, per character). With the VoidScout uploader running, your matches go on your WoW Forever page at voidscout.io: games, won–lost, average length, Honor an hour and kills per game for each battleground, and every match in a list. When a combat log covered a match, it also shows your own damage to players, healing, killing blows and deaths, read on your PC. No other player's name or numbers leave your PC. A match shows once Blizzard's own record of your character counts it. Untick it and the site deletes them; the opt-out at voidscout.io/opt-out deletes them too.

## 0.3.11 — 2026-12-02

- **Win predictor on the battleground box (Arathi Basin, Darkspear Islands).** A line above the box says whether you're winning or losing on points, how long until a side reaches the max, and the other side's score at that moment. When you're losing it gives the smallest move that wins ("take 2 of theirs (ST, LM, GM), then hold: you'd win by ~176"); when you're winning it says how many bases you can afford to lose. It learns the real resource rates from the score bar as you play; Arathi Basin on WoW Forever measured 10 points every 12 / 9 / 6 seconds with 1 / 2 / 3 bases.
- **Enemies near you:** "Near you: 5 enemies", the enemy players with a nameplate around you (about 45 yards). Turns red at 3 or more.
- **Go button** on every base row: "Go ST", "Go LM" and so on, to send your team somewhere in one click.
- **At button** on every base row: sends the near-you count with the base, "3 at Farm". The game doesn't let addons change these buttons during a fight, so in combat it keeps the number it had when the fight started. Inc and Inc 3+ stay the usual fixed calls.
- **Ping row** in the call panel: Attack, Warning, On my way, Assist, Threat and Not a threat. Clicking pings your target; give a ping a key (gear → Set keys for the calls) and pressing it pings whoever is under your mouse, near or far. If the leader turned pings off, the game says so and nothing is sent.
- **A ping icon above your target frame** (above it, so it never covers the target's buffs): one small icon while you have a target. Hover it and six pings fan out next to it (Attack, Warning, On my way, Assist, Threat, Not a threat); click one to ping your target. They use the game's own ping icons, work in combat and anywhere you're in a group. Turn it off with /vhonor pings off.
- If the game ever stops saying who is an enemy, the counts fall back to "a player who isn't in your raid".

## 0.3.10 — 2026-12-01

- **The next-rank marker on the PvP rank page now shows for everyone.** With some other Void addons installed, their older copy of the VoidHub window could load instead of this one, and the marker didn't appear.
- **VoidHub window:** a new VoidLayer picture on its page.

## 0.3.9 — 2026-12-01

- **Your battlegrounds are now in the combat log.** The combat log only went on while you were PvP-flagged out in the world, so games queued from a city weren't recorded. It now turns on when you enter a battleground, unless something else already turned it on, and goes off again after you leave. The "Auto combat log" option still switches it off.
- **PvP rank page: the next rank is marked on the bar.** The bar runs to this week's cap (10,200 this week), which is easy to mistake for what the next rank needs. A white line above the bar now marks where your next rank sits on it, with its Rank Points and name on top, for example "5,250 First Sergeant". If the next rank is above this week's cap, the mark sits at the end of the bar and says "after the reset".

## 0.3.8 — 2026-11-30

- **Alterac Valley turn-ins on the battleground box:** a line above the box shows what you're carrying to hand in for your side (Armor Scraps, Soldier's Blood or Storm Crystals, the officers' Flesh or Medals, Ram or Frostwolf Hides, the Skull of Korrak) and who takes it ("12 Armor Scraps (Smith Regzar)"), biggest pile first. **Click a line for the way to that person** (their spot also goes to chat). It updates as you loot and goes away when you have nothing to turn in. Alterac Valley is the only battleground with things to collect during a match on WoW Forever.

## 0.3.7 — 2026-11-30

- **Honor shop: set bonuses count** (with VoidGear 1.3.8): an upgrade's tooltip says what it does to your sets ("Champion's Vestments 1->2: +40 Attack Power"), and its score includes it.

## 0.3.6 — 2026-11-30

- **Honor shop: Upgrades for you, on top** (with VoidGear): every item that beats what you wear, with how much better it is ("+23%"), its slot, and what still stands in the way: can buy now, how much more Honor or gold, or the reputation, level or rank it needs. The ones you can get soonest come first. Before, a Revered dagger that was an upgrade sat somewhere among dozens of potions, tabards and staves.
- **Planner:** the week at the top is the Field of Honor week (it said Week 3 while Week 4 was the current one).

## 0.3.5 — 2026-11-30

- **Fixed: Field of Honor showed next week as open.** With Week 4 done, Week 5 showed as open on the PvP quests page, but Wizzik only offers it after the weekly reset. A week now opens with its calendar week, and the next one says so with a countdown ("needs the weekly reset (in 18h 5m)"). The planner counts the right weeks too.
- **VoidHub window (WoW Forever): no more redrawing over and over.** Its pages redraw only when something they're waiting for arrives. The Quest Book page used to redraw whenever any item loaded anywhere in the game (tooltips, the Auction House), and the gear upgrade pages could redraw every second with a short pause.

## 0.3.4 — 2026-11-30

- **World PvP sharing is now your choice.** Enemy players you see and who killed you stay on your computer unless you turn on sharing with your side (VoidHub > PvP rank > Settings: "Share my sightings with my side", "Share my deaths"). Both were on by default before; they're switched off once, with one chat line saying so, and after that VoidHonor keeps whatever you pick. Sightings and Most wanted from players who do share still show for you.
- **Honor shop: vendors who sell for gold count too.** The Frostwolf and Stormpike Supply Officers (Jekyll Flandring and others) sell for gold once your reputation is high enough, not for Honor, so opening one left them under "Vendors to open once" and their items never showed. Now their items are listed with their gold price: under Can buy now when you have the gold, under Save up with how much more you need, or locked behind the reputation they ask for (the Horn of the Frostwolf Howler: 200g at Exalted).

## 0.3.3 — 2026-11-29

- **Capture timers in the battleground box:** in Arathi Basin, Darkspear Islands and Alterac Valley, every base, tower or graveyard being taken gets a small bubble under the box, counting down in the attacking side's color (1 minute; 5 minutes in Alterac Valley). When it's over the bubble goes dark and says how it ended: **taken**, **held** (defended in time) or **burned** (an Alterac Valley tower). Click a bubble to say it in battleground chat. If you joined or reloaded mid-capture, the bubble shows the longest it can still take instead of guessing.
- **After the win:** the "Before the gates open" plan no longer comes back over the score screen.
- **VoidHub Start page:** the weather where you are, next to your zone, with an animated sky behind your name: rain, snow, sandstorm, the sun by day, or the moon and stars on a clear night.

## 0.3.2 — 2026-11-29

- **Fixed: the "Equipped" comparison boxes no longer flicker.** When an item tooltip refreshed while you hovered it (shop items, bag changes), the comparison boxes could flash at the game's default spot for an instant before jumping back under the tooltip. They now stay in place.

## 0.3.1 — 2026-11-28

- **Before the gates open:** the battleground box shows your side's plan to read, with a big **Shout the plan** button, while the game's countdown runs. It folds away when the gates open.
- **Honor shop:** something you already own (your PvP trinket...) is under **Already yours** instead of Save up.
- **PvP quests:** quests with no known giver say so ("giver not known yet"), and quests that may not be in WoW Forever at all are marked **maybe gone** and no longer count as to do. Field of Honor weeks show Wizzik Dustfizz as the turn-in.

## 0.3.0 — 2026-11-28

- **Battleground box:** a thin strip at the top of the screen inside a battleground: the map, the score (in Warsong Gulch, the flag captures) and the bases each side holds. Open it for your faction's plan on that map (**Shout plan** posts it to battleground chat) and one-click calls, so nobody has to stop and type. In Alterac Valley it lists every bunker, tower, graveyard and mine with its owner. Add your own voice link for pugs to join.
- **Warsong Gulch calls grouped by color:** red for their flag carrier, blue for your flag room, green for the team, each group on its own rows. Includes EFC low, EFC slowed and I'm on D. Hover a call to see what it says.
- **Keys for your calls:** gear button → Set keys for the calls: hover a call and press a key. They work in combat, only inside battlegrounds.
- **Skull EFC:** with lead or assist, Kill EFC also marks your target with a skull.
- **Honor shop:** what your Honor can buy, filtered to your class: Can buy now, Save up and Locked, with every PvP vendor on your side and the way there.
- **PvP quests:** every WoW Forever PvP quest sorted for your character: in your log, open, repeatable, locked and done, with your battleground marks.
- **License:** VoidHonor is GPL-3.0 now (its quest and vendor data is built on GPL-3.0 open data; credits in NOTICE.txt).

## 0.2.0 — 2026-11-27

- **World PvP:** VoidBounty is part of VoidHonor now. The nearby warning, Blood debts, Sightings, tracking and Most wanted are in VoidHonor's pages, plus your honorable kills today, this week and by zone, and a Field of Honor weekly's kill progress. Coming from VoidBounty: keep it installed until each character has logged in once, and their data moves over by itself.

## 0.1.0 — 2026-11-27

- First version: your PvP rank and this week's Rank Points cap, Field of Honor weeks, Honor, PvP reputations, "Did it count" (with the reason when something gave no Rank Points) and a record of every battleground.
