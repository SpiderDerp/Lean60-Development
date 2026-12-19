#!/usr/bin/env python3
"""Extract Assets/Scenes/Level.unity into packed IntyBASIC data."""

from __future__ import annotations

import math
import re
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SCENE = ROOT / "Assets/Scenes/Level.unity"
PREFABS = ROOT / "Assets/Prefabs"
OUT = Path(__file__).resolve().parents[1]
PNG = OUT / "build" / "map_preview.png"

T_AIR, T_SOLID, T_SPIKE, T_BREAK, T_FIRE = 0, 1, 2, 3, 4
T_BARK, T_GLASS, T_SLIME = 5, 6, 7

OBJ = {
    "SpawnPoint": 1,
    "HazardProjectileSpawner": 2,
    "GrappleGunPickup": 3,
    "GunPickup": 4,
    "ShipPickup": 5,
    "Portal": 6,
    "WindField": 7,
    "VerticalFlyer": 8,
    "BouncePad": 9,
    "GrappleRemoveZone": 10,
    "GunRemoveZone": 11,
    "ShipRemoveZone": 12,
    "Boss": 13,
    "WinItem": 14,
}
TILE_PREFABS = {"Platform": T_SOLID, "SpikeHazard": T_SPIKE, "BreakableBlock": T_BREAK}

ART = {
    "concrete": T_SOLID,
    "treebark": T_BARK,
    "glass": T_GLASS,
    "fire": T_FIRE,
    "slime": T_SLIME,
}

COLORS = {
    0: (48, 16, 64),
    1: (120, 120, 130),
    2: (200, 40, 40),
    3: (160, 110, 50),
    4: (255, 90, 20),
    5: (90, 60, 30),
    6: (140, 200, 220),
    7: (80, 180, 70),
}


def guids() -> dict[str, str]:
    g = {}
    for meta in PREFABS.glob("*.prefab.meta"):
        m = re.search(r"guid: (\w+)", meta.read_text())
        if m:
            g[m.group(1)] = meta.stem.replace(".prefab", "")
    return g


def parse_modifications(block: str) -> dict[str, str]:
    props = {}
    for m in re.finditer(
        r"propertyPath: ([^\n]+)\n\s+value: ([^\n]*)", block
    ):
        props[m.group(1).strip()] = m.group(2).strip()
    return props


def parse_instances(text: str, gmap: dict[str, str]) -> list[dict]:
    out = []
    for block in re.split(r"\n(?=--- !u!1001 &)", text):
        if "PrefabInstance:" not in block:
            continue
        gm = re.search(
            r"m_SourcePrefab: \{fileID: \d+, guid: (\w+)", block
        )
        if not gm:
            continue
        kind = gmap.get(gm.group(1), "")
        p = parse_modifications(block)
        x = float(p.get("m_LocalPosition.x", "0") or 0)
        y = float(p.get("m_LocalPosition.y", "0") or 0)
        sx = float(p.get("m_LocalScale.x", "1") or 1)
        sy = float(p.get("m_LocalScale.y", "1") or 1)
        if "m_LocalScale.x" not in p:
            # prefab default scale
            pref = PREFABS / f"{kind}.prefab"
            if pref.exists():
                t = pref.read_text(errors="replace")
                sm = re.search(
                    r"m_LocalScale: \{x: ([^,]+), y: ([^,]+)", t
                )
                if sm:
                    sx, sy = float(sm.group(1)), float(sm.group(2))
        out.append(
            {
                "kind": kind,
                "x": x,
                "y": y,
                "sx": sx,
                "sy": sy,
                "link": p.get("linkId", "A"),
                "exit_x": float(p.get("exitOffset.x", "1.2") or 1.2),
                "interval": p.get("interval"),
                "amp": p.get("amplitude"),
            }
        )
    return out


def paint(tiles, cx, cy, sx, sy, tid):
    x0 = int(math.floor(cx - abs(sx) * 0.5))
    x1 = int(math.ceil(cx + abs(sx) * 0.5 - 1e-6))
    y0 = int(math.floor(cy - abs(sy) * 0.5))
    y1 = int(math.ceil(cy + abs(sy) * 0.5 - 1e-6))
    if x1 <= x0:
        x1 = x0 + 1
    if y1 <= y0:
        y1 = y0 + 1
    for ty in range(y0, y1):
        for tx in range(x0, x1):
            if tid == T_SPIKE:
                tiles[(tx, ty)] = tid
            elif tiles.get((tx, ty), T_AIR) not in (T_SPIKE, T_FIRE):
                tiles[(tx, ty)] = tid


