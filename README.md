# VoidHonor - PvP Rank, Honor & Battleground Planner

**Works on:** WoW Forever

> **Please update (December 26, 2026):** on WoW Forever, the shared Void channel has lately been crowded and appears to be griefed by competing addons, so we redesigned it: from December 31 the Void network moves to a new channel every hour. Versions from before December 24 can't follow it: they stay behind on the old channel and share with far fewer players. Update all your Void addons in the CurseForge app. This version also keeps your Void online count after a /reload.

> **One addon for PvP on WoW Forever:** VoidBounty (world PvP) is part of VoidHonor now, next to your rank, battlegrounds, the Honor shop and PvP quests: one install, one update, one window. Its pages are under **World PvP** below, and your blood debts, sightings and settings move over by themselves.

WoW Forever's PvP rank works differently from original Classic. Your rank comes from **Rank Points**, and each week has a **cap** on how many count. The cap rises every week until rank 14. Most Rank Points come from the **Field of Honor** weekly quests. Battlegrounds give fewer than most players expect, and Alterac Valley gives none.

VoidHonor shows where you stand this week and tells you whether each thing you did counted.

## Planner
- Your rank and the next one, your Rank Points against this week's cap, and the next rank reward.
- **Room this week**: how many Rank Points still count, in weeklies and wins.
- **Honor** against its 25,000 cap.
- **Field of Honor**: every week's quest, marked done, in your log, open (earlier weeks can still be done) or later.
- Your battleground reputations and Darkspear Islands.
- **Next:** one line saying what to do now (turn in a weekly, pick one up, queue, or stop because you're at the cap).

## Did it count?
Every change to your Rank Points, Honor and PvP reputations, with what caused it. When a weekly or a match gives no Rank Points, it says why: you were at the cap, or it was Alterac Valley (Honor only).

## Battlegrounds
Every match you play: map, won or lost, how long, and the Rank Points, Honor, reputation and kills it gave, counted from the moment you enter to the moment you leave, so a /reload inside doesn't break it. The game doesn't say how many Rank Points a win gives, so VoidHonor works it out from your own matches and the planner uses that.

**Reputation per battleground:** your average reputation for a win and for a loss on each map, and per kill (the reputation that came in the same moment as your honorable kills, over all your kills there). All from your own matches.

Want them on your voidscout.io page? Tick **Share my battlegrounds on voidscout.io** in Settings (off until you tick it, per character). With the VoidScout uploader running, your matches show on your WoW Forever page: Honor an hour and win rate per battleground, and, when a combat log covered the match, your own damage, healing, killing blows and deaths. Nobody else's name or numbers. Untick it and the site deletes them.

WoW Forever has no PvP ladders, so voidscout.io only lists players it has found. Tick **Share names of players in my battlegrounds** (off until you tick it) and the uploader sends the names of the players your combat log saw in your battlegrounds; the site reads their public PvP record from Blizzard and adds them to its WoW Forever PvP board. Only names, nothing about the match; anyone can opt out at voidscout.io/opt-out.

## Battleground box
A thin strip at the top of the screen inside a battleground: the map, the score (in Warsong Gulch, the flag captures) and the bases each side holds. Open it for the plan for your faction on that map and one-click calls per base (**Inc**, **Inc 3+**, **Need help**, **Safe**), so nobody has to stop and type. In Alterac Valley it lists every bunker, tower, graveyard and mine with its owner, and an x on the ones that burned, with a **Help** button for each bunker or tower your side attacks. You can add a voice link of your own for pugs to join.
- **Win predictor** (Arathi Basin, Darkspear Islands): a line above the box says whether you're winning or losing on points and when it ends. When you're losing it gives the smallest move that wins ("take 2 of theirs (ST, LM, GM), then hold"); when you're winning, how many bases you can afford to lose. It learns the real resource rates from your own matches.
- **Enemies near you** ("Near you: 5 enemies", red at 3 or more) and per base **Go** ("Go LM") and **At** ("3 at Farm") buttons that send it in one click.
- **Pings:** a ping row in the call panel (Attack, Warning, On my way, Assist, Threat, Not a threat), and one small ping icon above your target frame: hover it and the six pings fan out, click one to ping your target. Works in combat; /vhonor pings off hides the icon.
- **Calls grouped by color:** in Warsong Gulch, red for their flag carrier (tunnel, ramp, roof, their graveyard, mid, Kill EFC, EFC low, EFC slowed), blue for your flag room (Inc tunnel / ramp / roof, Flag taken, Flag back, Need D, I'm on D), green for the team. Hover a call to see what it says.
- **Keys for your calls:** gear button → **Set keys for the calls**, hover a call and press a key. It works in combat and only inside battlegrounds, so your keys do their normal jobs everywhere else.
- **Any size:** drag the size button at the right end of the box's top bar to make it bigger or smaller; right-click it for the normal size (out of combat).
- **Skull EFC:** when you lead or assist, Kill EFC also puts a skull on your target.
- **Before the gates open:** the box shows the plan to read, with a big **Shout the plan** button, for as long as the game's countdown runs.
- **Capture timers:** in Arathi Basin, Darkspear Islands and Alterac Valley, every base, tower or graveyard being taken gets a small bubble under the box. It counts down in the attacking side's color and goes dark when it's over, saying **taken**, **held** or **burned**. Click a bubble to say it in battleground chat ("ST: Horde caps in 0:42"). If you came in mid-fight, a bubble shows the longest it can still take, never a guess.

## Honor shop
What your Honor can buy (and the supply officers' goods, sold for gold once your reputation allows), filtered to items your class can use: **Can buy now**, **Save up** (with how much more Honor or gold you need) and **Locked** (the rank, level or reputation it still needs). With **VoidBars** (its gear part) installed, **Upgrades for you** comes first: every item that beats what you wear, with how much better it is and what still stands in the way, the ones you can get soonest on top. VoidHonor already knows every PvP vendor on your side and where they stand. Click one you haven't visited for the way there. Open their window once and their prices show up here for every character on your account.

## PvP quests
Every WoW Forever PvP quest, sorted by what it means for your character: **in your log** (with where to turn it in), **open** (who gives it and where: click for the way there), **repeatable** turn-ins (marks, armor scraps), **locked** (the reputation it asks for, or the Field of Honor week before it) and **done**. Your battleground marks are shown too, since most turn-ins take them.

## World PvP
VoidBounty is part of VoidHonor now.
- **The nearby warning**: a box near the top of the screen while enemy players are around (**"3 Alliance nearby: Warrior 36, Mage 34, Druid 30"**). Players who killed you get a red line of their own and a warning sound.
- **Blood debts**: every enemy player who killed you, read from the death recap: how many times, where, when you last saw them.
- **Sightings**: enemy players seen by you and by the Void players of your side who share theirs, per zone, with **Danger here** for your zone. **Track** a player to hear the moment anyone on your side sees them.
- **Most wanted**: who's killing your side this week.
- **Your honorable kills**: today, this week and by zone, with the Honor each gave, and the progress of a Field of Honor weekly that asks for kills.

Coming from VoidBounty? Keep it installed until each of your characters has logged in once with VoidHonor: their blood debts, sightings and settings move over by themselves.

## Open it
Use the VoidHub button, or type `/vhonor`. VoidHonor's pages are in the VoidHub window, under PvP and groups.

**Use only what you want:** the Parts page has two checkboxes, **PvP** (rank, battlegrounds, the Honor shop, PvP quests) and **Bounties** (world PvP). A part you switch off runs nothing at all. A fresh install starts with both off.

Light on your game: no combat log. Rank and battlegrounds are read only when the game reports a change. Your sightings and deaths stay on your computer unless you choose to share them with your side (Settings), and your battlegrounds stay on it unless you tick Share my battlegrounds.

## Credits

The PvP vendor list (who sells what, and where) comes from VoidDB. **VoidDB**, the game data the Void addons ship, is built from Blizzard's game data, finds shared by Void players, and open data: NorgannonDB by Maro, QuestieDB, pfQuest by Shagu, DungeonJournal by Exehn and CMaNGOS classic-db (GPL-3.0; pfQuest MIT). Full credits and licences: NOTICE.txt in the addon folder. Thank you to all of them.

---

*Part of the Void addon family by Vede · GPL-3.0 licensed · [Source & bug reports](https://github.com/bughatti/voidhonor) · [All Void addons](https://www.curseforge.com/members/bughatti/projects) · free M+ & raid player lookups at [voidscout.io](https://voidscout.io) · more at [tinkerline.io](https://tinkerline.io/addons/voidhonor/) · [Discord](https://discord.gg/7ZHmx7zMDh)*
