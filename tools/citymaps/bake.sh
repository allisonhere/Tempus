#!/bin/sh
# Rebuilds Modules/Waypoints/CityMaps.lua from the installed game. Needed after a patch that changes a capital.
# KEEP_GEOMETRY=1 reuses the geometry from the last run.
# Usage: WOW="<World of Warcraft folder>" tools/citymaps/bake.sh CACHE_DIR
# CACHE_DIR must hold checkouts of CascLib (casclib, built in casclib/build) and Recast (recast, v1.6.0),
# and the CMaNGOS classic-db dump as db.sql.gz.
set -e
C=$1; D=$(dirname "$0"); export CASCLIB="$C/casclib/build/libcasc.so"
g++ -O2 -std=c++17 -I"$C/recast/Recast/Include" "$D/walkable.cpp" "$C"/recast/Recast/Source/*.cpp -o "$C/walkable"
lua5.1 "$D/targets.lua" > "$C/targets.txt"
python3 "$D/floors.py" "$C"
[ -n "$KEEP_GEOMETRY" ] || python3 "$D/extract.py" "$C"
while read -r id box; do
    grep "^$id " "$C/targets.txt" | cut -d' ' -f2- > "$C/$id.targets"
    echo "== $id"; "$C/walkable" "$C/$id.tris" "$C/$id.water" "$C/$id.json" $box "$C/$id.targets"
done <<B
1453 -9174 -35 -7975 1743
1454 1318 -5103 2294 -3660
1455 -5117 -1524 -4549 -693
1456 -1566 -547 -830 537
1457 9512 1860 10258 2958
1458 1217 -106 1898 893
B
python3 "$D/pack.py" "$C" Modules/Waypoints/CityMaps.lua
