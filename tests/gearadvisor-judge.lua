-- Gear Advisor judge: whole-character upgrade percent, slot choice, hands, unique items, reasons.
local T = {}
assert(loadfile("Modules/GearAdvisor/EquipRules.lua"))("Tempus", T)
assert(loadfile("Modules/GearAdvisor/Weights.lua"))("Tempus", T)
assert(loadfile("Modules/GearAdvisor/Scoring.lua"))("Tempus", T)
assert(loadfile("Modules/GearAdvisor/Judge.lua"))("Tempus", T)
local J = T.GearAdvisor.Judge

-- Simple weights so the arithmetic is readable: 1 per strength, 2 per stamina, 10 per DPS.
local weights = { ITEM_MOD_STRENGTH_SHORT = 1, ITEM_MOD_STAMINA_SHORT = 2, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 10,
    DPS_RANGED = 20 }

-- Items by link: stats and info.
local items = {}
local function Item(id, loc, stats, extra)
    local link = ("|cff1eff00|Hitem:%d::::::::60|h[Item %d]|h|r"):format(id, id)
    local info = { itemID = id, classID = loc:find("WEAPON") and 2 or 4, subClassID = 0, equipLoc = loc }
    for k, v in pairs(extra or {}) do info[k] = v end
    items[link] = { stats = stats, info = info }
    return link
end

local worn = {}
local function Ctx(overrides)
    local ctx = {
        ready = true, class = "WARRIOR", level = 60, role = "ARMS", roleLabel = "Arms: Raid", tank = false,
        weights = weights, dual = true,
        info = function(link) return items[link] and items[link].info or nil end,
        stats = function(link) return items[link] and items[link].stats or nil end,
        worn = function(slot) return worn[slot] end,
        canUse = function() return true end,
    }
    for k, v in pairs(overrides or {}) do ctx[k] = v end
    return ctx
end

local head1 = Item(1, "INVTYPE_HEAD", { ITEM_MOD_STRENGTH_SHORT = 10, ITEM_MOD_STAMINA_SHORT = 10 })          -- 30
local head2 = Item(2, "INVTYPE_HEAD", { ITEM_MOD_STRENGTH_SHORT = 20, ITEM_MOD_STAMINA_SHORT = 10 })          -- 40
local chest = Item(3, "INVTYPE_CHEST", { ITEM_MOD_STRENGTH_SHORT = 70, ITEM_MOD_STAMINA_SHORT = 0 })          -- 70
worn[1], worn[5] = head1, chest                                                                               -- character score 100

local r = J.Evaluate(Ctx(), head2)
assert(r.status == "OK" and r.upgrade == 10 and math.abs(r.upgradePct - 10) < 1e-9, "10 more of 100 is +10%")
assert(r.itemScore == 40 and r.equippedScore == 30 and r.equippedLink == head1 and r.slot == 1)
assert(r.characterScore == 100 and r.newCharacterScore == 110 and r.specName == "Arms: Raid")
assert(r.parts[1].key == "ITEM_MOD_STRENGTH_SHORT", "the stat that moved the score leads")

-- A downgrade is negative; the same item already worn is no change.
local worse = Item(4, "INVTYPE_HEAD", { ITEM_MOD_STRENGTH_SHORT = 5 })
assert(J.Evaluate(Ctx(), worse).upgradePct == -25, "5 instead of 30 is -25 of 100")
local same = J.Evaluate(Ctx(), head1)
assert(same.equipped and same.upgradePct == 0, "the worn item compares to itself")

-- An empty slot: the whole item is the gain.
worn[2] = nil
local neck = Item(5, "INVTYPE_NECK", { ITEM_MOD_STAMINA_SHORT = 10 })
local rn = J.Evaluate(Ctx(), neck)
assert(rn.upgrade == 20 and math.abs(rn.upgradePct - 20) < 1e-9 and rn.equippedLink == nil, "empty slot")

