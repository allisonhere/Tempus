-- Generated from CHANGELOG.md by tools/gen_changelog.py. Do not edit by hand.
local _, T = ...
T.changelog = {
    { version = "3.0.0", sections = {
        { title = "Added", items = {
            { 0, "|cffffffffYour character with your next upgrades.|r |cff9fd6ff/tempus gear|r opens your character with its gear slots around it, laid out like the game's character window. The five slots most worth upgrading are numbered. Hover a slot to see your stats now, after the swap and the difference. Click it to list everything that would improve it, cheaper items included, and hover an item to see it on your character." },
            { 0, "|cffffffffMissing flight connections.|r At a flight master, red lines and markers show which stops you still need to learn to reach a destination you cannot fly to. Hover over the destination to see their names. Turn it off under Map & Minimap > Flight timer." },
            { 0, "|cffffffffCity Navigator.|r In a capital city, type |cff9fd6ff/tcity|r and click where you want to go: bank, auction house, trainers and more, with a search box. A glowing trail on the ground ahead leads you there through the streets, bridges and ramps, and both maps show the way. |cff9fd6ff/tcity bank|r goes straight there. The trail hides in combat and can be turned off under City Navigator." },
            { 0, "|cffffffffHunter Aspects.|r Hunters get an Aspects button next to Traps and Tracking. Click it for a row of the Aspects you know, in combat too. A line marks the active one when the game reports it. Adjust it under Class > Hunter bars, and unlock the UI to move it." },
        } },
        { title = "Changed", items = {
            { 0, "|cffffffffGear Advisor is now Suit Yourself, an addon of its own.|r Gear upgrades, auction prices, gear scores and stat tooltips moved into it, so people can use them without Tempus. With both installed your character, the list of upgrades and the settings are pages of this window under Suit Yourself, and |cff9fd6ff/suit|r opens the same view in a window of its own, handy beside the auction house. Your scanned prices, settings and each character's build are copied over the first time you log in. If Suit Yourself is missing, Tempus says so and runs without those features." },
            { 0, "|cffffffffA tidier settings menu.|r A new Map & Minimap section holds the minimap, City Navigator, waypoints, flight timer and gathering nodes. The info bar, XP and reputation bars, chat and skins are together under Interface, the vendor and shopping list are with the bags, Automation is under General, and the Hunter bars are under Class. Companion addons sit together at the bottom." },
        } },
        { title = "Fixed", items = {
            { 0, "|cffffffffAttack power in Stat tooltips.|r Attack power the game lists among an item's stats now counts in the Attack power line." },
            { 0, "|cffffffffClosing your bags in Tag mode|r now turns Tag mode off, so your next clicks on items work as usual." },
        } },
    } },
    { version = "2.29.0", sections = {
        { title = "Changed", items = {
            { 0, "|cffffffffGear Advisor opens in front.|r It used to open under the auction house, and over everything else it stayed on top. It now always opens in front, and goes behind another window when you click or open that window. Click Gear Advisor to bring it forward again. The auction house's buy confirmation is never covered." },
            { 0, "|cffffffffGear Advisor window.|r The window opens on the best upgrade in the list instead of an empty pane. The details lead with how much better the item is and what it costs, then the stats that change, and the button (Find at the auction house, Equip or Show recipes) stays in view while you scroll. The title row shows which build the scores are for, thin bars show when a list scrolls, and an empty list says why in the middle of the window." },
        } },
        { title = "Fixed", items = {
            { 0, "|cffffffffClicking the auction house where it overlaps Gear Advisor|r no longer brings Gear Advisor forward." },
        } },
    } },
    { version = "2.28.0", sections = {
        { title = "Added", items = {
            { 0, "|cffffffffSettings themes.|r Choose Royal or Classic under General > Style Studio, then reload the UI. The choice applies to all characters. Royal adds gold trim, violet panels and an illustrated Swing Timer page. Classic restores the original window and animated hourglass." },
            { 0, "|cffffffffAggro meter.|r Enable it on any Class page to see your threat and your pet’s against the selected enemy. The bars turn amber at 65% and red at 90%. Unlock the UI to move the meter. Its position is restored on login and reload." },
            { 0, "|cffffffffClass supplies.|r Druids, Paladins, Priests, Rogues, Shamans and Warriors can choose a supply to count on the Info Bar and set when the count turns amber. These counters start off." },
            { 0, "|cffffffffClass settings.|r Hunters can show ammo on the Info Bar and add a happiness icon to the pet frame. Warlocks get a Soul Shard count and a missing Healthstone reminder. Mages can track teleport and portal runes." },
            { 0, "|cffffffffPet happiness icon.|r Hunters see a small happy, content or unhappy icon while a pet is out. Hover it for the pet's damage bonus. Unlock Tempus to drag it anywhere; |cffffffffAction Bars > General > Show pet happiness|r turns it off." },
            { 0, "|cffffffffUpgrades for your other characters.|r Tempus now saves what each character wears (and its level and build) when you play it. When an item tooltip or a bag shows something you could hand on that would improve another character on this realm and faction, it says so, for example |cff9fd6ffBetter for Sultry (Hunter 34) +6.2%|r, and the bags mark it with a blue arrow. It works for gear you cannot use yourself, which is the point: it saves gear an alt could wear from being vendored. Soulbound items and items that bind when picked up are left out. A new alt shows up after you have logged in on it once. |cff9fd6ff/tempus judge alts|r lists the saved characters, |cff9fd6ff/tempus judge <item>|r names the alts it would help, and Convenience > Gear scores has a switch." },
            { 0, "|cffffffffHunter bars.|r Hunters get two small buttons, one for traps and one for tracking. Click one to open a row of the spells you know, click a spell to use it, and the row closes again. They work in combat. The trap row shows each trap's cooldown and marks the one you set last. The tracking row marks the tracking you have on, if the game reports it, and can include Find Herbs, Minerals, Fish and Treasure. Under Combat > Hunter you choose which way each row opens, the button size and spacing, and whether it closes after use. Unlock the UI to move them." },
            { 0, "|cffffffffHunter reminders.|r A toast when your arrows or shot drop under a number you pick (200 by default), and once more only after you restock. An optional toast when your pet is missing, off by default." },
        } },
        { title = "Changed", items = {
            { 0, "|cffffffffGear Advisor.|r Click an item to keep its details visible. Click the Gear Advisor window to bring it forward, or the auction house to put it back underneath." },
        } },
        { title = "Fixed", items = {
            { 0, "|cffffffffObject nameplates.|r Fishing bobbers and other world objects show just their names." },
        } },
    } },
    { version = "2.27.3", sections = {
        { title = "Fixed", items = {
            { 0, "|cffffffffBank tabs.|r After you buy a tab in Blizzard’s bank window, Tempus shows all your bank tabs again as soon as the new slots are ready. This also works when the slots arrive late." },
        } },
    } },
    { version = "2.27.2", sections = {
        { title = "Changed", items = {
            { 0, "|cffffffffGear Report is copy and paste.|r |cffffffffShare my gear data|r used to whisper the report to a character that had to be online at the same moment, so most reports never arrived. It now opens the report as text, with a link beside it: copy the report, open the link, and paste it into a new issue on the Tempus GitHub page. Nothing is sent from the game, the report holds no character, realm or account name, and a report an older version left waiting to be whispered is dropped." },
        } },
        { title = "Fixed", items = {
            { 0, "|cffffffffBuying a bank tab from the Tempus bank.|r Clicking the + on a locked tab ended in \"Tempus has been blocked from an action only available to the Blizzard UI\", because the game does not let an addon confirm a purchase. The + now opens the game's own bank, where you buy the tab with its own button." },
            { 0, "|cffffffffWorld map note no longer covers coordinates.|r The \"Ctrl+click the map to set a Tempus waypoint\" note sat on the map's bottom edge, on top of the coordinates other map addons show there. It now sits higher, goes away a few seconds after the map opens, and stops appearing once you have set a waypoint that way." },
        } },
    } },
    { version = "2.27.1", sections = {
        { title = "Changed", items = {
            { 0, "|cffffffffEmpty quiver and ammo pouch slots sit with the ammo.|r In Grid view, with empty slots shown, the free slots of a quiver or ammo pouch now sit in the bottom block right after your arrows and shot instead of in the middle of the bags." },
        } },
        { title = "Fixed", items = {
            { 0, "|cffffffffProfession guide shows the step you are on.|r A guide step that starts in one rank and ends in the next (Herbalism 70 to 115 and others) vanished from the Guide tab once the first rank was finished, leaving no \"you are here\" step. It now stays until you are past it." },
            { 0, "|cffffffffFirst Aid, Cooking and Fishing ranks.|r Expert comes from a book and Artisan from a quest at 225 skill, not from a trainer at 200. The Plan and Guide tabs, the profession chips and the chat reminder now say so, and no longer send you to a trainer at 200." },
            { 0, "|cffffffffProfession plan level.|r The level picked under \"Plan to\" no longer carries over to another profession, and |cffffffffCopy as text|r copies the plan the window shows instead of \"Nothing to do\" when your skill has passed the saved level." },
            { 0, "|cffffffffOpening a profession from Tempus.|r A profession the game cannot open a window for now says so instead of doing nothing, and looking at another player's linked profession no longer prints the \"could not read this profession\" message." },
            { 0, "|cffffffffGuide corrections.|r First Aid lists Linen and Wool Cloth once with the totals. Kali Healtouch and Thrawn Boltar are marked Alliance, so Horde characters are no longer sent to them. The Engineering PvP alternative names the extra powder and cloth it needs." },
            { 0, "|cffffffffGear Advisor keeps the best upgrades when you flip a column.|r Clicking Score, Gain or Price twice used to list the worst eight items per slot. It now lists the same best eight, in reverse order." },
            { 0, "|cffffffffBudget plan (|cff9fd6ff/tempus gearplan|r).|r The plan looks at every upgrade in your last scan instead of only what the window's sort and the auction house filters let through. It no longer suggests more hand items than you can hold, and items the game cannot load stop counting as \"still loading\"." },
            { 0, "|cffffffffA second copy of gear you wear.|r A spare ring, trinket or one-hand weapon identical to one you wear was labeled \"Equipped\" and never offered. It is now scored for the other slot, in tooltips, bags, quest rewards and the Equip button." },
            { 0, "|cffffffffEquipping with a two-hander worn.|r The Equip button now puts on a shield or off-hand item from your bags, and \"equip upgrades\" equips a one-hander with the shield instead of the shield alone." },
            { 0, "|cffffffffGear scores right after login.|r A percent worked out while your worn gear was still loading could be far too high and stayed wrong until you changed gear. It now corrects itself. After a level up, scores use the new level at once." },
            { 0, "|cffffffffGear Advisor list.|r Off-hand weapons are no longer offered to characters who cannot dual wield, shaman tanks are no longer told to drop their shield for a two-hander, gear that needs a profession skill appears as soon as you reach it, and the max price and \"only what I can afford\" settings now apply to craftable gear." },
            { 0, "|cffffffffGear Advisor details.|r A craft with an unknown material cost no longer gets \"Best you can afford\" or \"Small upgrade\", a price exactly as old as your stale setting is treated as old everywhere, the window asks again by itself when the game does not answer an item request, and the \"Rank upgrades by\" setting no longer shows text like |cff9fd6ffBIGGEST_REV|r." },
            { 0, "|cffffffffGear score tooltips and commands.|r A tooltip that refreshed after its item loaded keeps lines such as Soulbound and durability, potions and other non-gear no longer cause repeated retries, |cff9fd6ff/tempus judge|r accepts item links in any color style, and group score requests the game refuses now say so. Long item lists are answered at a pace the game does not drop." },
            { 0, "|cffffffffInfo bar in combat.|r Changing settings during combat no longer triggers \"Interface action failed because of an AddOn\". The bar's size, position and slot count update when combat ends." },
            { 0, "|cffffffffInfo bar with the Bags module off.|r Clicking Bag Space or Gold now opens the game's own bags instead of doing nothing." },
            { 0, "|cffffffffEscape closes the bags only.|r Pressing Escape with the bags open used to open the game menu as well." },
            { 0, "|cffffffffBags stay open after a vendor.|r Bags you opened yourself no longer close when you leave a vendor, the bank, the mailbox or the auction house. Bags the vendor opened still close with it." },
            { 0, "|cffffffffNo doubled cooldown sweep in combat.|r An item on an action bar no longer gets a second, darker sweep over the game's own during combat." },
        } },
    } },
    { version = "2.27.0", sections = {
        { title = "Added", items = {
            { 0, "|cffffffffGear Advisor lists every source of upgrades.|r Next to the auction listings, the window now lists gear your professions can make and gear you already own. Crafted gear shows what the materials cost and, for a recipe you have not learned, where it comes from; recipes your other characters know are listed too. Owned gear is what sits in your bags, in your bank, or unbound on another character. Buttons at the top narrow the list to |cffffffffAll|r, |cffffffffAuction|r, |cffffffffCraft|r or |cffffffffOwned|r. The button on the detail pane fits the source: |cffffffffFind|r searches the auction house, |cffffffffRecipes|r opens the Professions window, |cffffffffEquip|r puts the item on." },
            { 0, "|cffffffffEquip upgrades.|r A button in the Gear Advisor window puts on every upgrade already in your bags: the best item for each slot, both rings and both trinkets, and a two-hander only when it beats a main hand and an off hand together. It never runs in combat." },
            { 0, "|cffffffffBest quest reward.|r When a quest offers a choice of rewards, the one that helps your character most is marked \"Best\" with its percent, and other upgrades show theirs. Tempus never picks a reward for you. Turn it off under Convenience > Gear scores." },
            { 0, "|cffffffffSets and enchants in gear scores.|r Item tooltips and the Gear Advisor detail pane now warn when an item would break a set you wear or replace an enchanted item, and say when it adds to a set. The percent itself does not change: Tempus puts no value on set bonuses or enchants." },
        } },
        { title = "Changed", items = {
            { 0, "|cffffffffGear Advisor loads item data once.|r Each item is asked for once instead of on every refresh, an item that has loaded is remembered for the session, and an item the game cannot load is no longer waited for. The list is no longer worked out again each time an unrelated item loads somewhere in the game." },
            { 0, "|cffffffffProfessions is part of the Tempus window.|r The planner no longer opens a window of its own: it is the |cffffffffPlanner & guide|r page of the Professions section, and |cff9fd6ff/tempus prof|r opens the Tempus window on it. Your professions run along the top as chips, with skill and a |cffffffffTrain|r mark, and the plan, guide, recipes and shopping tabs sit under them. The trainer reminder switch moved to a |cffffffffReminders|r page beside it." },
            { 0, "|cffffffffGear Advisor has its own sidebar entry.|r Convenience > Gear Advisor holds the button that opens the Gear Advisor window and its settings, which used to sit at the bottom of the Gear Report page. Gear Advisor itself stays a separate window, so it can sit beside the auction house." },
        } },
        { title = "Fixed", items = {
            { 0, "|cffffffffGear Advisor's footer stays inside the window.|r The line under the list is shorter and wraps onto a second line, and the loading status has its own place above the detail pane." },
            { 0, "|cffffffffHearthstone cooldown sweep on action bars.|r An item on a bar whose slot reports no cooldown, such as the Hearthstone, greyed out but showed no sweep. Tempus now draws the sweep, and the countdown numbers if you have them on, from the item's own cooldown." },
        } },
    } },
    { version = "2.26.0", sections = {
        { title = "Added", items = {
            { 0, "|cffffffffGear scores everywhere.|r A new Gear scores module (Convenience > Gear scores) adds a line to item tooltips showing how much the item would improve your whole character for the build Gear Advisor judges you as, for example |cff9fd6ff+4.2%|r in green or |cff9fd6ff-1.3%|r in red. It picks the slot the item would really take: the weaker ring or trinket, the off hand, or both hands for a two-hander, and a shield tank is never told a two-hander helps. Items you cannot wear show nothing, items you wear say so, and an item the game has not loaded yet fills in a moment later. If Sharpie's Gear Judge is installed, its percent is listed beneath as a second opinion. The percent also appears beside the item on group loot roll windows." },
            { 0, "|cffffffffAsk your group.|r |cff9fd6ff/tempus judge raid <shift-click an item>|r (also |cff9fd6ffparty|r, |cff9fd6ffguild|r and |cff9fd6ffinstance|r) asks every group member running Tempus or Sharpie's Gear Judge how much the item would help them, and lists the answers by percent. Answering is on by default and can be switched off on the Gear scores page; only the item, the percent, the two scores, the slot and your build are sent. Raiders without either addon do not answer. |cff9fd6ff/tempus judge <item>|r scores an item for you in chat." },
            { 0, "|cffffffffA gear score API for other addons.|r |cff9fd6ffTempusGearAdvisorAPI|r gives other addons the same scores: |cff9fd6ffScoreItem|r, |cff9fd6ffGetSpec|r, |cff9fd6ffIsReady|r, |cff9fd6ffRegisterCallback|r and |cff9fd6ffRequestScores|r, shaped like Sharpie's Gear Judge API." },
            { 0, "|cffffffffProfessions window.|r |cff9fd6ff/tempus prof|r (or |cffffffffOpen Professions|r on the new Professions settings page) opens a window with every profession you have down the left: skill, rank, and a |cffffffffTrain|r mark when a trainer has a new rank for you. The right side has four tabs for the one you pick." },
            { 0, "|cffffffffPlan tab.|r Suggestions for what to do next (visit a trainer, the next recipe to craft and whether you hold its materials, recipes worth learning), then the cheapest way to level from the recipes you know: which recipe to craft, how many, the skill range each covers and what it costs. Costs come from your last auction scan (vendor goods count as about four times the vendor's buyback price), less what the finished items resell for. Set the level to plan to with the |cffffffff-|r and |cffffffff+|r buttons. It never plans past the cap of your current rank." },
            { 0, "|cffffffffGuide tab.|r A leveling guide for every profession, 1 to 300, laid out rank by rank with the step you are on marked. Each step says what to craft and how many (with the materials), or what to gather and in which zones for your faction. Each rank says when it can be learned (Journeyman at 50, Expert at 125, Artisan at 200) and who teaches it; click a trainer or vendor to point the Tempus waypoint arrow at them. Below the steps are the trainers for each starting zone and capital, the materials for each skill range against what you hold, and the recipes you have to buy or find. The steps, trainers and amounts come from the WoW Forever guides on WoW-Professions.com, which the tab credits and links for the route maps and the full write-up." },
            { 0, "|cffffffffRecipes tab.|r What gives skill-ups now (cheapest first, with the cost of a craft), the recipes you have not learned with where each comes from, and the gray ones. Click a recipe to show it in the game's profession window, or Shift-click to link it in chat." },
            { 0, "|cffffffffShopping tab.|r The materials the plan needs against what you hold in your bags and bank, what the missing ones cost, and a button that sends them to the Tempus shopping list." },
            { 0, "|cffffffffTrainer reminders.|r A chat line, once per session, when your skill is high enough to learn the next rank. It can be turned off on the Professions page." },
            { 0, "|cffffffffReading recipes.|r Tempus reads a profession's recipes each time its window opens, so open each one once (the window has a button for it). The plan is an estimate: the game shows a recipe's color now, not the colors ahead, and does not publish skill-up chances." },
            { 0, "|cffffffffArrows and shot on the info bar.|r A new |cffffffffAmmo|r text for the Info Bar (pick it for a slot on the Info Bar page) shows the ammunition you carry. Arrows and shot are counted apart when you carry both, every stack together, and a count turns amber below 200." },
        } },
        { title = "Changed", items = {
            { 0, "|cffffffffBag upgrade arrows follow your build.|r The arrow on a bag item now means the item would improve your character by Gear Advisor's stat weights, so a higher item level with worse stats for you no longer gets one. With no verdict (item not loaded, class with no weights) it still compares item levels." },
            { 0, "|cffffffffGear Advisor judges by your whole character.|r The auction list and the detail pane now rank and show the percent each listing improves your character, using the same judge as the tooltips, so the numbers agree everywhere. Rings and trinkets are compared with the weaker one by score, not item level." },
            { 0, "|cffffffffReel Catchy's pages move to Professions.|r With a Reel Catchy build that supports it, its pages appear in the Professions section as \"Catchy: ...\" instead of a Catchy section of their own." },
            { 0, "|cffffffffAmmo, reagents and gathering items sit at the bottom of the bags.|r Ammunition is its own |cffffffffAmmo|r category, last in Sections view. In Grid view, ammunition and the items in custom categories named Ammo, Reagent, Gathering or WTD move to a block of their own under the grid, so they stay out of the way." },
        } },
        { title = "Fixed", items = {
            { 0, "|cffffffffBags opened from the info bar stay open.|r Clicking the Bags text flashed the window open and shut again." },
            { 0, "|cffffffffOpening the character sheet from the Durability text.|r The click now goes through the game's own Character button, because opening the sheet directly raised a \"secret number value\" error from the game's character window." },
        } },
    } },
    { version = "2.25.0", sections = {
        { title = "Added", items = {
            { 0, "|cffffffffSmart strip slots for warriors and bears, and a rage bar.|r The Resource ticker now shows your rage as a plain red gauge (it does not tick) for warriors and druids in bear form, with a new Rage option on the Resource ticker page. With your own spell list empty, a warrior's strip shows Mortal Strike, Bloodthirst or Heroic Strike, plus a second slot that becomes Execute or Overpower while the game says you can cast them and Heroic Strike otherwise. A bear's strip shows Mangle (or Maul) and Swipe. Spells you have not learned are skipped." },
            { 0, "|cffffffffTimer dots for warlocks.|r The Resource ticker's timer dots now track Corruption, Curse of Agony, Immolate and Unstable Affliction on your target, with the same draining border and seconds as the cat and rogue dots. Spells you have not learned are skipped. In combat the dots time themselves from your casts, using the length last seen out of combat or the usual one." },
        } },
    } },
    { version = "2.24.0", sections = {
        { title = "Changed", items = {
            { 0, "|cffffffffTimer dots count down on their border.|r The border of each dot drains clockwise as your bleed or buff runs out, shifting green to yellow to red and pulsing in the last 3 seconds, in place of the rising fill. The dots are bigger." },
            { 0, "|cffffffffCountdown settings.|r A new Strip & countdowns page under Combat, split from the Resource ticker page, sets the dot size, draining border or falling fill, border thickness, when the pulse starts (or never), and whether the finisher slot has a countdown border. Rogues can have that slot count down Rupture or Slice and Dice." },
            { 0, "|cffffffffResource ticker strip contrast.|r A spell you can cast now is a richer emerald green with white text. Slots you cannot press yet are much fainter, with grey text." },
        } },
        { title = "Added", items = {
            { 0, "|cffffffffRip countdown on the finisher slot.|r While your Rip is on the target, the border of a cat's finisher slot drains with the time left, even while the slot shows Ferocious Bite." },
            { 0, "|cffffffffSmart strip slots for cats and rogues.|r With your own spell list empty, the Resource ticker strip now shows a builder and a finisher picked for the moment: Claw while the mob is attacking you and Shred while it is attacking someone else (Sinister Strike or Backstab with a dagger for rogues), then Rip with its time left, and Ferocious Bite while Rip is running (Eviscerate for rogues). New spells fill in as you learn them. Turn it off on the Strip & countdowns page." },
        } },
    } },
    { version = "2.23.2", sections = {
        { title = "Fixed", items = {
            { 0, "|cffffffffWorld map waypoints no longer announce themselves twice after a temporary map read failure.|r Tempus now keeps the last good pin while the game is still making the new pin readable." },
            { 0, "|cffffffffBag moves no longer claim success when the game refuses them.|r Emptying or dragging a bag now checks that each pickup and drop actually happened." },
        } },
    } },
    { version = "2.23.1", sections = {
        { title = "Fixed", items = {
            { 0, "|cffffffffCtrl+click on the world map no longer throws a Lua error.|r The game's map pin could not be read in the instant it was placed; Tempus now retries on its next refresh." },
            { 0, "|cffffffffThe waypoint compass now shows over the world map.|r It used to sit behind the map, so a Ctrl+click waypoint set while the map was open looked like nothing happened. The compass lifts above the map while it is open." },
        } },
    } },
    { version = "2.23.0", sections = {
        { title = "Added", items = {
            { 0, "|cffffffffCtrl+click the world map to set a waypoint.|r The game's own map pin now also becomes the Tempus destination, with the compass, distance and minimap pin. A new map click replaces the previous destination, and setting or clearing a destination any other way removes the map pin too, so the compass always follows the latest one. A small note along the bottom of the world map tells you about it. Turn both off in Waypoints settings." },
        } },
    } },
    { version = "2.22.0", sections = {
        { title = "Added", items = {
            { 0, "|cffffffffCompass styles.|r Waypoints > Compass style: Drum (the curved metal drum, now without the dark box behind it), Flat tape (a dark strip with evenly spaced degrees, no box behind it), Minimal (just the marks, no panel) and Small arrow (a real arrow on screen that aims at the destination, with the name and distance under it). Right-clicking any compass style now clears the waypoint." },
        } },
        { title = "Fixed", items = {
            { 0, "|cffffffffHearthstone cooldown shows again.|r On action bars and in the bag window, an item such as the Hearthstone now greys out while it is on cooldown and shows the sweep, like a spell. If the slot reports no cooldown, Tempus asks the item itself." },
        } },
    } },
    { version = "2.21.0", sections = {
        { title = "Added", items = {
            { 0, "|cffffffffWaypoints.|r |cff9fd6ff/way x y [label]|r marks a destination in your current zone, with a compass bar at the top of the screen, direction arrow, distance in yards and pins on the minimap and world map. |cff9fd6ff/way #mapID x y [label]|r chooses a map; |cff9fd6ff/way clear|r removes the destination. |cff9fd6ff/tway|r works when another addon owns |cff9fd6ff/way|r. Click the x on the bar to clear it. Unlock the UI to move the bar." },
            { 0, "|cffffffffFlight timer.|r A bar while you ride a flight path (Convenience > Flight timer, or the Flight timer module). The first time you fly a route it shows “Learning route” and counts up; Tempus remembers how long the flight took, averaging later trips, so from then on it counts down the time left and fills as you go. Unlock the UI to move it, and set its width and height on its page. It learns each route as you fly it, so it cannot show a time for a route you have never flown." },
            { 0, "|cffffffffMovement speed on the info bar.|r Pick |cffffffffMovement speed|r for any info bar slot (Minimap > Info bar). It shows your speed as a percent over the base run speed, for example |cff9fd6ff+60%|r on a 60% mount, using your flying speed while flying and your swim speed while swimming. Choose percent only, percent + km/h, or percent + mph in the Info Bar settings. Hover it for your run, flight and swim speeds." },
        } },
    } },
    { version = "2.20.2", sections = {
        { title = "Fixed", items = {
            { 0, "|cffffffffGear Advisor leaves out gear that needs a profession you do not have.|r An item whose tooltip shows a red \"Requires Blacksmithing (225)\" style line is no longer listed, and the footer says how many were left out." },
        } },
    } },
    { version = "2.20.1", sections = {
        { title = "Fixed", items = {
            { 0, "|cffffffffOpen Gear Advisor on the settings page.|r The window opened behind the settings window, so the button seemed to do nothing. It now opens in front." },
            { 0, "|cffffffffNo more mailbox prompt from an old report.|r A report queued as mail by an earlier build kept asking at every mailbox, with no way to clear it now that the report window is gone. Old queued mail is dropped when you log in and is never offered." },
        } },
    } },
    { version = "2.20.0", sections = {
        { title = "Changed", items = {
            { 0, "|cffffffffGear Report is one button.|r |cffffffffShare my gear data|r now shows the notice about what the report holds, and if you continue, Tempus sends a short report in the background as a few whispers to the report character for your faction (|cff9fd6ffDaily Reports|r for Horde, |cff9fd6ffDaily Reporter|r for Alliance), with nothing else to open or fill in. If that character is offline, it checks again every 30 minutes while you are logged in (and after each login) for a day. Chat shows the whispers as they go and one Tempus line when it is done; nothing is hidden or filtered. The report holds your race, class, level, faction, shapeshift form, talent points, each equipped item's level and stats, and the stat names seen; it leaves out your character name and realm, though whoever receives a whisper sees who sent it." },
        } },
    } },
    { version = "2.19.0", sections = {
        { title = "Added", items = {
            { 0, "|cffffffffGear Advisor reads Warlock talents.|r With |cffffffffScore gear as|r on Automatic, a Warlock's build comes from the tab holding most of their points (Affliction, Demonology or Destruction) once they have a clear lead, from level 10. A split build is not guessed." },
            { 0, "|cffffffffGear Report.|r The Auction values page under Convenience is now called |cffffffffGear Report|r, and its first item is a |cffffffffShare my gear data|r button. It first shows a notice saying what the report holds (your class and level, your talent points and tree, and the stat names on your gear with a few item names as examples; no account, e-mail or password details) and that nothing is sent unless you press Whisper or send the mail yourself. Then it opens the report: copy it, press Whisper, or press |cffffffffMail it later|r to queue it as a few short mails that Tempus offers to send the next time you open a mailbox, filling in the Send Mail tab for you to press Send. The name box starts with the right character for your faction (mail and whispers do not cross factions). It is for helping improve Gear Advisor. |cff9fd6ff/tempus gearreport|r shows the same notice. The auction value settings and Gear Advisor settings stay on the same page, below the button." },
            { 0, "|cffffffffA Find button on the Buying section of the Gear Advisor detail pane.|r It opens a search for the selected item in the auction house window (the same search the auction house's own search bar runs), so you see the real listings and buy with Blizzard's own Buy button. It sits on the |cffffffffBuying|r heading, with the listing's price, age and item level listed under it, and the same for the item you wear (its item level and what else would come off). It needs the auction house open, spends nothing and buys nothing." },
        } },
    } },
    { version = "2.18.0", sections = {
        { title = "Changed", items = {
            { 0, "|cffffffffGear Advisor window, redesigned and flat.|r The gradients are gone from the list (the hover wash, the gain badge and the value meter are plain colours now) and the hover tooltip is gone: everything is in the window. The list has column headings (|cffffffffItem, Score, Gain, Price|r) that you can click to sort by: click once to sort by that column, click again to flip the direction, and the active heading shows |cff9fd6ffv|r (high to low) or |cff9fd6ff^|r (low to high). Name sorts A to Z without case, and |cffffffffRank upgrades by|r gained |cffffffffMost item levels|r and |cffffffffName|r. The list shows each listing's |cffffffffScore|r for your build next to its item levels gained and its price. The detail pane is now a clean set of rows: Score (and which build it was scored as), Item level, Price and age, what it Replaces (and what else comes off), Trust (the confidence and its reasons) and Why (each stat with the score it adds, and any stat that moved with no weight). The stat table gained a |cffffffffScore|r column, so you can see what each stat adds, and the vertical chart is gone. The detail pane is now one scrolling column, top to bottom: the tooltip of the item you |cffffffffwear|r, the tooltip of the item you would |cffffffffbuy|r, then |cffffffffthe math|r. Each tooltip is squeezed into a few lines (the name line and empty lines dropped, a line's right-hand text joined to it, plain \"+12 Agility\" lines on one line) in the game's own colours, so you get what the item and compare tooltips showed without a tooltip opening. Scroll the pane with the mouse wheel when it is longer than the window." },
            { 0, "|cffffffffThe Tempus scan button is a progress bar.|r While the auction house scan runs, the button fills from the left with your accent colour as it goes. The percentage stays on top, and its colour reverses where the fill is under it (white on a dark accent, dark on a light one) so it reads on both sides." },
        } },
    } },
    { version = "2.17.0", sections = {
        { title = "Added", items = {
        } },
        { title = "Changed", items = {
            { 0, "|cffffffffGear Advisor scores split stats.|r Crit, hit and haste weights now cover the melee, ranged and spell versions of the stat, mana regeneration covers both of its keys, and healing done and damage done are scored with their own weights, so a stat the game splits into variants is not left unscored." },
            { 0, "|cffffffffGear Advisor shows its detail on hover.|r Hovering a listing now opens a tooltip beside the window with the item, the verdict tags, why it scored what it did, what else would come off and how far to trust it. The long \"why\" line in the side pane was wider than the pane and got cut off; the tooltip is not." },
        } },
    } },
    { version = "2.16.0", sections = {
        { title = "Added", items = {
            { 0, "|cffffffffGear Advisor ranks by your stats.|r The list weighs how much the stats your class cares about improve against the price (item levels when the game gives no stats), drops gear with worse stats for your class, and has a |cffffffffRank upgrades by|r setting: best value, biggest upgrade or cheapest. The window has a new gold look with value meters." },
            { 0, "|cffffffffGear Advisor scores gear for the build you play, for every class.|r A Cat scores agility, attack power and weapon damage; a Bear scores stamina, armor and dodge; every class has its own builds (Arms, Fury, Protection, Holy, Shadow, Frost and so on, plus Forever's extra Shockadin, Battle Mage and Enhancement Tank). Choose the build under Convenience > Auction values > |cffffffffScore gear as|r. Druids can leave it on Automatic to follow their shapeshift form; for other classes Automatic is a guess, so pick yours. A ranged weapon's damage counts at the ranged weight. The detail pane says why an item scored what it did, for example \"+12.4 as Cat (from your form): +12 Agility, -4 Stamina (estimate)\". The weights are community estimates from GearQuest Forever, via Pawn Forever (MIT), and are labelled as estimates." },
            { 0, "|cffffffffGear Advisor leaves out listings you already beat.|r If something in your bags that you can wear is as good as an auction listing for the same slot, the listing is hidden, and the footer says how many were left out. When the game gives stats for both, your build's score decides, so a higher item level with worse stats for you does not hide a better listing; otherwise item level decides. It never suggests buying what you already carry." },
            { 0, "|cffffffffGear Advisor verdict tags.|r The detail pane marks the Biggest upgrade, the Best value, the Best you can afford (when it differs from the biggest) and a Small upgrade (the cheapest listing that is still a real gain). The footer also says how many listings were left out for worse stats for your build." },
            { 0, "|cffffffff|cff9fd6ff/tempus gearplan [gold]|r|r lists the best set of gear to buy for that much gold (no amount means all the gold you carry), picked from your last auction scan. It looks for the best whole set, not just the best single item: two cheaper pieces can beat one dear one. The same plan is on Convenience > Auction values: a |cffffffffBudget plan gold|r slider (0 means all the gold you carry) and a |cffffffffShow budget plan|r button. It keeps to one item per slot (two for rings and trinkets), never mixes a two-hander with a second weapon or a shield, and never buys anything. Gains are added item by item, so items that share stats can overlap, and the second ring or trinket is a rough guess." },
            { 0, "|cffffffffGear Advisor can read your talents (switched on class by class).|r When \"Score gear as\" is on Automatic, the build can come from the talents you have points in, after your shapeshift form and before a guess. It needs a list of which talents mark which build, and none is shipped yet: no talent names are guessed, so nothing changes until a class has been probed. Talents unlock at level 10, so below that the build comes from your form, your choice or a labelled guess." },
            { 0, "|cffffffffGear Advisor confidence and the old ranking.|r The detail pane shows a confidence next to the price: |cffffffffMedium|r at best, because the stat weights are community estimates, and |cffffffffLow|r when the build is assumed, some stats changed but have no weight, or the price is stale. When the game gives no stats, or you pick the old method, it says |cffffffffItem level only|r. |cffffffffRank upgrades by|r has a new |cffffffffItem levels per gold (old method)|r choice that brings back the original ranking, with no stat check, and says so instead of passing itself off as a stat score." },
        } },
        { title = "Fixed", items = {
            { 0, "|cffffffffGear Advisor and one-hand weapons.|r A class that cannot dual wield (a Druid, say) is now compared with its main hand, not the empty off hand that made every one-hander look like a huge upgrade. Characters that dual wield still see the off hand." },
            { 0, "|cffffffffTwo-handers and shields.|r A two-hand weapon now says when it also takes off your shield or off hand, and a shield or off-hand item says when it takes off your two-hander." },
            { 0, "|cffffffffUnique-equipped gear|r you already wear is no longer offered again." },
        } },
        { title = "Changed", items = {
            { 0, "|cffffffffCheapest upgrades is now Gear Advisor.|r The window, the auction house button and the settings button carry the new name, and |cff9fd6ff/tempus gear|r opens it. |cff9fd6ff/tempus upgrades|r still works." },
        } },
    } },
    { version = "2.15.0", sections = {
        { title = "Added", items = {
            { 0, "|cffffffffTarget debuff timeline.|r Your debuffs on the target fall down a timeline toward the moment they run out, with each icon starting at the top and landing as its own time ends (a 5 second debuff falls fast, a 30 second one slowly; a Columns setting spaces icons that start together, and one shared time scale is still available), the same glass background, fades, preview and resize grip as the cooldown timeline. Turn it on under Combat > Target debuffs (Target debuff timeline module); it can replace the target frame's own debuff icons. In combat the game hides debuff times, so Tempus learns each length when it can read it and times your casts after that. Pick your debuffs from a list of your own spells (the length is read from the spell's text) or type them (Moonfire 12), and casting one starts its timer." },
            { 0, "|cffffffffCooldown timeline.|r Cooldowns > Style can now be a vertical timeline instead of a row of icons. Each spell on cooldown falls down a scale (5, 15, 30 seconds, 1 minute and on) toward a ready line, over a themed glass background with a rail, time labels and lines at each mark. The background and the icons fade out as they near the ready line, and you can set how much, the background opacity and style, the length, the far end of the scale, which side the labels sit on, and whether it falls down or rises up. The settings page has a live preview, and unlocking the UI gives the timeline a corner grip: drag it wider for bigger icons and taller for a longer scale. The row of icons is still the default." },
        } },
        { title = "Changed", items = {
            { 0, "|cffffffffSettings.|r Dropdown lists no longer scroll with the mouse wheel (long lists lay out in columns instead), sliders no longer change with the wheel so it scrolls the page, and the timeline preview stays at the top while the controls scroll. The timelines also have a None background that shows only the icons." },
        } },
    } },
    { version = "2.14.0", sections = {
        { title = "Added", items = {
            { 0, "|cffffffffResource ticker afford strip.|r A strip under the tick bar with one segment per spell you press on a tick (Claw and Shred for a cat, Sinister Strike and Backstab for a rogue, or your own list on the Resource ticker page). Green means the game says you can cast it now, the same check your action bar icons use, so it works even though the client hides your energy number. Softer green means you have the energy but something else blocks it (Shred from the front, no target). Amber fades up as the next tick approaches when your energy is readable." },
            { 0, "|cffffffffTimer dots|r at the right end of the tick bar for your bleeds and buffs (Rake, Rip and Savage Roar for a cat; Slice and Dice and Rupture for a rogue). Each drains and shifts green to yellow to red as time runs out, and dims when it is not up. In combat the game hides auras from addons, so the dots then time themselves from your own casts. Seconds inside the dots can be turned off." },
            { 0, "|cffffffffMove the strip and dots.|r With the frames unlocked each has its own drag handle; a reset button on the Resource ticker page puts them back." },
            { 0, "|cffffffffPositioning panel.|r Themed buttons, a Lock frames button, and a Position box that shows the selected frame as |cff9fd6ffCORNER x y|r to copy, or to type a position into and press Enter." },
            { 0, "|cff9fd6ff/tempus tickdebug|r explains what the strip and dots are doing." },
        } },
        { title = "Fixed", items = {
            { 0, "The tick bar and strip kept working after shifting bear form then cat form." },
        } },
    } },
    { version = "2.13.0", sections = {
        { title = "Added", items = {
            { 0, "|cffffffffUpgrades list detail pane.|r Hovering a row fills a pane inside the window (no tooltip any more): item level against what you wear, price and age, every stat side by side (current against the one you would buy, with the change) and a vertical chart where gains rise above a centre line and losses hang below it in red. Stat names are written out in full. The list is narrower, the window taller." },
            { 0, "|cffffffffUpgrades list follows the auction house filters.|r The category you pick on the left (for example Two-Handed Swords), the rarity boxes and the level range apply to the list as well, and it refreshes when you change them. The footer says when they are active. A switch on General > Auction values turns this off." },
            { 0, "|cffffffffMaximum price for the upgrades list|r, a box in the window and a slider on General > Auction values." },
            { 0, "|cffffffffBank bag slots.|r The bank window now has a row for your bank tabs and bags: hover to dim everything else, click to show only that tab, drag bags on and off. Tabs you have not bought show as locked, the next one can be bought (through the game's own confirmation), and a line shows how many tabs you own, the free slots and how many are left to buy. Tooltips give each tab's price: the next tab live, later ones as last seen. Turn it off with |cffffffffBank bag slots|r in Bags > Window." },
            { 0, "|cffffffffStat tooltips|r (Convenience > Stat tooltips): item tooltips explain what the stats do for your character, such as attack power, crit chance, health, mana and armor, using the game's own conversion rules. Unequipped items can show the change against what they would replace." },
            { 0, "|cffffffffTrades filter|r in the bags: trade goods and recipes together." },
            { 0, "|cffffffffCombo points|r are now a little taller with each point and shade from red through yellow to green." },
        } },
        { title = "Fixed", items = {
            { 0, "A weapon enchant or poison on a weapon could throw \"attempt to call a nil value\" in Buffs on clients without the old |cff9fd6ffGetItemInfo|r function." },
        } },
    } },
    { version = "2.12.0", sections = {
        { title = "Added", items = {
            { 0, "|cffffffffCheapest gear upgrades|r from your auction scan. The |cffffffffUpgrades|r button in the top-left corner of the auction house window, |cff9fd6ff/tempus upgrades|r and |cffffffffOpen upgrades list|r on General > Auction values open a window that lists gear better than what you wear, that your class and level can equip. It is grouped by slot (head, back, waist and so on, the best eight per slot), ranked by item levels gained per gold, and shows each item's |cff9fd6ff+ilvl|r and the stats that go up compared with your worn item. It works anywhere, not only at the auction house, because scanned prices are saved. Drag it to move it; item tooltips open beside it, not over the list. Settings: a minimum item level gain and an option to show only what you can afford." },
        } },
        { title = "Changed", items = {
            { 0, "|cffffffffTempus now scans the auction house itself.|r Auction values no longer reads Auctionator. The |cffffffffTempus scan|r button (top-left corner of the auction house window), |cffffffffScan auction house|r on the settings page, or the new optional automatic scan read every listing in one request and keep the lowest buyout per item. Prices are saved per realm for all your characters and dropped after 30 days. The game allows about one full scan every 15 minutes. |cffffffffScan bag items|r is gone, since it only drove Auctionator's searches. Prices from Auctionator are not imported, so scan once to fill the data." },
        } },
        { title = "Fixed", items = {
            { 0, "\"Tempus: loaded. Type /tempus to configure.\" could show twice at login. Saved chat history replayed last session's copy next to the new one. The line is no longer saved, and copies already saved are skipped." },
        } },
    } },
    { version = "2.11.6", sections = {
        { title = "Fixed", items = {
            { 0, "The flight path map (opened from a flight master) showed solid black under the Tempus skin. It no longer gets stripped like other Blizzard windows, so the route map stays visible." },
        } },
    } },
    { version = "2.11.5", sections = {
        { title = "Added", items = {
            { 0, "|cffffffffPlugins|r section under General > Modules lists optional addons (currently SpellPower) that add their own pages to this settings window. Switch one off to hide its pages from the sidebar and search right away, no reload needed. Plugins are on by default, so nothing disappears after upgrading." },
        } },
        { title = "Changed", items = {
            { 0, "|cffffffffOne chat log window|r: reviewing and copying chat was split between a copy window and a separate select mode, each with its own icon by the tabs, its own setting and its own slash command. There is now one window that does both. Open it with the copy icon at the end of the tab row, by Alt+clicking a chat window, or with |cff9fd6ff/tempus copychat|r (|cff9fd6ff/tempus selectchat|r still works). Drag or Shift+arrows to select, Ctrl+A picks the lot, Ctrl+C copies, Esc closes. Colours start off, so what you paste outside the game is plain text; the |cffffffffColours|r button shows the lines the way chat draws them. Lines that arrive while the window is open are counted and added by |cffffffffUpdate|r, so they cannot move the text under your selection. Typing in the window is put back, and the corner can be dragged to resize it. Chat settings now hold one checkbox, |cffffffffChat log button next to the tabs|r, instead of two." },
        } },
        { title = "Fixed", items = {
            { 0, "Center the Need/Greed loot-roll stack above the hotbars and style its panels, fonts and countdown bars with the Tempus Windows skin. Native voting buttons and item tooltips are preserved." },
            { 0, "The first-run setup window's welcome text could spill down over the Back/Next/Skip buttons. It no longer draws on top of them." },
            { 0, "Using an item from the bag window (a potion, say) while in combat could fail and show WoW's \"action blocked because of an AddOn\" message. The bag window no longer redraws itself mid-combat, so item use works normally there." },
        } },
    } },
    { version = "2.11.4", sections = {
        { title = "Changed", items = {
            { 0, "Settings pages use clearer labels and help text, and errors explain what to fix." },
            { 0, "Style Studio is now the single appearance page. Its live sample scene and controls make it easier to see how themes, fonts, bars, colours and icons will look together." },
        } },
    } },
    { version = "2.11.3", sections = {
        { title = "Changed", items = {
            { 0, "New Tempus icon: a neon hourglass. The addon list, installer and Automation bar use the square version; the minimap button (docked or not) uses a round version with its neon ring." },
        } },
    } },
    { version = "2.11.2", sections = {
        { title = "Changed", items = {
            { 0, "The settings window header has a new animated hourglass logo: the sand runs down, then the glass flips over, in 30 frames on a loop of about five seconds. It only animates while settings are open, and it stays still when the Animations setting is off. The minimap button keeps the clock icon." },
            { 0, "New settings window header: a silver TEMPUS UI wordmark, a diagonal band holding your profile and version, glowing edge lines, and outlined Preview and Unlock buttons. It follows your Appearance colours: the band and Unlock take the accent, the slash, base line and Preview take the second colour." },
        } },
        { title = "Fixed", items = {
            { 0, "Removed work-in-progress design files that were accidentally packaged in 2.11.1." },
        } },
    } },
    { version = "2.11.1", sections = {
        { title = "Fixed", items = {
            { 0, "Bags: the bank window could open with |cffffffff0 / 0|r slots on WoW Forever. Tempus hid Blizzard's bank frame completely, and the game only fills in the bank (its 48-slot main bank and bank bags) while that frame is on screen. Blizzard's bank now stays open but invisible behind the Tempus window, so the bank fills in every time; |cffffffffManage|r still shows it." },
            { 0, "Bags: the bank's |cffffffffManage|r button moved up into the window header next to Tag, instead of floating on the Personal row." },
        } },
    } },
    { version = "2.11.0", sections = {
        { title = "New", items = {
            { 0, "|cffffffffChat select mode|r: Alt+click a chat window, or click the new I-beam button by the chat tabs, and the window turns into text you can select like a text editor: drag with the mouse, Shift+arrows, Ctrl+A, then Ctrl+C. Colours stay. Esc, Enter or switching tabs puts normal chat back, where links are clickable again. Lines that arrive while you are selecting are counted instead of jumping the text; click |cffffffffupdate|r to add them. Also |cff9fd6ff/tempus selectchat|r (Chat > Select mode for chat history)." },
            { 0, "|cffffffffNew chat look|r (Skins > Chat frames): messages and the edit box share one panel. The active tab is bright with an accent underline and the others are dimmed; tabs light up on hover and show an unread count, which pulses pink for whispers. Chat uses your Tempus font with a little more line spacing, a |cffffffffBack to newest|r button appears when you scroll up (instead of the arrow column), and the edit box edge takes the colour of the channel you are typing in. Each part can be turned off; they apply after a reload." },
            { 0, "|cffffffffWhisper alert|r (Chat > Whisper alert): when someone whispers you, a pink banner shows who it is and the start of the message, a sound plays (pick it, or turn it off; it plays even with game sounds muted), and WoW's taskbar icon flashes when the game is in the background. Options for combat and Battle.net whispers, a Test button, and the banner can be moved with the UI unlocked. Press R to reply." },
            { 0, "|cffffffffCleaner chat text|r (Chat > Text): short channel names (|cff9fd6ff[2. Trade - City]|r becomes |cff9fd6ff[T]|r), class-coloured player names, and grey timestamps." },
            { 0, "|cffffffffArrow keys move the cursor|r in the chat box without holding Alt: Left, Right, Home and End move, Shift selects, Up and Down walk your sent messages. SpellPower's spell checking and shortcuts keep working (Chat > Typing)." },
            { 0, "|cffffffffEdit box position|r: a slider moves the chat edit box left or right (Skins > Chat frames > Edit box left / right)." },
        } },
        { title = "Fixed", items = {
            { 0, "The chat copy window came up empty when the window held Battle.net whispers. Friends' names now show as their BattleTag name." },
            { 0, "Changing the chat font size from a chat tab's menu works while the Tempus chat font is on." },
        } },
    } },
    { version = "2.10.0", sections = {
        { title = "New", items = {
            { 0, "|cffffffffStyle Studio|r (General > Style Studio): sample player and target frames, enemy nameplates, buffs, debuffs, action buttons and cast bars in one live scene. Change the theme, bar texture, font, outline, accent colour or icon crop and watch every sample update at once; pause the scene to compare details. Changes save immediately, and the scene uses simulated data without turning on any module's test mode." },
            { 0, "|cffffffffAuction values|r (General > Auction values): with Auctionator enabled, item tooltips show its last scanned price and how old the data is, and Tempus bags show stack estimates. At the auction house, |cffffffffScan bag items|r searches your carried items through Auctionator (it never buys or posts). Unknown prices stay unknown and old prices are marked stale." },
        } },
        { title = "Fixed", items = {
            { 0, "Bags: the bank window showed no slots on clients that use character bank tabs. It now reads your purchased bank tabs as well as the older bank and bank bags, so the bank (and the Alts viewer's saved bank) fills in again." },
        } },
    } },
    { version = "2.9.0", sections = {
        { title = "New", items = {
            { 0, "|cffffffffResource ticker|r: a thin bar under the swing timer that fills toward your next energy or mana tick (they come every 2 seconds), so you can wait for the tick before an expensive move or a cast. After you spend mana it turns violet and counts down the five-second rule first. It learns the tick timing from ticks it sees, ignoring refunds and potions. Preview, size and when to show it are on General > Resource ticker." },
            { 0, "|cffffffffShopping list|r: a small panel of items you are collecting with a target amount (\"Linen Cloth 20\"), showing what this character has in bags and bank plus what your alts hold. Shift-click an item into its box (or type a name) and press Enter; mouse wheel changes the amount, right-click removes. Item tooltips show your progress, and finishing an item says so. Also |cff9fd6ff/tempus shop <item> <amount>|r, |cff9fd6ff/tempus shop remove <item>|r, |cff9fd6ff/tempus shop clear|r (Bags > Shopping list)." },
            { 0, "|cffffffffDanger alert|r: a warning at the top of the screen when a risky mob's nameplate appears (elite, rare, ?? level or several levels above you) or a hostile PvP player, and when more mobs are on you than you meant to pull. No warnings while you are on a flight path. Each mob warns once, then stays quiet for a while; sound, level gap and pull size are adjustable (General > Danger alert)." },
            { 0, "|cffffffffLive bar demos in settings|r: every animated bar now plays on its own page. Nameplates and Party & Raid samples take hits (the red \"recent damage\" chunk drains away) and nameplates cast, with every other cast interrupted. Unit Frames > General has a live player frame with health, power, the low-health glow and a cast bar. The Swing timer page has live bars under its diagram, and the Resource ticker page has energy and mana bars. They follow your current settings and only run while the page is open." },
            { 0, "|cffffffffSkip empty loot|r: looting a corpse with nothing on it no longer opens an empty loot window (General > Automation)." },
            { 0, "|cffffffffGrey out on cooldown|r for action bar buttons: a button's icon turns grey while its spell or item is on cooldown, on top of Blizzard's dark sweep (the global cooldown doesn't count). On by default; Action Bars > General." },
        } },
        { title = "Changed", items = {
            { 0, "Swing timer and resource ticker text is now always white with a black outline, so it stays readable over both the filled and the empty part of the bar (it used to turn black on light bars and vanish over the dark empty part)." },
        } },
        { title = "Fixed", items = {
            { 0, "Cooldowns: icons stayed in colour during a cooldown in combat, because the game hides cooldown times from addons there. They now grey out in combat too." },
        } },
    } },
    { version = "2.8.0", sections = {
        { title = "New", items = {
            { 0, "|cffffffffNext-swing cue|r: each swing bar gets a tick near its end, and the bar turns soft teal for the last moments before the swing lands, so you can time on-next-swing abilities (Heroic Strike, Maul). The window is a lead time you choose plus, optionally, your latency; an optional sound plays when it starts (Swing timer settings)." },
            { 0, "|cffffffffFight summary|r: when combat ends, a line under the swing timer shows how much of the fight you spent swinging, out of range or idle (|cff9fd6ff/tempus swing|r repeats it; Swing timer settings turn it off)." },
            { 0, "Escape locks the UI again after unlocking it, and the Profiles page can save your current settings under a new name." },
            { 0, "Swing timer: the spark swells and the bar flashes when a swing is ready (optional)." },
            { 0, "|cff9fd6ff/tempus probe swing|r records swing and range events for comparison with Blizzard's swing timer." },
            { 0, "|cffffffffDiscoverable SpellPower integration|r: when the optional addon is missing or disabled, keep its sidebar entry visible in grey. Hover for a description of its chat spelling/grammar help and its CurseForge link; right-click for a copyable URL. The missing entry is searchable without opening settings. Installed and older standalone integrations keep their existing behavior." },
            { 0, "|cffffffffAutomatic layouts|r: opt in under General > Automatic layouts and assign position presets to Solo, Party and Raid. Switching waits for combat to end, locked frames, and editing/previews to finish, then uses the latest group/profile. Manual position changes and Undo/Redo take precedence for the current group type; Pause keeps manual control across group changes. Rules persist per profile; renamed presets keep their assignments. Each automatic switch is one undo action." },
            { 0, "|cffffffffSettings search|r: type in the sidebar to find page names, control labels and help text across eligible settings pages. Click a match to open the page, scroll to its control and highlight it. Enter opens the first match; Escape or x clears the query. Search uses literal, case-insensitive word matching and never activates controls. Full indexing waits until out of combat." },
            { 0, "|cffffffffGroup frame editing|r: Shift-click frames or toggle them in the positioning panel's selector to move them together. Align edges/centers, distribute equal visible gaps across three or more frames, or center a group on screen. Group dragging snaps its outer bounds; Alt bypasses snapping and arrows remain unsnapped. Mixed-scale frames preserve spacing, screen edges clamp the whole group, and each group change is one Undo/Redo step. Group editing is blocked during combat, resizing and pending drag saves. Selection is temporary and clears on lock/profile change/reload." },
            { 0, "|cffffffffPosition Undo/Redo|r in the unlocked positioning panel and Layout presets page: reverse drags, arrow nudges, applied presets and default-position restores. Each completed edit is one step, with up to 50 steps per profile until reload/logout. A new edit clears redo; no-ops preserve it. Combat and active dragging/resizing disable history controls. Sizes, colors and saved preset definitions stay unchanged." },
            { 0, "|cffffffffLayout presets|r under General: save position-only layouts in the current profile, duplicate and rename them, preview ghost frames before applying, cancel safely, and preview/restore module default positions without resetting other settings. Combat and active dragging block layout switching. Names never silently overwrite existing presets." },
            { 0, "|cffffffffFrame snapping and alignment guides|r: drag near frame or screen edges and centers to snap within 8 UI units; hold Alt to move freely. Arrow nudges remain unsnapped." },
            { 0, "Complete positioning, preset, storage and testing documentation in |cff9fd6ffdocs/layouts.md|r." },
            { 0, "|cffffffffSwing timer diagram|r: the Swing timer settings page shows a labelled drawing of the bar, explaining the spark, cue tick, time left and the out-of-range look." },
            { 0, "|cffffffffEmpty a bag|r: right-click a bag on the bag bar to move everything in it into your other bags (quivers and other special bags only get items they hold), then take the empty bag off into a free slot." },
            { 0, "|cffffffffDrag bags on and off the bag bar|r: drag a bag from the bar to an inventory slot to take it off, or drop a bag on a bar slot to equip or swap it. Hovering a bag shows its slot count, used and free." },
            { 0, "|cffffffffQuest progress on nameplates|r: quest mobs show how many you still need (\"4/10\") beside the quest marker, read from the tooltip or your quest log (Nameplates > General)." },
            { 0, "|cffffffffSecond colour|r: an optional second colour for the settings window, used for the selected-page marker, ticked checkboxes, slider fills and the lines beside section titles (Appearance)." },
        } },
        { title = "Changed", items = {
            { 0, "|cffffffffPreview-first Escape|r: while Tempus settings is open, Escape ends layout ghosts, test auras, group samples, Combat Pulse test mode and unlocked editing without closing settings. Press Escape again to close Tempus. Holding the key does not skip this step, and focused search gives active previews priority. The close button still closes immediately." },
            { 0, "Bags grid view always shows your real bag slots, so dragging one item onto another visibly swaps them. Display sorting now applies to Sections view only." },
            { 0, "Swing bar text switches between black and white to stay readable on any bar colour; the cue tick is warm white." },
        } },
    } },
    { version = "2.7.2", sections = {
        { title = "New", items = {
            { 0, "Shared positioning panel: select an unlocked frame from the list and use four arrows to nudge it by 1 UI unit, or Shift-click for 10. Protected frames cannot be nudged during combat." },
        } },
        { title = "Changed", items = {
            { 0, "Larger labeled drag handles make small frames easier to grab. The selected frame is highlighted; Escape locks the layout and hides positioning controls." },
        } },
    } },
    { version = "2.7.1", sections = {
        { title = "Changed", items = {
            { 0, "The beta bug-report banner at the top of the settings window is gone." },
        } },
    } },
    { version = "2.7.0", sections = {
        { title = "New", items = {
            { 0, "|cffffffffChat module|r: extras on top of Blizzard's chat windows, on their own Chat settings page. Web addresses become clickable links that open a box to copy from; a copy icon at the right end of the tab row (or |cff9fd6ff/tempus copychat|r) opens the selected window's text for copying; recent lines are saved and shown again after a reload or relog; timestamps can be set to 24-hour, 12-hour or off; and tabs and buttons can hide until the mouse is over the window. Lines the game hides during boss fights and Mythic+ runs are passed through untouched, because addons cannot read, search or save them. If Prat is loaded, switch off its matching modules so lines are not linked or stamped twice." },
            { 0, "|cffffffffDamage meter skin|r: Blizzard's built-in damage meter gets a Tempus panel, a flat title bar with recoloured buttons and dropdowns, flat bars with the class colours kept, and Tempus fonts and scrollbars (Skins > Damage meter, with an opacity slider). Applies after a reload." },
            { 0, "|cffffffffGathering node icons|r: ore and herb spots on the minimap get a small icon of what they are (Minimap > Gathering nodes). The game does not tell addons what its own tracking blips are, so Tempus learns a node when you mine or pick it (the icon is the first item looted). A node you gathered recently is shown dim until it has probably respawned (the game cannot say whether a node is up). The list starts empty and fills as you gather." },
            { 0, "|cffffffffTempus theme|r: a new look and the default for new profiles. Panels get an edge and a soft glow in your accent colour, a faint light along the top, and Tempus's own bar texture and the Inter font. Pick it under Appearance > Theme; the bar texture and font are separate choices there too." },
            { 0, "|cffffffffCombat colour|r: the accent switches to its own colour while you are in combat, so the whole interface shows when a fight starts (Appearance, on by default). There is also a new |cffffffffClass colour|r accent." },
            { 0, "|cffffffffRecent damage|r: on unit frames, nameplates and party and raid frames, a hit shows as a red chunk that drains away behind the health bar (\"Show recent damage\" on each page)." },
            { 0, "|cffffffffAnimations|r: the settings window, bags and the target frame fade in; your player frame glows and pulses red below a health threshold (Unit frames > General); cooldown icons flash when they are ready again; and dispellable debuffs make a group frame's tint breathe. Appearance > Animations turns them all off." },
            { 0, "|cffffffffFocus frame|r: a Tempus unit frame for your focus, with its own cast bar (Unit frames > Focus). Shown on clients that have a focus." },
            { 0, "|cffffffffInterrupt-aware cast bars|r: target and focus cast bars turn amber while your interrupt (Kick, Pummel, Shield Bash, Counterspell, Earth Shock, Spell Lock) is cooling down, and a mark at the bar's end shows you can interrupt now. Uninterruptible casts get a grey shield and edge, and an interrupted cast flashes." },
            { 0, "|cffffffffAutomation module|r (General > Automation): accepts quests and hands in finished ones (it never chooses between rewards or pays gold, and Shift skips it), hides repeated red errors such as \"Ability is not ready yet\", loots everything at once when auto-loot is on, and an optional AFK screen fades the interface and turns the camera while you are away." },
            { 0, "|cffffffffTidier minimap buttons|r: the tray and hide-until-mouseover now also catch addon buttons that do not use LibDBIcon (Healium, TalentsForeverBook, the ForeverUtilities class helpers and others), and addon buttons lose Blizzard's round gold ring for a flat square Tempus edge (Minimap > Square addon buttons). Two new Addon buttons choices, |cffffffffRow under the map|r and |cffffffffColumn on the left|r, line every addon button up 1px apart along the map, always visible." },
            { 0, "|cffffffffMinimap footer|r: the clock and coordinates move into a slim bar under the map, and addon buttons line up in a row beneath it (or a column on the map's left), 1px apart; click the footer to fold the row away. Blizzard's zone text (where Questie writes its own coordinates) no longer shows next to Tempus's." },
            { 0, "|cff9fd6ff/tempus probe chat|r records whether chat arrives as secret values on your client, in the open world, in groups and in instances." },
        } },
        { title = "Changed", items = {
            { 0, "|cffffffffThe beta is ending|r: a banner at the top of the settings window asks you to report bugs, with the issues address ready to copy." },
            { 0, "\"What's new\" is pinned at the top of the settings sidebar, and every sidebar section starts closed when you open the settings." },
            { 0, "New profiles use your class colour as the accent." },
            { 0, "The new Chat, Gathering nodes and Automation modules start switched on in existing profiles too; turn any of them off under General > Modules." },
        } },
    } },
    { version = "2.6.0", sections = {
        { title = "New", items = {
            { 0, "|cffffffffNative Bags module|r: combined carried bags and personal/reagent bank windows with instant multi-word search, native item interactions and sorting, plus grid and automatic category views. Filter chips (gear, consumables, quest, junk), a bag bar that highlights or isolates one bag, item level and bind-on-equip tags, upgrade arrows, cooldowns, durability tint, and a footer with slots, currencies and gold. Category sections fold when you click their headers, items sort by quality and item level, and Tag lets you build your own categories. New installs enable it; upgraded profiles keep it off until enabled. When another bag addon is active, Tempus asks which one should own the bags for that character." },
            { 0, "|cffffffffOther characters in Bags|r: Tempus saves what each character carries and keeps in the bank and reagent bank. Alts in the bag header opens a menu of every saved character and storage, shown in the same window (read-only, with search, filters, grid and category views). Your own bank is listed there too, so you can browse it away from the banker. Item tooltips gain a line per character, such as |cff9fd6ffBags 4  Bank 12|r. The bank saves while it is open; characters appear after you log into them once. Turn it off, or forget the other characters, on the Bags page." },
            { 0, "|cffffffffMouseover keybinds for healers|r: hover a party or raid frame and press a key to cast on that player, in combat too. Up to 8 per class, with Shift, Ctrl or Alt (Party & raid frames > Click-casting)." },
            { 0, "|cffffffffResize group frames by dragging|r: unlock the UI and drag the grip in the corner of the party or raid box; the frame width and height follow the settings sliders." },
            { 0, "|cffffffffGroup frame size presets|r: Compact, Standard and Large set frame sizes, spacing, text and aura sizes for party and raid in one click (Party & raid frames > General)." },
            { 0, "|cffffffffMinimap button tray|r: \"Addon buttons\" on the Minimap page can now collect every addon minimap button into a tray. Right-click the Tempus button, now a square in the map's lower right corner, to open the grid of buttons; left-click still opens settings. The tray closes when you move away. Around the edge and Hide until mouseover still work as before." },
            { 0, "|cffffffffHide names on group frames|r: \"Show player names\" on the Party and Raid pages turns names off for a compact grid of bars and health text." },
            { 0, "|cffffffffParty frames by role|r: the party can list tank, healer, then damage (Party > Arrange by); party order is still available." },
            { 0, "|cffffffffCombat Pulse bar scale|r: choose Auto or a Fixed maximum DPS for the end of the bar (General > Combat Pulse). In combat the game hides DPS, so Auto can only size the bar from earlier readable fights and early-fight bursts can fill it; a fixed maximum avoids the guesswork." },
        } },
        { title = "Changed", items = {
            { 0, "New profiles show health percent on group frames by default." },
            { 0, "Changing the accent colour recolours the settings window, move boxes and bags straight away; some Blizzard skins still need a reload." },
            { 0, "The bag bar and micro menu lose Blizzard's bronze frame, and their buttons are one size." },
            { 0, "Dropdown menus widen to fit their longest label, open toward the side of the screen with room, and scroll when the list is long." },
        } },
        { title = "Fixed", items = {
            { 0, "Vendor: the \"sold grey items for\" total was always 0 on clients without the old |cff9fd6ffGetItemInfo|r. It now reads prices from |cff9fd6ffC_Item.GetItemInfo|r and falls back to the gold you actually received." },
            { 0, "Bags: moving a window by its body now saves its position, and stacks of 1000 or more show as |cff9fd6ff1k|r." },
        } },
    } },
    { version = "2.5.0", sections = {
        { title = "New", items = {
            { 0, "|cffffffffCombat Pulse|r: one compact combat strip. It combines a layered DPS bar from Blizzard's damage meter (purple to your live DPS, gold to your peak, red to the group's top), a thin swing line, and small cues for an interruptible target cast, a buff you can purge, threat trouble and the execute range. Choose Minimal (urgent cues only), Standard or Full; every signal can be switched off, and threat and execute follow your Nameplates settings. Settings, a test mode and reset position are under General > Combat Pulse. Unlock the UI to move it." },
        } },
    } },
    { version = "2.4.1", sections = {
        { title = "Changed", items = {
            { 0, "Releases are now published on CurseForge. No other changes from 2.4.0." },
        } },
    } },
    { version = "2.4.0", sections = {
        { title = "New", items = {
            { 0, "|cffffffffSwing timer module|r: bars for your main hand, off hand and ranged weapon that refill on every auto attack and turn red while your target is out of range, using WoW Forever's new range check. Unlock the UI to move it; settings are under General > Swing timer." },
            { 0, "|cffffffffQuest tracker skin|r: quest titles and objectives use the Tempus font and outline, and quest item buttons get square Tempus icons." },
        } },
        { title = "Changed", items = {
            { 0, "The quest tracker's zone folding and search box are gone. They rearranged Blizzard's tracker, and that caused \"Auras cannot be accessed when secret while tainted by 'Tempus'\" errors. Quest log search is unchanged." },
        } },
        { title = "Fixed", items = {
            { 0, "No more Lua error from the quest tracker when you level up in combat." },
        } },
    } },
    { version = "2.3.1", sections = {
        { title = "Fixed", items = {
            { 0, "The Modules step of the first-run setup lays its checkboxes out in two columns, so the list no longer runs off the bottom of the window." },
        } },
    } },
    { version = "2.3.0", sections = {
        { title = "New", items = {
            { 0, "|cffffffffShare profiles|r: Export turns the active profile into a text string; Import creates a new profile from one (General > Profiles). Damaged or edited strings are refused, and nothing in them is ever run." },
            { 0, "|cffffffffCooldowns module|r: a movable row of icons with cooldown swipes for spells you list and your trinkets. \"Add my interrupt\" adds your class's interrupt." },
            { 0, "|cffffffffVendor module|r: sells grey items and repairs gear when you open a merchant (optionally from guild funds), with a short chat summary." },
            { 0, "|cffffffffDispellable buff alert|r on nameplates: a purple edge on enemies carrying a buff you can dispel or steal. It works in combat." },
        } },
    } },
    { version = "2.2.1", sections = {
        { title = "Fixed", items = {
            { 0, "The five combo point boxes above the player frame now show only for rogues and druids in cat form, not for every class." },
        } },
    } },
    { version = "2.2.0", sections = {
        { title = "New", items = {
            { 0, "|cffffffffYour interrupt on nameplates|r: your own interrupt, with its cooldown swipe, shows beside casts you can stop (Nameplates > Casts & Auras). Hidden for classes without one." },
            { 0, "|cffffffffWho interrupted|r: a stopped cast reads \"Interrupted: Name\" when the game reports who did it." },
        } },
    } },
    { version = "2.1.3", sections = {
        { title = "New", items = {
            { 0, "|cffffffffSpellPower settings in the Tempus window|r: with SpellPower 0.3.0 or newer installed, its pages are listed in the sidebar and shown in the Tempus window, in the same look." },
        } },
    } },
    { version = "2.1.2", sections = {
        { title = "New", items = {
            { 0, "|cffffffffSpellPower|r gets a section in the settings sidebar (when the addon is installed) with a button that opens its settings." },
        } },
        { title = "Fixed", items = {
            { 0, "The quest tracker no longer stops refreshing if a layout pass hits an error." },
        } },
    } },
    { version = "2.1.1", sections = {
        { title = "Fixed", items = {
            { 0, "|cffffffffTaint error on level-up|r: hiding Blizzard's buff and debuff frames no longer reparents them, which caused \"Auras cannot be accessed when secret while tainted\" when Edit Mode refreshed." },
        } },
    } },
    { version = "2.1.0", sections = {
        { title = "New", items = {
            { 0, "|cffffffffThemes apply everywhere|r: Modern, Gloss, Classic and Flat now restyle every Tempus panel and status bar (unit, party and raid frames, nameplates, action bars, minimap, info bar, skinned windows) live, not just buffs. Class, dispel and target highlight edges stay visible in every theme." },
            { 0, "|cffffffffWhat's new page|r in the settings window (General), showing this changelog." },
            { 0, "|cffffffffQuest log search|r: a search box over the quest list that tolerates typos and matches zone names, a Zones button to hide whole zones, and Reset." },
            { 0, "|cffffffffQuest tracker zones and search|r: tracked quests are grouped under zone headers that fold (remembered per character), plus a fuzzy search box at the top of the tracker." },
            { 0, "|cffffffffStock skin|r (Skins page): Blizzard's own look for windows, tooltips, chat and the tracker, with all Tempus features kept." },
            { 0, "|cffffffffNameplates|r" },
            { 1, "A replacement for Blizzard's plates: threat colours by role, execute-range tint and a target glow." },
            { 1, "Cast bars that show when a cast can be interrupted, and alerts for spells on your watch list." },
            { 1, "Your debuffs, purgeable buffs and crowd control." },
            { 0, "|cffffffffCon on nameplates|r: a con-coloured strip, relative level, elite/rare/boss pips or an optional 1-5 danger rating, and grey mobs shrunk and faded." },
            { 0, "|cffffffffParty & Raid frames|r" },
            { 1, "Secure group headers, range fading, incoming heals and absorbs." },
            { 1, "Dispellable debuffs with a coloured tint, your HoTs with timers, and role, leader, ready-check and aggro indicators." },
            { 0, "|cffffffffClick-casting|r on party and raid frames, with starting bindings for Druid, Priest, Shaman and Paladin, and a preview that explains each click." },
            { 0, "|cffffffffPreviews|r: sample nameplates and group frames on their settings pages, plus on-screen sample party/raid frames for arranging them solo." },
            { 0, "|cffffffffAccent colour|r: six to choose from (Appearance)." },
            { 0, "The installer presets now cover nameplates and group frames." },
        } },
        { title = "Fixed", items = {
            { 0, "The panel behind the quest tracker now stays the height of its content when sections change, zones fold or the tracker collapses." },
            { 0, "Target frame auras duplicated on every retarget." },
            { 0, "Spellbook category tabs lost their icons." },
            { 0, "Quest and book text is dark brown on parchment instead of light grey." },
            { 0, "The unit frames' \"by health\" colour never reached green." },
            { 0, "Settings pages could stop scrolling partway down." },
        } },
        { title = "Changed", items = {
            { 0, "New Tempus logo (a clock whose hands form a T) in the AddOns list, settings, installer and minimap button, replacing the pocket-watch icon." },
            { 0, "Developer probing is off by default (|cff9fd6ff/tempus probe|r to turn it on, |cff9fd6ff/tempus probe off|r to clear it)." },
            { 0, "Tempus UI is now published under an All Rights Reserved license (see LICENSE): free to download and play with; redistribution or reuse needs permission." },
        } },
    } },
}
