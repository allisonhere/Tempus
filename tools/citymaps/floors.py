"""Adds each destination's floor height to targets.txt, from an open vanilla database (CMaNGOS classic-db).

Only used to choose between floors that lie above each other. The heights that ship come from our own ground.
Usage: python3 floors.py CACHE_DIR, with the database dump at CACHE_DIR/db.sql.gz.
"""
import gzip, math, re, sys

cache = sys.argv[1]
ANY = 9999  # no known floor
sql = gzip.open(f"{cache}/db.sql.gz", "rt", encoding="utf8", errors="replace").read()


def columns(table):
    return re.findall(r"^\s*`(\w+)`", re.search(r"CREATE TABLE `%s` \((.*?)\n\)" % table, sql, re.S).group(1), re.M)


def rows(table):
    for m in re.finditer(r"INSERT INTO `%s`[^\n]*? VALUES\s*(.*?);\n" % table, sql, re.S):
        for r in re.finditer(r"\(((?:'(?:[^'\\]|\\.)*'|[^()'])*)\)", m.group(1)):
            yield [x.strip("'") for x in re.findall(r"'(?:[^'\\]|\\.)*'|[^,]+", r.group(1))]


at = columns("creature_template").index("Name")
names = {r[0]: r[at].replace("\\'", "'") for r in rows("creature_template")}
want = [columns("creature").index(c) for c in ("id", "map", "position_x", "position_y", "position_z")]
spawns = {}
for r in rows("creature"):
    spawns.setdefault(names.get(r[want[0]]), []).append([float(r[k]) for k in want[1:]])

found, rest = [], []
for line in open(f"{cache}/targets.txt"):
    ui, x, y, name = line.split()
    x, y, continent = float(x), float(y), 1 if ui in ("1454", "1456", "1457") else 0
    near = min(((math.hypot(s[1] - x, s[2] - y), s[3]) for s in spawns.get(name.split("/")[1].replace("_", " "), []) if s[0] == continent), default=(99, 0))
    (found if near[0] < 12 else rest).append([ui, x, y, near[1], name])
# These trainers stand in the Wizard's Sanctum. The way in is the portal at the top of the Mage Tower.
for t in found:
    if t[4] in ("Mage/Jennea_Cannon", "Portal/Larimaine_Purdue"):
        t[1:4] = -9015.97, 875.32, 148.6
for t in rest:
    close = min((f for f in found if f[0] == t[0]), key=lambda f: math.hypot(f[1] - t[1], f[2] - t[2]))
    far = math.hypot(close[1] - t[1], close[2] - t[2])
    t[3] = close[3] if far < 15 else ANY
    print(f"{t[0]} {t[4]} is not in the database; using", f"the floor of {close[4]}" if far < 15 else "the closest ground")
with open(f"{cache}/targets.txt", "w") as f:
    for t in found + rest:
        f.write("%s %.2f %.2f %.1f %s\n" % tuple(t))