-- Rings: replace the weaker ring.
local ringA = Item(6, "INVTYPE_FINGER", { ITEM_MOD_STRENGTH_SHORT = 10 })
local ringB = Item(7, "INVTYPE_FINGER", { ITEM_MOD_STRENGTH_SHORT = 30 })
worn[11], worn[12] = ringB, ringA
local ringNew = Item(8, "INVTYPE_FINGER", { ITEM_MOD_STRENGTH_SHORT = 20 })
local rr = J.Evaluate(Ctx(), ringNew)
assert(rr.slot == 12 and rr.upgrade == 10 and rr.equippedLink == ringA, "it replaces the weaker ring")
-- A unique ring you already wear can only replace itself.
local unique = Item(9, "INVTYPE_FINGER", { ITEM_MOD_STRENGTH_SHORT = 20 }, { unique = true })
-- The same base item with an enchant: a different item string, so it is not "the very same item".
local wornUnique = "|cff1eff00|Hitem:9:2564:::::::60|h[Item 9]|h|r"
items[wornUnique] = { stats = { ITEM_MOD_STRENGTH_SHORT = 15 }, info = { itemID = 9, classID = 4, subClassID = 0, equipLoc = "INVTYPE_FINGER", unique = true } }
worn[12] = wornUnique
local ru = J.Evaluate(Ctx(), unique)
assert(ru.slot == 12 and ru.upgrade == 5, "unique: only the slot that holds the same item is on offer")
worn[11], worn[12] = nil, nil

-- Hands. Dual wielder wearing a 1H main and a 1H off.
local main1 = Item(20, "INVTYPE_WEAPON", { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 5 })                 -- 50
local off1 = Item(21, "INVTYPE_WEAPON", { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 3 })                  -- 30
worn[16], worn[17] = main1, off1
local weapon = Item(22, "INVTYPE_WEAPON", { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 4 })                -- 40
local rw = J.Evaluate(Ctx(), weapon)
assert(rw.slot == 17 and rw.upgrade == 10, "a one-hander takes the better of the two hands to replace")
assert(J.Evaluate(Ctx({ dual = false }), weapon).slot == 16, "no dual wield: main hand only")
local twoHand = Item(23, "INVTYPE_2HWEAPON", { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 12 })            -- 120
local r2 = J.Evaluate(Ctx(), twoHand)
assert(r2.upgrade == 120 - 80 and r2.slot == 16 and r2.note == "Also takes off your off hand", "a two-hander replaces both hands")

-- Shield tank never gets a two-hander recommended.
local shield = Item(24, "INVTYPE_SHIELD", { ITEM_MOD_STAMINA_SHORT = 20 })                          -- 40
worn[16], worn[17] = Item(25, "INVTYPE_WEAPON", { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 1 }), shield
local huge2h = Item(26, "INVTYPE_2HWEAPON", { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 30 })              -- 300
assert(J.Evaluate(Ctx({ tank = true }), huge2h).upgradePct == 0, "shield tank: no upgrade from a two-hander")
assert(J.Evaluate(Ctx({ tank = false }), huge2h).upgradePct > 0, "others may still gain")

-- Wearing a two-hander: a shield takes it off, a one-hander replaces it.
worn[16], worn[17] = Item(27, "INVTYPE_2HWEAPON", { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 10 }), nil     -- 100
local rs = J.Evaluate(Ctx(), shield)
assert(rs.upgrade == 40 - 100 and rs.note == "Takes off your two-hander", "a shield against a worn two-hander")
assert(rs.slot == 17 and rs.replaces[1] == 16 and rs.replaces[2] == 17, "it sits in the off hand, and both hands change")

-- Ranged weapons use the ranged DPS weight.
local bow = Item(28, "INVTYPE_RANGED", { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 2 })
worn[16], worn[17], worn[18] = nil, nil, nil
assert(J.Evaluate(Ctx(), bow).itemScore == 40, "ranged DPS counts at the ranged weight")

-- Items with nothing the build wants score zero.
local junk = Item(29, "INVTYPE_WAIST", { ITEM_MOD_SPIRIT_SHORT = 50 })
assert(J.Evaluate(Ctx(), junk).itemScore == 0)

-- Reasons.
local function Reason(ctx, link) local res, why = J.Evaluate(ctx, link) assert(res == nil) return why end
assert(Reason(Ctx(), "garbage") == "BAD_LINK")
assert(Reason(Ctx({ ready = false }), head2) == "NOT_READY")
assert(Reason(Ctx({ canUse = function() return false end }), head2) == "NOT_USABLE")
assert(Reason(Ctx({ info = function() return nil end }), head2) == "NOT_CACHED")
assert(Reason(Ctx({ stats = function() return nil end }), head2) == "NOT_CACHED")
local potion = "|cffffffff|Hitem:99::::::::60|h[Potion]|h|r"
items[potion] = { stats = {}, info = { itemID = 99, classID = 0, subClassID = 0, equipLoc = "" } }
assert(Reason(Ctx(), potion) == "NOT_EQUIPPABLE")
local shirt = Item(98, "INVTYPE_BODY", {})
assert(Reason(Ctx(), shirt) == "NOT_EQUIPPABLE", "shirts are not scored")
local offWeapon = Item(97, "INVTYPE_WEAPONOFFHAND", { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 5 })
assert(Reason(Ctx({ dual = false }), offWeapon) == "NOT_USABLE", "an off-hand weapon needs dual wield")

