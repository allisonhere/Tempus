local _, T = ...

-- Vendors and trainers named more than once.
local function N(name, zone, map, x, y, faction, note)
    return { name = name, zone = zone, map = map, x = x, y = y, faction = faction, note = note }
end
local H, A = "Horde", "Alliance"

local function Harn() return N("Harn Longcast", "Mulgore", 1412, 46.7, 59.2, H) end
local function Sewa() return N("Sewa Mistrunner", "Thunder Bluff", 1456, 56.1, 46.9, H) end
local function Naal(note) return N("Naal Mistrunner", "Thunder Bluff", 1456, 51.4, 52.7, H, note) end
local function Martine() return N("Martine Tramblay", "Tirisfal Glades", 1420, 65.8, 59.7, H) end
local function Lizbeth() return N("Lizbeth Cromwell", "Undercity", 1458, 81.2, 30.5, H) end
local function Ronald(note) return N("Ronald Burch", "Undercity", 1458, 62.1, 43.2, H, note) end
local function Zansoa() return N("Zansoa", "Durotar", 1411, 56.1, 73.4, H) end
local function Shankys() return N("Shankys", "Orgrimmar", 1454, 69.8, 29.7, H) end
local function Killian() return N("Killian Sanatha", "Silverpine Forest", 1421, 33, 17.7, H) end
local function Wulan(note) return N("Wulan", "Desolace", 1443, 26.1, 69.7, H, note) end
local function Keena() return N("Keena", "Arathi Highlands", 1417, 74, 32.8, H) end
local function Oggmarr() return N("Ogg'marr", "Dustwallow Marsh", 1445, 36.7, 31, H) end
local function Nerrist() return N("Nerrist", "Stranglethorn Vale", 1434, 32.7, 29.2, H) end
local function Catherine() return N("Catherine Leland", "Stormwind City", 1453, 55, 69.6, A) end
local function Tharynn() return N("Tharynn Bouden", "Elwynn Forest", 1429, 41.9, 67.1, A) end
local function Khara() return N("Khara Deepwater", "Loch Modan", 1432, 39.5, 39.3, A) end
local function Nyoma(note) return N("Nyoma", "Teldrassil", 1438, 57.2, 61.1, A, note) end
local function Tansy() return N("Tansy Puddlefizz", "Ironforge", 1455, 47.9, 5.6, A) end
local function Nessa() return N("Nessa Shadowsong", "Teldrassil", 1438, 56.3, 92.4, A) end
local function Kriggon() return N("Kriggon Talsone", "Westfall", 1436, 36.2, 90.2, A) end
local function Heldan() return N("Heldan Galesong", "Darkshore", 1439, 37, 56.3, A) end
local function Stuart() return N("Stuart Fleming", "Wetlands", 1437, 8.1, 58.2, A) end
local function Lindea() return N("Lindea Rabonne", "Hillsbrad Foothills", 1424, 50.1, 62.7, A) end
local function Shandrina(note) return N("Shandrina", "Ashenvale", 1440, 49.5, 67.1, A, note) end
local function Hammon() return N("Hammon Karwn", "Arathi Highlands", 1417, 46.3, 47.4, A) end
local function Helenia() return N("Helenia Olden", "Dustwallow Marsh", 1445, 66.4, 51.4, A) end
local function Kilxx() return N("Kilxx", "The Barrens", 1413, 62.8, 38.2) end
local function Kelsey() return N("Kelsey Yance", "Stranglethorn Vale", 1434, 28.2, 74.4) end
local function Gikkix() return N("Gikkix", "Tanaris", 1446, 66.7, 22.1, nil, "Steamwheedle Port") end
local function Dirge() return N("Dirge Quikcleave", "Tanaris", 1446, 52.6, 28.1, nil, "Gadgetzan") end
local function Nyalah() return N("Nyalah Brightfire", "Zephras Isle", 2521, 60.6, 72.7, nil, "Valanaar") end
local function Zerril(note) return N("Zerril Softbreeze", "Zephras Isle", 2521, 43.9, 43.9, nil, note or "Shen'dar Village") end
local function Antelariaa() return N("Antelariaa Cloudgaze", "Zephras Isle", 2521, 63, 77.8, nil, "Valanaar") end

