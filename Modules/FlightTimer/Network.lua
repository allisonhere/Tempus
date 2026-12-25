-- Forever 1.60.1.70245 directed connections, reduced from OpenMap Data/Forever/FlightData.lua.
--[[
MIT License

Copyright (c) 2026 OpenMap contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]]
local _, T = ...
-- Node ID -> English fallback name, faction (1 Alliance, 2 Horde, 3 both), destinations.
T.FlightTimer.network = {
    [2] = { "Stormwind, Elwynn", 1, { 4, 5, 6, 12, 19, 45, 71 } },
    [4] = { "Sentinel Hill, Westfall", 1, { 2, 5, 12, 19 } },
    [5] = { "Lakeshire, Redridge", 1, { 2, 4, 12, 71, 3276 } },
    [6] = { "Ironforge, Dun Morogh", 1, { 2, 7, 8, 14, 16, 43, 66, 67, 74 } },
    [7] = { "Menethil Harbor, Wetlands", 1, { 6, 8, 14, 16 } },
    [8] = { "Thelsamar, Loch Modan", 1, { 6, 7, 16, 3276 } },
    [10] = { "The Sepulcher, Silverpine Forest", 2, { 11, 13 } },
    [11] = { "Undercity, Tirisfal", 2, { 10, 13, 17, 21, 68, 76 } },
    [12] = { "Darkshire, Duskwood", 1, { 2, 4, 5, 19, 45 } },
    [13] = { "Tarren Mill, Hillsbrad", 2, { 10, 11, 17, 76 } },
    [14] = { "Southshore, Hillsbrad", 1, { 6, 7, 16, 43, 66 } },
    [16] = { "Refuge Pointe, Arathi", 1, { 6, 7, 8, 14, 43 } },
    [17] = { "Hammerfall, Arathi", 2, { 11, 13, 21, 76, 3203 } },
    [18] = { "Booty Bay, Stranglethorn", 2, { 20, 21, 56 } },
    [19] = { "Booty Bay, Stranglethorn", 1, { 2, 4, 12 } },
    [20] = { "Grom'gol, Stranglethorn", 2, { 18, 21, 56 } },
    [21] = { "Kargath, Badlands", 2, { 11, 17, 18, 20, 56, 70, 75, 3203 } },
    [22] = { "Thunder Bluff, Mulgore", 2, { 23, 25, 29, 30, 38, 40, 42, 44, 55, 77 } },
    [23] = { "Orgrimmar, Durotar", 2, { 22, 25, 40, 44, 48, 53, 55, 61 } },
    [25] = { "Crossroads, The Barrens", 2, { 22, 23, 29, 30, 40, 42, 44, 48, 55, 58, 61, 77, 80 } },
    [26] = { "Auberdine, Darkshore", 1, { 27, 28, 32, 33, 37, 41, 49, 64, 65 } },
    [27] = { "Rut'theran Village, Teldrassil", 1, { 26 } },
    [28] = { "Astranaar, Ashenvale", 1, { 26, 33, 64 } },
    [29] = { "Sun Rock Retreat, Stonetalon Mountains", 2, { 22, 25, 38 } },
    [30] = { "Freewind Post, Thousand Needles", 2, { 22, 25, 40, 42, 77 } },
    [31] = { "Thalanaar, Feralas", 1, { 32, 39, 41 } },
    [32] = { "Theramore, Dustwallow Marsh", 1, { 26, 31, 37, 39, 64, 80 } },
    [33] = { "Stonetalon Peak, Stonetalon Mountains", 1, { 26, 28, 37 } },
    [37] = { "Nijel's Point, Desolace", 1, { 26, 32, 33, 41 } },
    [38] = { "Shadowprey Village, Desolace", 2, { 22, 29, 42 } },
    [39] = { "Gadgetzan, Tanaris", 1, { 31, 32, 73, 79 } },
    [40] = { "Gadgetzan, Tanaris", 2, { 22, 23, 25, 30, 42, 55, 72, 79 } },
    [41] = { "Feathermoon, Feralas", 1, { 26, 31, 37, 73 } },
    [42] = { "Camp Mojache, Feralas", 2, { 22, 25, 30, 38, 40, 72 } },
    [43] = { "Aerie Peak, The Hinterlands", 1, { 6, 14, 16, 66, 67 } },
    [44] = { "Valormok, Azshara", 2, { 22, 23, 25, 48, 53, 61 } },
    [45] = { "Nethergarde Keep, Blasted Lands", 1, { 2, 12, 71 } },
    [48] = { "Bloodvenom Post, Felwood", 2, { 23, 25, 44, 53, 69 } },
    [49] = { "Moonglade", 1, { 26, 52, 65 } },
    [52] = { "Everlook, Winterspring", 1, { 49, 64, 65, 3242 } },
    [53] = { "Everlook, Winterspring", 2, { 23, 44, 48, 69, 3242 } },
    [55] = { "Brackenwall Village, Dustwallow Marsh", 2, { 22, 23, 25, 40 } },
    [56] = { "Stonard, Swamp of Sorrows", 2, { 18, 20, 21, 70, 3203 } },
    [58] = { "Zoram'gar Outpost, Ashenvale", 2, { 25, 61 } },
    [61] = { "Splintertree Post, Ashenvale", 2, { 23, 25, 44, 58 } },
    [62] = { "Nighthaven, Moonglade", 1, { 27 } },
    [63] = { "Nighthaven, Moonglade", 2, { 22 } },
    [64] = { "Talrendis Point, Azshara", 1, { 26, 28, 32, 52, 65, 80 } },
    [65] = { "Talonbranch Glade, Felwood", 1, { 26, 49, 52, 64 } },
    [66] = { "Chillwind Camp, Western Plaguelands", 1, { 6, 14, 43, 67 } },
    [67] = { "Light's Hope Chapel, Eastern Plaguelands", 1, { 6, 43, 66 } },
    [68] = { "Light's Hope Chapel, Eastern Plaguelands", 2, { 11, 76 } },
    [69] = { "Moonglade", 2, { 48, 53 } },
    [70] = { "Flame Crest, Burning Steppes", 2, { 21, 56, 75, 3203 } },
    [71] = { "Morgan's Vigil, Burning Steppes", 1, { 2, 5, 45, 74, 3276 } },
    [72] = { "Cenarion Hold, Silithus", 2, { 40, 42, 79 } },
    [73] = { "Cenarion Hold, Silithus", 1, { 39, 41, 79 } },
    [74] = { "Thorium Point, Searing Gorge", 1, { 6, 71 } },
    [75] = { "Thorium Point, Searing Gorge", 2, { 21, 70 } },
    [76] = { "Revantusk Village, The Hinterlands", 2, { 11, 13, 17, 68 } },
    [77] = { "Camp Taurajo, The Barrens", 2, { 22, 25, 30 } },
    [79] = { "Marshal's Refuge, Un'Goro Crater", 3, { 39, 40, 72, 73 } },
    [80] = { "Ratchet, The Barrens", 3, { 25, 32, 64 } },
    [559] = { "Summit of Eternity, Mount Hyjal", 3, { 3242 } },
    [3203] = { "Rog'mar, Riverglades", 2, { 17, 21, 56, 70 } },
    [3242] = { "Tainted Foothills, Mount Hyjal", 3, { 52, 53, 559 } },
    [3276] = { "Farholde Keep, Riverglades", 1, { 5, 8, 71 } },
}
