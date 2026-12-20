<p align="center"><img src="branding/logo.png" width="160" alt="Tempus logo: a clock whose hands form a T, inside a violet-to-cyan timer ring"></p>

<h1 align="center">Tempus UI</h1>

A complete World of Warcraft interface in one clean look: buff timers, unit frames, nameplates, party and raid frames, action bars, searchable combined bags, a square minimap, an info bar, a combat strip (Combat Pulse), and skins for Blizzard's windows. Every part is a module you can turn off.

The CurseForge project description lives in [`DESCRIPTION.MD`](DESCRIPTION.MD). Update it alongside player-facing feature, compatibility, setup, or optional integration changes so its claims stay current.

Built for Warcraft Forever (interface 16001), where the game hides health, auras and range from addons in combat. Tempus is written around that: hidden values go straight from the game into bars, text and colours, and auras are drawn by the game's own aura containers, so everything keeps updating mid-fight.

![Tempus settings](screenshots/mainscreen.png)

## Screenshots

| Nameplates | Party & raid frames |
|---|---|
| ![Nameplate with con strip, relative level and quest marker](screenshots/nameplates.png) | ![Sample party and raid frames: role icons, aggro border, dispel tint, range fading](screenshots/party-raid.png) |
| **Buffs & debuffs** | **Action bars & info bar** |
| ![Buff, debuff and weapon enchant timers](screenshots/buff-debuff.png) | ![Action bars with the info bar below](screenshots/actionbar.png) |
| **Unit frames** | |
| ![Player, target with buffs, and target-of-target frames](screenshots/unitframes.png) | |

## Modules

- **Buffs & Debuffs**: icon or bar timers, a watch list for buffs you never want to forget, expiry warnings, click to recast or cancel.
- **Unit Frames**: player, target, target-of-target and pet, with cast bars, portraits, combo points and live target auras.
- **Nameplates**
  - Colours for threat (tank or damage role), execute range, class and reaction.
  - Con at a glance: a coloured strip, relative level (+3 / -2), elite pips or a 1-5 danger rating; grey mobs shrink and fade.
  - Cast bars that show when a cast can be interrupted, your own interrupt with its cooldown, and who stopped a cast.
  - Alerts for spells on your watch list, and a purple edge on enemies carrying a buff you can dispel or steal.
  - Your debuffs, purgeable buffs and crowd control.
- **Party & Raid**
  - Healer-ready frames: range fading, incoming heals and absorbs, and dispellable debuffs with a coloured tint.
  - Your HoTs with timers, role and leader icons, aggro borders, and a raid grid for up to 40.
  - Built-in click-casting with starting bindings for Druid, Priest, Shaman and Paladin; Clique also works.
  - Mouseover keybinds: hover a frame and press a key (up to 8 per class) to cast on that player, in combat too.
  - Drag the corner grip on an unlocked party or raid box to resize the frames, or pick a Compact, Standard or Large preset.
  - Party and raid frames can list tanks and healers first.