local function HordeTrainers()
    return {
        N("Zamja", "Orgrimmar", 1454, 57.5, 53.9, H),
        N("Eunice Burch", "Undercity", 1458, 62.2, 44.6, H),
        N("Aska Mistrunner", "Thunder Bluff", 1456, 50.8, 52.9, H),
        N("Cook Torka", "Durotar", 1411, 51.1, 42.5, H, "Razor Hill"),
        N("Pyall Silentstride", "Mulgore", 1412, 45, 61.6, H, "Big tent in Bloodhoof Village"),
        N("William Pickman", "Tirisfal Glades", 1420, 61.8, 51.5, H, "Inn in Brill"),
    }
end
local function AllianceTrainers()
    return {
        N("Stephen Ryback", "Stormwind City", 1453, 78.2, 53.2, A),
        N("Daryl Riknussun", "Ironforge", 1455, 60, 36.7, A),
        N("Alegorn", "Darnassus", 1457, 48.9, 21.2, A),
        N("Tomas", "Elwynn Forest", 1429, 44.3, 66, A, "Kitchen of the Goldshire inn"),
        N("Gremlock Pilsnor", "Dun Morogh", 1426, 47.6, 52.3, A, "Thunderbrew Distillery in Kharanos"),
        N("Zarrin", "Teldrassil", 1438, 57.1, 61.2, A, "Dolanaar"),
    }
end

