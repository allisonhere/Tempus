"""Collect the solid geometry of each capital from the game's map files: terrain, buildings and props.

Writes <cache>/<uiMapID>.tris (float32 triangles x north, y west, z up) and .water (x, y, z samples).
Reads the installed game through CascLib.
Usage: WOW="<World of Warcraft folder>" CASCLIB=<libcasc.so> python3 extract.py CACHE_DIR [uiMapID ...]
"""
import ctypes, functools, math, os, struct, sys
import numpy as np

T = 1600 / 3
WDT = {0: 775971, 1: 782779}
# uiMapID: continent, then the zone map's world rectangle (x min, y min, x max, y max) from UiMapAssignment.
CITIES = {
    1453: (0, -9154.17, -14.584, -7995.83, 1722.92),
    1454: (1, 1338.461, -5083.206, 2273.877, -3680.601),
    1455: (0, -5096.846, -1504.216, -4569.241, -713.591),
    1456: (1, -1545.833, -527.083, -850.0, 516.667),
    1457: (1, 9532.587, 1880.03, 10238.316, 2938.363),
    1458: (0, 1237.841, -86.182, 1877.945, 873.193),
}
cache = sys.argv[1]
missing = set()


casc = ctypes.CDLL(os.environ["CASCLIB"])
for name in ("CascOpenStorage", "CascOpenFile", "CascReadFile"):
    getattr(casc, name).restype = ctypes.c_bool
storage = ctypes.c_void_p()
if not casc.CascOpenStorage(f"{os.environ['WOW']}*wowf".encode(), 0, ctypes.byref(storage)):
    sys.exit(f"cannot open the game files, error {casc.GetCascError()}")


@functools.lru_cache(400)
def load(fdid):
    """A game file by its number, or nothing when the install lacks it."""
    f, got = ctypes.c_void_p(), ctypes.c_uint32()
    if not casc.CascOpenFile(storage, ctypes.c_void_p(int(fdid)), 0, 3, ctypes.byref(f)):
        missing.add(fdid)
        return b""
    size = casc.CascGetFileSize(f, None)
    buf = ctypes.create_string_buffer(size)
    ok = casc.CascReadFile(f, buf, size, ctypes.byref(got))
    casc.CascCloseFile(f)
    if not ok or got.value != size:
        missing.add(fdid)
        return b""
    return buf.raw


def chunks(data, at=0, end=None):
    end = len(data) if end is None else end
    while at + 8 <= end:
        size = struct.unpack_from("<I", data, at + 4)[0]
        yield data[at:at + 4][::-1].decode("latin1"), at + 8, size
        at += 8 + size


