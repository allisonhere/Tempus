local _, T = ...

-- The trainers the site lists as teaching every rank (Apprentice to Artisan); the same people for each later rank.
local HORDE = {
    { name = "Makaru", zone = "Orgrimmar", map = 1454, x = 73.1, y = 26.3, note = "Valley of Honor." },
    { name = "Brek Stonehoof", zone = "Thunder Bluff", map = 1456, x = 34.5, y = 57.7, note = "Stonehoof Geology shop on the lower rise." },
    { name = "Brom Killian", zone = "Undercity", map = 1458, x = 56, y = 37.1, note = "War Quarter." },
    { name = "Krunn", zone = "Durotar", map = 1411, x = 51.9, y = 40.9, note = "By the forge in the northwest corner of Razor Hill." },
    { name = "Johan Focht", zone = "Silverpine Forest", map = 1421, x = 43.4, y = 40.5, note = "Down the stairs in the crypt at The Sepulcher." },
}
local ALLIANCE = {
    { name = "Geofram Bouldertoe", zone = "Ironforge", map = 1455, x = 50.2, y = 26.1, note = "Deepmountain Mining Guild shop, north side of The Great Forge." },
    { name = "Gelman Stonehand", zone = "Stormwind City", map = 1453, x = 59.1, y = 37.8, note = "Upstairs in the Stonehand Mining shop, Dwarven District." },
    { name = "Kurdram Stonehammer", zone = "Darkshore", map = 1439, x = 38.2, y = 41, note = "Outside by the forge in the north of Auberdine." },
    { name = "Dank Drizzlecut", zone = "Dun Morogh", map = 1426, x = 69.3, y = 55.3, note = "Gol'Bolar Quarry." },
    { name = "Yarr Hammerstone", zone = "Dun Morogh", map = 1426, x = 50, y = 50.3, note = "Downstairs in a building at Steelgrill's Depot, northeast of Kharanos." },
    { name = "Matt Johnson", zone = "Duskwood", map = 1431, x = 74.2, y = 49.6, note = "Darkshire, outside behind the blacksmith building." },
    { name = "Brock Stoneseeker", zone = "Loch Modan", map = 1432, x = 37.2, y = 47.8, note = "Thelsamar, in the mining building two buildings east of the inn." },
}
local NEUTRAL = {
    { name = "Grungle", zone = "Riverglades", map = 2548, x = 77.8, y = 52, note = "Powderfuse Port." },
    { name = "Pikkle", zone = "Tanaris", map = 1446, x = 51.1, y = 28.1, note = "Inside a small house in Gadgetzan." },
    { name = "Halavuul Cragwind", zone = "Zephras Isle", map = 2521, x = 65.5, y = 80.5, note = "Valanaar." },
    { name = "Messana Crestwind", zone = "Zephras Isle", map = 2521, x = 44.8, y = 44.5, note = "Shen'dar Village." },
}
T.Professions.Guides.Add("Mining", {
    url = "https://www.wow-professions.com/forever/mining-leveling-guide",
    notes = {
        "Mining feeds Blacksmithing and Engineering.",
        "Find Minerals is learned with Mining but starts turned off. It turns off on every death, and only one kind of tracking can be active, so minerals and herbs cannot be tracked together.",
        "Glove enchants: Enchant Gloves - Mining gives +2, Enchant Gloves - Advanced Mining gives +5. Both come from an enchanter.",
        "Goblin Mining Helmet: +5, made by Engineers, needs Engineering 205 to wear. Twilight Mine Light: +4, reward of the quest A Miner Problem in the Riverglades.",
        "Miner's Cape: +2, dropped by Miner Johnson in The Deadmines. Smelting Pants (Gilnid, The Deadmines) give no skill but smelt Copper, Tin, Bronze and Silver 25% faster.",
        "With +5 Mining you can mine Iron Deposits at 120 instead of 125 and skip the last slow points of Tin.",
    },
    materials = {
        { from = 1, to = 175, note = "For the smelting path. Enough for about 9 players in 10, since yellow and green smelts do not always give a point.",
          items = {
              { id = 2770, count = 140, name = "Copper Ore" },
              { id = 2771, count = 70, name = "Tin Ore" },
              { id = 2775, count = 43, name = "Silver Ore" },
              { id = 2772, count = 20, name = "Iron Ore" },
              { id = 2776, count = 25, name = "Gold Ore" },
          } },
    },
    recipes = {
        { id = 247840, name = "Mining for Dummies", skill = 1, source = "Reward choice of the quest Harvesting Windstones in Thendal Village, Zephras Isle",
          note = "Teaches Mining, so no trainer is needed when starting on Zephras Isle." },
    },
    trainers = {
        note = "Every capital except Darnassus has a trainer. City guards can mark the trainer on your map. Some starting zone trainers teach only up to 75.",
        start = {
            Horde = {
                { zone = "Orgrimmar", npcs = { { name = "Makaru", zone = "Orgrimmar", map = 1454, x = 73.1, y = 26.3 } } },
                { zone = "Undercity", npcs = { { name = "Brom Killian", zone = "Undercity", map = 1458, x = 56, y = 37.1 } } },
                { zone = "Thunder Bluff", npcs = { { name = "Brek Stonehoof", zone = "Thunder Bluff", map = 1456, x = 34.5, y = 57.7 } } },
                { zone = "Durotar", npcs = {
                    { name = "Norzsh", zone = "Durotar", map = 1411, x = 40.5, y = 68.1, note = "Valley of Trials; teaches only up to 75." },
                    { name = "Krunn", zone = "Durotar", map = 1411, x = 51.9, y = 40.9, note = "Razor Hill." },
                } },
                { zone = "Mulgore", npcs = {
                    { name = "Vartha Rockmane", zone = "Mulgore", map = 1412, x = 44.3, y = 78.4, note = "Camp Narache; teaches only up to 75." },
                    { name = "Brek Stonehoof", zone = "Thunder Bluff", map = 1456, x = 34.5, y = 57.7 },
                } },
                { zone = "Tirisfal Glades", npcs = {
                    { name = "Walter Mason", zone = "Tirisfal Glades", map = 1420, x = 32.2, y = 65.8, note = "Deathknell; teaches only up to 75." },
                    { name = "Brom Killian", zone = "Undercity", map = 1458, x = 56, y = 37.1 },
                } },
            },
            Alliance = {
                { zone = "Stormwind City", npcs = { { name = "Gelman Stonehand", zone = "Stormwind City", map = 1453, x = 59.1, y = 37.8 } } },
                { zone = "Ironforge", npcs = { { name = "Geofram Bouldertoe", zone = "Ironforge", map = 1455, x = 50.2, y = 26.1 } } },
                { zone = "Darnassus", note = "No trainer here; the closest is in Auberdine, Darkshore.",
                  npcs = { { name = "Kurdram Stonehammer", zone = "Darkshore", map = 1439, x = 38.2, y = 41, note = "Auberdine." } } },
                { zone = "Elwynn Forest", npcs = {
                    { name = "Kelsey Fargo", zone = "Elwynn Forest", map = 1429, x = 47.2, y = 32.2, note = "Teaches only up to 75." },
                    { name = "Gelman Stonehand", zone = "Stormwind City", map = 1453, x = 59.1, y = 37.8 },
                } },
                { zone = "Dun Morogh", npcs = {
                    { name = "Sally Swiftwrench", zone = "Dun Morogh", map = 1426, x = 28.8, y = 67.8, note = "Teaches only up to 75." },
                    { name = "Yarr Hammerstone", zone = "Dun Morogh", map = 1426, x = 50, y = 50.3, note = "Steelgrill's Depot." },
                    { name = "Dank Drizzlecut", zone = "Dun Morogh", map = 1426, x = 69.3, y = 55.3, note = "Gol'Bolar Quarry." },
                } },
                { zone = "Teldrassil", npcs = {
                    { name = "Fanorran Stilloak", zone = "Teldrassil", map = 1438, x = 58.2, y = 41.5, note = "Aldrassil in Shadowglen; teaches only up to 75." },
                    { name = "Kurdram Stonehammer", zone = "Darkshore", map = 1439, x = 38.2, y = 41, note = "Auberdine." },
                } },
            },
            Both = {
                { zone = "Zephras Isle", note = "No trainer in Thendal Village. Take Mining for Dummies as the reward of the early quest Harvesting Windstones; it teaches Mining.",
                  npcs = {
                    { name = "Halavuul Cragwind", zone = "Zephras Isle", map = 2521, x = 65.5, y = 80.5, note = "Valanaar." },
                    { name = "Messana Crestwind", zone = "Zephras Isle", map = 2521, x = 44.8, y = 44.5, note = "Shen'dar Village." },
                } },
            },
        },
        ranks = {
            { rank = "Journeyman", note = "Needs Mining 50; raises the cap to 150. The junior trainers in the starting zones teach only Apprentice (up to 75).",
              Horde = HORDE, Alliance = ALLIANCE, Both = NEUTRAL },
            { rank = "Expert", note = "Needs Mining 125; raises the cap to 225.", Horde = HORDE, Alliance = ALLIANCE, Both = NEUTRAL },
            { rank = "Artisan", note = "Needs Mining 200; raises the cap to 300.", Horde = HORDE, Alliance = ALLIANCE, Both = NEUTRAL },
        },
    },
    steps = {
        { from = 1, to = 65, title = "Smelting",
          make = { { spell = 2657, name = "Smelt Copper", count = 140, mats = { { id = 2770, count = 140, name = "Copper Ore" } } } },
          note = "Buying ore and smelting it skips most of the first 175 points. Keep 70 Copper Bars for Bronze." },
        { from = 1, to = 65, title = "Mining", gather = { "Copper Ore" },
          zones = {
              Horde = {
                  { zone = "Durotar", best = true, note = "One or two laps of the zone give enough ore to reach 65 with smelting. Smelt at Razor Hill after each lap." },
                  { zone = "Mulgore", note = "A cave with 5 Copper Veins that respawn very fast and a drop at the end back to the start. Forge and anvil at the Bael'dun Digsite to the north; the dwarves are hostile." },
                  { zone = "Tirisfal Glades", note = "Two routes; the east side of the zone has fewer quest hubs and so fewer players. Smelt at Brill after each lap." },
              },
              Alliance = {
                  { zone = "Elwynn Forest", best = true, note = "The cave respawns fast enough to stay inside if your level allows it; the outdoor veins also respawn quickly. Smelt at Goldshire after each lap." },
                  { zone = "Dun Morogh", note = "Loop outdoors; the cave is optional because veins outside respawn fast. Smelt at Kharanos after each lap." },
                  { zone = "Teldrassil", note = "Two caves with very fast respawns; you can stay inside them. No forge in the zone: the closest is at the Warrior's Terrace in Darnassus." },
              },
              Both = {
                  { zone = "Zephras Isle", note = "Veins respawn very fast near the start, so a short loop is enough without a mount. Smelt at Shen'dar Village after each lap." },
              },
          },
          npcs = {
              { name = "Norzsh", zone = "Durotar", map = 1411, x = 40.5, y = 68.1, faction = "Horde", note = "Valley of Trials." },
              { name = "Flakk", zone = "Durotar", map = 1411, x = 53, y = 42, faction = "Horde", note = "Razor Hill." },
              { name = "Vartha Rockmane", zone = "Mulgore", map = 1412, x = 44.3, y = 78.4, faction = "Horde", note = "Camp Narache." },
              { name = "Wunna Darkmane", zone = "Mulgore", map = 1412, x = 45.5, y = 61.8, faction = "Horde", note = "Bloodhoof Village." },
              { name = "Walter Mason", zone = "Tirisfal Glades", map = 1420, x = 32.2, y = 65.8, faction = "Horde", note = "Deathknell." },
              { name = "Abigail Shiel", zone = "Tirisfal Glades", map = 1420, x = 61, y = 52.4, faction = "Horde", note = "Brill." },
              { name = "Gorina", zone = "Orgrimmar", map = 1454, x = 73.2, y = 26.6, faction = "Horde", note = "Valley of Honor." },
              { name = "Elizabeth Van Talen", zone = "Undercity", map = 1458, x = 75.8, y = 73.9, faction = "Horde", note = "Rogues' Quarter." },
              { name = "Kurm Stonehoof", zone = "Thunder Bluff", map = 1456, x = 34.5, y = 56.9, faction = "Horde" },
              { name = "Brother Danil", zone = "Elwynn Forest", map = 1429, x = 47.5, y = 41.6, faction = "Alliance", note = "Northshire Valley." },
              { name = "Tharynn Bouden", zone = "Elwynn Forest", map = 1429, x = 41.9, y = 67.1, faction = "Alliance", note = "Goldshire." },
              { name = "Thrawn Boltar", zone = "Dun Morogh", map = 1426, x = 45.3, y = 51.5, faction = "Alliance", note = "Kharanos." },
              { name = "Fanorran Stilloak", zone = "Teldrassil", map = 1438, x = 58.2, y = 41.5, faction = "Alliance", note = "Aldrassil in Shadowglen." },
              { name = "Narret Shadowgrove", zone = "Teldrassil", map = 1438, x = 55.3, y = 57.1, faction = "Alliance", note = "Dolanaar." },
              { name = "Brooke Stonebraid", zone = "Stormwind City", map = 1453, x = 59.3, y = 37.5, faction = "Alliance", note = "Dwarven District." },
              { name = "Thurgrum Deepforge", zone = "Ironforge", map = 1455, x = 51.5, y = 42.9, faction = "Alliance", note = "The Great Forge." },
              { name = "Mythrin'dir", zone = "Darnassus", map = 1457, x = 61, y = 18.2, faction = "Alliance" },
              { name = "Uualia Suncrest", zone = "Zephras Isle", map = 2521, x = 42.8, y = 24.5, note = "Thendal Village." },
              { name = "Belandiel Farflight", zone = "Zephras Isle", map = 2521, x = 44.8, y = 45.1, note = "Shen'dar Village." },
          },
          note = "Buy a Mining Pick (item 2901) from one of these vendors first. It only has to be in your bags, not equipped. Smelt the Copper Ore you mine to reach 65." },
        { from = 65, to = 75, title = "Smelting",
          make = { { spell = 3304, name = "Smelt Tin", count = 70, mats = { { id = 2771, count = 70, name = "Tin Ore" } } } },
          note = "Turns gray at 75, but smelt all 70: the Tin Bars are needed for Bronze." },
        { from = 65, to = 125, title = "Mining", gather = { "Tin Ore", "Copper Ore", "Silver Ore" },
          zones = {
              Both = {
                  { zone = "Wetlands", note = "Best pick for Alliance. A cave full of Tin Veins and Incendicite Mineral Veins with very fast respawns. Mobs are about level 20 and respawn quickly, so be well above them." },
                  { zone = "Silverpine Forest", note = "Best pick for Horde. A cave with 3 vein spawn points that respawn in about 2 minutes. Mobs are level 21-22 and respawn quickly, so be well above them." },
                  { zone = "Westfall", note = "A cave with several fast-respawning Tin Veins, plus more veins outside. Mobs are level 13-15 and respawn quickly." },
                  { zone = "Hillsbrad Foothills", note = "Best pick for Horde along with Silverpine. Open-world route around a Horde town, so untested for Alliance. Popular area with more competition." },
                  { zone = "The Barrens", note = "Mobs are level 22-26, so come at a higher level. Veins respawn fast." },
                  { zone = "Ashenvale", note = "A simple open-world route in a popular area, so expect competition." },
                  { zone = "Stonetalon Mountains", note = "Usually quiet, but there are few veins if someone else is mining. An Iron Deposit you cannot mine yet sometimes spawns in place of a Tin Vein." },
              },
          },
          note = "Learn Journeyman Mining first (needs Mining 50). Tin Veins need 65, Silver Veins 75. Smelt your Copper and Tin into Bronze before leaving: Bronze stops giving points near 105." },
        { from = 75, to = 105, title = "Smelting",
          make = { { spell = 2659, name = "Smelt Bronze", count = 70, mats = { { count = 70, name = "Copper Bar" }, { count = 70, name = "Tin Bar" } } } },
          note = "Uses the Copper Bars and Tin Bars from the earlier steps. Expect to end between 100 and 110." },
        { from = 105, to = 120, title = "Smelting",
          make = { { spell = 2658, name = "Smelt Silver", count = 43, mats = { { id = 2775, count = 43, name = "Silver Ore" } } } },
          note = "Stop at 120. Compare Silver Ore and Silver Bar prices first; this part can be expensive." },
        { from = 120, to = 125, title = "Smelting path: mine Tin", gather = { "Tin Ore" },
          make = { { spell = 2658, name = "Smelt Silver", alt = true, count = 60, mats = { { id = 2775, count = 60, name = "Silver Ore" } } } },
          note = "Mine in a 65-125 zone. Smelt Silver rarely gives a point past 120; smelting instead could take about 60 more Silver Ore. With +5 Mining, mine Iron Deposits from 120." },
        { from = 125, to = 138, title = "Smelting",
          make = { { spell = 3307, name = "Smelt Iron", count = 20, mats = { { id = 2772, count = 20, name = "Iron Ore" } } } },
          note = "Learn Expert Mining first (needs Mining 125). You should end near 138." },
        { from = 125, to = 175, title = "Mining", gather = { "Iron Ore", "Tin Ore", "Gold Ore" },
          zones = {
              Both = {
                  { zone = "Riverglades", best = true, note = "Full of Iron Deposits. Best for a higher level character or one with a mount." },
                  { zone = "Thousand Needles", best = true, note = "The safest route for a character around level 30." },
                  { zone = "Arathi Highlands", note = "4 caves; go to the end of each, since not all veins show from the entrance. At low level skip the caves, and as Alliance pass south of Hammerfall." },
                  { zone = "Desolace" },
              },
          },
          note = "Learn Expert Mining first (needs Mining 125). Iron Deposits need 125, Gold Veins 155. Optional: smelt about 20 Iron Ore before leaving, and Gold Ore from 155." },
        { from = 138, to = 155, title = "Smelting path: mine Iron", gather = { "Iron Ore" },
          note = "No smelting recipe gives points from 140 to 155. Mine Iron Deposits in a 125-175 zone until 155." },
        { from = 155, to = 175, title = "Smelting",
          make = { { spell = 3308, name = "Smelt Gold", count = 25, mats = { { id = 2776, count = 25, name = "Gold Ore" } } } },
          note = "Learn Smelt Gold from your trainer at 155. It gives a point every time until 170, so 25 ore ends near 177. Compare Gold Ore and Gold Bar prices first." },
        { from = 175, to = 245, title = "Mining", gather = { "Mithril Ore", "Truesilver Ore" },
          zones = {
              Both = {
                  { zone = "The Hinterlands", note = "One stretch of the route is full of level 62 elites; skip it at lower level. The cave may also be too hard, depending on gear and class." },
                  { zone = "Tanaris", note = "Below level 60, skip the 4 caves." },
              },
          },
          note = "Mithril Deposits need 175, Truesilver Deposits 230. Learn Artisan Mining at 200 to train past 225." },
        { from = 245, to = 275, title = "Mining", gather = { "Mithril Ore", "Truesilver Ore", "Thorium Ore" },
          zones = {
              Both = {
                  { zone = "Un'Goro Crater", note = "Two caves hold 2-3 veins each. The southern cave is risky at lower level." },
                  { zone = "Blasted Lands", note = "Both caves are packed with mobs: for geared level 60s or stealth classes. The Garrison Armory mine is hard to navigate, and Alliance cannot mine inside it." },
                  { zone = "Felwood", note = "One small cave usually has 2 veins and few mobs. Skip the two caves at Jaedenar, especially Shadow Hold, unless you have stealth." },
              },
          },
          note = "Small Thorium Veins need 245." },
        { from = 275, to = 300, title = "Mining", gather = { "Thorium Ore", "Mithril Ore" },
          zones = {
              Both = {
                  { zone = "Un'Goro Crater", note = "Nearly the same route as for 245-275, now with Rich Thorium Veins." },
                  { zone = "Eastern Plaguelands", note = "One stretch is full of level 57-58 elites. Skip it with weak gear unless you have stealth; with practice you pull only a few." },
                  { zone = "Winterspring", note = "Two caves with manageable mobs, and a gorge patrolled by elites that you can mostly pass without aggro." },
                  { zone = "Darkwhisper Gorge", note = "In Winterspring, full of elites; easiest for Hunters with Feign Death. The repeatable Everlook quest Shroud of the Winter Wilds gives 3 potions that shrink aggro range." },
                  { zone = "Burning Steppes", note = "Two caves are full of level 50 mobs; skip them at lower level." },
              },
          },
          note = "Rich Thorium Veins need 275." },
    },
})