T.Professions.Guides.Add("Cooking", {
    url = "https://www.wow-professions.com/forever/cooking-leveling-guide",
    notes = {
        "Cooking does not use one of the two profession slots; every character can learn it.",
        "Most recipes here use fish. All of it can be bought on the Auction House instead of caught.",
        "You need a campfire to cook. There is often one burning next to the Cooking trainer.",
        "The campfire is an item here: Basic Campfire Kit is learned with Cooking and placed from your bags.",
        "Going past 225 needs character level 35 and a quest in Tanaris.",
        "Where two recipes are offered for a range, make only one of them: the one with the cheaper ingredients.",
    },
    materials = {
        { from = 1, to = 225,
          note = "Estimates. Swap a whole row if cheaper: Slitherskin Mackerel for Smallfish, Rainbow Fin Albacore for Mud Snapper, 55 Raw Mithril Head Trout for Raptor Flesh plus 55 of the Hot Spices.",
          items = {
              { id = 6291, count = 55, name = "Raw Brilliant Smallfish" },
              { id = 6289, count = 55, name = "Raw Longjaw Mud Snapper" },
              { id = 6308, count = 53, name = "Raw Bristle Whisker Catfish" },
              { id = 5504, count = 28, name = "Tangy Clam Meat" },
              { id = 12184, count = 55, name = "Raptor Flesh" },
              { id = 2692, count = 83, name = "Hot Spices", vendor = true },
          } },
        { from = 1, to = 225, note = "The alternative rows. Each replaces one row of the main list.",
          items = {
              { id = 6303, count = 55, name = "Raw Slitherskin Mackerel" },
              { id = 6361, count = 55, name = "Raw Rainbow Fin Albacore" },
              { id = 8365, count = 55, name = "Raw Mithril Head Trout" },
          } },
        { from = 225, to = 300,
          note = "Giant Eggs, Zesty Clam Meat and Alterac Swiss are for the Artisan quest. 72 Raw Redgill (item 13758) can replace the Yellowtail.",
          items = {
              { id = 12207, count = 12, name = "Giant Egg" },
              { id = 7974, count = 10, name = "Zesty Clam Meat" },
              { id = 8932, count = 20, name = "Alterac Swiss", vendor = true },
              { id = 4603, count = 72, name = "Raw Spotted Yellowtail" },
              { id = 13759, count = 18, name = "Raw Nightfin Snapper" },
              { id = 159, count = 18, name = "Refreshing Spring Water", vendor = true },
          } },
    },
    recipes = {
        { id = 6325, name = "Recipe: Brilliant Smallfish", skill = 1, cost = "40c", source = "Fishing and cooking supply vendors",
          npcs = { Harn(), Sewa(), Martine(), Lizbeth(), N("Gretta Ganter", "Dun Morogh", 1426, 31.6, 44.7, A), Tharynn(), Khara(), Catherine(), Nyoma() },
          note = "Alternative to Slitherskin Mackerel." },
        { name = "Recipe: Slitherskin Mackerel", skill = 1, source = "Fishing and cooking supply vendors",
          npcs = { Zansoa(), Martine(), Tansy(), Nessa(), Kriggon() },
          note = "Alternative to Brilliant Smallfish." },
        { id = 6328, name = "Recipe: Longjaw Mud Snapper", skill = 50, cost = "4s", source = "Fishing and cooking supply vendors",
          npcs = { Harn(), Killian(), Naal(), Lizbeth(), Tharynn(), Tansy(), Khara(), Nyoma() },
          note = "Alternative to Rainbow Fin Albacore." },
        { id = 6368, name = "Recipe: Rainbow Fin Albacore", skill = 50, cost = "4s", source = "Fishing and cooking supply vendors",
          npcs = { Zansoa(), Shankys(), Killian(), Ronald(), Heldan(), Catherine(), Nessa(), Kriggon(), Stuart(), Kilxx() },
          note = "Alternative to Longjaw Mud Snapper." },
        { id = 6330, name = "Recipe: Bristle Whisker Catfish", skill = 100, cost = "12s", source = "Fishing and cooking supply vendors",
          npcs = { N("Derak Nightfall", "Hillsbrad Foothills", 1424, 63, 19.5, H), Naal(), Ronald(), Lindea(), Catherine(), Kilxx() } },
        { id = 16072, name = "Expert Cookbook", skill = 125, cost = "1g", source = "Two vendors; also sold on the Auction House",
          npcs = { Wulan("Shadowprey Village"), Shandrina("Mystral Lake") },
          note = "Teaches Expert Cooking. Buy it on the Auction House if the price is close to 1g and skip the trip." },
        { id = 12228, name = "Recipe: Roast Raptor", skill = 175, cost = "50s", source = "Vendors",
          npcs = { Keena(), Oggmarr(), Nerrist(), Hammon(), Helenia() },
          note = "Binds when picked up, so buy it yourself. Alternative to Mithril Headed Trout." },
        { name = "Recipe: Mithril Head Trout", skill = 175, source = "Fishing and cooking supply vendors",
          npcs = { N("Wik'Tar", "Ashenvale", 1440, 11.7, 34.1, H), Wulan(), Shankys(), Lizbeth(), Heldan(), Lindea(), Tansy(), Stuart(), Kelsey() },
          note = "Alternative to Roast Raptor." },
        { id = 13939, name = "Recipe: Spotted Yellowtail", skill = 225, source = "Vendor in Steamwheedle Port",
          npcs = { Gikkix() }, note = "Buy it before leaving Tanaris. Alternative to Filet of Redgill." },
        { name = "Recipe: Filet of Redgill", skill = 225, source = "Vendor in Stranglethorn Vale",
          npcs = { Kelsey() }, note = "Alternative to Spotted Yellowtail." },
        { id = 13945, name = "Recipe: Nightfin Soup", skill = 285, source = "Vendor in Steamwheedle Port",
          npcs = { Gikkix() }, note = "Buy it before leaving Tanaris." },
    },
    trainers = {
        note = "Every starting zone has a Cooking trainer, most of them inside the inn. A city guard can mark the trainer on your map.",
        start = {
            Horde = {
                { zone = "Orgrimmar", npcs = { N("Zamja", "Orgrimmar", 1454, 57.5, 53.9) } },
                { zone = "Undercity", npcs = { N("Eunice Burch", "Undercity", 1458, 62.2, 44.6) } },
                { zone = "Thunder Bluff", npcs = { N("Aska Mistrunner", "Thunder Bluff", 1456, 50.8, 52.9) } },
                { zone = "Durotar", note = "In Razor Hill.", npcs = { N("Cook Torka", "Durotar", 1411, 51.1, 42.5) } },
                { zone = "Mulgore", note = "Inside the big tent in Bloodhoof Village.", npcs = { N("Pyall Silentstride", "Mulgore", 1412, 45, 61.6) } },
                { zone = "Tirisfal Glades", note = "Inside the inn in Brill.", npcs = { N("William Pickman", "Tirisfal Glades", 1420, 61.8, 51.5) } },
            },
            Alliance = {
                { zone = "Stormwind City", npcs = { N("Stephen Ryback", "Stormwind City", 1453, 78.2, 53.2) } },
                { zone = "Ironforge", npcs = { N("Daryl Riknussun", "Ironforge", 1455, 60, 36.7) } },
                { zone = "Darnassus", npcs = { N("Alegorn", "Darnassus", 1457, 48.9, 21.2) } },
                { zone = "Elwynn Forest", note = "In the kitchen of the inn in Goldshire.", npcs = { N("Tomas", "Elwynn Forest", 1429, 44.3, 66) } },
                { zone = "Dun Morogh", note = "In the Thunderbrew Distillery in Kharanos.", npcs = { N("Gremlock Pilsnor", "Dun Morogh", 1426, 47.6, 52.3) } },
                { zone = "Teldrassil", note = "In Dolanaar.", npcs = { N("Zarrin", "Teldrassil", 1438, 57.1, 61.2) } },
            },
            Both = {
                { zone = "Zephras Isle", npcs = { Nyalah(), Zerril() } },
            },
        },
        ranks = {
            { rank = "Journeyman", note = "Needs Cooking 50. Any Cooking trainer teaches it; without it skill stops at 75.",
              Horde = HordeTrainers(), Alliance = AllianceTrainers(), Both = { Nyalah(), Zerril() } },
            { rank = "Expert", note = "Not taught by trainers. At Cooking 125, buy and use the Expert Cookbook (1g) from a vendor or the Auction House.",
              Horde = { Wulan("Shadowprey Village") }, Alliance = { Shandrina("Mystral Lake") } },
            { rank = "Artisan", note = "Reward of the quest Clamlette Surprise in Gadgetzan. Needs level 35 and Cooking 225.",
              Both = { Dirge() } },
        },
    },
    steps = {
        { from = 1, to = 50, title = "Campfire kits",
          note = "Craft Basic Campfire Kits from Simple Wood (item 4470); Flint and Tinder (item 4471) is needed only while crafting them. These vendors sell both.",
          npcs = {
              N("Xen'to", "Orgrimmar", 1454, 57.6, 53.1, H, "Next to the trainer"),
              Ronald("Next to the trainer"),
              Naal("Next to the trainer"),
              N("Jark", "Durotar", 1411, 54.4, 42.2, H, "Razor Hill barracks"),
              N("Moorat Longstride", "Mulgore", 1412, 45.3, 61.4, H, "Bloodhoof Village"),
              N("Mrs. Winters", "Tirisfal Glades", 1420, 61.2, 52.7, H, "Brill"),
              N("Erika Tate", "Stormwind City", 1453, 78.3, 53, A, "Next to the trainer"),
              N("Emrul Riknussun", "Ironforge", 1455, 60, 37.6, A, "Next to the trainer"),
              N("Fyldan", "Darnassus", 1457, 48.5, 21.5, A, "Next to the trainer"),
              N("Brog Hamfist", "Elwynn Forest", 1429, 44, 66, A, "Goldshire"),
              N("Kreg Bilmn", "Dun Morogh", 1426, 47.2, 52.4, A, "Thunderbrew Distillery"),
              Nyoma("Dolanaar"),
              Antelariaa(),
              Zerril("The Cooking trainer in Shen'dar Village"),
          } },
        { from = 1, to = 50, title = "Apprentice",
          make = {
              { spell = 7751, name = "Brilliant Smallfish", count = 55, mats = { { id = 6291, count = 55, name = "Raw Brilliant Smallfish" } },
                note = "Recipe sold in Mulgore, Thunder Bluff, Tirisfal, Undercity, Dun Morogh, Elwynn, Loch Modan, Stormwind and Teldrassil." },
              { spell = 7752, name = "Slitherskin Mackerel", count = 55, alt = true, mats = { { id = 6303, count = 55, name = "Raw Slitherskin Mackerel" } },
                note = "Recipe sold in Durotar, Tirisfal Glades, Ironforge, Teldrassil and Westfall." },
          },
          note = "Make about 55 of one of the two. The recipe vendors are listed under the recipes to buy." },
        { from = 50, to = 100, title = "Journeyman",
          make = {
              { spell = 7753, name = "Longjaw Mud Snapper", count = 55, mats = { { id = 6289, count = 55, name = "Raw Longjaw Mud Snapper" } },
                note = "Recipe sold in Mulgore, Silverpine, Thunder Bluff, Undercity, Elwynn, Ironforge, Loch Modan and Teldrassil." },
              { spell = 7827, name = "Rainbow Fin Albacore", count = 55, alt = true, mats = { { id = 6361, count = 55, name = "Raw Rainbow Fin Albacore" } },
                note = "Recipe sold in Durotar, Orgrimmar, Silverpine, Undercity, Darkshore, Stormwind, Teldrassil, Westfall, Wetlands and the Barrens." },
          },
          note = "Learn Journeyman Cooking from your trainer first (needs Cooking 50); without it skill stops at 75. Make about 55 of one of the two." },
        { from = 100, to = 150,
          make = {
              { spell = 7755, name = "Bristle Whisker Catfish", count = 53, mats = { { id = 6308, count = 53, name = "Raw Bristle Whisker Catfish" } } },
          },
          npcs = { N("Derak Nightfall", "Hillsbrad Foothills", 1424, 63, 19.5, H), Naal(), Ronald(), Lindea(), Catherine(), Kilxx() },
          note = "These vendors sell Recipe: Bristle Whisker Catfish." },
        { from = 125, to = 150, title = "Expert Cookbook",
          note = "From Cooking 125 you can use the Expert Cookbook. It costs 1g at these vendors; buy it on the Auction House instead if the price there is close.",
          npcs = { Wulan("Shadowprey Village"), Shandrina("Mystral Lake") } },
        { from = 150, to = 175, title = "Expert",
          make = {
              { spell = 6500, name = "Goblin Deviled Clams", count = 28,
                mats = { { id = 5504, count = 28, name = "Tangy Clam Meat" }, { id = 2692, count = 28, name = "Hot Spices" } } },
          },
          note = "Taught by your Cooking trainer. Buy Hot Spices from the cooking supply vendor near your trainer, not from the Auction House." },
        { from = 175, to = 225,
          make = {
              { spell = 15855, name = "Roast Raptor", count = 55,
                mats = { { id = 12184, count = 55, name = "Raptor Flesh" }, { id = 2692, count = 55, name = "Hot Spices" } },
                note = "Recipe sold in Arathi Highlands and Dustwallow Marsh for both sides, and in Stranglethorn Vale for Horde." },
              { spell = 20916, name = "Mithril Headed Trout", count = 55, alt = true, mats = { { id = 8365, count = 55, name = "Raw Mithril Head Trout" } },
                note = "Recipe sold in Ashenvale, Desolace, Orgrimmar, Undercity, Darkshore, Hillsbrad, Ironforge, Wetlands and Stranglethorn Vale." },
          },
          npcs = { Keena(), Oggmarr(), Nerrist(), Hammon(), Helenia() },
          note = "Make about 55 of one of the two; Roast Raptor is usually the cheaper one. These vendors sell Recipe: Roast Raptor." },
        { from = 225, to = 285, title = "Artisan quest: Clamlette Surprise",
          note = "Needs level 35 and Cooking 225. Bring 12 Giant Egg, 10 Zesty Clam Meat and 20 Alterac Swiss to Dirge Quikcleave in Gadgetzan in one trip.",
          npcs = {
              Dirge(),
              N("Innkeeper Abeqwa", "Thousand Needles", 1441, 46, 51.5, H, "Sells Alterac Swiss; Freewind Post"),
              { name = "Dwane Wertle", zone = "Dustwallow Marsh", faction = A, note = "Sells Alterac Swiss" },
              N("Ben Trias", "Stormwind City", 1453, 66.4, 73.5, A, "Sells Alterac Swiss"),
              N("Gikkix", "Tanaris", 1446, 66.7, 22.1, nil, "Steamwheedle Port; buy both recipes before leaving Tanaris"),
          } },
        { from = 225, to = 285, title = "Artisan",
          make = {
              { spell = 18238, name = "Spotted Yellowtail", count = 72, mats = { { id = 4603, count = 72, name = "Raw Spotted Yellowtail" } },
                note = "Recipe sold by Gikkix in Tanaris." },
              { spell = 18241, name = "Filet of Redgill", count = 72, alt = true, mats = { { id = 13758, count = 72, name = "Raw Redgill" } },
                note = "Recipe sold by Kelsey Yance in Stranglethorn Vale." },
          },
          npcs = { Gikkix(), Kelsey() },
          note = "Make about 72 of one of the two, whichever fish is cheaper." },
        { from = 285, to = 300,
          make = {
              { spell = 18243, name = "Nightfin Soup", count = 18,
                mats = { { id = 13759, count = 18, name = "Raw Nightfin Snapper" }, { id = 159, count = 18, name = "Refreshing Spring Water" } },
                note = "Recipe sold by Gikkix in Steamwheedle Port, Tanaris." },
              { spell = 18241, name = "Filet of Redgill", count = 69, alt = true, mats = { { id = 13758, count = 69, name = "Raw Redgill" } },
                note = "Worth it only with Raw Redgill you caught yourself." },
          },
          npcs = { Gikkix() } },
    },
})