def png(path: Path, grid, objects):
    h, w = len(grid), len(grid[0])
    sc = 2
    pw, ph = w * sc, h * sc
    raw = bytearray()
    pix = [[COLORS.get(grid[y][x], (0, 0, 0)) for x in range(w)] for y in range(h)]
    marks = {
        1: (255, 255, 255),
        14: (255, 255, 0),
        13: (220, 0, 180),
        3: (0, 255, 255),
        4: (255, 220, 0),
        5: (80, 255, 80),
        6: (200, 80, 255),
        8: (255, 0, 160),
        9: (80, 255, 120),
        2: (255, 140, 0),
        7: (120, 180, 255),
    }
    for ot, lx, ly, *_ in objects:
        if 0 <= ly < h and 0 <= lx < w and ot in marks:
            pix[ly][lx] = marks[ot]

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(
            ">I", zlib.crc32(tag + data) & 0xFFFFFFFF
        )

    for y in range(ph):
        raw.append(0)
        gy = y // sc
        for x in range(pw):
            raw.extend(pix[gy][x // sc])
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", pw, ph, 8, 2, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + chunk(b"IEND", b"")
    )


def main():
    gmap = guids()
    inst = parse_instances(SCENE.read_text(errors="replace"), gmap)
    tiles: dict[tuple[int, int], int] = {}
    objects: list[tuple] = []
    xs, ys = [], []
    for i in inst:
        xs.append(i["x"])
        ys.append(i["y"])
        if i["kind"] in TILE_PREFABS:
            paint(tiles, i["x"], i["y"], i["sx"], i["sy"], TILE_PREFABS[i["kind"]])
        elif i["kind"] in OBJ:
            objects.append(i)

    min_tx = int(math.floor(min(xs))) - 1
    max_tx = int(math.ceil(max(xs))) + 1
    min_ty = int(math.floor(min(ys))) - 1
    max_ty = int(math.ceil(max(ys))) + 1
    w = max_tx - min_tx + 1
    h = max_ty - min_ty + 1

    def flip(y):
        return max_ty - y

    breaks = []
    recs = []
    spawn = (2, h - 3)
    links: dict[str, list[int]] = {}
    extra: dict[str, tuple[int, int]] = {}
    for i in objects:
        lx = int(round(i["x"])) - min_tx
        ly = flip(int(round(i["y"])))
        if not (0 <= lx < w and 0 <= ly < h):
            continue
        ot = OBJ[i["kind"]]
        partner = 0
        exit_px = int(round(i.get("exit_x", 1.2) * 8))
        if exit_px < 0:
            exit_px = (exit_px + 256) & 255
        if i["kind"] == "Portal":
            key = (i["link"] or "A").strip() or "A"
            links.setdefault(key, []).append(len(recs))
        if i["kind"] == "SpawnPoint":
            spawn = (lx, ly)
        if ot in (3, 4, 5, 13, 14):
            extra[i["kind"]] = (lx, ly)
        recs.append((ot, lx, ly, partner, exit_px))

    for idxs in links.values():
        if len(idxs) == 2:
            a, b = idxs
            recs[a] = (recs[a][0], recs[a][1], recs[a][2], b, recs[a][4])
            recs[b] = (recs[b][0], recs[b][1], recs[b][2], a, recs[b][4])
        elif len(idxs) > 2:
            for n, idx in enumerate(idxs):
                recs[idx] = (
                    recs[idx][0],
                    recs[idx][1],
                    recs[idx][2],
                    idxs[(n + 1) % len(idxs)],
                    recs[idx][4],
                )

    def dest(letter):
        idxs = links.get(letter, [])
        if len(idxs) >= 2:
            i = idxs[1]
            return recs[i][1], recs[i][2]
        if idxs:
            return recs[idxs[0]][1], recs[idxs[0]][2]
        return spawn

    btx, bty = dest("B")
    ctx, cty = dest("C")
    dtx, dty = dest("D")
    c_pair = links.get("C", [0, 0])
    c0 = c_pair[0] if c_pair else 0
    c1 = c_pair[1] if len(c_pair) > 1 else c0

    grid = [
        [tiles.get((min_tx + c, max_ty - r), T_AIR) for c in range(w)]
        for r in range(h)
    ]
    for r in range(h):
        for c in range(w):
            if grid[r][c] == T_BREAK:
                breaks.append((c, r))

    def ledge(x0, x1, y):
        if y < 0 or y >= h:
            return
        for x in range(max(0, x0), min(w, x1 + 1)):
            if grid[y][x] == T_AIR:
                grid[y][x] = T_SOLID

    # Staggered terraces; keep spawn shaft (x 2-6) empty.
    ledge(10, 16, 43)
    ledge(20, 34, 40)
    ledge(10, 16, 37)
    ledge(20, 34, 34)
    ledge(10, 16, 31)
    ledge(20, 40, 27)
    ledge(44, 74, 20)
    ledge(78, 106, 32)
    ledge(10, 36, 101)
    ledge(44, 80, 101)
    ledge(10, 36, 118)
    ledge(44, 80, 118)
    ledge(10, 96, 173)

    def carve(x0, x1, y0, y1):
        for y in range(max(0, y0), min(h, y1 + 1)):
            for x in range(max(0, x0), min(w, x1 + 1)):
                if grid[y][x] in (T_SOLID, T_SPIKE, T_FIRE):
                    grid[y][x] = T_AIR

    # Controllable fly/run corridors: Unity raster fills rooms solid.
    carve(2, 6, 0, 44)          # spawn shaft
    carve(0, 106, 0, 36)        # open sky + portal A approach (no spike pits)
    carve(40, 106, 45, 52)      # flight A-exit to B
    carve(38, 44, 53, 58)       # portal B
    carve(0, 6, 90, 102)        # B exit
    carve(2, 6, 90, 118)        # shaft to C
    carve(6, 12, 114, 118)      # portal C
    carve(4, 12, 166, 172)      # C exit
    carve(6, 80, 166, 172)      # arena to cup

    (OUT / "level_const.bas").write_text(
        "\n".join(
            [
                f"\tCONST MAP_W = {w}",
                f"\tCONST MAP_H = {h}",
                f"\tCONST MAP_STRIDE = {(w + 1) // 2}",
                f"\tCONST SPAWN_TX = {spawn[0]}",
                f"\tCONST SPAWN_TY = {spawn[1]}",
                f"\tCONST OBJ_COUNT = {len(recs)}",
                f"\tCONST BREAK_MAX = {max(1, min(32, len(breaks)))}",
                f"\tCONST WIN_TX = {extra.get('WinItem', (0, 0))[0]}",
                f"\tCONST WIN_TY = {extra.get('WinItem', (0, 0))[1]}",
                f"\tCONST OBJ_STRIDE = 5",
                f"\tCONST SEC_B_TX = {btx}",
                f"\tCONST SEC_B_TY = {bty}",
                f"\tCONST SEC_C_TX = {ctx}",
                f"\tCONST SEC_C_TY = {cty}",
                f"\tCONST SEC_D_TX = {dtx}",
                f"\tCONST SEC_D_TY = {dty}",
                f"\tCONST SEC_BOSS_TX = {extra.get('Boss', (0, 0))[0]}",
                f"\tCONST SEC_BOSS_TY = {extra.get('Boss', (0, 0))[1]}",
                f"\tCONST SEC_GUN_TX = {extra.get('GunPickup', (0, 0))[0]}",
                f"\tCONST SEC_GUN_TY = {extra.get('GunPickup', (0, 0))[1]}",
                f"\tCONST SEC_SHIP_TX = {extra.get('ShipPickup', (0, 0))[0]}",
                f"\tCONST SEC_SHIP_TY = {extra.get('ShipPickup', (0, 0))[1]}",
                f"\tCONST SEC_GRAP_TX = {extra.get('GrappleGunPickup', (0, 0))[0]}",
                f"\tCONST SEC_GRAP_TY = {extra.get('GrappleGunPickup', (0, 0))[1]}",
                f"\tCONST C_PORTAL_0 = {c0}",
                f"\tCONST C_PORTAL_1 = {c1}",
                "",
            ]
        )
    )

    # pack 2 tiles per word
    lines = ["\tSEGMENT 2", "", "level_tiles:"]
    for row in grid:
        packed = []
        for i in range(0, w, 2):
            a = row[i]
            b = row[i + 1] if i + 1 < w else 0
            packed.append(str(a + b * 256))
        lines.append("\tDATA " + ",".join(packed))
    lines += ["", "\tSEGMENT 1", "", "level_objects:"]
    for ot, lx, ly, p, ex in recs:
        lines.append(f"\tDATA {ot},{lx},{ly},{p},{ex}")
    lines += ["", "break_xy:"]
    for c, r in breaks[:32]:
        lines.append(f"\tDATA {c},{r}")
    if not breaks:
        lines.append("\tDATA 0,0")
    lines += ["", "\tSEGMENT 0", ""]
    (OUT / "level_data.bas").write_text("\n".join(lines) + "\n")
    png(PNG, grid, recs)
    words = h * ((w + 1) // 2)
    print(
        f"map {w}x{h} packed {words} words, {len(recs)} objects, spawn {spawn} -> {PNG}"
    )
    print("portals", {k: [(recs[i][1], recs[i][2], recs[i][3]) for i in v] for k, v in links.items()})


if __name__ == "__main__":
    main()
