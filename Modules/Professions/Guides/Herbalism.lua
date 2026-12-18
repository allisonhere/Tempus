local _, T = ...
T.Professions.Guides.Add("Herbalism", {
    url = "https://www.wow-professions.com/forever/herbalism-leveling-guide",
    notes = {
        "Pairs well with Alchemy, but this path is built for speed, so some herbs here are not the ones Alchemy needs most.",
        "Find Herbs is learned with Herbalism but is off by default. Turn it on from the Professions window; put it on an action bar.",
        "Tracking turns off every time you die, and only one thing can be tracked at a time: herbs or minerals, not both.",
        "Glove enchants: Herbalism gives +2, Advanced Herbalism gives +5. Herbalist's Gloves (world drop) give +5. With +5 you can pick Kingsblood at 120 instead of 125.",
        "Other bonuses: Apothecary Gloves +2 (Horde quest Serpentbloom, Thunder Bluff), Grimm's Packing Gloves +4 (Ezra Grimm, Stratholme, level 54).",
        "Goldthorn Tea gives +15. Henry Stern in Razorfen Downs teaches it (Cooking 175); he is in the stables at the end of the left path.",
    },
    trainers = {
        note = "Every trainer teaches all ranks up to 300, except the junior trainers in the starting areas, who stop at 75. City guards can point you to the herbalist.",
        start = {
            Horde = {
                { zone = "Orgrimmar", npcs = { { name = "Jandi", zone = "Orgrimmar", map = 1454, x = 55.5, y = 39.7 } } },
                { zone = "Undercity", npcs = { { name = "Martha Alliestar", zone = "Undercity", map = 1458, x = 54.1, y = 49.7 } } },
                { zone = "Thunder Bluff", npcs = { { name = "Komin Winterhoof", zone = "Thunder Bluff", map = 1456, x = 50, y = 40.1 } } },
                { zone = "Durotar", npcs = {
                    { name = "Zor'la", zone = "Durotar", map = 1411, x = 42.7, y = 67.4, note = "Valley of Trials; teaches only up to 75." },
                    { name = "Mishiki", zone = "Durotar", map = 1411, x = 55.5, y = 75.1, note = "Sen'jin Village." },
                } },
                { zone = "Mulgore", npcs = {
                    { name = "Garan Sunstrider", zone = "Mulgore", map = 1412, x = 44.2, y = 78, note = "Camp Narache; teaches only up to 75." },
                    { name = "Komin Winterhoof", zone = "Thunder Bluff", map = 1456, x = 50, y = 40.1 },
                } },
                { zone = "Tirisfal Glades", npcs = {
                    { name = "Florence Nightshade", zone = "Tirisfal Glades", map = 1420, x = 32.4, y = 65.3, note = "Deathknell; teaches only up to 75." },
                    { name = "Faruza", zone = "Tirisfal Glades", map = 1420, x = 59.8, y = 52.2, note = "Brill." },
                } },
            },
            Alliance = {
                { zone = "Stormwind City", npcs = { { name = "Tannysa", zone = "Stormwind City", map = 1453, x = 54.4, y = 84 } } },
                { zone = "Ironforge", npcs = { { name = "Reyna Stonebranch", zone = "Ironforge", map = 1455, x = 55.7, y = 59 } } },
                { zone = "Darnassus", npcs = { { name = "Firodren Mooncaller", zone = "Darnassus", map = 1457, x = 47.9, y = 68.6 } } },
                { zone = "Elwynn Forest", npcs = {
                    { name = "Nancy Songflower", zone = "Elwynn Forest", map = 1429, x = 52.2, y = 43.4, note = "Teaches only up to 75." },
                    { name = "Herbalist Pomeroy", zone = "Elwynn Forest", map = 1429, x = 39.9, y = 48.4 },
                } },
                { zone = "Dun Morogh", npcs = {
                    { name = "Emrys Flintbeard", zone = "Dun Morogh", map = 1426, x = 28.8, y = 66.4, note = "Teaches only up to 75." },
                    { name = "Reyna Stonebranch", zone = "Ironforge", map = 1455, x = 55.7, y = 59 },
                } },
                { zone = "Teldrassil", npcs = {
                    { name = "Eleyna Duskbreeze", zone = "Teldrassil", map = 1438, x = 59.8, y = 41.4, note = "Aldrassil in Shadowglen; teaches only up to 75." },
                    { name = "Malorne Bladeleaf", zone = "Teldrassil", map = 1438, x = 57.7, y = 60.6, note = "Dolanaar." },
                } },
            },
            Both = {
                { zone = "Zephras Isle",
                  note = "No trainer in Thendal Village. Take Wild Harvest as the reward of the early quest Harvesting Windstones there; it teaches Herbalism.",
                  npcs = {
                    { name = "Syriel Nightrain", zone = "Zephras Isle", map = 2521, x = 57.9, y = 75.5, note = "Valanaar." },
                    { name = "Halassa Fernbreeze", zone = "Zephras Isle", map = 2521, x = 43, y = 43.5, note = "Shen'dar Village." },
                } },
            },
        },
        ranks = {
            { rank = "Journeyman", note = "Needs Herbalism 50; no skill gains past 75 without it. Junior trainers cannot teach it; any other trainer can.",
              Alliance = { { name = "Kali Healtouch", zone = "Loch Modan", map = 1432, x = 36.5, y = 48.3, note = "Thelsamar." } } },
            { rank = "Expert", note = "Needs Herbalism 125; no skill gains past 150 without it. Any regular trainer teaches it.",
              Horde = { { name = "Aranae Venomblood", zone = "Hillsbrad Foothills", map = 1424, x = 61.7, y = 19.6, note = "Tarren Mill." } } },
            { rank = "Artisan", note = "Needs Herbalism 200; no skill gains past 225 without it. Tanaris and Searing Gorge have no trainer.",
              Both = { { name = "Flora Silverwind", zone = "Stranglethorn Vale", map = 1434, x = 27.7, y = 77.8, note = "Booty Bay." } },
              Horde = { { name = "Angrun", zone = "Stranglethorn Vale", map = 1434, x = 32.2, y = 27.5, note = "Grom'gol Base Camp." } } },
        },
    },
    steps = {
        { from = 1, to = 70, title = "Starting zones", gather = { "Peacebloom", "Silverleaf", "Earthroot" },
          zones = {
              Horde = { { zone = "Durotar" }, { zone = "Mulgore" }, { zone = "Tirisfal Glades" } },
              Alliance = { { zone = "Elwynn Forest" }, { zone = "Dun Morogh" }, { zone = "Teldrassil" } },
              Both = { { zone = "Zephras Isle", note = "Learn Herbalism from Wild Harvest, a reward of the quest Harvesting Windstones in Thendal Village." } },
          },
          note = "Any starting zone works. Herbs respawn fast, so run in circles and pick what you see. Earthroot needs Herbalism 15." },
        { from = 70, to = 115, gather = { "Mageroyal", "Briarthorn", "Stranglekelp" },
          zones = {
              Both = {
                  { zone = "Silverpine Forest", note = "Circle the southern part, where respawns are fast on foot. Mounted, ride the main road up and down to the loop instead." },
                  { zone = "Loch Modan", note = "Simple route, possibly slightly fewer herbs than Darkshore. Kali Healtouch in Thelsamar teaches Journeyman." },
                  { zone = "Darkshore", note = "Herbs everywhere with fast respawns. One loop works, or small circles in any area, including the north." },
              },
          },
          npcs = { { name = "Kali Healtouch", zone = "Loch Modan", map = 1432, x = 36.5, y = 48.3, faction = "Alliance", note = "Thelsamar; teaches Journeyman." } },
          note = "Learn Journeyman (needs 50) before leaving the starting zone; skill stops at 75 without it. Stranglekelp needs Herbalism 85." },
        { from = 115, to = 170, gather = { "Bruiseweed", "Wild Steelbloom", "Stranglekelp", "Kingsblood", "Liferoot" },
          zones = {
              Both = {
                  { zone = "Hillsbrad Foothills", note = "One loop on foot gives the herbs time to respawn. Horde can learn Expert from Aranae Venomblood in Tarren Mill." },
                  { zone = "Stonetalon Mountains", note = "Three areas: one with level 14-15 mobs (safest), one with mobs around 25, and a crowded one with more Kingsblood for 125 and up." },
              },
          },
          npcs = { { name = "Aranae Venomblood", zone = "Hillsbrad Foothills", map = 1424, x = 61.7, y = 19.6, faction = "Horde", note = "Tarren Mill; teaches Expert." } },
          note = "Learn Expert between 125 and 150; skill stops at 150 without it. Kingsblood needs Herbalism 125, Liferoot 150." },
        { from = 170, to = 205, gather = { "Kingsblood", "Liferoot", "Fadeleaf", "Goldthorn", "Khadgar's Whisker" },
          zones = {
              Both = {
                  { zone = "Stranglethorn Vale", note = "Two trainers here: Flora Silverwind in Booty Bay, and Angrun in Grom'gol Base Camp for Horde." },
                  { zone = "Arathi Highlands", note = "Alliance at low level: stay out of Hammerfall and pass below it." },
              },
          },
          npcs = {
              { name = "Flora Silverwind", zone = "Stranglethorn Vale", map = 1434, x = 27.7, y = 77.8, note = "Booty Bay; teaches Artisan." },
              { name = "Angrun", zone = "Stranglethorn Vale", map = 1434, x = 32.2, y = 27.5, faction = "Horde", note = "Grom'gol Base Camp; teaches Artisan." },
          },
          note = "Learn Artisan at 200 before moving on; the next zones have no trainer. Khadgar's Whisker needs Herbalism 185." },
        { from = 205, to = 230, gather = { "Purple Lotus", "Firebloom" },
          zones = { Both = { { zone = "Tanaris" }, { zone = "Searing Gorge" } } },
          note = "Neither zone has a trainer. Without Artisan (needs 200) you must fly back at 225." },
        { from = 230, to = 270, gather = { "Sungrass", "Purple Lotus", "Ghost Mushroom", "Golden Sansam" },
          zones = { Both = { { zone = "The Hinterlands", note = "A cave here holds many Ghost Mushrooms." } } },
          note = "Ghost Mushroom needs Herbalism 245." },
        { from = 270, to = 300, gather = { "Sungrass", "Gromsblood", "Golden Sansam", "Dreamfoil", "Mountain Silversage", "Plaguebloom" },
          zones = { Both = { { zone = "Felwood" } } } },
    },
})