def rot(axis, deg):
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    return np.array({"x": [[1, 0, 0], [0, c, -s], [0, s, c]], "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]],
                     "z": [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[axis])


def placement(pos, r):
    at = np.array([32 * T - pos[2], 32 * T - pos[0], pos[1]])
    return rot("z", r[1] + 180) @ rot("y", r[0]) @ rot("x", r[2]), at


def quat(x, y, z, w):
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


props = {}
def prop(fdid):
    """The collision mesh of a model, or None for things you can walk through."""
    if fdid not in props:
        d = load(fdid)
        base = next((at for name, at, _ in chunks(d) if name == "12DM"), None) if d[:4] == b"MD21" else 0
        mesh = None
        if d and base is not None:
            ni, oi, nv, ov = struct.unpack_from("<4I", d, base + 216)
            if ni and nv:
                v = np.frombuffer(d, "<f4", nv * 3, base + ov).reshape(-1, 3)
                mesh = v[np.frombuffer(d, "<u2", ni, base + oi).reshape(-1, 3)]
        props[fdid] = mesh
    return props[fdid]


buildings = {}
def building(fdid, which):
    """Triangles and water samples of a building in its own space, with the furniture of its set."""
    if (fdid, which) in buildings:
        return buildings[fdid, which]
    d = load(fdid)
    c = {name: (at, size) for name, at, size in chunks(d)}
    groups = np.frombuffer(d, "<u4", c["GFID"][1] // 4, c["GFID"][0]) if "GFID" in c else []
    count = struct.unpack_from("<I", d, c["MOHD"][0] + 4)[0]
    groups = [int(g) for g in groups[:count]]
    tris, water = [], []
    for g in groups:
        gd = load(g)
        if not gd:
            continue
        top = next(at for name, at, _ in chunks(gd) if name == "MOGP")
        s = {name: (at, size) for name, at, size in chunks(gd, top + 68)}
        if "MOVT" in s:
            v = np.frombuffer(gd, "<f4", s["MOVT"][1] // 4, s["MOVT"][0]).reshape(-1, 3)
            if "MOVX" in s: idx = np.frombuffer(gd, "<u4", s["MOVX"][1] // 4, s["MOVX"][0])
            else: idx = np.frombuffer(gd, "<u2", s["MOVI"][1] // 2, s["MOVI"][0])
            if "MPY2" in s: f = np.frombuffer(gd, "<u2", s["MPY2"][1] // 2, s["MPY2"][0])[::2]
            else: f = np.frombuffer(gd, "u1", s["MOPY"][1], s["MOPY"][0])[::2]
            solid = ((f & 8) != 0) | (((f & 0x20) != 0) & ((f & 4) == 0))
            tris.append(v[idx.reshape(-1, 3)[:len(f)][solid]])
        if "MLIQ" in s:
            at = s["MLIQ"][0]
            xv, yv, xt, yt = struct.unpack_from("<4i", gd, at)
            bx, by, bz = struct.unpack_from("<3f", gd, at + 16)
            h = np.frombuffer(gd, np.dtype([("a", "<u4"), ("h", "<f4")]), xv * yv, at + 30)["h"].reshape(yv, xv)
            tf = np.frombuffer(gd, "u1", xt * yt, at + 30 + 8 * xv * yv).reshape(yt, xt)
            for j, i in zip(*np.nonzero((tf & 15) != 15)):
                for k in range(16):
                    water.append((bx + (i + (k % 4 + .5) / 4) * 25 / 6, by + (j + (k // 4 + .5) / 4) * 25 / 6, h[j, i]))
    if "MODD" in c and "MODI" in c:
        ids = np.frombuffer(d, "<u4", c["MODI"][1] // 4, c["MODI"][0])
        at, size = c["MODS"]
        sets = [struct.unpack_from("<2I", d, at + 32 * i + 20) for i in range(size // 32)]
        want = []
        for n in {0, which}:
            if n < len(sets):
                want += range(sets[n][0], sets[n][0] + sets[n][1])
        defs = [struct.unpack_from("<I3f4ff", d, c["MODD"][0] + 40 * i) for i in want]
        for q in defs:
            m = prop(int(ids[q[0] & 0xFFFFFF]))
            if m is not None:
                tris.append(m * q[8] @ quat(*q[4:8]).T + np.array(q[1:4]))
    buildings[fdid, which] = (np.concatenate(tris) if tris else np.zeros((0, 3, 3)), np.array(water).reshape(-1, 3))
    return buildings[fdid, which]


def terrain(d):
    tris, water = [], []
    unit = T / 16 / 8
    for name, at, size in chunks(d):
        if name == "MCNK":
            flags = struct.unpack_from("<I", d, at)[0]
            px, py, pz = struct.unpack_from("<3f", d, at + 0x68)
            if flags & 0x10000:
                raw = d[at + 0x14:at + 0x1C]
                hole = lambda r, c: raw[r] >> c & 1
            else:
                low = struct.unpack_from("<H", d, at + 0x3C)[0]
                hole = lambda r, c: low >> (r // 2 * 4 + c // 2) & 1
            v = next((a for n, a, _ in chunks(d, at + 128, at + size) if n == "MCVT"), None)
            if v is None:
                continue
            h = np.frombuffer(d, "<f4", 145, v) + pz
            o = lambda r, c: (px - r * unit, py - c * unit, h[r * 17 + c])
            for r in range(8):
                for c in range(8):
                    if hole(r, c):
                        continue
                    m = (px - (r + .5) * unit, py - (c + .5) * unit, h[r * 17 + 9 + c])
                    a, b, e, f = o(r, c), o(r, c + 1), o(r + 1, c + 1), o(r + 1, c)
                    tris += [(a, f, m), (f, e, m), (e, b, m), (b, a, m)]
        elif name == "MH2O":
            for n in range(256):
                info, layers, _ = struct.unpack_from("<3I", d, at + 12 * n)
                for k in range(layers):
                    q = at + info + 24 * k
                    _, _, lo, hi, x0, y0, w, hgt, mask, _ = struct.unpack_from("<2H2f4B2I", d, q)
                    yield_bits = d[at + mask:at + mask + 8] if mask else None
                    for j in range(hgt):
                        for i in range(w):
                            bit = j * w + i
                            if yield_bits and not yield_bits[bit // 8] >> (bit % 8) & 1:
                                continue
                            for s in range(16):
                                water.append((n // 16, n % 16, y0 + j + (s // 4 + .5) / 4, x0 + i + (s % 4 + .5) / 4, hi))
    return np.array(tris, "f4").reshape(-1, 3, 3), water


def main():
    only = [int(a) for a in sys.argv[2:]] or list(CITIES)
    for ui in only:
        cont, x0, y0, x1, y1 = CITIES[ui]
        x0, y0, x1, y1 = x0 - 20, y0 - 20, x1 + 20, y1 + 20
        wdt = load(WDT[cont])
        maid = next(at for name, at, _ in chunks(wdt) if name == "MAID")
        rows = range(int(32 - x1 / T), int(32 - x0 / T) + 1)
        cols = range(int(32 - y1 / T), int(32 - y0 / T) + 1)
        tiles = [(r, c) + struct.unpack_from("<2I", wdt, maid + 32 * (r * 64 + c)) for r in rows for c in cols]
        out, wet, seen = [], [], set()
        for r, c, root, obj in tiles:
            if not root:
                continue
            tr, w = terrain(load(root))
            out.append(tr)
            unit = T / 16 / 8
            wet += [((32 - r) * T - (a * 8 + j) * unit, (32 - c) * T - (b * 8 + i) * unit, z) for a, b, j, i, z in w]
            d = load(obj)
            ch = {name: (at, size) for name, at, size in chunks(d)}
            if "MDDF" in ch:
                at, size = ch["MDDF"]
                items = [struct.unpack_from("<2I6f2H", d, at + 36 * i) for i in range(size // 36)]
                assert all(q[9] & 0x40 for q in items), "models by name"
                items = [q for q in items if ("m", q[1]) not in seen]
                for q in items:
                    seen.add(("m", q[1]))
                    m = prop(q[0])
                    if m is not None:
                        R, p = placement(q[2:5], q[5:8])
                        out.append(m * (q[8] / 1024) @ R.T + p)
            if "MODF" in ch:
                at, size = ch["MODF"]
                for i in range(size // 64):
                    q = struct.unpack_from("<2I12f4H", d, at + 64 * i)
                    assert q[14] & 8, "building by name"
                    if ("w", q[1]) in seen:
                        continue
                    seen.add(("w", q[1]))
                    R, p = placement(q[2:5], q[5:8])
                    scale = q[17] / 1024 if q[14] & 4 and q[17] else 1
                    tri, water = building(q[0], q[15])
                    tri = tri * scale @ R.T + p
                    if len(tri):
                        a, b = tri.reshape(-1, 3).min(0), tri.reshape(-1, 3).max(0)
                        e = (32 * T - q[13], 32 * T - q[11], q[9], 32 * T - q[10], 32 * T - q[8], q[12])
                        fit = max(abs(a[0] - e[0]), abs(b[0] - e[3]), abs(a[1] - e[1]), abs(b[1] - e[4]))
                        if b[0] > x0 and a[0] < x1 and b[1] > y0 and a[1] < y1 and len(tri) > 3000:
                            print(f"  {ui} building {q[0]} {len(tri)} triangles, off its recorded box by {fit:.1f}")
                    out.append(tri)
                    wet += map(tuple, water * scale @ R.T + p)
        tri = np.concatenate([o.astype("f4") for o in out])
        lo, hi = tri.min(1), tri.max(1)
        tri = tri[(hi[:, 0] > x0) & (lo[:, 0] < x1) & (hi[:, 1] > y0) & (lo[:, 1] < y1)]
        wet = np.array(wet, "f4").reshape(-1, 3)
        wet = wet[(wet[:, 0] > x0) & (wet[:, 0] < x1) & (wet[:, 1] > y0) & (wet[:, 1] < y1)]
        tri.astype("<f4").tofile(f"{cache}/{ui}.tris")
        wet.astype("<f4").tofile(f"{cache}/{ui}.water")
        print(f"{ui}: {len(tri)} triangles, {len(wet)} water samples, heights {tri[:, :, 2].min():.0f} to {tri[:, :, 2].max():.0f}, {len(missing)} files missing", flush=True)


main()
