local _, T = ...
T.Professions.Guides.Add("Alchemy", {
    url = "https://www.wow-professions.com/forever/alchemy-leveling-guide",
    notes = {
        "Pairs well with Herbalism: picking the herbs yourself saves buying them.",
        "Apprentice Alchemy has no level requirement.",
        "Healing potions belong to First Aid in Forever, so none are used here.",
        "With the Working Overtime legacy perk you need fewer crafts in yellow and green steps; past 225 buy materials in small batches.",
        "Empty, Leaded and Crystal Vials come from Alchemy Supply and Trade Supply vendors; most trainers have one nearby.",
        "Master Mycologist Shurome in Felwood teaches both Expert and Artisan, so from level 35 you can go from 150 to 300 beside him.",
    },
    materials = {
        { from = 1, to = 150, note = "Amounts are estimates; yellow recipes do not always give a point.",
          items = {
              { id = 2447, count = 83, name = "Peacebloom" },
              { id = 765, count = 55, name = "Silverleaf" },
              { id = 785, count = 55, name = "Mageroyal" },
              { id = 2449, count = 46, name = "Earthroot" },
              { id = 2450, count = 60, name = "Briarthorn" },
              { id = 3820, count = 10, name = "Stranglekelp" },
              { id = 6359, count = 40, name = "Firefin Snapper" },
              { id = 3371, count = 155, name = "Empty Vial", vendor = true },
          } },
        { from = 150, to = 225,
          items = {
              { id = 3820, count = 71, name = "Stranglekelp" },
              { id = 3356, count = 51, name = "Kingsblood" },
              { id = 3357, count = 36, name = "Liferoot" },
              { id = 3372, count = 90, name = "Leaded Vial", vendor = true },
          } },
        { from = 225, to = 300,
          note = "Optional for the Philosopher's Stone: 4 Iron Bar, 1 Black Vitriol, 4 Purple Lotus, 4 Firebloom.",
          items = {
              { id = 3357, count = 31, name = "Liferoot" },
              { id = 3820, count = 31, name = "Stranglekelp" },
              { id = 3358, count = 5, name = "Khadgar's Whisker" },
              { id = 8838, count = 63, name = "Sungrass" },
              { id = 3821, count = 19, name = "Goldthorn" },
              { id = 8839, count = 5, name = "Blindweed" },
              { id = 13422, count = 47, name = "Stonescale Eel" },
              { id = 3372, count = 80, name = "Leaded Vial", vendor = true },
              { id = 8925, count = 70, name = "Crystal Vial", vendor = true },
          } },
    },
    recipes = {
        { id = 5640, name = "Recipe: Rage Potion", source = "Limited supply vendors or the Auction House",
          npcs = {
              { name = "Hagrus", zone = "Orgrimmar", map = 1454, x = 46, y = 45.9, faction = "Horde" },
              { name = "Ranik", zone = "The Barrens", map = 1413, x = 61.9, y = 38.7, note = "In Ratchet." },
              { name = "Xandar Goodbeard", zone = "Loch Modan", map = 1432, x = 82.6, y = 63.3, faction = "Alliance" },
          },
          note = "Optional; only for the alternative at 70-90. Limited supply, so it may be sold out." },
        { id = 6057, name = "Recipe: Nature Protection Potion", skill = 190, cost = "20s", source = "Vendors",
          npcs = {
              { name = "Alchemist Pestlezugg", zone = "Tanaris", map = 1446, x = 50.9, y = 27, note = "In Gadgetzan." },
              { name = "Glyx Brewright", zone = "Stranglethorn Vale", map = 1434, x = 28.1, y = 78, note = "In Booty Bay; go here if you are below level 35." },
              { name = "Logannas", zone = "Feralas", map = 1444, x = 32.6, y = 44, faction = "Alliance", note = "In Feathermoon Stronghold, next to the Artisan trainer." },
              { name = "Bronk", zone = "Feralas", map = 1444, x = 76.1, y = 43.3, faction = "Horde", note = "In Camp Mojache." },
          },
          note = "Binds when picked up: buy it on the character that levels Alchemy." },
        { id = 9303, name = "Recipe: Philosopher's Stone", skill = 225, cost = "80s", source = "Alchemist Pestlezugg",
          npcs = { { name = "Alchemist Pestlezugg", zone = "Tanaris", map = 1446, x = 50.9, y = 27 } },
          note = "Not needed for leveling; the stone is required for every transmute." },
        { id = 12958, name = "Recipe: Transmute Arcanite", skill = 275, cost = "5g", source = "Alchemist Pestlezugg",
          npcs = { { name = "Alchemist Pestlezugg", zone = "Tanaris", map = 1446, x = 50.9, y = 27 } },
          note = "Not needed for leveling. 47 hour cooldown; turns a Thorium Bar and an Arcane Crystal into an Arcanite Bar." },
        { id = 9304, name = "Recipe: Transmute Iron to Gold", source = "Alchemist Pestlezugg",
          npcs = { { name = "Alchemist Pestlezugg", zone = "Tanaris", map = 1446, x = 50.9, y = 27 } },
          note = "Optional; only for leveling with transmutes from 225 to 240." },
        { id = 9305, name = "Recipe: Transmute Mithril to Truesilver", source = "Alchemist Pestlezugg",
          npcs = { { name = "Alchemist Pestlezugg", zone = "Tanaris", map = 1446, x = 50.9, y = 27 } },
          note = "Optional; only for leveling with transmutes from 225 to 240." },
        { id = 13478, name = "Recipe: Elixir of Superior Defense", skill = 265, cost = "1g 30s", source = "Alchemy supply vendors",
          npcs = {
              { name = "Kor'geld", zone = "Orgrimmar", map = 1454, x = 55.9, y = 33.6, faction = "Horde" },
              { name = "Soolie Berryfizz", zone = "Ironforge", map = 1455, x = 66.5, y = 55, faction = "Alliance" },
          },
          note = "Despite its name, it teaches Elixir of Greater Defense." },
        { id = 13490, name = "Recipe: Greater Stoneshield Potion", source = "Auction House",
          note = "Optional; only for the alternative at 280-300." },
    },
    trainers = {
        note = "Every capital has a trainer; a city guard can mark it on your map. Mulgore and Dun Morogh have none.",
        start = {
            Horde = {
                { zone = "Orgrimmar", npcs = { { name = "Whuut", zone = "Orgrimmar", map = 1454, x = 55.8, y = 33.1 } } },
                { zone = "Undercity", npcs = { { name = "Doctor Martin Felben", zone = "Undercity", map = 1458, x = 46.7, y = 74.5 } } },
                { zone = "Thunder Bluff", npcs = { { name = "Kray", zone = "Thunder Bluff", map = 1456, x = 46.8, y = 34.4 } } },
                { zone = "Durotar", npcs = { { name = "Miao'zan", zone = "Durotar", map = 1411, x = 55.4, y = 74, note = "In Sen'jin Village." } } },
                { zone = "Mulgore", note = "No trainer here; go to the middle rise in Thunder Bluff.",
                  npcs = { { name = "Kray", zone = "Thunder Bluff", map = 1456, x = 46.8, y = 34.4 } } },
                { zone = "Tirisfal Glades",
                  npcs = { { name = "Carolai Anise", zone = "Tirisfal Glades", map = 1420, x = 59.5, y = 52.2, note = "Small house at the north-west end of Brill." } } },
            },
            Alliance = {
                { zone = "Stormwind City", npcs = { { name = "Tel'Athir", zone = "Stormwind City", map = 1453, x = 55.6, y = 85.6 } } },
                { zone = "Ironforge", npcs = { { name = "Vosur Brakthel", zone = "Ironforge", map = 1455, x = 66.5, y = 55.4 } } },
                { zone = "Darnassus", npcs = { { name = "Milla Fairancora", zone = "Darnassus", map = 1457, x = 55.3, y = 22.8 } } },
                { zone = "Elwynn Forest",
                  npcs = { { name = "Alchemist Mallory", zone = "Elwynn Forest", map = 1429, x = 39.9, y = 48.3, note = "Cottage in the hills between Stormwind and Northshire." } } },
                { zone = "Dun Morogh", note = "No trainer here; go to Tinker Town in Ironforge.",
                  npcs = { { name = "Vosur Brakthel", zone = "Ironforge", map = 1455, x = 66.5, y = 55.4 } } },
                { zone = "Teldrassil",
                  npcs = { { name = "Cyndra Kindwhisper", zone = "Teldrassil", map = 1438, x = 57.6, y = 60.7, note = "Small house east of the inn in Dolanaar." } } },
            },
            Both = {
                { zone = "Zephras Isle", npcs = {
                    { name = "Iaadaria Bitterwind", zone = "Zephras Isle", map = 2521, x = 66.3, y = 79.5, note = "In Valanaar." },
                    { name = "Valiena Swiftgale", zone = "Zephras Isle", map = 2521, x = 59.2, y = 76.2, note = "In Valanaar." },
                    { name = "Nyassa Swiftdraught", zone = "Zephras Isle", map = 2521, x = 43.7, y = 43.4, note = "In Shen'dar Village." },
                } },
            },
        },
        ranks = {
            { rank = "Journeyman", note = "Needed past 75. Needs level 10; costs 5 silver.",
              Horde = {
                  { name = "Yelmak", zone = "Orgrimmar", map = 1454, x = 56.7, y = 33 },
                  { name = "Doctor Marsh", zone = "Undercity", map = 1458, x = 51.3, y = 74.1 },
                  { name = "Bena Winterhoof", zone = "Thunder Bluff", map = 1456, x = 46.6, y = 33.2 },
              },
              Alliance = {
                  { name = "Lilyssia Nightbreeze", zone = "Stormwind City", map = 1453, x = 55.7, y = 86.1 },
                  { name = "Tally Berryfizz", zone = "Ironforge", map = 1455, x = 66.6, y = 55.3 },
                  { name = "Sylvanna Forestmoon", zone = "Darnassus", map = 1457, x = 56.1, y = 24.1 },
              } },
            { rank = "Expert", note = "Needed past 150. Needs level 20; costs 50 silver. These trainers also teach Mana Potion.",
              Horde = { { name = "Doctor Herbert Halsey", zone = "Undercity", map = 1458, x = 47.9, y = 73.1 } },
              Alliance = { { name = "Ainethil", zone = "Darnassus", map = 1457, x = 54.9, y = 24 } },
              Both = { { name = "Master Mycologist Shurome", zone = "Felwood", map = 1448, x = 51.5, y = 82, note = "Also teaches Artisan." } } },
            { rank = "Artisan", note = "Needed past 225. Needs level 35; costs 5 gold. These trainers teach every recipe from 235 to 265.",
              Horde = { { name = "Rogvar", zone = "Swamp of Sorrows", map = 1435, x = 48.5, y = 55.8, note = "In Stonard." } },
              Alliance = { { name = "Kylanna Windwhisper", zone = "Feralas", map = 1444, x = 32.6, y = 43.8, note = "In Feathermoon Stronghold." } },
              Both = { { name = "Master Mycologist Shurome", zone = "Felwood", map = 1448, x = 51.5, y = 82, note = "Talks to you before skill 200, unlike most Artisan trainers." } } },
        },
    },
    steps = {
        { from = 1, to = 11,
          make = { { spell = 1245250, name = "Elixir of Minor Force", count = 10, mats = {
              { id = 765, count = 10, name = "Silverleaf" }, { id = 3371, count = 10, name = "Empty Vial" } } } },
          npcs = {
              { name = "Algernon", zone = "Undercity", map = 1458, x = 51.8, y = 74.5, faction = "Horde", note = "Closest vial vendor in Undercity." },
              { name = "Narret Shadowgrove", zone = "Teldrassil", map = 1438, x = 55.3, y = 57.1, faction = "Alliance", note = "Vial vendor in Dolanaar." },
          },
          note = "Buy the vials from an Alchemy Supply or Trade Supply vendor; most trainers have one nearby." },
        { from = 11, to = 56,
          make = { { spell = 7183, name = "Elixir of Minor Defense", count = 45, mats = {
              { id = 765, count = 45, name = "Silverleaf" }, { id = 2447, count = 45, name = "Peacebloom" }, { id = 3371, count = 45, name = "Empty Vial" } } } } },
        { from = 56, to = 70,
          make = { { spell = 2331, name = "Minor Mana Potion", count = 15, mats = {
              { id = 785, count = 15, name = "Mageroyal" }, { id = 2447, count = 15, name = "Peacebloom" }, { id = 3371, count = 15, name = "Empty Vial" } } } } },
        { from = 70, to = 90,
          make = {
              { spell = 2334, name = "Elixir of Minor Fortitude", count = 23, mats = {
                  { id = 2449, count = 46, name = "Earthroot" }, { id = 2447, count = 23, name = "Peacebloom" }, { id = 3371, count = 23, name = "Empty Vial" } } },
              { spell = 6617, name = "Rage Potion", count = 20, alt = true, mats = {
                  { count = 20, name = "Sharp Claw" }, { id = 2450, count = 20, name = "Briarthorn" }, { id = 3371, count = 20, name = "Empty Vial" } },
                note = "Orange until 90, so fewer crafts. Needs Recipe: Rage Potion, a limited supply vendor recipe." },
          },
          npcs = {
              { name = "Hagrus", zone = "Orgrimmar", map = 1454, x = 46, y = 45.9, faction = "Horde", note = "Sells Recipe: Rage Potion." },
              { name = "Ranik", zone = "The Barrens", map = 1413, x = 61.9, y = 38.7, note = "In Ratchet; sells Recipe: Rage Potion." },
              { name = "Xandar Goodbeard", zone = "Loch Modan", map = 1432, x = 82.6, y = 63.3, faction = "Alliance", note = "Sells Recipe: Rage Potion." },
          },
          note = "Learn Journeyman Alchemy first: skill stops at 75 without it." },
        { from = 90, to = 120,
          make = { { spell = 3171, name = "Elixir of Wisdom", count = 30, mats = {
              { id = 785, count = 30, name = "Mageroyal" }, { id = 2450, count = 60, name = "Briarthorn" }, { id = 3371, count = 30, name = "Empty Vial" } } } } },
        { from = 120, to = 130,
          make = { { spell = 3173, name = "Lesser Mana Potion", count = 10, mats = {
              { id = 785, count = 10, name = "Mageroyal" }, { id = 3820, count = 10, name = "Stranglekelp" }, { id = 3371, count = 10, name = "Empty Vial" } } } },
          note = "These still give points until 145, but Fire Oil from 130 costs less and is needed later." },
        { from = 130, to = 150,
          make = { { spell = 7837, name = "Fire Oil", count = 20, mats = {
              { id = 6359, count = 40, name = "Firefin Snapper" }, { id = 3371, count = 20, name = "Empty Vial" } } } },
          note = "Each craft makes 2 oils. Keep 32 of them for the Elixir of Fire Power." },
        { from = 150, to = 166,
          make = { { spell = 7845, name = "Elixir of Fire Power", count = 16, mats = {
              { count = 32, name = "Fire Oil" }, { id = 3356, count = 16, name = "Kingsblood" }, { id = 3372, count = 16, name = "Leaded Vial" } } } },
          note = "Learn Expert Alchemy first: skill stops at 150 without it." },
        { from = 166, to = 195,
          make = { { spell = 3452, name = "Mana Potion", count = 35, mats = {
              { id = 3820, count = 35, name = "Stranglekelp" }, { id = 3356, count = 35, name = "Kingsblood" }, { id = 3372, count = 35, name = "Leaded Vial" } } } },
          note = "Journeyman trainers do not teach this; learn it from an Expert Alchemy trainer." },
        { from = 195, to = 225,
          make = { { spell = 7259, name = "Nature Protection Potion", count = 36, mats = {
              { id = 3357, count = 36, name = "Liferoot" }, { id = 3820, count = 36, name = "Stranglekelp" }, { id = 3372, count = 36, name = "Leaded Vial" } } } },
          npcs = {
              { name = "Alchemist Pestlezugg", zone = "Tanaris", map = 1446, x = 50.9, y = 27, note = "In Gadgetzan; also sells the Philosopher's Stone and transmute recipes." },
              { name = "Glyx Brewright", zone = "Stranglethorn Vale", map = 1434, x = 28.1, y = 78, note = "In Booty Bay." },
              { name = "Logannas", zone = "Feralas", map = 1444, x = 32.6, y = 44, faction = "Alliance", note = "In Feathermoon Stronghold." },
              { name = "Bronk", zone = "Feralas", map = 1444, x = 76.1, y = 43.3, faction = "Horde", note = "In Camp Mojache." },
          },
          note = "Buy the recipe (20s, binds when picked up). At level 35 or higher, get the Philosopher's Stone and Transmute Arcanite recipes in Tanaris on the same trip." },
        { from = 225, to = 235,
          make = {
              { spell = 7259, name = "Nature Protection Potion", count = 31, mats = {
                  { id = 3357, count = 31, name = "Liferoot" }, { id = 3820, count = 31, name = "Stranglekelp" }, { id = 3372, count = 31, name = "Leaded Vial" } },
                note = "Green for the last 5 points." },
              { spell = 11459, name = "Philosopher's Stone", count = 1, mats = {
                  { id = 3575, count = 4, name = "Iron Bar" }, { id = 9262, count = 1, name = "Black Vitriol" },
                  { id = 8831, count = 4, name = "Purple Lotus" }, { id = 4625, count = 4, name = "Firebloom" } },
                note = "Optional, now or later. Must be in your bags for every transmute." },
          },
          note = "Learn Artisan Alchemy first: skill stops at 225 without it." },
        { from = 225, to = 240, title = "Alternative: transmutes",
          make = {
              { spell = 11479, name = "Transmute: Iron to Gold" },
              { spell = 11480, name = "Transmute: Mithril to Truesilver" },
          },
          npcs = { { name = "Alchemist Pestlezugg", zone = "Tanaris", map = 1446, x = 50.9, y = 27, note = "Sells both transmute recipes." } },
          note = "Make the Philosopher's Stone first. Each transmute gives a point and has its own 1 hour cooldown; using both takes about 7 hours. Either one alone also works." },
        { from = 235, to = 240,
          make = { { spell = 11465, name = "Elixir of Greater Intellect", count = 5, mats = {
              { id = 8839, count = 5, name = "Blindweed" }, { id = 3358, count = 5, name = "Khadgar's Whisker" }, { id = 8925, count = 5, name = "Crystal Vial" } } } },
          note = "Expert trainers do not teach this; learn it from an Artisan Alchemy trainer." },
        { from = 240, to = 250,
          make = { { spell = 11467, name = "Elixir of Greater Agility", count = 10, mats = {
              { id = 8838, count = 10, name = "Sungrass" }, { id = 3821, count = 10, name = "Goldthorn" }, { id = 8925, count = 10, name = "Crystal Vial" } } } } },
        { from = 250, to = 260,
          make = { { spell = 17551, name = "Stonescale Oil", count = 47, mats = {
              { id = 13422, count = 47, name = "Stonescale Eel" }, { id = 3372, count = 47, name = "Leaded Vial" } } } },
          note = "Each craft makes 2 oils. Keep all of them for the elixirs at 265." },
        { from = 260, to = 265,
          make = { { spell = 11467, name = "Elixir of Greater Agility", count = 9, mats = {
              { id = 8838, count = 9, name = "Sungrass" }, { id = 3821, count = 9, name = "Goldthorn" }, { id = 8925, count = 9, name = "Crystal Vial" } } } } },
        { from = 265, to = 300,
          make = { { spell = 17554, name = "Elixir of Greater Defense", count = 44, mats = {
              { count = 88, name = "Stonescale Oil" }, { id = 8838, count = 44, name = "Sungrass" }, { id = 8925, count = 44, name = "Crystal Vial" } } } },
          npcs = {
              { name = "Kor'geld", zone = "Orgrimmar", map = 1454, x = 55.9, y = 33.6, faction = "Horde", note = "Sells Recipe: Elixir of Superior Defense." },
              { name = "Soolie Berryfizz", zone = "Ironforge", map = 1455, x = 66.5, y = 55, faction = "Alliance", note = "Sells Recipe: Elixir of Superior Defense." },
          },
          note = "Taught by Recipe: Elixir of Superior Defense (1g 30s). Yellow from 280, so a few more may be needed. Learn Transmute Arcanite at 275 if you bought it." },
        { from = 265, to = 280, title = "Alternative: less Sungrass",
          make = { { spell = 17554, name = "Elixir of Greater Defense", count = 15, mats = {
              { count = 30, name = "Stonescale Oil" }, { id = 8838, count = 15, name = "Sungrass" }, { id = 8925, count = 15, name = "Crystal Vial" } } } },
          note = "Switch to Greater Stoneshield Potion at 280; the two steps together save 29 Sungrass." },
        { from = 280, to = 300, title = "Alternative: less Sungrass",
          make = { { spell = 17570, name = "Greater Stoneshield Potion", count = 21, mats = {
              { count = 63, name = "Stonescale Oil" }, { count = 21, name = "Thorium Ore" }, { id = 8925, count = 21, name = "Crystal Vial" } } } },
          note = "Needs Recipe: Greater Stoneshield Potion from the Auction House." },
    },
})