-- A level the character has not reached yet is reported, not refused.
local future = Item(96, "INVTYPE_HEAD", { ITEM_MOD_STRENGTH_SHORT = 40 }, { minLevel = 70 })
assert(J.Evaluate(Ctx(), future).requiredLevel == 70)

-- Sets and enchants are reported, never priced.
for k in pairs(worn) do worn[k] = nil end
local MIGHT, WRATH = { setID = 209, setName = "Battlegear of Might" }, { setID = 218, setName = "Battlegear of Wrath" }
local mHead = Item(50, "INVTYPE_HEAD", { ITEM_MOD_STRENGTH_SHORT = 10 }, MIGHT)
local mChest = Item(51, "INVTYPE_CHEST", { ITEM_MOD_STRENGTH_SHORT = 10 }, MIGHT)
local mLegs = Item(52, "INVTYPE_LEGS", { ITEM_MOD_STRENGTH_SHORT = 10 }, MIGHT)
local plainHead = Item(53, "INVTYPE_HEAD", { ITEM_MOD_STRENGTH_SHORT = 25 })
local wHead = Item(54, "INVTYPE_HEAD", { ITEM_MOD_STRENGTH_SHORT = 25 }, WRATH)
local mHead2 = Item(55, "INVTYPE_HEAD", { ITEM_MOD_STRENGTH_SHORT = 25 }, MIGHT)
worn[1], worn[5], worn[7] = mHead, mChest, mLegs
local function Lists(res) return table.concat(res.warnings, "|"), table.concat(res.perks, "|") end
local w, p

