-- Tempus UI: settings page for the native Bags module.
local _, T = ...
local UI, W = T.UI, T.UI.W

T:RegisterPage("items", { key = "bags", label = "Bags", order = 1, module = "bags", build = function(p)
    local cfg = function() return T.db.bags end
    p:Section("Bags", "Combines carried bags and personal bank storage. Search matches every typed word against item names, types and item IDs.")
    p:Dropdown(cfg, "mode", "Default view", { { "GRID", "Grid" }, { "CATEGORIES", "Automatic categories" } })
    p:Slider(cfg, "columns", "Columns", 6, 20, 1, nil, "How many item slots fit across one row of the bag window.")
    p:Slider(cfg, "itemSize", "Item size", 28, 52, 1, nil, "Size of each item slot.")
    p:Slider(cfg, "spacing", "Spacing", 1, 10, 1, nil, "Gap between item slots.")
    p:Check(cfg, "showEmpty", "Show empty slots")
    p:Check(cfg, "showNew", "Mark newly acquired items")
    p:Section("Window", "Optional parts of the bag window.")
    p:Check(cfg, "showFilters", "Filter chips (gear, consumables, trades, quest, junk)")
    p:Check(cfg, "showBagBar", "Bag bar (hover to highlight a bag, click to show only that bag)")
    p:Check(cfg, "showBankBagBar", "Bank bag slots (the row of bank bags and tabs in the bank window)")
    p:Check(cfg, "showCurrencies", "Watched currencies in the footer")
    p:Section("Items", "Marks drawn on each item. Sections can be folded by clicking their headers.")
    p:Check(cfg, "sortItems", "Sort sections by quality, item level, then name", "Sections view only. Grid view keeps your real bag slots, except that items in custom categories named Ammo, Reagent, Gathering or WTD always sit at the bottom, so dragging one item onto another swaps them where you can see it. Use the Sort button to tidy the bags themselves.")
    p:Check(cfg, "showItemLevel", "Item level and bind-on-equip tag on gear")
    p:Check(cfg, "showUpgrades", "Arrow on gear better than what you wear")
    p:Check(cfg, "showCooldowns", "Item cooldowns")
    p:Section("Characters", "Bags saves what each character carries and keeps in the bank. Use Alts in the bag header to browse it, even for characters you are not playing. The bank is saved while it is open.")
    p:Check(cfg, "trackChars", "Remember every character's bags and bank")
    p:Check(cfg, "showAltCounts", "Show alt item counts on tooltips")
    p:Add(W.Button("Forget other characters", function()
        T.Bags.Characters.ForgetAllExcept(T:CharacterKey())
        UI.Changed()
    end, "Deletes the saved inventories of every character except this one."))
    p:Section("Custom categories", "Use Tag in the bag header, then click an item to put it in your own category.")
    p:Add(W.Button("Clear custom categories", function()
        T.db.bags.customCategories = {}
        UI.Changed()
    end))
    p:Section("Positions", "The windows can also be dragged by their title bars.")
    p:Add(W.Button("Reset bag positions", function()
        T.db.bags.point = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -24, 180 }
        T.db.bags.bankPoint = { "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", 24, 180 }
        UI.Changed()
    end))
end })
