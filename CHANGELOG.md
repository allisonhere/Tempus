# Changelog

## 3.0.0

### Added
- **Your character with your next upgrades.** `/tempus gear` opens your character with its gear slots around it, laid out like the game's character window. The five slots most worth upgrading are numbered. Hover a slot to see your stats now, after the swap and the difference. Click it to list everything that would improve it, cheaper items included, and hover an item to see it on your character.
- **Missing flight connections.** At a flight master, red lines and markers show which stops you still need to learn to reach a destination you cannot fly to. Hover over the destination to see their names. Turn it off under Map & Minimap > Flight timer.
- **City Navigator.** In a capital city, type `/tcity` and click where you want to go: bank, auction house, trainers and more, with a search box. A glowing trail on the ground ahead leads you there through the streets, bridges and ramps, and both maps show the way. `/tcity bank` goes straight there. The trail hides in combat and can be turned off under City Navigator.
- **Hunter Aspects.** Hunters get an Aspects button next to Traps and Tracking. Click it for a row of the Aspects you know, in combat too. A line marks the active one when the game reports it. Adjust it under Class > Hunter bars, and unlock the UI to move it.

### Changed
- **Gear Advisor is now Suit Yourself, an addon of its own.** Gear upgrades, auction prices, gear scores and stat tooltips moved into it, so people can use them without Tempus. With both installed your character, the list of upgrades and the settings are pages of this window under Suit Yourself, and `/suit` opens the same view in a window of its own, handy beside the auction house. Your scanned prices, settings and each character's build are copied over the first time you log in. If Suit Yourself is missing, Tempus says so and runs without those features.
- **A tidier settings menu.** A new Map & Minimap section holds the minimap, City Navigator, waypoints, flight timer and gathering nodes. The info bar, XP and reputation bars, chat and skins are together under Interface, the vendor and shopping list are with the bags, Automation is under General, and the Hunter bars are under Class. Companion addons sit together at the bottom.

### Fixed
- **Attack power in Stat tooltips.** Attack power the game lists among an item's stats now counts in the Attack power line.
- **Closing your bags in Tag mode** now turns Tag mode off, so your next clicks on items work as usual.

## 2.29.0

### Changed
- **Gear Advisor opens in front.** It used to open under the auction house, and over everything else it stayed on top. It now always opens in front, and goes behind another window when you click or open that window. Click Gear Advisor to bring it forward again. The auction house's buy confirmation is never covered.
- **Gear Advisor window.** The window opens on the best upgrade in the list instead of an empty pane. The details lead with how much better the item is and what it costs, then the stats that change, and the button (Find at the auction house, Equip or Show recipes) stays in view while you scroll. The title row shows which build the scores are for, thin bars show when a list scrolls, and an empty list says why in the middle of the window.

### Fixed
- **Clicking the auction house where it overlaps Gear Advisor** no longer brings Gear Advisor forward.

## 2.28.0

### Added
- **Settings themes.** Choose Royal or Classic under General > Style Studio, then reload the UI. The choice applies to all characters. Royal adds gold trim, violet panels and an illustrated Swing Timer page. Classic restores the original window and animated hourglass.
- **Aggro meter.** Enable it on any Class page to see your threat and your pet’s against the selected enemy. The bars turn amber at 65% and red at 90%. Unlock the UI to move the meter. Its position is restored on login and reload.
- **Class supplies.** Druids, Paladins, Priests, Rogues, Shamans and Warriors can choose a supply to count on the Info Bar and set when the count turns amber. These counters start off.
- **Class settings.** Hunters can show ammo on the Info Bar and add a happiness icon to the pet frame. Warlocks get a Soul Shard count and a missing Healthstone reminder. Mages can track teleport and portal runes.
- **Pet happiness icon.** Hunters see a small happy, content or unhappy icon while a pet is out. Hover it for the pet's damage bonus. Unlock Tempus to drag it anywhere; **Action Bars > General > Show pet happiness** turns it off.
- **Upgrades for your other characters.** Tempus now saves what each character wears (and its level and build) when you play it. When an item tooltip or a bag shows something you could hand on that would improve another character on this realm and faction, it says so, for example `Better for Sultry (Hunter 34) +6.2%`, and the bags mark it with a blue arrow. It works for gear you cannot use yourself, which is the point: it saves gear an alt could wear from being vendored. Soulbound items and items that bind when picked up are left out. A new alt shows up after you have logged in on it once. `/tempus judge alts` lists the saved characters, `/tempus judge <item>` names the alts it would help, and Convenience > Gear scores has a switch.
- **Hunter bars.** Hunters get two small buttons, one for traps and one for tracking. Click one to open a row of the spells you know, click a spell to use it, and the row closes again. They work in combat. The trap row shows each trap's cooldown and marks the one you set last. The tracking row marks the tracking you have on, if the game reports it, and can include Find Herbs, Minerals, Fish and Treasure. Under Combat > Hunter you choose which way each row opens, the button size and spacing, and whether it closes after use. Unlock the UI to move them.
- **Hunter reminders.** A toast when your arrows or shot drop under a number you pick (200 by default), and once more only after you restock. An optional toast when your pet is missing, off by default.

### Changed
- **Gear Advisor.** Click an item to keep its details visible. Click the Gear Advisor window to bring it forward, or the auction house to put it back underneath.

### Fixed
- **Object nameplates.** Fishing bobbers and other world objects show just their names.

## 2.27.3

### Fixed
- **Bank tabs.** After you buy a tab in Blizzard’s bank window, Tempus shows all your bank tabs again as soon as the new slots are ready. This also works when the slots arrive late.

## 2.27.2

### Changed
- **Gear Report is copy and paste.** **Share my gear data** used to whisper the report to a character that had to be online at the same moment, so most reports never arrived. It now opens the report as text, with a link beside it: copy the report, open the link, and paste it into a new issue on the Tempus GitHub page. Nothing is sent from the game, the report holds no character, realm or account name, and a report an older version left waiting to be whispered is dropped.

### Fixed
- **Buying a bank tab from the Tempus bank.** Clicking the + on a locked tab ended in "Tempus has been blocked from an action only available to the Blizzard UI", because the game does not let an addon confirm a purchase. The + now opens the game's own bank, where you buy the tab with its own button.
- **World map note no longer covers coordinates.** The "Ctrl+click the map to set a Tempus waypoint" note sat on the map's bottom edge, on top of the coordinates other map addons show there. It now sits higher, goes away a few seconds after the map opens, and stops appearing once you have set a waypoint that way.

## 2.27.1

### Changed
- **Empty quiver and ammo pouch slots sit with the ammo.** In Grid view, with empty slots shown, the free slots of a quiver or ammo pouch now sit in the bottom block right after your arrows and shot instead of in the middle of the bags.

