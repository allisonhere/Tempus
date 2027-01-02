// Turns a city's triangles into walkable polygons with Recast.
// Usage: walkable CITY.tris CITY.water OUT.json xmin ymin xmax ymax TARGETS (lines of "x y z name")
#include <Recast.h>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <algorithm>
#include <map>
#include <set>
#include <string>
#include <unordered_map>
#include <vector>

static std::vector<float> Read(const char* path) {
    FILE* f = fopen(path, "rb");
    if (!f) { perror(path); exit(1); }
    fseek(f, 0, SEEK_END);
    std::vector<float> v(ftell(f) / 4);
    rewind(f);
    if (fread(v.data(), 4, v.size(), f) != v.size()) exit(1);
    fclose(f);
    return v;
}
static void Need(bool ok, const char* what) { if (!ok) { fprintf(stderr, "failed: %s\n", what); exit(1); } }

int main(int argc, char** argv) {
    Need(argc == 9, "arguments");
    std::vector<float> in = Read(argv[1]), water = Read(argv[2]);
    // Recast is y up: its x is north, its z is west.
    const float cs = 0.4f, ch = 0.2f;
    const int height = (int)ceilf(2.0f / ch), climb = (int)floorf(1.3f / ch), radius = 1;
    float lo[3] = {(float)atof(argv[4]), 1e9f, (float)atof(argv[5])}, hi[3] = {(float)atof(argv[6]), -1e9f, (float)atof(argv[7])};
    int nt = (int)(in.size() / 9);
    std::vector<float> v(in.size());
    std::vector<unsigned char> area(nt);
    for (size_t i = 0; i < in.size(); i += 3) {
        v[i] = in[i]; v[i + 1] = in[i + 2]; v[i + 2] = in[i + 1];
        lo[1] = rcMin(lo[1], v[i + 1]); hi[1] = rcMax(hi[1], v[i + 1]);
    }
    for (int t = 0; t < nt; ++t) {
        const float* p = &v[t * 9];
        float a[3], b[3], n[3];
        rcVsub(a, p + 3, p); rcVsub(b, p + 6, p); rcVcross(n, a, b);
        float len = sqrtf(rcVdot(n, n));
        area[t] = len > 0 && fabsf(n[1]) / len > cosf(50 * RC_PI / 180) ? RC_WALKABLE_AREA : RC_NULL_AREA;
    }
    rcContext ctx(false);
    int w, h;
    rcCalcGridSize(lo, hi, cs, &w, &h);
    rcHeightfield* hf = rcAllocHeightfield();
    Need(rcCreateHeightfield(&ctx, *hf, w, h, lo, hi, cs, ch), "heightfield");
    Need(rcRasterizeTriangles(&ctx, v.data(), area.data(), nt, *hf, climb), "rasterize");
    rcFilterLowHangingWalkableObstacles(&ctx, climb, *hf);
    rcFilterLedgeSpans(&ctx, height, climb, *hf);
    rcFilterWalkableLowHeightSpans(&ctx, height, *hf);
    rcCompactHeightfield* chf = rcAllocCompactHeightfield();
    Need(rcBuildCompactHeightfield(&ctx, height, climb, *hf, *chf), "compact");
    rcFreeHeightField(hf);

    // Nobody wants a route along the bottom of a canal: ground under water too deep to wade is not walkable.
    const float wc = 1.5f;
    std::unordered_map<long long, std::vector<float>> wet;
    auto key = [&](float x, float y) { return (long long)floorf(x / wc) * 1000003LL + (long long)floorf(y / wc); };
    for (size_t i = 0; i + 2 < water.size(); i += 3) {
        auto& l = wet[key(water[i], water[i + 1])];
        bool have = false;
        for (float z : l) have = have || fabsf(z - water[i + 2]) < 0.5f;
        if (!have) l.push_back(water[i + 2]);
    }
    int drowned = 0;
    for (int z = 0; z < h; ++z) for (int x = 0; x < w; ++x) {
        auto it = wet.find(key(lo[0] + (x + .5f) * cs, lo[2] + (z + .5f) * cs));
        if (it == wet.end()) continue;
        const rcCompactCell& c = chf->cells[x + z * w];
        for (int i = c.index; i < (int)(c.index + c.count); ++i) {
            float y = lo[1] + chf->spans[i].y * ch;
            for (float s : it->second) if (y < s - 1.4f && y > s - 40) { if (chf->areas[i]) ++drowned; chf->areas[i] = RC_NULL_AREA; }
        }
    }
    Need(rcErodeWalkableArea(&ctx, radius, *chf), "erode");

    // Roofs and hillsides are walkable too. Keep the one connected piece of ground with the most destinations by it.
    struct Target { float x, y, z; std::string name; };
    std::vector<Target> targets;
    { FILE* f = fopen(argv[8], "r"); Need(f != nullptr, "targets"); float x, y, z; char n[200];
      while (fscanf(f, "%f %f %f %199s", &x, &y, &z, n) == 4) targets.push_back({x, y, z, n}); fclose(f); }
    std::vector<int> piece(chf->spanCount, 0), cellOf(chf->spanCount), stack, sizes(1, 0);
    for (int c = 0; c < w * h; ++c) for (unsigned i = chf->cells[c].index; i < chf->cells[c].index + chf->cells[c].count; ++i) cellOf[i] = c;
    for (int start = 0; start < chf->spanCount; ++start) {
        if (!chf->areas[start] || piece[start]) continue;
        int id = (int)sizes.size(); sizes.push_back(0);
        piece[start] = id; stack.push_back(start);
        while (!stack.empty()) {
            int i = stack.back(); stack.pop_back(); ++sizes[id];
            for (int d = 0; d < 4; ++d) {
                int con = rcGetCon(chf->spans[i], d);
                if (con == RC_NOT_CONNECTED) continue;
                int j = chf->cells[cellOf[i] + rcGetDirOffsetX(d) + rcGetDirOffsetY(d) * w].index + con;
                if (chf->areas[j] && !piece[j]) { piece[j] = id; stack.push_back(j); }
            }
        }
    }
    auto near = [&](const Target& t, float reach, auto&& visit) {
        int cx = (int)((t.x - lo[0]) / cs), cz = (int)((t.y - lo[2]) / cs), r = (int)(reach / cs);
        for (int z = rcMax(0, cz - r); z <= rcMin(h - 1, cz + r); ++z) for (int x = rcMax(0, cx - r); x <= rcMin(w - 1, cx + r); ++x) {
            const rcCompactCell& c = chf->cells[x + z * w];
            for (unsigned i = c.index; i < c.index + c.count; ++i) if (piece[i] && (t.z == 9999 || fabsf(lo[1] + chf->spans[i].y * ch - t.z) < 4)) visit(i, hypotf((x - cx) * cs, (z - cz) * cs));
        }
    };
    std::vector<int> votes(sizes.size(), 0);
    for (auto& t : targets) {
        std::unordered_map<int, bool> seen;
        near(t, 3, [&](int i, float) { if (!seen[piece[i]]) { seen[piece[i]] = true; ++votes[piece[i]]; } });
    }
    int best = 0;
    for (int i = 1; i < (int)votes.size(); ++i) if (votes[i] > votes[best] || (votes[i] == votes[best] && sizes[i] > sizes[best])) best = i;
    for (auto& t : targets) {
        float d = 1e9f, z = 0;
        near(t, 25, [&](int i, float far) { if (piece[i] == best && far < d) { d = far; z = lo[1] + chf->spans[i].y * ch; } });
        if (d > 4) {
            printf("  NOT REACHED %s, nearest ground %.1f yards, others:", t.name.c_str(), d);
            std::unordered_map<int, bool> seen;
            near(t, 3, [&](int i, float) { if (!seen[piece[i]]) { seen[piece[i]] = true; printf(" [%d cells, %d votes, z %.0f]", sizes[piece[i]], votes[piece[i]], lo[1] + chf->spans[i].y * ch); } });
            printf("\n");
        }
    }
    printf("main ground: %d cells, %d of %d destinations\n", sizes[best], votes[best], (int)targets.size());
    for (int i = 0; i < chf->spanCount; ++i) if (piece[i] != best) chf->areas[i] = RC_NULL_AREA;
    Need(rcBuildDistanceField(&ctx, *chf), "distance");
    Need(rcBuildRegions(&ctx, *chf, 0, 40, 400), "regions");
    // Recast drops a few connections between regions, each a doorway nobody could be led through. Join such a pair
    // into one region and build again until every border on the ground is also one between polygons.
    rcPolyMesh* m = nullptr;
    size_t lost = 0;
    for (int round = 0; round < 12; ++round) {
        rcContourSet* cset = rcAllocContourSet();
        Need(rcBuildContours(&ctx, *chf, 1.0f, 40, *cset), "contours");
        m = rcAllocPolyMesh();
        Need(rcBuildPolyMesh(&ctx, *cset, 6, *m), "polygons");
        rcFreeContourSet(cset);
        std::map<std::pair<int, int>, int> ground;
        std::set<std::pair<int, int>> mesh;
        for (int i = 0; i < chf->spanCount; ++i) for (int d = 0; chf->areas[i] && d < 4; ++d) {
            int con = rcGetCon(chf->spans[i], d);
            if (con == RC_NOT_CONNECTED) continue;
            int j = chf->cells[cellOf[i] + rcGetDirOffsetX(d) + rcGetDirOffsetY(d) * w].index + con;
            int p = chf->spans[i].reg, q = chf->spans[j].reg;
            if (chf->areas[j] && p && q && p < q) ++ground[{p, q}];
        }
        for (int i = 0; i < m->npolys; ++i) for (int k = 0; k < m->nvp; ++k) {
            unsigned short o = m->polys[i * m->nvp * 2 + m->nvp + k];
            if (m->polys[i * m->nvp * 2 + k] != RC_MESH_NULL_IDX && o < m->npolys) mesh.insert(std::minmax((int)m->regs[i], (int)m->regs[o]));
        }
        std::map<int, int> into;
        lost = 0;
        for (auto& g : ground) if (g.second >= 2 && !mesh.count(g.first)) {
            ++lost;
            if (!into.count(g.first.first) && !into.count(g.first.second)) into[g.first.second] = g.first.first;
        }
        printf("  round %d: %d connections lost\n", round + 1, (int)lost);
        if (!lost || round == 11) break;
        for (int i = 0; i < chf->spanCount; ++i) { auto it = into.find(chf->spans[i].reg); if (it != into.end()) chf->spans[i].reg = it->second; }
        rcFreePolyMesh(m);
    }

    FILE* f = fopen(argv[3], "w");
    fprintf(f, "{\"v\":[");
    for (int i = 0; i < m->nverts; ++i)
        fprintf(f, "%s[%.2f,%.2f,%.2f]", i ? "," : "", lo[0] + m->verts[i * 3] * cs, lo[2] + m->verts[i * 3 + 2] * cs, lo[1] + m->verts[i * 3 + 1] * ch);
    fprintf(f, "],\"p\":[");
    for (int i = 0; i < m->npolys; ++i) {
        const unsigned short* p = &m->polys[i * m->nvp * 2];
        fprintf(f, "%s[[", i ? "," : "");
        int n = 0;
        for (; n < m->nvp && p[n] != RC_MESH_NULL_IDX; ++n) fprintf(f, "%s%d", n ? "," : "", p[n]);
        fprintf(f, "],[");
        for (int k = 0; k < n; ++k) fprintf(f, "%s%d", k ? "," : "", p[m->nvp + k] & 0x8000 ? -1 : (int)p[m->nvp + k]);
        fprintf(f, "]]");
    }
    fprintf(f, "]}");
    fclose(f);
    printf("%d x %d cells, %d under water, %d corners, %d polygons\n", w, h, drowned, m->nverts, m->npolys);
}
