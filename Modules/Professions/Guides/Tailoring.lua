local _, T = ...
T.Professions.Guides.Add("Tailoring", {
    url = "https://www.wow-professions.com/forever/tailoring-leveling-guide",
    notes = {
        "Cloth drops from humanoids, so no gathering profession is needed; Tailoring pairs with anything.",
        "Enchanting pairs well: disenchant what you craft and use the dust to level it.",
        "Apprentice Tailoring has no level requirement.",
        "Threads and dyes come from Tailoring Supply vendors near the trainers; shift-click to buy up to 20 at once.",
        "With the Working Overtime legacy perk the recipes stay the same but yellow and green steps need fewer crafts, mostly after 225.",
        "Mooncloth unlocks at 230, has a 4 day cooldown and must be made at a Moonwell.",
    },
    materials = {
        { from = 1, to = 150, note = "Amounts are estimates; yellow recipes do not always give a point.",
          items = {
              { id = 2589, count = 60, name = "Linen Cloth" },
              { id = 2592, count = 111, name = "Wool Cloth" },
              { id = 4306, count = 220, name = "Silk Cloth" },
              { id = 4234, count = 30, name = "Heavy Leather" },
              { id = 4338, count = 115, name = "Mageweave Cloth" },
              { id = 2320, count = 28, name = "Coarse Thread", vendor = true },
              { id = 2321, count = 82, name = "Fine Thread", vendor = true },
              { id = 6260, count = 10, name = "Blue Dye", vendor = true },
          } },
        { from = 150, to = 225, note = "Instead of the 605 Mageweave Cloth you can buy 121 Bolt of Mageweave if that is cheaper.",
          items = {
              { id = 4306, count = 592, name = "Silk Cloth" },
              { id = 4338, count = 605, name = "Mageweave Cloth" },
              { id = 14047, count = 115, name = "Runecloth" },
              { id = 2321, count = 42, name = "Fine Thread", vendor = true },
              { id = 2604, count = 108, name = "Red Dye", vendor = true },
              { id = 4291, count = 98, name = "Silken Thread", vendor = true },
              { id = 8343, count = 44, name = "Heavy Silken Thread", vendor = true },
          } },
        { from = 225, to = 280, note = "Stops at 280: the materials for 280-300 depend on which pattern you can get.",
          items = {
              { id = 14047, count = 1440, name = "Runecloth" },
              { id = 8170, count = 44, name = "Rugged Leather" },
              { id = 14227, count = 39, name = "Ironweb Spider Silk" },
              { id = 14341, count = 74, name = "Rune Thread", vendor = true },
          } },
    },
    recipes = {
        { id = 7089, name = "Pattern: Azure Silk Cloak", source = "Vendors in Hammerfall and Dalaran",
          npcs = {
              { name = "Jun'ha", zone = "Arathi Highlands", map = 1417, x = 72.8, y = 36.5, faction = "Horde", note = "In Hammerfall." },
              { name = "Norvin Alderman", zone = "Alterac Mountains", map = 1416, x = 16, y = 65.6, note = "In Dalaran." },
          },
          note = "Optional, for the cheaper 150-171 alternative. Binds when picked up." },
        { id = 14526, name = "Pattern: Mooncloth", skill = 230, source = "Vendor in Winterspring",
          npcs = { { name = "Qia", zone = "Winterspring", map = 1452, x = 61.2, y = 37.2 } },
          note = "Optional. Not used for leveling; the 4 day cooldown is a source of gold." },
        { id = 14481, name = "Pattern: Runecloth Gloves", skill = 230, cost = "1g 60s", source = "Vendor in Winterspring",
          npcs = { { name = "Qia", zone = "Winterspring", map = 1452, x = 61.2, y = 37.2 } },
          note = "Used from 240. Binds when picked up, so buy it on the tailor." },
        { id = 14484, name = "Pattern: Brightcloth Cloak", source = "Auction House",
          note = "Optional, for the 240-250 alternative if it is cheap." },
        { id = 254124, name = "Pattern: Runecloth Cuffs", skill = 250, cost = "10g", source = "Vendor in Mount Hyjal, or a Horde quest reward",
          npcs = {
              { name = "Pexmit", zone = "Mount Hyjal", note = "Sells the pattern; hard to find." },
              { name = "Kal'tinzan", zone = "Mount Hyjal", faction = "Horde", note = "In Elderwild. Gives the quest Threading a Solution, which rewards the pattern." },
          },
          note = "Binds when picked up, so buy it on the tailor." },
        { id = 14504, name = "Pattern: Runecloth Shoulders", source = "World drop; Auction House",
          note = "Used for 280-300, and from 260 if you cannot get the Cuffs pattern." },
        { name = "Pattern: Wizardweave Turban", source = "Rare; Auction House", note = "Optional alternative for 280-300." },
        { name = "Cenarion Circle patterns (Swarmtender's and Venomspew)", source = "Cenarion Circle vendor in Silithus",
          npcs = { { name = "Mishta", zone = "Silithus", map = 1451, x = 49.9, y = 36.5 } },
          note = "Optional. Gloves need Friendly, Cord and Footpads need Honored. Crafting them needs a Loom." },
    },
    trainers = {
        note = "Every capital has a trainer; ask a guard to have it marked on your map. Durotar, Mulgore, Dun Morogh and Teldrassil have none.",
        start = {
            Horde = {
                { zone = "Orgrimmar", npcs = { { name = "Snang", zone = "Orgrimmar", map = 1454, x = 62.9, y = 49.4 } } },
                { zone = "Undercity", npcs = { { name = "Victor Ward", zone = "Undercity", map = 1458, x = 70.2, y = 29.7 } } },
                { zone = "Thunder Bluff", npcs = { { name = "Vhan", zone = "Thunder Bluff", map = 1456, x = 44.1, y = 44.5 } } },
                { zone = "Durotar", note = "No trainer here; go to the Drag in Orgrimmar.",
                  npcs = { { name = "Snang", zone = "Orgrimmar", map = 1454, x = 62.9, y = 49.4 } } },
                { zone = "Mulgore", note = "No trainer here; go to the middle rise in Thunder Bluff.",
                  npcs = { { name = "Vhan", zone = "Thunder Bluff", map = 1456, x = 44.1, y = 44.5 } } },
                { zone = "Tirisfal Glades", note = "In the small house at Cold Hearth Manor, southwest of Brill.",
                  npcs = { { name = "Bowen Brisboise", zone = "Tirisfal Glades", map = 1420, x = 52.6, y = 55.6 } } },
            },
            Alliance = {
                { zone = "Stormwind City", npcs = { { name = "Lawrence Schneider", zone = "Stormwind City", map = 1453, x = 53.4, y = 81.5 } } },
                { zone = "Ironforge", npcs = { { name = "Uthrar Threx", zone = "Ironforge", map = 1455, x = 43.7, y = 28.2 } } },
                { zone = "Darnassus", npcs = { { name = "Trianna", zone = "Darnassus", map = 1457, x = 63.6, y = 21.3 } } },
                { zone = "Elwynn Forest", note = "In a house at the Eastvale Logging Camp.",
                  npcs = { { name = "Eldrin", zone = "Elwynn Forest", map = 1429, x = 79.3, y = 69 } } },
                { zone = "Dun Morogh", note = "No trainer here; go to the Great Forge in Ironforge.",
                  npcs = { { name = "Uthrar Threx", zone = "Ironforge", map = 1455, x = 43.7, y = 28.2 } } },
                { zone = "Teldrassil", note = "No trainer here; go to the Craftsmen's Terrace in Darnassus.",
                  npcs = { { name = "Trianna", zone = "Darnassus", map = 1457, x = 63.6, y = 21.3 } } },
            },
            Both = {
                { zone = "Zephras Isle", npcs = {
                    { name = "Othesia Evengale", zone = "Zephras Isle", map = 2521, x = 64.3, y = 81.1, note = "In Valanaar." },
                    { name = "Taleen Shimmerthread", zone = "Zephras Isle", map = 2521, x = 44.9, y = 44.2, note = "In Shen'dar Village." },
                } },
            },
        },
        ranks = {
            { rank = "Journeyman", note = "Needed to train past 75. Needs level 10; costs 5 silver.",
              Horde = {
                  { name = "Magar", zone = "Orgrimmar", map = 1454, x = 63.5, y = 50 },
                  { name = "Rhiannon Davis", zone = "Undercity", map = 1458, x = 70.1, y = 30.1 },
                  { name = "Tepa", zone = "Thunder Bluff", map = 1456, x = 44.5, y = 45.4 },
              },
              Alliance = {
                  { name = "Sellandus", zone = "Stormwind City", map = 1453, x = 52.3, y = 83.4 },
                  { name = "Jormund Stonebrow", zone = "Ironforge", map = 1455, x = 43.3, y = 28.9 },
                  { name = "Me'lynn", zone = "Darnassus", map = 1457, x = 63.2, y = 22.3 },
              },
              Both = {
                  { name = "Othesia Evengale", zone = "Zephras Isle", map = 2521, x = 64.3, y = 81.1 },
                  { name = "Taleen Shimmerthread", zone = "Zephras Isle", map = 2521, x = 44.9, y = 44.2 },
              } },
            { rank = "Expert", note = "Needed to train past 150. Needs level 20; costs 50 silver. These two also teach the recipes from 140 to 200.",
              Horde = { { name = "Josef Gregorian", zone = "Undercity", map = 1458, x = 70.8, y = 30.6 } },
              Alliance = { { name = "Georgio Bolero", zone = "Stormwind City", map = 1453, x = 53.3, y = 81.5 } } },
            { rank = "Artisan", note = "Needed to train past 225. Needs level 35; costs 5 gold. These two also teach the recipes from 200 on.",
              Horde = { { name = "Daryl Stack", zone = "Hillsbrad Foothills", map = 1424, x = 63.7, y = 20.8, note = "In Tarren Mill." } },
              Alliance = { { name = "Timothy Worthington", zone = "Dustwallow Marsh", map = 1445, x = 66.2, y = 51.8,
                             note = "In Theramore Isle. Rune Thread is not sold there; bring it along." } } },
        },
    },
    steps = {
        { from = 1, to = 30,
          make = { { spell = 2963, name = "Bolt of Linen Cloth", count = 30, mats = { { id = 2589, count = 60, name = "Linen Cloth" } } } },
          note = "Keep the bolts: the belts use them." },
        { from = 30, to = 55,
          make = { { spell = 8776, name = "Linen Belt", count = 28, mats = {
              { count = 28, name = "Bolt of Linen Cloth" }, { id = 2320, count = 28, name = "Coarse Thread" } } } },
          npcs = { { name = "Abigail Shiel", zone = "Tirisfal Glades", map = 1420, x = 61, y = 52.4, faction = "Horde",
                     note = "Sells Coarse Thread in Brill; the Tirisfal trainer has no supply vendor nearby." } },
          note = "Buy the Coarse Thread from the Tailoring Supply vendor near your trainer." },
        { from = 55, to = 80,
          make = { { spell = 2964, name = "Bolt of Woolen Cloth", count = 37, mats = { { id = 2592, count = 111, name = "Wool Cloth" } } } },
          note = "Learn Journeyman before 75 or the skill stops rising. Keep the bolts for the next two steps." },
        { from = 80, to = 95,
          make = { { spell = 2402, name = "Woolen Cape", count = 22, mats = {
              { count = 22, name = "Bolt of Woolen Cloth" }, { id = 2321, count = 22, name = "Fine Thread" } } } },
          note = "If the bolts took you past 80, make capes only until 95." },
        { from = 95, to = 100,
          make = { { spell = 3848, name = "Double-stitched Woolen Shoulders", count = 5, mats = {
              { count = 15, name = "Bolt of Woolen Cloth" }, { id = 2321, count = 10, name = "Fine Thread" } } } } },
        { from = 100, to = 120,
          make = { { spell = 3839, name = "Bolt of Silk Cloth", count = 55, mats = { { id = 4306, count = 220, name = "Silk Cloth" } } } },
          note = "Keep the bolts. Up to 185 you need 203 Bolt of Silk Cloth (812 Silk Cloth) in total, so you can make them all now." },
        { from = 120, to = 125,
          make = { { spell = 8760, name = "Azure Silk Hood", count = 5, mats = {
              { id = 4305, count = 10, name = "Bolt of Silk Cloth" }, { id = 6260, count = 10, name = "Blue Dye" },
              { id = 2321, count = 5, name = "Fine Thread" } } } } },
        { from = 125, to = 140,
          make = { { spell = 3813, name = "Small Silk Pack", count = 15, mats = {
              { id = 4305, count = 45, name = "Bolt of Silk Cloth" }, { id = 4234, count = 30, name = "Heavy Leather" },
              { id = 2321, count = 45, name = "Fine Thread" } } } } },
        { from = 140, to = 150,
          make = { { spell = 3865, name = "Bolt of Mageweave", count = 23, mats = { { id = 4338, count = 115, name = "Mageweave Cloth" } } } },
          npcs = {
              { name = "Josef Gregorian", zone = "Undercity", map = 1458, x = 70.8, y = 30.6, faction = "Horde" },
              { name = "Georgio Bolero", zone = "Stormwind City", map = 1453, x = 53.3, y = 81.5, faction = "Alliance" },
          },
          note = "Journeyman trainers do not teach this; learn it from an Expert trainer. Up to 225 you need 144 bolts (720 Mageweave Cloth) in total." },
        { from = 150, to = 171,
          make = {
              { spell = 8791, name = "Crimson Silk Vest", count = 21, mats = {
                  { id = 4305, count = 84, name = "Bolt of Silk Cloth" }, { id = 2604, count = 42, name = "Red Dye" },
                  { id = 2321, count = 42, name = "Fine Thread" } } },
              { spell = 8786, name = "Azure Silk Cloak", count = 26, alt = true, mats = {
                  { id = 4305, count = 78, name = "Bolt of Silk Cloth" }, { id = 6260, count = 52, name = "Blue Dye" },
                  { id = 2321, count = 52, name = "Fine Thread" } },
                note = "Slightly cheaper, but the pattern is sold only in Hammerfall and Dalaran and binds when picked up." },
          },
          npcs = {
              { name = "Jun'ha", zone = "Arathi Highlands", map = 1417, x = 72.8, y = 36.5, faction = "Horde", note = "In Hammerfall. Sells Pattern: Azure Silk Cloak." },
              { name = "Norvin Alderman", zone = "Alterac Mountains", map = 1416, x = 16, y = 65.6, note = "In Dalaran. Sells Pattern: Azure Silk Cloak." },
          },
          note = "Learn Expert Tailoring first. The Expert trainers teach every recipe from here to 200." },
        { from = 171, to = 185,
          make = { { spell = 8799, name = "Crimson Silk Pantaloons", count = 16, mats = {
              { id = 4305, count = 64, name = "Bolt of Silk Cloth" }, { id = 2604, count = 32, name = "Red Dye" },
              { id = 4291, count = 32, name = "Silken Thread" } } } } },
        { from = 185, to = 200,
          make = { { spell = 12049, name = "Black Mageweave Leggings", count = 22, mats = {
              { id = 4339, count = 44, name = "Bolt of Mageweave" }, { id = 4291, count = 66, name = "Silken Thread" } } } },
          note = "Yellow the whole way; make a few more if you fall short of 200. Cheaper than Black Mageweave Gloves once sold to a vendor." },
        { from = 200, to = 205,
          make = { { spell = 12074, name = "Black Mageweave Shoulders", count = 5, mats = {
              { id = 4339, count = 15, name = "Bolt of Mageweave" }, { id = 8343, count = 10, name = "Heavy Silken Thread" } } } },
          npcs = {
              { name = "Daryl Stack", zone = "Hillsbrad Foothills", map = 1424, x = 63.7, y = 20.8, faction = "Horde", note = "In Tarren Mill." },
              { name = "Timothy Worthington", zone = "Dustwallow Marsh", map = 1445, x = 66.2, y = 51.8, faction = "Alliance", note = "In Theramore Isle." },
          },
          note = "Only the Artisan trainers teach this, not the ones in Undercity and Stormwind. Alliance: buy Rune Thread before Theramore." },
        { from = 205, to = 215,
          make = { { spell = 18401, name = "Bolt of Runecloth", count = 23, mats = { { id = 14047, count = 115, name = "Runecloth" } } } },
          note = "Keep the bolts. Up to 280 you need 311 Bolt of Runecloth (1555 Runecloth) in total, so you can make them all now." },
        { from = 215, to = 225,
          make = {
              { spell = 12079, name = "Red Mageweave Bag", count = 17, mats = {
                  { id = 4339, count = 85, name = "Bolt of Mageweave" }, { id = 2604, count = 34, name = "Red Dye" },
                  { id = 8343, count = 34, name = "Heavy Silken Thread" } },
                note = "Yellow the whole way; if you fall short of 225, continue with Runecloth Belts." },
              { spell = 18402, name = "Runecloth Belt", count = 10, alt = true, mats = {
                  { id = 14048, count = 30, name = "Bolt of Runecloth" }, { id = 14341, count = 10, name = "Rune Thread" } },
                note = "Pick this if you have no use for the bags." },
          },
          note = "The bags can be used, banked or sold." },
        { from = 225, to = 240,
          make = { { spell = 18402, name = "Runecloth Belt", count = 24, mats = {
              { id = 14048, count = 72, name = "Bolt of Runecloth" }, { id = 14341, count = 24, name = "Rune Thread" } } } },
          note = "Learn Artisan Tailoring first. At 230 you can also learn Mooncloth; its pattern is sold by Qia in Winterspring." },
        { from = 240, to = 250,
          make = {
              { spell = 18417, name = "Runecloth Gloves", count = 11, mats = {
                  { id = 14048, count = 44, name = "Bolt of Runecloth" }, { id = 8170, count = 44, name = "Rugged Leather" },
                  { id = 14341, count = 11, name = "Rune Thread" } } },
              { spell = 18420, name = "Brightcloth Cloak", count = 11, alt = true, mats = {
                  { id = 14048, count = 44, name = "Bolt of Runecloth" }, { count = 22, name = "Gold Bar" },
                  { id = 14341, count = 11, name = "Rune Thread" } },
                note = "Only if Pattern: Brightcloth Cloak is cheap on the Auction House." },
          },
          npcs = { { name = "Qia", zone = "Winterspring", map = 1452, x = 61.2, y = 37.2,
                     note = "Sells Pattern: Runecloth Gloves and Pattern: Mooncloth." } },
          note = "The gloves pattern binds when picked up, so buy it on the tailor." },
        { from = 250, to = 280, title = "With the Runecloth Cuffs pattern",
          make = { { spell = 1257487, name = "Runecloth Cuffs", count = 39, mats = {
              { id = 14048, count = 195, name = "Bolt of Runecloth" }, { id = 14227, count = 39, name = "Ironweb Spider Silk" },
              { id = 14341, count = 39, name = "Rune Thread" } } } },
          npcs = {
              { name = "Pexmit", zone = "Mount Hyjal", note = "Sells the pattern for 10 gold; hard to find." },
              { name = "Kal'tinzan", zone = "Mount Hyjal", faction = "Horde",
                note = "In Elderwild. Quest Threading a Solution: level 54, tailors only, 6 Bolt of Runecloth." },
          },
          note = "The pattern binds when picked up. The Horde quest needs Final Death and Blight No More in Mount Hyjal done first." },
        { from = 250, to = 260, title = "Without the Cuffs pattern",
          make = { { spell = 18417, name = "Runecloth Gloves", count = 19, mats = {
              { id = 14048, count = 76, name = "Bolt of Runecloth" }, { id = 8170, count = 76, name = "Rugged Leather" },
              { id = 14341, count = 19, name = "Rune Thread" } } } },
          note = "Costs somewhat more than the Cuffs path. Buy Pattern: Runecloth Shoulders on the Auction House for the next step." },
        { from = 260, to = 280, title = "Without the Cuffs pattern",
          make = { { spell = 18449, name = "Runecloth Shoulders", count = 21, mats = {
              { id = 14048, count = 147, name = "Bolt of Runecloth" }, { id = 14227, count = 42, name = "Ironweb Spider Silk" },
              { id = 8170, count = 84, name = "Rugged Leather" }, { id = 14341, count = 21, name = "Rune Thread" } } } },
          note = "The same recipe carries on to 300." },
        { from = 280, to = 300,
          make = {
              { spell = 18449, name = "Runecloth Shoulders", count = 58, mats = {
                  { id = 14048, count = 406, name = "Bolt of Runecloth" }, { id = 14227, count = 116, name = "Ironweb Spider Silk" },
                  { id = 8170, count = 232, name = "Rugged Leather" }, { id = 14341, count = 58, name = "Rune Thread" } },
                note = "Pattern is a world drop; look on the Auction House." },
              { spell = 18450, name = "Wizardweave Turban", count = 58, alt = true, mats = {
                  { id = 14048, count = 348, name = "Bolt of Runecloth" }, { id = 11176, count = 232, name = "Dream Dust" },
                  { id = 7910, count = 58, name = "Star Ruby" }, { id = 14341, count = 58, name = "Rune Thread" } },
                note = "Pattern is rare; buy it if it shows up on the Auction House." },
          },
          note = "Skip the Cuffs here: at 290 Shoulders give a point about 50% of the time, Cuffs about 17%, so Shoulders cost less per point." },
        { from = 285, to = 290, title = "Loom recipes (Cenarion Circle Friendly)",
          make = {
              { spell = 1297123, name = "Swarmtender's Gloves", count = 5, mats = {
                  { id = 14048, count = 20, name = "Bolt of Runecloth" }, { id = 14343, count = 5, name = "Small Brilliant Shard" },
                  { count = 15, name = "Essence of Water or Essence of Air" }, { id = 14341, count = 30, name = "Rune Thread" } } },
              { spell = 1297120, name = "Venomspew Gloves", count = 5, alt = true, mats = {
                  { id = 14048, count = 20, name = "Bolt of Runecloth" }, { id = 14343, count = 5, name = "Small Brilliant Shard" },
                  { count = 15, name = "Essence of Water or Essence of Air" }, { id = 14341, count = 30, name = "Rune Thread" } } },
          },
          npcs = { { name = "Mishta", zone = "Silithus", map = 1451, x = 49.9, y = 36.5, note = "Sells the Cenarion Circle patterns." } },
          note = "Optional. Needs a Loom, which a tailor can only build at 300, so use a camp where another tailor placed one." },
        { from = 290, to = 295, title = "Loom recipes (Cenarion Circle Honored)",
          make = {
              { spell = 1297124, name = "Swarmtender's Cord", count = 5, mats = {
                  { id = 14048, count = 30, name = "Bolt of Runecloth" }, { id = 14343, count = 5, name = "Small Brilliant Shard" },
                  { count = 15, name = "Essence of Water or Essence of Air" }, { id = 14341, count = 30, name = "Rune Thread" } } },
              { spell = 1297121, name = "Venomspew Cord", count = 5, alt = true, mats = {
                  { id = 14048, count = 30, name = "Bolt of Runecloth" }, { id = 14343, count = 5, name = "Small Brilliant Shard" },
                  { count = 15, name = "Essence of Water or Essence of Air" }, { id = 14341, count = 30, name = "Rune Thread" } } },
          },
          note = "Optional. Needs a Loom at a camp." },
        { from = 295, to = 300, title = "Loom recipes (Cenarion Circle Honored)",
          make = {
              { spell = 1297125, name = "Swarmtender's Footpads", count = 18, mats = {
                  { id = 14048, count = 90, name = "Bolt of Runecloth" }, { id = 14343, count = 18, name = "Small Brilliant Shard" },
                  { count = 54, name = "Essence of Water or Essence of Air" }, { id = 14341, count = 108, name = "Rune Thread" } } },
              { spell = 1297122, name = "Venomspew Footpads", count = 18, alt = true, mats = {
                  { id = 14048, count = 90, name = "Bolt of Runecloth" }, { id = 14343, count = 18, name = "Small Brilliant Shard" },
                  { count = 54, name = "Essence of Water or Essence of Air" }, { id = 14341, count = 108, name = "Rune Thread" } } },
          },
          note = "Optional. Needs a Loom at a camp." },
    },
})