### Fixed
- **Profession guide shows the step you are on.** A guide step that starts in one rank and ends in the next (Herbalism 70 to 115 and others) vanished from the Guide tab once the first rank was finished, leaving no "you are here" step. It now stays until you are past it.
- **First Aid, Cooking and Fishing ranks.** Expert comes from a book and Artisan from a quest at 225 skill, not from a trainer at 200. The Plan and Guide tabs, the profession chips and the chat reminder now say so, and no longer send you to a trainer at 200.
- **Profession plan level.** The level picked under "Plan to" no longer carries over to another profession, and **Copy as text** copies the plan the window shows instead of "Nothing to do" when your skill has passed the saved level.
- **Opening a profession from Tempus.** A profession the game cannot open a window for now says so instead of doing nothing, and looking at another player's linked profession no longer prints the "could not read this profession" message.
- **Guide corrections.** First Aid lists Linen and Wool Cloth once with the totals. Kali Healtouch and Thrawn Boltar are marked Alliance, so Horde characters are no longer sent to them. The Engineering PvP alternative names the extra powder and cloth it needs.
- **Gear Advisor keeps the best upgrades when you flip a column.** Clicking Score, Gain or Price twice used to list the worst eight items per slot. It now lists the same best eight, in reverse order.
- **Budget plan (`/tempus gearplan`).** The plan looks at every upgrade in your last scan instead of only what the window's sort and the auction house filters let through. It no longer suggests more hand items than you can hold, and items the game cannot load stop counting as "still loading".
- **A second copy of gear you wear.** A spare ring, trinket or one-hand weapon identical to one you wear was labeled "Equipped" and never offered. It is now scored for the other slot, in tooltips, bags, quest rewards and the Equip button.
- **Equipping with a two-hander worn.** The Equip button now puts on a shield or off-hand item from your bags, and "equip upgrades" equips a one-hander with the shield instead of the shield alone.
- **Gear scores right after login.** A percent worked out while your worn gear was still loading could be far too high and stayed wrong until you changed gear. It now corrects itself. After a level up, scores use the new level at once.
- **Gear Advisor list.** Off-hand weapons are no longer offered to characters who cannot dual wield, shaman tanks are no longer told to drop their shield for a two-hander, gear that needs a profession skill appears as soon as you reach it, and the max price and "only what I can afford" settings now apply to craftable gear.
- **Gear Advisor details.** A craft with an unknown material cost no longer gets "Best you can afford" or "Small upgrade", a price exactly as old as your stale setting is treated as old everywhere, the window asks again by itself when the game does not answer an item request, and the "Rank upgrades by" setting no longer shows text like `BIGGEST_REV`.
- **Gear score tooltips and commands.** A tooltip that refreshed after its item loaded keeps lines such as Soulbound and durability, potions and other non-gear no longer cause repeated retries, `/tempus judge` accepts item links in any color style, and group score requests the game refuses now say so. Long item lists are answered at a pace the game does not drop.
- **Info bar in combat.** Changing settings during combat no longer triggers "Interface action failed because of an AddOn". The bar's size, position and slot count update when combat ends.
- **Info bar with the Bags module off.** Clicking Bag Space or Gold now opens the game's own bags instead of doing nothing.
- **Escape closes the bags only.** Pressing Escape with the bags open used to open the game menu as well.
- **Bags stay open after a vendor.** Bags you opened yourself no longer close when you leave a vendor, the bank, the mailbox or the auction house. Bags the vendor opened still close with it.
- **No doubled cooldown sweep in combat.** An item on an action bar no longer gets a second, darker sweep over the game's own during combat.

## 2.27.0

### Added
- **Gear Advisor lists every source of upgrades.** Next to the auction listings, the window now lists gear your professions can make and gear you already own. Crafted gear shows what the materials cost and, for a recipe you have not learned, where it comes from; recipes your other characters know are listed too. Owned gear is what sits in your bags, in your bank, or unbound on another character. Buttons at the top narrow the list to **All**, **Auction**, **Craft** or **Owned**. The button on the detail pane fits the source: **Find** searches the auction house, **Recipes** opens the Professions window, **Equip** puts the item on.
- **Equip upgrades.** A button in the Gear Advisor window puts on every upgrade already in your bags: the best item for each slot, both rings and both trinkets, and a two-hander only when it beats a main hand and an off hand together. It never runs in combat.
- **Best quest reward.** When a quest offers a choice of rewards, the one that helps your character most is marked "Best" with its percent, and other upgrades show theirs. Tempus never picks a reward for you. Turn it off under Convenience > Gear scores.
- **Sets and enchants in gear scores.** Item tooltips and the Gear Advisor detail pane now warn when an item would break a set you wear or replace an enchanted item, and say when it adds to a set. The percent itself does not change: Tempus puts no value on set bonuses or enchants.

### Changed
- **Gear Advisor loads item data once.** Each item is asked for once instead of on every refresh, an item that has loaded is remembered for the session, and an item the game cannot load is no longer waited for. The list is no longer worked out again each time an unrelated item loads somewhere in the game.
- **Professions is part of the Tempus window.** The planner no longer opens a window of its own: it is the **Planner & guide** page of the Professions section, and `/tempus prof` opens the Tempus window on it. Your professions run along the top as chips, with skill and a **Train** mark, and the plan, guide, recipes and shopping tabs sit under them. The trainer reminder switch moved to a **Reminders** page beside it.
- **Gear Advisor has its own sidebar entry.** Convenience > Gear Advisor holds the button that opens the Gear Advisor window and its settings, which used to sit at the bottom of the Gear Report page. Gear Advisor itself stays a separate window, so it can sit beside the auction house.

### Fixed
- **Gear Advisor's footer stays inside the window.** The line under the list is shorter and wraps onto a second line, and the loading status has its own place above the detail pane.
- **Hearthstone cooldown sweep on action bars.** An item on a bar whose slot reports no cooldown, such as the Hearthstone, greyed out but showed no sweep. Tempus now draws the sweep, and the countdown numbers if you have them on, from the item's own cooldown.

## 2.26.0