-- A plain item over a set piece breaks the set; the score is what it is without sets.
local rb = J.Evaluate(Ctx(), plainHead)
w, p = Lists(rb)
assert(w == "Breaks Battlegear of Might: you wear 3 of it" and p == "", w .. "/" .. p)
assert(rb.upgrade == 15 and math.abs(rb.upgradePct - 50) < 1e-9, "the warning does not touch the score")
-- A piece of another set breaks this one too, and has no perk: nothing else of its set is worn.
w, p = Lists(J.Evaluate(Ctx(), wHead))
assert(w == "Breaks Battlegear of Might: you wear 3 of it" and p == "", w .. "/" .. p)
-- Another piece of the same set keeps it whole: the replaced piece is not counted twice.
local rk = J.Evaluate(Ctx(), mHead2)
w, p = Lists(rk)
assert(w == "" and p == "Battlegear of Might: 3 of it worn with this", w .. "/" .. p)
assert(rk.upgrade == 15 and rk.upgradePct == rb.upgradePct, "the perk does not touch the score")
-- A set piece into an empty slot adds to the count.
local mNeck = Item(56, "INVTYPE_NECK", { ITEM_MOD_STRENGTH_SHORT = 5 }, MIGHT)
w, p = Lists(J.Evaluate(Ctx(), mNeck))
assert(w == "" and p == "Battlegear of Might: 4 of it worn with this", w .. "/" .. p)
-- One worn piece is no set to break, and the first piece of a set is no perk.
worn[5], worn[7] = nil, nil
w, p = Lists(J.Evaluate(Ctx(), plainHead))
assert(w == "" and p == "", "a lone piece has no bonus to lose: " .. w)
w, p = Lists(J.Evaluate(Ctx(), mHead2))
assert(w == "" and p == "", "replacing the only piece with another leaves one: " .. p)
-- Sets the game could not name.
local anonHead = Item(57, "INVTYPE_HEAD", { ITEM_MOD_STRENGTH_SHORT = 10 }, { setID = 300 })
local anonChest = Item(58, "INVTYPE_CHEST", { ITEM_MOD_STRENGTH_SHORT = 10 }, { setID = 300 })
local anonLegs = Item(59, "INVTYPE_LEGS", { ITEM_MOD_STRENGTH_SHORT = 10 }, { setID = 300 })
worn[1], worn[5] = anonHead, anonChest
w, p = Lists(J.Evaluate(Ctx(), plainHead))
assert(w == "Breaks a set: you wear 2 pieces" and p == "", w)
w, p = Lists(J.Evaluate(Ctx(), anonLegs))
assert(w == "" and p == "A set: 3 pieces worn with this", p)
-- A set of zero is no set.
local zeroHead = Item(60, "INVTYPE_HEAD", { ITEM_MOD_STRENGTH_SHORT = 10 }, { setID = 0 })
local zeroChest = Item(61, "INVTYPE_CHEST", { ITEM_MOD_STRENGTH_SHORT = 10 }, { setID = 0 })
worn[1], worn[5] = zeroHead, zeroChest
w, p = Lists(J.Evaluate(Ctx(), plainHead))
assert(w == "" and p == "", "set 0: " .. w)
-- A very long set name still fits one line, and is not cut inside a character.
local long = { setID = 400, setName = ("\195\169"):rep(60) }
worn[1], worn[5] = Item(62, "INVTYPE_HEAD", { ITEM_MOD_STRENGTH_SHORT = 10 }, long), Item(63, "INVTYPE_CHEST", { ITEM_MOD_STRENGTH_SHORT = 10 }, long)
local rl = J.Evaluate(Ctx(), plainHead)
assert(#rl.warnings == 1 and #rl.warnings[1] < 70, "long names are cut: " .. #rl.warnings[1])
assert(rl.warnings[1]:match("^Breaks (.-)%.%.%.: you wear 2 of it$"):gsub("\195\169", "") == "", "cut between characters")
local rlp = J.Evaluate(Ctx(), Item(64, "INVTYPE_LEGS", { ITEM_MOD_STRENGTH_SHORT = 10 }, long))
assert(#rlp.perks == 1 and #rlp.perks[1] < 70)

-- Enchants: the second field of the worn item's string.
for k in pairs(worn) do worn[k] = nil end
local function Enchanted(id, enchant, loc, stats)
    local link = ("|cff1eff00|Hitem:%d:%s:::::::60|h[Item %d]|h|r"):format(id, enchant, id)
    items[link] = { stats = stats, info = { itemID = id, classID = loc:find("WEAPON") and 2 or 4, subClassID = 0, equipLoc = loc } }
    return link
end
worn[1] = Enchanted(70, "1503", "INVTYPE_HEAD", { ITEM_MOD_STRENGTH_SHORT = 10 })
local re = J.Evaluate(Ctx(), plainHead)
w, p = Lists(re)
assert(w == "Your head is enchanted; the enchant is lost" and p == "", w)
assert(re.upgrade == 15 and math.abs(re.upgradePct - 150) < 1e-9, "the enchant is not priced")
worn[1] = Enchanted(71, "0", "INVTYPE_HEAD", { ITEM_MOD_STRENGTH_SHORT = 10 })
assert(#J.Evaluate(Ctx(), plainHead).warnings == 0, "enchant 0 is no enchant")
worn[1] = Item(72, "INVTYPE_HEAD", { ITEM_MOD_STRENGTH_SHORT = 10 })
assert(#J.Evaluate(Ctx(), plainHead).warnings == 0, "an empty field is no enchant")
-- Only the item that comes off counts: the kept ring's enchant is safe.
worn[1] = nil
worn[11] = Enchanted(73, "2564", "INVTYPE_FINGER", { ITEM_MOD_STRENGTH_SHORT = 30 })
worn[12] = Item(74, "INVTYPE_FINGER", { ITEM_MOD_STRENGTH_SHORT = 10 })
local midRing = Item(75, "INVTYPE_FINGER", { ITEM_MOD_STRENGTH_SHORT = 20 })
local rg = J.Evaluate(Ctx(), midRing)
assert(rg.slot == 12 and #rg.warnings == 0, "the enchanted ring stays on")
worn[11], worn[12] = worn[12], worn[11]
rg = J.Evaluate(Ctx(), midRing)
assert(rg.slot == 11 and #rg.warnings == 0, "wherever it sits")
worn[11], worn[12] = nil, nil
-- A two-hander over two enchanted weapons: one warning, naming the main hand.
worn[16] = Enchanted(76, "1900", "INVTYPE_WEAPON", { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 5 })
worn[17] = Enchanted(77, "1900", "INVTYPE_WEAPON", { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 3 })
local big = Item(78, "INVTYPE_2HWEAPON", { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 12 })
local rt = J.Evaluate(Ctx(), big)
w = Lists(rt)
assert(w == "Your main hand is enchanted; the enchant is lost" and rt.upgrade == 40 and rt.note == "Also takes off your off hand", w)
-- Only the off hand enchanted: it is the one named.
worn[16] = Item(79, "INVTYPE_WEAPON", { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 5 })
assert(Lists(J.Evaluate(Ctx(), big)) == "Your off hand is enchanted; the enchant is lost")
-- A set break and an enchant together are two warnings.
for k in pairs(worn) do worn[k] = nil end
local eMight = "|cff1eff00|Hitem:50:1503:::::::60|h[Item 50]|h|r"
items[eMight] = items[mHead]
worn[1], worn[5] = eMight, mChest
w = Lists(J.Evaluate(Ctx(), plainHead))
assert(w == "Breaks Battlegear of Might: you wear 2 of it|Your head is enchanted; the enchant is lost", w)
-- The item already worn carries empty lists, not nil.
local worn1 = J.Evaluate(Ctx(), eMight)
assert(worn1.equipped and type(worn1.warnings) == "table" and #worn1.warnings == 0 and type(worn1.perks) == "table" and #worn1.perks == 0)
assert(J.EnchantID("item:5:12:3") == 12 and J.EnchantID("item:5::3") == nil and J.EnchantID(nil) == nil)

-- A naked character: percent is capped rather than infinite.
for k in pairs(worn) do worn[k] = nil end
local naked = J.Evaluate(Ctx(), head2)
assert(naked.upgradePct == 100 and naked.characterScore == 0, "no gear: a clean 100%")

-- A second copy of a worn item. The link alone cannot tell the two apart, so the caller says it is a spare:
-- it is then judged for the slots that do not hold the worn one.
local sword = Item(80, "INVTYPE_WEAPON", { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 5 })                 -- 50
local dagger = Item(81, "INVTYPE_WEAPON", { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 2 })                -- 20
worn[16], worn[17] = sword, dagger
local asWorn = J.Evaluate(Ctx(), sword)
assert(asWorn.equipped and asWorn.slot == 16 and asWorn.upgrade == 0, "nothing said: it is the worn sword")
local second = J.Evaluate(Ctx(), sword, true)
assert(not second.equipped and second.slot == 17 and second.upgrade == 30 and second.equippedLink == dagger,
    "a second sword goes in the off hand, over the dagger")
local noDual = J.Evaluate(Ctx({ dual = false }), sword, true)
assert(not noDual.equipped and noDual.upgrade == 0 and noDual.upgradePct == 0, "without dual wield there is no other hand")
worn[16], worn[17] = nil, nil
local band = Item(82, "INVTYPE_FINGER", { ITEM_MOD_STRENGTH_SHORT = 20 })
local weak = Item(83, "INVTYPE_FINGER", { ITEM_MOD_STRENGTH_SHORT = 5 })
worn[11], worn[12] = band, weak
local otherRing = J.Evaluate(Ctx(), band, true)
assert(otherRing.slot == 12 and otherRing.upgrade == 15 and otherRing.equippedLink == weak, "a second ring replaces the other ring")
worn[11], worn[12] = weak, band
assert(J.Evaluate(Ctx(), band, true).slot == 11, "whichever slot the worn copy is in")
worn[11], worn[12] = band, nil
assert(J.Evaluate(Ctx(), band, true).upgrade == 20, "an empty second slot takes the whole ring")
worn[11], worn[12] = band, band
local third = J.Evaluate(Ctx(), band, true)
assert(third.upgrade == 0 and third.upgradePct == 0 and not third.equipped, "both slots hold it already: a third is no gain")
worn[11], worn[12] = nil, nil
-- Only one of a unique item can be worn, so its spare is no gain even with the other slot empty.
local charm = Item(84, "INVTYPE_TRINKET", { ITEM_MOD_STRENGTH_SHORT = 20 }, { unique = true })
worn[13] = charm
local spareCharm = J.Evaluate(Ctx(), charm, true)
assert(spareCharm.upgrade == 0 and spareCharm.upgradePct == 0, "a unique trinket is not worn twice")
worn[13] = nil
-- One slot and it holds the copy.
worn[1] = head1
assert(J.Evaluate(Ctx(), head1, true).upgrade == 0, "a spare of the worn helm is no gain")

-- A worn item the game has not loaded scores nothing, so the result says its numbers cannot be trusted.
worn[1], worn[5] = head1, chest
local function Unloaded(kind)
    return Ctx({ [kind] = function(link) if link ~= head1 then return items[link] and items[link][kind] end end })
end
assert(J.Evaluate(Unloaded("stats"), head2).incomplete == true, "the worn helm's stats are missing")
assert(J.Evaluate(Unloaded("info"), head2).incomplete == true, "the worn helm's item data is missing")
assert(J.Evaluate(Unloaded("info"), chest).incomplete == true, "also when the item asked about is the worn one")
assert(J.Evaluate(Ctx(), head2).incomplete == nil, "everything loaded")
for k in pairs(worn) do worn[k] = nil end

assert(J.PercentText(4.234) == "+4.2%" and J.PercentText(-1.3) == "-1.3%" and J.PercentText(0.01) == "0%")
print("PASS: gear judge")