- **Resource ticker**: a thin bar timing your next energy or mana tick (with the five-second rule for casters), or showing your rage as a plain red gauge for warriors and bears (rage does not tick). A strip under it shows two slots picked for the moment when your own spell list is empty. Cats and rogues get a builder and a finisher (Claw while the mob is attacking you, Shred while it is attacking someone else; Rip, or Ferocious Bite while Rip is running; Sinister Strike or Backstab, then Eviscerate). Warriors get their main attack (Mortal Strike, Bloodthirst or Heroic Strike) and a second slot that turns into Execute or Overpower while the game lets you cast them, else Heroic Strike. Bears get Mangle or Maul, then Swipe. Spells you have not learned are skipped. Green means the game says you can cast it now (the same check your action bar icons use), amber fades up as the next tick approaches when your energy is readable and that tick gets you there, and grey means not yet. At the right end of the bar, small squares time your own bleeds, buffs and damage-over-time spells (Rake, Rip and Savage Roar for a cat; Slice and Dice and Rupture for a rogue; Corruption, Curse of Agony, Immolate and Unstable Affliction for a warlock): their borders drain clockwise and shift green to yellow to red as the time runs out, pulsing in the last 3 seconds, and they dim when not up. A cat's finisher slot carries the same draining border for Rip, even while it shows Ferocious Bite (a rogue can choose Rupture or Slice and Dice). Settings cover the dot size, border or falling fill, border thickness, the pulse, and turning the slot countdown off. In combat the game hides auras from addons, so the squares then time themselves from your own casts (using the length last seen out of combat, or the usual one). With the frames unlocked, the strip and the dots each have their own drag handle, so they can sit anywhere. Your own spell list and the countdown settings are on the Combat > Strip & countdowns page.
- **Hunter bars** (hunters only): a trap button and a tracking button that each open a row of the spells you know. Click a spell to use it; the row closes again (turn that off per bar). They work in combat. The trap row shows cooldowns and marks the last trap you set; the tracking row marks the tracking you have on when the game reports it, and can include Find Herbs, Minerals, Fish and Treasure. Pick the opening direction and size under Combat > Hunter, and move them when the UI is unlocked. Two optional reminders: a toast when arrows or shot run low, and one when your pet is missing (off by default).
- **Cooldowns**: icons with cooldown swipes for spells you pick, plus your trinkets, as a row or as a vertical timeline where each icon falls down a time scale toward ready, over a background that fades out near the end.
- **Combat Pulse**: one compact strip that gathers the fight. The layered DPS bar from Blizzard's damage meter (live, your peak, group top) and a thin swing line, plus small cues that appear only when they matter: an interruptible target cast (with your interrupt's cooldown), a buff you can purge, threat trouble and the execute range. Three modes: **Minimal** (urgent cues only), **Standard** (DPS, swing and cues) and **Full** (everything, including peak and group top numbers). Each signal can be switched off; the threat role and execute threshold follow the Nameplates settings. Swing timing needs the Swing timer module. A test mode shows every cue out of combat.
- **Flight timer**: a bar while you ride a flight path that learns how long each route takes and counts down the time left (the first trip on a route counts up).
- **Vendor**: sells grey items and repairs gear when a merchant opens.
- **Stat tooltips**: item tooltips explain what the stats do for your character (attack power, crit, health, armor and more), including the change against the item you would replace.
- **Bags**: combines carried bags and personal bank storage, with instant multi-word search, native item interactions, quick filters for gear, consumables, trades, quests and junk, a bag bar, item level and upgrade marks, cooldowns, a gold and currency footer, and grid or automatic category views with foldable sections and your own custom categories. Ammunition, and items in custom categories named Ammo, Reagent, Gathering or WTD, sit last in both views, in a block of their own under the grid. The free slots of a quiver or ammo pouch sit in that block too, right after the ammo. It also remembers every character's bags and bank: the **Alts** button browses them, even offline, and item tooltips show what your other characters hold. If another bag addon is enabled, Tempus asks which one should own the bags for that character.
- **Profiles**: share your settings as a text string (Export / Import on the Profiles page).
- **Action Bars**: restyled bars with fading, hotkeys and range colouring, plus a movable, restyled micro menu and bag buttons.
- **Minimap, Info Bar, XP & Reputation Bars**: a square minimap and a configurable info bar. The Tempus button sits in the map's lower right corner: left-click opens settings, right-click opens the tray of addon buttons. Addon minimap buttons can stay on the edge, fade until mouseover, or collect in that tray.
- **Chat**: a chat log window that shows a window's lines as text you can select and copy like a text editor — open it from the icon by the tabs, by Alt+clicking a chat window, or with `/tempus copychat` — arrow keys that move the cursor in the chat box, clickable web links, chat history that survives a reload, timestamps and tabs that fade until mouseover, on top of Blizzard's chat (secret-value safe).
- **Skins**: Blizzard windows, tooltips, chat, and Bagnon and DBM. Includes centered loot-roll dialogs, a quest log search and a fully skinned quest tracker. **Stock skin** keeps the search but leaves Blizzard's own look in place.

## Themes