### Added
- **Gear scores everywhere.** A new Gear scores module (Convenience > Gear scores) adds a line to item tooltips showing how much the item would improve your whole character for the build Gear Advisor judges you as, for example `+4.2%` in green or `-1.3%` in red. It picks the slot the item would really take: the weaker ring or trinket, the off hand, or both hands for a two-hander, and a shield tank is never told a two-hander helps. Items you cannot wear show nothing, items you wear say so, and an item the game has not loaded yet fills in a moment later. If Sharpie's Gear Judge is installed, its percent is listed beneath as a second opinion. The percent also appears beside the item on group loot roll windows.
- **Ask your group.** `/tempus judge raid <shift-click an item>` (also `party`, `guild` and `instance`) asks every group member running Tempus or Sharpie's Gear Judge how much the item would help them, and lists the answers by percent. Answering is on by default and can be switched off on the Gear scores page; only the item, the percent, the two scores, the slot and your build are sent. Raiders without either addon do not answer. `/tempus judge <item>` scores an item for you in chat.
- **A gear score API for other addons.** `TempusGearAdvisorAPI` gives other addons the same scores: `ScoreItem`, `GetSpec`, `IsReady`, `RegisterCallback` and `RequestScores`, shaped like Sharpie's Gear Judge API.
- **Professions window.** `/tempus prof` (or **Open Professions** on the new Professions settings page) opens a window with every profession you have down the left: skill, rank, and a **Train** mark when a trainer has a new rank for you. The right side has four tabs for the one you pick.
- **Plan tab.** Suggestions for what to do next (visit a trainer, the next recipe to craft and whether you hold its materials, recipes worth learning), then the cheapest way to level from the recipes you know: which recipe to craft, how many, the skill range each covers and what it costs. Costs come from your last auction scan (vendor goods count as about four times the vendor's buyback price), less what the finished items resell for. Set the level to plan to with the **-** and **+** buttons. It never plans past the cap of your current rank.
- **Guide tab.** A leveling guide for every profession, 1 to 300, laid out rank by rank with the step you are on marked. Each step says what to craft and how many (with the materials), or what to gather and in which zones for your faction. Each rank says when it can be learned (Journeyman at 50, Expert at 125, Artisan at 200) and who teaches it; click a trainer or vendor to point the Tempus waypoint arrow at them. Below the steps are the trainers for each starting zone and capital, the materials for each skill range against what you hold, and the recipes you have to buy or find. The steps, trainers and amounts come from the WoW Forever guides on WoW-Professions.com, which the tab credits and links for the route maps and the full write-up.
- **Recipes tab.** What gives skill-ups now (cheapest first, with the cost of a craft), the recipes you have not learned with where each comes from, and the gray ones. Click a recipe to show it in the game's profession window, or Shift-click to link it in chat.
- **Shopping tab.** The materials the plan needs against what you hold in your bags and bank, what the missing ones cost, and a button that sends them to the Tempus shopping list.
- **Trainer reminders.** A chat line, once per session, when your skill is high enough to learn the next rank. It can be turned off on the Professions page.
- **Reading recipes.** Tempus reads a profession's recipes each time its window opens, so open each one once (the window has a button for it). The plan is an estimate: the game shows a recipe's color now, not the colors ahead, and does not publish skill-up chances.
- **Arrows and shot on the info bar.** A new **Ammo** text for the Info Bar (pick it for a slot on the Info Bar page) shows the ammunition you carry. Arrows and shot are counted apart when you carry both, every stack together, and a count turns amber below 200.

### Changed
- **Bag upgrade arrows follow your build.** The arrow on a bag item now means the item would improve your character by Gear Advisor's stat weights, so a higher item level with worse stats for you no longer gets one. With no verdict (item not loaded, class with no weights) it still compares item levels.
- **Gear Advisor judges by your whole character.** The auction list and the detail pane now rank and show the percent each listing improves your character, using the same judge as the tooltips, so the numbers agree everywhere. Rings and trinkets are compared with the weaker one by score, not item level.
- **Reel Catchy's pages move to Professions.** With a Reel Catchy build that supports it, its pages appear in the Professions section as "Catchy: ..." instead of a Catchy section of their own.
- **Ammo, reagents and gathering items sit at the bottom of the bags.** Ammunition is its own **Ammo** category, last in Sections view. In Grid view, ammunition and the items in custom categories named Ammo, Reagent, Gathering or WTD move to a block of their own under the grid, so they stay out of the way.

### Fixed
- **Bags opened from the info bar stay open.** Clicking the Bags text flashed the window open and shut again.
- **Opening the character sheet from the Durability text.** The click now goes through the game's own Character button, because opening the sheet directly raised a "secret number value" error from the game's character window.

## 2.25.0

### Added
- **Smart strip slots for warriors and bears, and a rage bar.** The Resource ticker now shows your rage as a plain red gauge (it does not tick) for warriors and druids in bear form, with a new Rage option on the Resource ticker page. With your own spell list empty, a warrior's strip shows Mortal Strike, Bloodthirst or Heroic Strike, plus a second slot that becomes Execute or Overpower while the game says you can cast them and Heroic Strike otherwise. A bear's strip shows Mangle (or Maul) and Swipe. Spells you have not learned are skipped.
- **Timer dots for warlocks.** The Resource ticker's timer dots now track Corruption, Curse of Agony, Immolate and Unstable Affliction on your target, with the same draining border and seconds as the cat and rogue dots. Spells you have not learned are skipped. In combat the dots time themselves from your casts, using the length last seen out of combat or the usual one.

## 2.24.0

### Changed
- **Timer dots count down on their border.** The border of each dot drains clockwise as your bleed or buff runs out, shifting green to yellow to red and pulsing in the last 3 seconds, in place of the rising fill. The dots are bigger.
- **Countdown settings.** A new Strip & countdowns page under Combat, split from the Resource ticker page, sets the dot size, draining border or falling fill, border thickness, when the pulse starts (or never), and whether the finisher slot has a countdown border. Rogues can have that slot count down Rupture or Slice and Dice.
- **Resource ticker strip contrast.** A spell you can cast now is a richer emerald green with white text. Slots you cannot press yet are much fainter, with grey text.

### Added
- **Rip countdown on the finisher slot.** While your Rip is on the target, the border of a cat's finisher slot drains with the time left, even while the slot shows Ferocious Bite.
- **Smart strip slots for cats and rogues.** With your own spell list empty, the Resource ticker strip now shows a builder and a finisher picked for the moment: Claw while the mob is attacking you and Shred while it is attacking someone else (Sinister Strike or Backstab with a dagger for rogues), then Rip with its time left, and Ferocious Bite while Rip is running (Eviscerate for rogues). New spells fill in as you learn them. Turn it off on the Strip & countdowns page.

## 2.23.2

### Fixed
- **World map waypoints no longer announce themselves twice after a temporary map read failure.** Tempus now keeps the last good pin while the game is still making the new pin readable.
- **Bag moves no longer claim success when the game refuses them.** Emptying or dragging a bag now checks that each pickup and drop actually happened.

## 2.23.1

### Fixed
- **Ctrl+click on the world map no longer throws a Lua error.** The game's map pin could not be read in the instant it was placed; Tempus now retries on its next refresh.
- **The waypoint compass now shows over the world map.** It used to sit behind the map, so a Ctrl+click waypoint set while the map was open looked like nothing happened. The compass lifts above the map while it is open.

## 2.23.0

### Added
- **Ctrl+click the world map to set a waypoint.** The game's own map pin now also becomes the Tempus destination, with the compass, distance and minimap pin. A new map click replaces the previous destination, and setting or clearing a destination any other way removes the map pin too, so the compass always follows the latest one. A small note along the bottom of the world map tells you about it. Turn both off in Waypoints settings.

## 2.22.0

### Added
- **Compass styles.** Waypoints > Compass style: Drum (the curved metal drum, now without the dark box behind it), Flat tape (a dark strip with evenly spaced degrees, no box behind it), Minimal (just the marks, no panel) and Small arrow (a real arrow on screen that aims at the destination, with the name and distance under it). Right-clicking any compass style now clears the waypoint.

### Fixed
- **Hearthstone cooldown shows again.** On action bars and in the bag window, an item such as the Hearthstone now greys out while it is on cooldown and shows the sweep, like a spell. If the slot reports no cooldown, Tempus asks the item itself.

## 2.21.0

### Added
- **Waypoints.** `/way x y [label]` marks a destination in your current zone, with a compass bar at the top of the screen, direction arrow, distance in yards and pins on the minimap and world map. `/way #mapID x y [label]` chooses a map; `/way clear` removes the destination. `/tway` works when another addon owns `/way`. Click the x on the bar to clear it. Unlock the UI to move the bar.
- **Flight timer.** A bar while you ride a flight path (Convenience > Flight timer, or the Flight timer module). The first time you fly a route it shows “Learning route” and counts up; Tempus remembers how long the flight took, averaging later trips, so from then on it counts down the time left and fills as you go. Unlock the UI to move it, and set its width and height on its page. It learns each route as you fly it, so it cannot show a time for a route you have never flown.
- **Movement speed on the info bar.** Pick **Movement speed** for any info bar slot (Minimap > Info bar). It shows your speed as a percent over the base run speed, for example `+60%` on a 60% mount, using your flying speed while flying and your swim speed while swimming. Choose percent only, percent + km/h, or percent + mph in the Info Bar settings. Hover it for your run, flight and swim speeds.

## 2.20.2

### Fixed
- **Gear Advisor leaves out gear that needs a profession you do not have.** An item whose tooltip shows a red "Requires Blacksmithing (225)" style line is no longer listed, and the footer says how many were left out.

## 2.20.1

### Fixed
- **Open Gear Advisor on the settings page.** The window opened behind the settings window, so the button seemed to do nothing. It now opens in front.
- **No more mailbox prompt from an old report.** A report queued as mail by an earlier build kept asking at every mailbox, with no way to clear it now that the report window is gone. Old queued mail is dropped when you log in and is never offered.

## 2.20.0

### Changed
- **Gear Report is one button.** **Share my gear data** now shows the notice about what the report holds, and if you continue, Tempus sends a short report in the background as a few whispers to the report character for your faction (`Daily Reports` for Horde, `Daily Reporter` for Alliance), with nothing else to open or fill in. If that character is offline, it checks again every 30 minutes while you are logged in (and after each login) for a day. Chat shows the whispers as they go and one Tempus line when it is done; nothing is hidden or filtered. The report holds your race, class, level, faction, shapeshift form, talent points, each equipped item's level and stats, and the stat names seen; it leaves out your character name and realm, though whoever receives a whisper sees who sent it.

## 2.19.0

### Added
- **Gear Advisor reads Warlock talents.** With **Score gear as** on Automatic, a Warlock's build comes from the tab holding most of their points (Affliction, Demonology or Destruction) once they have a clear lead, from level 10. A split build is not guessed.
- **Gear Report.** The Auction values page under Convenience is now called **Gear Report**, and its first item is a **Share my gear data** button. It first shows a notice saying what the report holds (your class and level, your talent points and tree, and the stat names on your gear with a few item names as examples; no account, e-mail or password details) and that nothing is sent unless you press Whisper or send the mail yourself. Then it opens the report: copy it, press Whisper, or press **Mail it later** to queue it as a few short mails that Tempus offers to send the next time you open a mailbox, filling in the Send Mail tab for you to press Send. The name box starts with the right character for your faction (mail and whispers do not cross factions). It is for helping improve Gear Advisor. `/tempus gearreport` shows the same notice. The auction value settings and Gear Advisor settings stay on the same page, below the button.
- **A Find button on the Buying section of the Gear Advisor detail pane.** It opens a search for the selected item in the auction house window (the same search the auction house's own search bar runs), so you see the real listings and buy with Blizzard's own Buy button. It sits on the **Buying** heading, with the listing's price, age and item level listed under it, and the same for the item you wear (its item level and what else would come off). It needs the auction house open, spends nothing and buys nothing.

## 2.18.0

### Changed
- **Gear Advisor window, redesigned and flat.** The gradients are gone from the list (the hover wash, the gain badge and the value meter are plain colours now) and the hover tooltip is gone: everything is in the window. The list has column headings (**Item, Score, Gain, Price**) that you can click to sort by: click once to sort by that column, click again to flip the direction, and the active heading shows `v` (high to low) or `^` (low to high). Name sorts A to Z without case, and **Rank upgrades by** gained **Most item levels** and **Name**. The list shows each listing's **Score** for your build next to its item levels gained and its price. The detail pane is now a clean set of rows: Score (and which build it was scored as), Item level, Price and age, what it Replaces (and what else comes off), Trust (the confidence and its reasons) and Why (each stat with the score it adds, and any stat that moved with no weight). The stat table gained a **Score** column, so you can see what each stat adds, and the vertical chart is gone. The detail pane is now one scrolling column, top to bottom: the tooltip of the item you **wear**, the tooltip of the item you would **buy**, then **the math**. Each tooltip is squeezed into a few lines (the name line and empty lines dropped, a line's right-hand text joined to it, plain "+12 Agility" lines on one line) in the game's own colours, so you get what the item and compare tooltips showed without a tooltip opening. Scroll the pane with the mouse wheel when it is longer than the window.
- **The Tempus scan button is a progress bar.** While the auction house scan runs, the button fills from the left with your accent colour as it goes. The percentage stays on top, and its colour reverses where the fill is under it (white on a dark accent, dark on a light one) so it reads on both sides.

## 2.17.0

### Added

### Changed
- **Gear Advisor scores split stats.** Crit, hit and haste weights now cover the melee, ranged and spell versions of the stat, mana regeneration covers both of its keys, and healing done and damage done are scored with their own weights, so a stat the game splits into variants is not left unscored.
- **Gear Advisor shows its detail on hover.** Hovering a listing now opens a tooltip beside the window with the item, the verdict tags, why it scored what it did, what else would come off and how far to trust it. The long "why" line in the side pane was wider than the pane and got cut off; the tooltip is not.

## 2.16.0

### Added
- **Gear Advisor ranks by your stats.** The list weighs how much the stats your class cares about improve against the price (item levels when the game gives no stats), drops gear with worse stats for your class, and has a **Rank upgrades by** setting: best value, biggest upgrade or cheapest. The window has a new gold look with value meters.

- **Gear Advisor scores gear for the build you play, for every class.** A Cat scores agility, attack power and weapon damage; a Bear scores stamina, armor and dodge; every class has its own builds (Arms, Fury, Protection, Holy, Shadow, Frost and so on, plus Forever's extra Shockadin, Battle Mage and Enhancement Tank). Choose the build under Convenience > Auction values > **Score gear as**. Druids can leave it on Automatic to follow their shapeshift form; for other classes Automatic is a guess, so pick yours. A ranged weapon's damage counts at the ranged weight. The detail pane says why an item scored what it did, for example "+12.4 as Cat (from your form): +12 Agility, -4 Stamina (estimate)". The weights are community estimates from GearQuest Forever, via Pawn Forever (MIT), and are labelled as estimates.

- **Gear Advisor leaves out listings you already beat.** If something in your bags that you can wear is as good as an auction listing for the same slot, the listing is hidden, and the footer says how many were left out. When the game gives stats for both, your build's score decides, so a higher item level with worse stats for you does not hide a better listing; otherwise item level decides. It never suggests buying what you already carry.

- **Gear Advisor verdict tags.** The detail pane marks the Biggest upgrade, the Best value, the Best you can afford (when it differs from the biggest) and a Small upgrade (the cheapest listing that is still a real gain). The footer also says how many listings were left out for worse stats for your build.

- **`/tempus gearplan [gold]`** lists the best set of gear to buy for that much gold (no amount means all the gold you carry), picked from your last auction scan. It looks for the best whole set, not just the best single item: two cheaper pieces can beat one dear one. The same plan is on Convenience > Auction values: a **Budget plan gold** slider (0 means all the gold you carry) and a **Show budget plan** button. It keeps to one item per slot (two for rings and trinkets), never mixes a two-hander with a second weapon or a shield, and never buys anything. Gains are added item by item, so items that share stats can overlap, and the second ring or trinket is a rough guess.

- **Gear Advisor can read your talents (switched on class by class).** When "Score gear as" is on Automatic, the build can come from the talents you have points in, after your shapeshift form and before a guess. It needs a list of which talents mark which build, and none is shipped yet: no talent names are guessed, so nothing changes until a class has been probed. Talents unlock at level 10, so below that the build comes from your form, your choice or a labelled guess.

- **Gear Advisor confidence and the old ranking.** The detail pane shows a confidence next to the price: **Medium** at best, because the stat weights are community estimates, and **Low** when the build is assumed, some stats changed but have no weight, or the price is stale. When the game gives no stats, or you pick the old method, it says **Item level only**. **Rank upgrades by** has a new **Item levels per gold (old method)** choice that brings back the original ranking, with no stat check, and says so instead of passing itself off as a stat score.

### Fixed
- **Gear Advisor and one-hand weapons.** A class that cannot dual wield (a Druid, say) is now compared with its main hand, not the empty off hand that made every one-hander look like a huge upgrade. Characters that dual wield still see the off hand.
- **Two-handers and shields.** A two-hand weapon now says when it also takes off your shield or off hand, and a shield or off-hand item says when it takes off your two-hander.
- **Unique-equipped gear** you already wear is no longer offered again.

### Changed
- **Cheapest upgrades is now Gear Advisor.** The window, the auction house button and the settings button carry the new name, and `/tempus gear` opens it. `/tempus upgrades` still works.

## 2.15.0

### Added
- **Target debuff timeline.** Your debuffs on the target fall down a timeline toward the moment they run out, with each icon starting at the top and landing as its own time ends (a 5 second debuff falls fast, a 30 second one slowly; a Columns setting spaces icons that start together, and one shared time scale is still available), the same glass background, fades, preview and resize grip as the cooldown timeline. Turn it on under Combat > Target debuffs (Target debuff timeline module); it can replace the target frame's own debuff icons. In combat the game hides debuff times, so Tempus learns each length when it can read it and times your casts after that. Pick your debuffs from a list of your own spells (the length is read from the spell's text) or type them (Moonfire 12), and casting one starts its timer.
- **Cooldown timeline.** Cooldowns > Style can now be a vertical timeline instead of a row of icons. Each spell on cooldown falls down a scale (5, 15, 30 seconds, 1 minute and on) toward a ready line, over a themed glass background with a rail, time labels and lines at each mark. The background and the icons fade out as they near the ready line, and you can set how much, the background opacity and style, the length, the far end of the scale, which side the labels sit on, and whether it falls down or rises up. The settings page has a live preview, and unlocking the UI gives the timeline a corner grip: drag it wider for bigger icons and taller for a longer scale. The row of icons is still the default.

### Changed
- **Settings.** Dropdown lists no longer scroll with the mouse wheel (long lists lay out in columns instead), sliders no longer change with the wheel so it scrolls the page, and the timeline preview stays at the top while the controls scroll. The timelines also have a None background that shows only the icons.

## 2.14.0

### Added
- **Resource ticker afford strip.** A strip under the tick bar with one segment per spell you press on a tick (Claw and Shred for a cat, Sinister Strike and Backstab for a rogue, or your own list on the Resource ticker page). Green means the game says you can cast it now, the same check your action bar icons use, so it works even though the client hides your energy number. Softer green means you have the energy but something else blocks it (Shred from the front, no target). Amber fades up as the next tick approaches when your energy is readable.
- **Timer dots** at the right end of the tick bar for your bleeds and buffs (Rake, Rip and Savage Roar for a cat; Slice and Dice and Rupture for a rogue). Each drains and shifts green to yellow to red as time runs out, and dims when it is not up. In combat the game hides auras from addons, so the dots then time themselves from your own casts. Seconds inside the dots can be turned off.
- **Move the strip and dots.** With the frames unlocked each has its own drag handle; a reset button on the Resource ticker page puts them back.
- **Positioning panel.** Themed buttons, a Lock frames button, and a Position box that shows the selected frame as `CORNER x y` to copy, or to type a position into and press Enter.
- `/tempus tickdebug` explains what the strip and dots are doing.

### Fixed
- The tick bar and strip kept working after shifting bear form then cat form.

## 2.13.0

### Added
- **Upgrades list detail pane.** Hovering a row fills a pane inside the window (no tooltip any more): item level against what you wear, price and age, every stat side by side (current against the one you would buy, with the change) and a vertical chart where gains rise above a centre line and losses hang below it in red. Stat names are written out in full. The list is narrower, the window taller.
- **Upgrades list follows the auction house filters.** The category you pick on the left (for example Two-Handed Swords), the rarity boxes and the level range apply to the list as well, and it refreshes when you change them. The footer says when they are active. A switch on General > Auction values turns this off.
- **Maximum price for the upgrades list**, a box in the window and a slider on General > Auction values.
- **Bank bag slots.** The bank window now has a row for your bank tabs and bags: hover to dim everything else, click to show only that tab, drag bags on and off. Tabs you have not bought show as locked, the next one can be bought (through the game's own confirmation), and a line shows how many tabs you own, the free slots and how many are left to buy. Tooltips give each tab's price: the next tab live, later ones as last seen. Turn it off with **Bank bag slots** in Bags > Window.
- **Stat tooltips** (Convenience > Stat tooltips): item tooltips explain what the stats do for your character, such as attack power, crit chance, health, mana and armor, using the game's own conversion rules. Unequipped items can show the change against what they would replace.
- **Trades filter** in the bags: trade goods and recipes together.
- **Combo points** are now a little taller with each point and shade from red through yellow to green.

### Fixed
- A weapon enchant or poison on a weapon could throw "attempt to call a nil value" in Buffs on clients without the old `GetItemInfo` function.

## 2.12.0

### Added
- **Cheapest gear upgrades** from your auction scan. The **Upgrades** button in the top-left corner of the auction house window, `/tempus upgrades` and **Open upgrades list** on General > Auction values open a window that lists gear better than what you wear, that your class and level can equip. It is grouped by slot (head, back, waist and so on, the best eight per slot), ranked by item levels gained per gold, and shows each item's `+ilvl` and the stats that go up compared with your worn item. It works anywhere, not only at the auction house, because scanned prices are saved. Drag it to move it; item tooltips open beside it, not over the list. Settings: a minimum item level gain and an option to show only what you can afford.

### Changed
- **Tempus now scans the auction house itself.** Auction values no longer reads Auctionator. The **Tempus scan** button (top-left corner of the auction house window), **Scan auction house** on the settings page, or the new optional automatic scan read every listing in one request and keep the lowest buyout per item. Prices are saved per realm for all your characters and dropped after 30 days. The game allows about one full scan every 15 minutes. **Scan bag items** is gone, since it only drove Auctionator's searches. Prices from Auctionator are not imported, so scan once to fill the data.

### Fixed
- "Tempus: loaded. Type /tempus to configure." could show twice at login. Saved chat history replayed last session's copy next to the new one. The line is no longer saved, and copies already saved are skipped.

## 2.11.6

### Fixed
- The flight path map (opened from a flight master) showed solid black under the Tempus skin. It no longer gets stripped like other Blizzard windows, so the route map stays visible.

## 2.11.5

### Added
- **Plugins** section under General > Modules lists optional addons (currently SpellPower) that add their own pages to this settings window. Switch one off to hide its pages from the sidebar and search right away, no reload needed. Plugins are on by default, so nothing disappears after upgrading.

### Changed
- **One chat log window**: reviewing and copying chat was split between a copy window and a separate select mode, each with its own icon by the tabs, its own setting and its own slash command. There is now one window that does both. Open it with the copy icon at the end of the tab row, by Alt+clicking a chat window, or with `/tempus copychat` (`/tempus selectchat` still works). Drag or Shift+arrows to select, Ctrl+A picks the lot, Ctrl+C copies, Esc closes. Colours start off, so what you paste outside the game is plain text; the **Colours** button shows the lines the way chat draws them. Lines that arrive while the window is open are counted and added by **Update**, so they cannot move the text under your selection. Typing in the window is put back, and the corner can be dragged to resize it. Chat settings now hold one checkbox, **Chat log button next to the tabs**, instead of two.

### Fixed
- Center the Need/Greed loot-roll stack above the hotbars and style its panels, fonts and countdown bars with the Tempus Windows skin. Native voting buttons and item tooltips are preserved.
- The first-run setup window's welcome text could spill down over the Back/Next/Skip buttons. It no longer draws on top of them.
- Using an item from the bag window (a potion, say) while in combat could fail and show WoW's "action blocked because of an AddOn" message. The bag window no longer redraws itself mid-combat, so item use works normally there.

## 2.11.4

### Changed
- Settings pages use clearer labels and help text, and errors explain what to fix.
- Style Studio is now the single appearance page. Its live sample scene and controls make it easier to see how themes, fonts, bars, colours and icons will look together.

## 2.11.3

### Changed
- New Tempus icon: a neon hourglass. The addon list, installer and Automation bar use the square version; the minimap button (docked or not) uses a round version with its neon ring.

## 2.11.2

### Changed
- The settings window header has a new animated hourglass logo: the sand runs down, then the glass flips over, in 30 frames on a loop of about five seconds. It only animates while settings are open, and it stays still when the Animations setting is off. The minimap button keeps the clock icon.
- New settings window header: a silver TEMPUS UI wordmark, a diagonal band holding your profile and version, glowing edge lines, and outlined Preview and Unlock buttons. It follows your Appearance colours: the band and Unlock take the accent, the slash, base line and Preview take the second colour.

### Fixed
- Removed work-in-progress design files that were accidentally packaged in 2.11.1.

## 2.11.1

### Fixed
- Bags: the bank window could open with **0 / 0** slots on WoW Forever. Tempus hid Blizzard's bank frame completely, and the game only fills in the bank (its 48-slot main bank and bank bags) while that frame is on screen. Blizzard's bank now stays open but invisible behind the Tempus window, so the bank fills in every time; **Manage** still shows it.
- Bags: the bank's **Manage** button moved up into the window header next to Tag, instead of floating on the Personal row.

## 2.11.0

### New
- **Chat select mode**: Alt+click a chat window, or click the new I-beam button by the chat tabs, and the window turns into text you can select like a text editor: drag with the mouse, Shift+arrows, Ctrl+A, then Ctrl+C. Colours stay. Esc, Enter or switching tabs puts normal chat back, where links are clickable again. Lines that arrive while you are selecting are counted instead of jumping the text; click **update** to add them. Also `/tempus selectchat` (Chat > Select mode for chat history).
- **New chat look** (Skins > Chat frames): messages and the edit box share one panel. The active tab is bright with an accent underline and the others are dimmed; tabs light up on hover and show an unread count, which pulses pink for whispers. Chat uses your Tempus font with a little more line spacing, a **Back to newest** button appears when you scroll up (instead of the arrow column), and the edit box edge takes the colour of the channel you are typing in. Each part can be turned off; they apply after a reload.
- **Whisper alert** (Chat > Whisper alert): when someone whispers you, a pink banner shows who it is and the start of the message, a sound plays (pick it, or turn it off; it plays even with game sounds muted), and WoW's taskbar icon flashes when the game is in the background. Options for combat and Battle.net whispers, a Test button, and the banner can be moved with the UI unlocked. Press R to reply.
- **Cleaner chat text** (Chat > Text): short channel names (`[2. Trade - City]` becomes `[T]`), class-coloured player names, and grey timestamps.
- **Arrow keys move the cursor** in the chat box without holding Alt: Left, Right, Home and End move, Shift selects, Up and Down walk your sent messages. SpellPower's spell checking and shortcuts keep working (Chat > Typing).
- **Edit box position**: a slider moves the chat edit box left or right (Skins > Chat frames > Edit box left / right).

### Fixed
- The chat copy window came up empty when the window held Battle.net whispers. Friends' names now show as their BattleTag name.
- Changing the chat font size from a chat tab's menu works while the Tempus chat font is on.

## 2.10.0

### New
- **Style Studio** (General > Style Studio): sample player and target frames, enemy nameplates, buffs, debuffs, action buttons and cast bars in one live scene. Change the theme, bar texture, font, outline, accent colour or icon crop and watch every sample update at once; pause the scene to compare details. Changes save immediately, and the scene uses simulated data without turning on any module's test mode.
- **Auction values** (General > Auction values): with Auctionator enabled, item tooltips show its last scanned price and how old the data is, and Tempus bags show stack estimates. At the auction house, **Scan bag items** searches your carried items through Auctionator (it never buys or posts). Unknown prices stay unknown and old prices are marked stale.

### Fixed
- Bags: the bank window showed no slots on clients that use character bank tabs. It now reads your purchased bank tabs as well as the older bank and bank bags, so the bank (and the Alts viewer's saved bank) fills in again.


## 2.9.0

### New
- **Resource ticker**: a thin bar under the swing timer that fills toward your next energy or mana tick (they come every 2 seconds), so you can wait for the tick before an expensive move or a cast. After you spend mana it turns violet and counts down the five-second rule first. It learns the tick timing from ticks it sees, ignoring refunds and potions. Preview, size and when to show it are on General > Resource ticker.
- **Shopping list**: a small panel of items you are collecting with a target amount ("Linen Cloth 20"), showing what this character has in bags and bank plus what your alts hold. Shift-click an item into its box (or type a name) and press Enter; mouse wheel changes the amount, right-click removes. Item tooltips show your progress, and finishing an item says so. Also `/tempus shop <item> <amount>`, `/tempus shop remove <item>`, `/tempus shop clear` (Bags > Shopping list).
- **Danger alert**: a warning at the top of the screen when a risky mob's nameplate appears (elite, rare, ?? level or several levels above you) or a hostile PvP player, and when more mobs are on you than you meant to pull. No warnings while you are on a flight path. Each mob warns once, then stays quiet for a while; sound, level gap and pull size are adjustable (General > Danger alert).
- **Live bar demos in settings**: every animated bar now plays on its own page. Nameplates and Party & Raid samples take hits (the red "recent damage" chunk drains away) and nameplates cast, with every other cast interrupted. Unit Frames > General has a live player frame with health, power, the low-health glow and a cast bar. The Swing timer page has live bars under its diagram, and the Resource ticker page has energy and mana bars. They follow your current settings and only run while the page is open.

- **Skip empty loot**: looting a corpse with nothing on it no longer opens an empty loot window (General > Automation).
- **Grey out on cooldown** for action bar buttons: a button's icon turns grey while its spell or item is on cooldown, on top of Blizzard's dark sweep (the global cooldown doesn't count). On by default; Action Bars > General.

### Changed
- Swing timer and resource ticker text is now always white with a black outline, so it stays readable over both the filled and the empty part of the bar (it used to turn black on light bars and vanish over the dark empty part).

### Fixed
- Cooldowns: icons stayed in colour during a cooldown in combat, because the game hides cooldown times from addons there. They now grey out in combat too.


## 2.8.0

### New
- **Next-swing cue**: each swing bar gets a tick near its end, and the bar turns soft teal for the last moments before the swing lands, so you can time on-next-swing abilities (Heroic Strike, Maul). The window is a lead time you choose plus, optionally, your latency; an optional sound plays when it starts (Swing timer settings).
- **Fight summary**: when combat ends, a line under the swing timer shows how much of the fight you spent swinging, out of range or idle (`/tempus swing` repeats it; Swing timer settings turn it off).
- Escape locks the UI again after unlocking it, and the Profiles page can save your current settings under a new name.
- Swing timer: the spark swells and the bar flashes when a swing is ready (optional).
- `/tempus probe swing` records swing and range events for comparison with Blizzard's swing timer.
- **Discoverable SpellPower integration**: when the optional addon is missing or disabled, keep its sidebar entry visible in grey. Hover for a description of its chat spelling/grammar help and its CurseForge link; right-click for a copyable URL. The missing entry is searchable without opening settings. Installed and older standalone integrations keep their existing behavior.
- **Automatic layouts**: opt in under General > Automatic layouts and assign position presets to Solo, Party and Raid. Switching waits for combat to end, locked frames, and editing/previews to finish, then uses the latest group/profile. Manual position changes and Undo/Redo take precedence for the current group type; Pause keeps manual control across group changes. Rules persist per profile; renamed presets keep their assignments. Each automatic switch is one undo action.
- **Settings search**: type in the sidebar to find page names, control labels and help text across eligible settings pages. Click a match to open the page, scroll to its control and highlight it. Enter opens the first match; Escape or x clears the query. Search uses literal, case-insensitive word matching and never activates controls. Full indexing waits until out of combat.
- **Group frame editing**: Shift-click frames or toggle them in the positioning panel's selector to move them together. Align edges/centers, distribute equal visible gaps across three or more frames, or center a group on screen. Group dragging snaps its outer bounds; Alt bypasses snapping and arrows remain unsnapped. Mixed-scale frames preserve spacing, screen edges clamp the whole group, and each group change is one Undo/Redo step. Group editing is blocked during combat, resizing and pending drag saves. Selection is temporary and clears on lock/profile change/reload.
- **Position Undo/Redo** in the unlocked positioning panel and Layout presets page: reverse drags, arrow nudges, applied presets and default-position restores. Each completed edit is one step, with up to 50 steps per profile until reload/logout. A new edit clears redo; no-ops preserve it. Combat and active dragging/resizing disable history controls. Sizes, colors and saved preset definitions stay unchanged.
- **Layout presets** under General: save position-only layouts in the current profile, duplicate and rename them, preview ghost frames before applying, cancel safely, and preview/restore module default positions without resetting other settings. Combat and active dragging block layout switching. Names never silently overwrite existing presets.
- **Frame snapping and alignment guides**: drag near frame or screen edges and centers to snap within 8 UI units; hold Alt to move freely. Arrow nudges remain unsnapped.
- Complete positioning, preset, storage and testing documentation in `docs/layouts.md`.
- **Swing timer diagram**: the Swing timer settings page shows a labelled drawing of the bar, explaining the spark, cue tick, time left and the out-of-range look.
- **Empty a bag**: right-click a bag on the bag bar to move everything in it into your other bags (quivers and other special bags only get items they hold), then take the empty bag off into a free slot.
- **Drag bags on and off the bag bar**: drag a bag from the bar to an inventory slot to take it off, or drop a bag on a bar slot to equip or swap it. Hovering a bag shows its slot count, used and free.
- **Quest progress on nameplates**: quest mobs show how many you still need ("4/10") beside the quest marker, read from the tooltip or your quest log (Nameplates > General).
- **Second colour**: an optional second colour for the settings window, used for the selected-page marker, ticked checkboxes, slider fills and the lines beside section titles (Appearance).

### Changed
- **Preview-first Escape**: while Tempus settings is open, Escape ends layout ghosts, test auras, group samples, Combat Pulse test mode and unlocked editing without closing settings. Press Escape again to close Tempus. Holding the key does not skip this step, and focused search gives active previews priority. The close button still closes immediately.
- Bags grid view always shows your real bag slots, so dragging one item onto another visibly swaps them. Display sorting now applies to Sections view only.
- Swing bar text switches between black and white to stay readable on any bar colour; the cue tick is warm white.

## 2.7.2

### New
- Shared positioning panel: select an unlocked frame from the list and use four arrows to nudge it by 1 UI unit, or Shift-click for 10. Protected frames cannot be nudged during combat.

### Changed
- Larger labeled drag handles make small frames easier to grab. The selected frame is highlighted; Escape locks the layout and hides positioning controls.

## 2.7.1

### Changed
- The beta bug-report banner at the top of the settings window is gone.

## 2.7.0

### New
- **Chat module**: extras on top of Blizzard's chat windows, on their own Chat settings page. Web addresses become clickable links that open a box to copy from; a copy icon at the right end of the tab row (or `/tempus copychat`) opens the selected window's text for copying; recent lines are saved and shown again after a reload or relog; timestamps can be set to 24-hour, 12-hour or off; and tabs and buttons can hide until the mouse is over the window. Lines the game hides during boss fights and Mythic+ runs are passed through untouched, because addons cannot read, search or save them. If Prat is loaded, switch off its matching modules so lines are not linked or stamped twice.
- **Damage meter skin**: Blizzard's built-in damage meter gets a Tempus panel, a flat title bar with recoloured buttons and dropdowns, flat bars with the class colours kept, and Tempus fonts and scrollbars (Skins > Damage meter, with an opacity slider). Applies after a reload.
- **Gathering node icons**: ore and herb spots on the minimap get a small icon of what they are (Minimap > Gathering nodes). The game does not tell addons what its own tracking blips are, so Tempus learns a node when you mine or pick it (the icon is the first item looted). A node you gathered recently is shown dim until it has probably respawned (the game cannot say whether a node is up). The list starts empty and fills as you gather.
- **Tempus theme**: a new look and the default for new profiles. Panels get an edge and a soft glow in your accent colour, a faint light along the top, and Tempus's own bar texture and the Inter font. Pick it under Appearance > Theme; the bar texture and font are separate choices there too.
- **Combat colour**: the accent switches to its own colour while you are in combat, so the whole interface shows when a fight starts (Appearance, on by default). There is also a new **Class colour** accent.
- **Recent damage**: on unit frames, nameplates and party and raid frames, a hit shows as a red chunk that drains away behind the health bar ("Show recent damage" on each page).
- **Animations**: the settings window, bags and the target frame fade in; your player frame glows and pulses red below a health threshold (Unit frames > General); cooldown icons flash when they are ready again; and dispellable debuffs make a group frame's tint breathe. Appearance > Animations turns them all off.
- **Focus frame**: a Tempus unit frame for your focus, with its own cast bar (Unit frames > Focus). Shown on clients that have a focus.
- **Interrupt-aware cast bars**: target and focus cast bars turn amber while your interrupt (Kick, Pummel, Shield Bash, Counterspell, Earth Shock, Spell Lock) is cooling down, and a mark at the bar's end shows you can interrupt now. Uninterruptible casts get a grey shield and edge, and an interrupted cast flashes.
- **Automation module** (General > Automation): accepts quests and hands in finished ones (it never chooses between rewards or pays gold, and Shift skips it), hides repeated red errors such as "Ability is not ready yet", loots everything at once when auto-loot is on, and an optional AFK screen fades the interface and turns the camera while you are away.
- **Tidier minimap buttons**: the tray and hide-until-mouseover now also catch addon buttons that do not use LibDBIcon (Healium, TalentsForeverBook, the ForeverUtilities class helpers and others), and addon buttons lose Blizzard's round gold ring for a flat square Tempus edge (Minimap > Square addon buttons). Two new Addon buttons choices, **Row under the map** and **Column on the left**, line every addon button up 1px apart along the map, always visible.
- **Minimap footer**: the clock and coordinates move into a slim bar under the map, and addon buttons line up in a row beneath it (or a column on the map's left), 1px apart; click the footer to fold the row away. Blizzard's zone text (where Questie writes its own coordinates) no longer shows next to Tempus's.
- `/tempus probe chat` records whether chat arrives as secret values on your client, in the open world, in groups and in instances.

### Changed
- **The beta is ending**: a banner at the top of the settings window asks you to report bugs, with the issues address ready to copy.
- "What's new" is pinned at the top of the settings sidebar, and every sidebar section starts closed when you open the settings.
- New profiles use your class colour as the accent.
- The new Chat, Gathering nodes and Automation modules start switched on in existing profiles too; turn any of them off under General > Modules.

## 2.6.0

### New
- **Native Bags module**: combined carried bags and personal/reagent bank windows with instant multi-word search, native item interactions and sorting, plus grid and automatic category views. Filter chips (gear, consumables, quest, junk), a bag bar that highlights or isolates one bag, item level and bind-on-equip tags, upgrade arrows, cooldowns, durability tint, and a footer with slots, currencies and gold. Category sections fold when you click their headers, items sort by quality and item level, and Tag lets you build your own categories. New installs enable it; upgraded profiles keep it off until enabled. When another bag addon is active, Tempus asks which one should own the bags for that character.
- **Other characters in Bags**: Tempus saves what each character carries and keeps in the bank and reagent bank. Alts in the bag header opens a menu of every saved character and storage, shown in the same window (read-only, with search, filters, grid and category views). Your own bank is listed there too, so you can browse it away from the banker. Item tooltips gain a line per character, such as `Bags 4  Bank 12`. The bank saves while it is open; characters appear after you log into them once. Turn it off, or forget the other characters, on the Bags page.
- **Mouseover keybinds for healers**: hover a party or raid frame and press a key to cast on that player, in combat too. Up to 8 per class, with Shift, Ctrl or Alt (Party & raid frames > Click-casting).
- **Resize group frames by dragging**: unlock the UI and drag the grip in the corner of the party or raid box; the frame width and height follow the settings sliders.
- **Group frame size presets**: Compact, Standard and Large set frame sizes, spacing, text and aura sizes for party and raid in one click (Party & raid frames > General).
- **Minimap button tray**: "Addon buttons" on the Minimap page can now collect every addon minimap button into a tray. Right-click the Tempus button, now a square in the map's lower right corner, to open the grid of buttons; left-click still opens settings. The tray closes when you move away. Around the edge and Hide until mouseover still work as before.
- **Hide names on group frames**: "Show player names" on the Party and Raid pages turns names off for a compact grid of bars and health text.
- **Party frames by role**: the party can list tank, healer, then damage (Party > Arrange by); party order is still available.
- **Combat Pulse bar scale**: choose Auto or a Fixed maximum DPS for the end of the bar (General > Combat Pulse). In combat the game hides DPS, so Auto can only size the bar from earlier readable fights and early-fight bursts can fill it; a fixed maximum avoids the guesswork.

### Changed
- New profiles show health percent on group frames by default.
- Changing the accent colour recolours the settings window, move boxes and bags straight away; some Blizzard skins still need a reload.
- The bag bar and micro menu lose Blizzard's bronze frame, and their buttons are one size.
- Dropdown menus widen to fit their longest label, open toward the side of the screen with room, and scroll when the list is long.

### Fixed
- Vendor: the "sold grey items for" total was always 0 on clients without the old `GetItemInfo`. It now reads prices from `C_Item.GetItemInfo` and falls back to the gold you actually received.
- Bags: moving a window by its body now saves its position, and stacks of 1000 or more show as `1k`.

## 2.5.0

### New
- **Combat Pulse**: one compact combat strip. It combines a layered DPS bar from Blizzard's damage meter (purple to your live DPS, gold to your peak, red to the group's top), a thin swing line, and small cues for an interruptible target cast, a buff you can purge, threat trouble and the execute range. Choose Minimal (urgent cues only), Standard or Full; every signal can be switched off, and threat and execute follow your Nameplates settings. Settings, a test mode and reset position are under General > Combat Pulse. Unlock the UI to move it.

## 2.4.1

### Changed
- Releases are now published on CurseForge. No other changes from 2.4.0.

## 2.4.0

### New
- **Swing timer module**: bars for your main hand, off hand and ranged weapon that refill on every auto attack and turn red while your target is out of range, using WoW Forever's new range check. Unlock the UI to move it; settings are under General > Swing timer.
- **Quest tracker skin**: quest titles and objectives use the Tempus font and outline, and quest item buttons get square Tempus icons.

### Changed
- The quest tracker's zone folding and search box are gone. They rearranged Blizzard's tracker, and that caused "Auras cannot be accessed when secret while tainted by 'Tempus'" errors. Quest log search is unchanged.

### Fixed
- No more Lua error from the quest tracker when you level up in combat.

## 2.3.1

### Fixed
- The Modules step of the first-run setup lays its checkboxes out in two columns, so the list no longer runs off the bottom of the window.

## 2.3.0

### New
- **Share profiles**: Export turns the active profile into a text string; Import creates a new profile from one (General > Profiles). Damaged or edited strings are refused, and nothing in them is ever run.
- **Cooldowns module**: a movable row of icons with cooldown swipes for spells you list and your trinkets. "Add my interrupt" adds your class's interrupt.
- **Vendor module**: sells grey items and repairs gear when you open a merchant (optionally from guild funds), with a short chat summary.
- **Dispellable buff alert** on nameplates: a purple edge on enemies carrying a buff you can dispel or steal. It works in combat.

## 2.2.1

### Fixed
- The five combo point boxes above the player frame now show only for rogues and druids in cat form, not for every class.

## 2.2.0

### New
- **Your interrupt on nameplates**: your own interrupt, with its cooldown swipe, shows beside casts you can stop (Nameplates > Casts & Auras). Hidden for classes without one.
- **Who interrupted**: a stopped cast reads "Interrupted: Name" when the game reports who did it.

## 2.1.3

### New
- **SpellPower settings in the Tempus window**: with SpellPower 0.3.0 or newer installed, its pages are listed in the sidebar and shown in the Tempus window, in the same look.

## 2.1.2

### New
- **SpellPower** gets a section in the settings sidebar (when the addon is installed) with a button that opens its settings.

### Fixed
- The quest tracker no longer stops refreshing if a layout pass hits an error.

## 2.1.1

### Fixed
- **Taint error on level-up**: hiding Blizzard's buff and debuff frames no longer reparents them, which caused "Auras cannot be accessed when secret while tainted" when Edit Mode refreshed.

## 2.1.0

### New
- **Themes apply everywhere**: Modern, Gloss, Classic and Flat now restyle every Tempus panel and status bar (unit, party and raid frames, nameplates, action bars, minimap, info bar, skinned windows) live, not just buffs. Class, dispel and target highlight edges stay visible in every theme.
- **What's new page** in the settings window (General), showing this changelog.
- **Quest log search**: a search box over the quest list that tolerates typos and matches zone names, a Zones button to hide whole zones, and Reset.
- **Quest tracker zones and search**: tracked quests are grouped under zone headers that fold (remembered per character), plus a fuzzy search box at the top of the tracker.
- **Stock skin** (Skins page): Blizzard's own look for windows, tooltips, chat and the tracker, with all Tempus features kept.
- **Nameplates**
  - A replacement for Blizzard's plates: threat colours by role, execute-range tint and a target glow.
  - Cast bars that show when a cast can be interrupted, and alerts for spells on your watch list.
  - Your debuffs, purgeable buffs and crowd control.
- **Con on nameplates**: a con-coloured strip, relative level, elite/rare/boss pips or an optional 1-5 danger rating, and grey mobs shrunk and faded.
- **Party & Raid frames**
  - Secure group headers, range fading, incoming heals and absorbs.
  - Dispellable debuffs with a coloured tint, your HoTs with timers, and role, leader, ready-check and aggro indicators.
- **Click-casting** on party and raid frames, with starting bindings for Druid, Priest, Shaman and Paladin, and a preview that explains each click.
- **Previews**: sample nameplates and group frames on their settings pages, plus on-screen sample party/raid frames for arranging them solo.
- **Accent colour**: six to choose from (Appearance).
- The installer presets now cover nameplates and group frames.

### Fixed
- The panel behind the quest tracker now stays the height of its content when sections change, zones fold or the tracker collapses.
- Target frame auras duplicated on every retarget.
- Spellbook category tabs lost their icons.
- Quest and book text is dark brown on parchment instead of light grey.
- The unit frames' "by health" colour never reached green.
- Settings pages could stop scrolling partway down.

### Changed
- New Tempus logo (a clock whose hands form a T) in the AddOns list, settings, installer and minimap button, replacing the pocket-watch icon.
- Developer probing is off by default (`/tempus probe` to turn it on, `/tempus probe off` to clear it).
- Tempus UI is now published under an All Rights Reserved license (see LICENSE): free to download and play with; redistribution or reuse needs permission.