The accent colour recolours the settings window, move boxes and bags at once (some Blizzard skins need a reload). The Theme setting (Style Studio) restyles every Tempus panel and status bar live: **Modern** (crisp edge and soft shadow), **Gloss** (adds a glassy highlight), **Classic** (a warm Blizzard-style border; skinned windows keep Blizzard's own frames after a reload) and **Flat** (no decoration). Class, dispel and target highlight edges stay visible in every theme.

**General > Style Studio** brings sample player and target frames, enemy nameplates, buffs, debuffs, action buttons and cast bars together. Change the shared theme, texture, font, outline, accent or icon crop while the scene runs, or pause it to compare details. These controls save immediately; the scene uses simulated data and does not enable module test modes. Samples demonstrate the shared appearance at fixed sizes, rather than your screen layout.

Every settings page has a live preview. Unlock the UI to drag any element into place; sample frames fill the boxes so you can arrange group frames while solo.

## Stat tooltips

**Convenience > Stat tooltips** adds lines to item tooltips that explain what the item's stats do for your character: attack power, crit, hit, haste, dodge, parry, block, health, mana, armor and regen. Values come from the game's own conversion functions, so they follow your class, level and talents. Equipped items show what they give you; other gear shows the net change against what it would replace (switch that off on the page). Dodge and regen are per-point averages and are marked with ~.

## Auction values

**Convenience > Gear Report** adds the lowest scanned buyout per item to item tooltips, plus stack estimates in Tempus bags. Tempus scans the auction house itself and needs no other addon: open the auction house and click **Tempus scan** in the top-left corner of its window (or **Scan auction house** on the settings page, or turn on the automatic scan). One scan reads every listing in a single request, so the game's limit of about one full scan every 15 minutes applies. Prices are kept per realm, shared by all your characters, and dropped after 30 days. Unknown prices stay unknown and older prices are marked stale. These are listing estimates, not guaranteed sale prices.

The **Gear Advisor** button next to Tempus scan opens a panel with the best gear deals from your last scan: items above what you wear in that slot (the same item-level rule as the bag upgrade arrow) that your class and level can equip, ranked by how much the stats you care about improve for the price (scored for your build, so a higher item level with the wrong stats is left out, and a nearly free +1 does not top the list; you can switch to biggest upgrade, cheapest, or the old item-levels-per-gold method) and grouped by slot (head, back, waist and so on, up to eight per slot). Each row shows the item levels gained ("+12 ilvl") and the price. The list also opens anywhere, with no auction house needed, using `/tempus gear` (or `/tempus upgrades`) or **Open Gear Advisor** on the Convenience > Gear Advisor page, since scanned prices are saved. Drag it to move it; it remembers its place. Hover a row and the detail pane beside the list shows the item level against your worn item, the price and age, and every stat side by side (current against the one you would buy, with the change) plus a vertical chart of the changes (gains rise above a centre line, losses hang below it in red). The list also follows the filters set in the auction house search (the category picked on the left, such as Two-Handed Swords, plus rarity and level range) once you have opened the auction house in the session; the footer says when they are active. **Score gear as** (on the settings page) picks the build to judge gear for: every class has its builds, and a Druid on Automatic follows their shapeshift form. The weights are community estimates (GearQuest Forever, through Pawn Forever), so the window labels scores as estimates, says why an item scored what it did, tags the biggest upgrade, best value and best you can afford, and shows a confidence level. Listings no better than gear you already carry are left out, and the footer counts them. `/tempus gearplan 50` (or **Show budget plan** on the settings page) lists the best set of gear to buy for 50 gold; it never buys anything. You can set a maximum price (in the window or on the settings page), a minimum gain, limit it to what you can afford, or turn the auction house filters off on the settings page.

The same window also lists gear your professions can make (with the material cost) and gear you already own in your bags, bank or on other characters; the **All / Auction / Craft / Owned** buttons narrow the list, and **Equip upgrades** puts on every upgrade in your bags in one click.

**Convenience > Gear scores** puts Gear Advisor's judgment on item tooltips and group loot rolls: how much the item would improve your whole character for your build, such as `+4.2%`, compared with what you would replace (the weaker ring, the off hand, or both hands for a two-hander). `/tempus judge raid <item>` asks the raid, and Sharpie's Gear Judge users answer too. The scores are also available to other addons through `TempusGearAdvisorAPI`; see `docs/gear-judge-api.md`.

**Professions** is a section of the Tempus window (`/tempus prof` opens it). Along the top is a chip for every profession you have, with its skill and a **Train** mark when a trainer has a new rank for you. Under it are four tabs for the one you pick. **Plan** shows suggestions for what to do next and the cheapest way to level from the recipes you know: the recipe to craft, how many, the skill range, the cost from your auction scan, and whether you hold the materials. **Guide** is a 1 to 300 leveling guide for each profession, rank by rank with the step you are on marked: what to craft or gather at each skill range, who teaches each rank (click a trainer or vendor to set a waypoint), the materials against what you hold and the recipes to buy. Its steps, trainers and amounts come from the WoW Forever guides on [WoW-Professions.com](https://www.wow-professions.com/forever), which the tab credits and links. **Recipes** lists what gives skill-ups now (cheapest first), what you have not learned and where it comes from. **Shopping** totals the materials and can send the missing ones to the Tempus shopping list. Tempus reads a profession's recipes when its window opens, so open each one once. Reel Catchy's pages join the Professions section when it is installed.

## Install

Copy the `Tempus` folder into `World of Warcraft/_classic_/Interface/AddOns/` (or the folder for your client), then log in. The first-run setup picks modules, UI scale and a layout preset.

## Commands

| Command | What it does |
|---|---|
| `/tempus` | Open settings |
| `/tempus unlock` / `lock` | Show / hide the boxes for dragging elements |
| `/tempus install` | Run the first-run setup again |
| `/tempus test` | Preview buff displays with sample auras |
| `/tempus gear` | Open Gear Advisor, the best gear deals from your last auction scan (works anywhere; `/tempus upgrades` also works) |
| `/tempus judge [party\|raid\|guild] <item>` | Score an item for your build, or ask your group how much it helps each member |
| `/tempus prof [profession] [skill]` | Open the Tempus window on Professions, on a profession and a level to plan to when given (`/tempus prof engineering 150`) |
| `/tempus gearplan [gold]` | List the best set of gear to buy for that much gold (default: your Budget plan setting, or all your gold). Nothing is bought |
| `/tempus safe` | Turn off everything except buffs and reload (escape hatch) |
| `/tempus debug` | Show aura status and the last error |
| `/tempus log` | Show recent Lua errors and blocked-action messages |
| `/tempus perf` / `cpu` | Report time spent per Tempus feature |
| `/tempus skinreport` | Record the window under the mouse for skin fixes |
| `/tempus help` | List commands |

The settings window also has a **What's new** page with the changelog.

## Notes

- Tempus nameplates stay off while Plater or another nameplate addon is loaded.
- Settings are stored per profile in `TempusDB`. Saved character inventories are shared by every profile.
- Combat Pulse and the hidden combat values on WoW Forever:
  - Combat DPS and group top can arrive as hidden values that can be drawn but not compared. Your peak and the bar's saved scale only update from readable readings, usually just after a fight ends. Until the scale is known, the bar is drawn against the group top. The meter's in-combat value is a running average, so early-fight bursts can run past an Auto scale; set Bar scale to Fixed maximum to choose where the bar ends.
  - Whether the target's cast can be interrupted, and its health for the execute cue, are also hidden in combat. The game decides those cues' visibility, so the execute skull has no idle state, and the kick icon rests dim (Full mode) only when the target is not casting.
  - Kick readiness is shown only when your interrupt's cooldown is readable. Purge looks only for buffs your class can dispel or steal. Threat is not shown against players.

## License

Copyright (c) 2026 Allison Bayless. All rights reserved. You're welcome to download and play with Tempus UI; copying, re-uploading or reusing its code or artwork needs permission. See [LICENSE](LICENSE).

## Frame positioning and layout presets

Use `/tempus unlock` for labeled drag handles, a frame selector, arrow nudges,
edge/center snapping and alignment guides. Hold Alt for free dragging.
Open **Layout > Layout presets** to save, duplicate, rename, preview and apply
position-only layouts, or preview and restore default positions. Undo/Redo in the
positioning panel and Layout presets page recover the last 50 position changes
per profile during the current session. Shift-click frames or toggle them in the
selector to edit a group: drag/nudge together, align edges or centers, distribute
equal gaps, or center the group on screen. Each group operation is one undo step.
See [the complete layout guide](docs/layouts.md) for controls, safeguards, storage
and testing instructions.

## Automatic layouts and settings search

Under **Layout > Automatic layouts**, optionally assign saved presets to solo,
party and raid play. Switching waits for combat to end and editing to finish.
Manual adjustments take precedence for the current group type; Pause keeps manual
control across group changes. The feature is off by default.

The sidebar's **Search settings...** box finds labels and help across settings
pages. Click a match to open and highlight its control; Enter opens the first
result, and Escape clears the search.

See [setup, behavior and testing](docs/automatic-layouts-and-search.md).

While settings is open, **Escape** ends active previews first and keeps Tempus
open; press it again to close settings. The close button closes immediately.

## Optional SpellPower integration

SpellPower remains visible in the left menu when it is missing or disabled, with
a grey entry. Hover for its chat spell-checking/grammar description and
[CurseForge link](https://www.curseforge.com/wow/addons/spellpower). Right-click
the entry to open a selected, copyable URL (Ctrl+C). Install or enable SpellPower
and reload to access its settings; Tempus works without it.
