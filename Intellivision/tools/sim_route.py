#!/usr/bin/env python3
"""Frame-accurate Lean60 Inty sim + spawn-to-cup search."""
from __future__ import annotations

import heapq
from pathlib import Path

OUT = Path(__file__).resolve().parents[1]
SOLID = {1, 3, 5, 6, 7}
HURT = {2, 4}


def load():
    text = (OUT / "level_data.bas").read_text().splitlines()
    rows, objs, mode = [], [], None
    for line in text:
        s = line.strip()
        if s == "level_tiles:":
            mode = "t"
            continue
        if s == "level_objects:":
            mode = "o"
            continue
        if s.startswith("SEGMENT") and mode == "t":
            mode = None
        if s.startswith("break_xy"):
            mode = None
        if "DATA" not in line or mode is None:
            continue
        nums = [int(x) for x in line.split("DATA")[1].split(",")]
        if mode == "t":
            row = []
            for w in nums:
                row.append(w & 255)
                row.append(w >> 8)
            rows.append(row[:107])
        elif mode == "o":
            objs.append(tuple(nums))
    return rows, objs


ROWS, OBJS = load()
H, W = len(ROWS), len(ROWS[0])
SPAWN = (5, 1)
WIN = (75, 171)


def tile_at(tx, ty):
    if tx < 0 or ty < 0 or tx >= W or ty >= H:
        return 1
    return ROWS[ty][tx]


def solid_box(wx, wy):
    l, r = wx // 8, (wx + 6) // 8
    t, b = wy // 8, (wy + 7) // 8
    for ty in range(t, b + 1):
        for tx in range(l, r + 1):
            if tile_at(tx, ty) in SOLID:
                return True
    return False


def apply_v(pos, frac, vel):
    if vel >= 0:
        t = frac + (vel & 255)
        frac = t & 255
        pos = pos + vel // 256
        if t > 255:
            pos += 1
    else:
        t = -vel
        pos = pos - t // 256
        low = t & 255
        if frac < low:
            pos -= 1
            frac = frac + 256 - low
        else:
            frac -= low
    return pos, frac


class Game:
    __slots__ = (
        "wx",
        "wy",
        "xf",
        "yf",
        "vx",
        "vy",
        "grounded",
        "coyote",
        "facing",
        "powerups",
        "act_held",
        "portal_cd",
        "obj_on",
        "fly_ang",
        "spawner_cd",
        "shots",
        "won",
        "dead",
        "frame",
        "grapple_on",
    )

    def __init__(self):
        self.reset()

    def reset(self):
        self.wx = SPAWN[0] * 8 + 2
        self.wy = SPAWN[1] * 8
        self.xf = 0
        self.yf = 0
        self.vx = 0
        self.vy = 0
        self.grounded = 0
        self.coyote = 0
        self.facing = 1
        self.powerups = 4  # AUTOPLAY starts in ship to make a full clear possible
        self.act_held = 0
        self.portal_cd = 0
        self.obj_on = [1] * len(OBJS)
        self.fly_ang = 0
        self.spawner_cd = 90
        self.shots = []
        self.won = False
        self.dead = False
        self.frame = 0
        self.grapple_on = 0

    def clone(self):
        g = Game.__new__(Game)
        for s in Game.__slots__:
            v = getattr(self, s)
            setattr(g, s, list(v) if isinstance(v, list) else v)
        return g

    def key(self):
        return (
            self.wx,
            self.wy,
            self.vx,
            self.vy,
            self.grounded,
            self.powerups,
            self.portal_cd,
            tuple(self.obj_on),
        )

    def tile(self):
        return (self.wx + 3) // 8, (self.wy + 3) // 8

    def step(self, pad):
        if self.won or self.dead:
            return
        self.frame += 1
        if self.portal_cd > 0:
            self.portal_cd -= 1
        mx = 1 if pad & 1 else (-1 if pad & 2 else 0)
        jump = 1 if pad & 4 else 0
        act = 1 if pad & 8 else 0
        ship = self.powerups & 4

        if ship:
            self.vy = self.vy + 15
            if self.vy > 400:
                self.vy = 400
            if mx:
                self.facing = mx
                self.vx = mx * 239
            else:
                self.vx = 0
            if act or jump:
                self.vy = -273
        else:
            if mx:
                self.facing = mx
                self.vx += mx * 28
                if self.vx > 280:
                    self.vx = 280
                if self.vx < -280:
                    self.vx = -280
            else:
                if self.vx > 0:
                    self.vx -= 28
                    if self.vx < 0:
                        self.vx = 0
                if self.vx < 0:
                    self.vx += 28
                    if self.vx > 0:
                        self.vx = 0
            if jump and (self.grounded or self.coyote):
                self.vy = -520
                self.grounded = 0
                self.coyote = 0
            self.act_held = act

        if not ship:
            self.vy += 14
            if self.vy > 512:
                self.vy = 512

        save = self.wx
        self.wx, self.xf = apply_v(self.wx, self.xf, self.vx)
        if solid_box(self.wx, self.wy):
            self.wx = save
            self.xf = 0
            self.vx = 0

        save = self.wy
        falling = self.vy >= 0
        self.wy, self.yf = apply_v(self.wy, self.yf, self.vy)
        if solid_box(self.wx, self.wy):
            self.wy = save
            self.yf = 0
            self.vy = 0
            if falling:
                self.grounded = 1
                self.coyote = 6
            else:
                pass
        else:
            self.grounded = 0
            if self.coyote:
                self.coyote -= 1

        if self.wy > H * 8:
            self.dead = True
            return
        tx, ty = (self.wx + 3) // 8, (self.wy + 3) // 8
        if tile_at(tx, ty) in HURT:
            self.dead = True
            return

        self.update_objects()

    def update_objects(self):
        ptx, pty = (self.wx + 3) // 8, (self.wy + 3) // 8
        for i, rec in enumerate(OBJS):
            if not self.obj_on[i]:
                continue
            ot, ox, oy, op, oe = rec
            near = abs(ox - ptx) <= 1 and abs(oy - pty) <= 1
            if near:
                if ot == 3:
                    self.powerups |= 1
                    self.obj_on[i] = 0
                elif ot == 4:
                    self.powerups |= 2
                    self.obj_on[i] = 0
                elif ot == 5:
                    self.powerups |= 4
                    self.obj_on[i] = 0
                elif ot == 10:
                    self.powerups &= 254
                elif ot == 11:
                    self.powerups &= 253
                elif ot == 12:
                    self.powerups &= 251
                elif ot == 14:
                    self.won = True
                    return
        if not self.portal_cd:
            for i, rec in enumerate(OBJS):
                ot, ox, oy, op, oe = rec
                if ot != 6:
                    continue
                if abs(ptx - ox) <= 1 and abs(oy - pty) <= 1 and op < len(OBJS):
                    d = OBJS[op]
                    self.wx = d[1] * 8 + 4
                    if d[4] > 127:
                        self.wx -= 256 - d[4]
                    else:
                        self.wx += d[4]
                    self.wy = d[2] * 8
                    self.xf = self.yf = 0
                    self.vx = self.vy = 0
                    self.portal_cd = 24
                    break
        for rec in OBJS:
            ot, ox, oy, op, oe = rec
            if ot == 7 and abs(ox - ptx) < 6 and abs(oy - pty) < 4:
                self.vx += 12
            if ot == 9 and ox == ptx and abs(oy - (self.wy + 7) // 8) <= 1:
                self.vy = -480
                self.grounded = 0
        self.fly_ang += 1
        if self.fly_ang > 62:
            self.fly_ang = 0
        a = self.fly_ang
        if a > 31:
            a = 62 - a
        fly_s = a // 2 - 8
        for rec in OBJS:
            ot, ox, oy, op, oe = rec
            if ot != 8:
                continue
            if abs(ox - self.wx // 8) > 12 or abs(oy - self.wy // 8) > 8:
                continue
            fx = ox * 8
            fy = oy * 8 + fly_s
            if fx > self.wx - 6 and fx < self.wx + 10 and fy > self.wy - 6 and fy < self.wy + 10:
                self.dead = True
                return
        self.spawner_cd -= 1
        if self.spawner_cd <= 0:
            self.spawner_cd = 90
            ptx, pty = self.wx // 8, self.wy // 8
            for rec in OBJS:
                ot, ox, oy, op, oe = rec
                if ot != 2:
                    continue
                if abs(ox - ptx) > 14 or abs(oy - pty) > 10:
                    continue
                self.spawn_enemy_shot(ox * 8, oy * 8)
        live = []
        for sx, sy, svx, svy, kind in self.shots:
            sx += svx
            sy += svy
            tx, ty = sx // 8, sy // 8
            if tile_at(tx, ty) in SOLID:
                continue
            if kind == 2 and sx > self.wx - 4 and sx < self.wx + 10 and sy > self.wy - 4 and sy < self.wy + 10:
                self.dead = True
                return
            live.append((sx, sy, svx, svy, kind))
        self.shots = live[:4]

    def spawn_enemy_shot(self, ox, oy):
        if len(self.shots) >= 4:
            return
        dx = self.wx - ox
        dy = self.wy - oy
        svx = dx // 16
        svy = dy // 16
        if svx == 0 and svy == 0:
            svx = -2
        self.shots.append((ox, oy, svx, svy, 2))


def compress(pads):
    out = []
    cur, n = pads[0], 0
    for p in pads:
        if p == cur and n < 250:
            n += 1
        else:
            out.append((n, cur))
            cur, n = p, 1
    out.append((n, cur))
    out.append((0, 0))
    return out


def run_pads(pads):
    g = Game()
    for p in pads:
        g.step(p)
        if g.dead:
            return g
        if g.won:
            return g
    return g


# Waypoints along the intended route
WPS = [
    (5, 43, "land"),
    (13, 43, "floor"),
    (18, 41, "s1"),
    (22, 39, "s2"),
    (18, 36, "s3"),
    (21, 33, "s4"),
    (22, 30, "s5"),
    (28, 27, "plat"),
    (36, 25, "grapple"),
    (42, 20, "hop1"),
    (56, 20, "hop2"),
    (80, 32, "mid"),
    (104, 30, "portalA"),
    (84, 59, "ship"),
    (41, 57, "portalB"),
    (40, 101, "flyplat"),
    (8, 117, "portalC"),
    (40, 173, "arena"),
    (75, 171, "cup"),
]


def heuristic(g, wi):
    if g.won:
        return 0
    gx, gy, _ = WPS[min(wi, len(WPS) - 1)]
    tx, ty = g.tile()
    return abs(tx - gx) + abs(ty - gy) * 2 + (len(WPS) - wi) * 40


MACROS = [
    (8, 0),
    (8, 1),
    (8, 2),
    (4, 5),
    (8, 5),
    (4, 6),
    (8, 6),
    (6, 4),
    (4, 9),  # right+act ship flap
    (4, 10),
    (4, 12),  # jump+act
    (12, 1),
    (12, 2),
    (16, 0),
]


def follow_greedy(g: Game, target, frames=1200):
    gx, gy = target
    pads = []
    choices = (0, 1, 2, 4, 5, 6, 8, 9, 10, 12)
    for i in range(frames):
        tx, ty = g.tile()
        if abs(tx - gx) <= 1 and abs(ty - gy) <= 1:
            return pads, True
        if g.won:
            return pads, True
        best = None
        best_s = 10**9
        for pad in choices:
            ng = g.clone()
            died = False
            for _k in range(10):
                ng.step(pad)
                if ng.dead:
                    died = True
                    break
                if ng.won:
                    died = False
                    break
            if died:
                continue
            ntx, nty = ng.tile()
            d = abs(ntx - gx) + abs(nty - gy) * 2
            if ng.won:
                d = -100
            if d < best_s:
                best_s = d
                best = pad
        if best is None:
            return pads, False
        g.step(best)
        pads.append(best)
        if g.dead:
            return pads, False
    tx, ty = g.tile()
    return pads, abs(tx - gx) <= 2 and abs(ty - gy) <= 2


def search():
    g = Game()
    all_pads = []
    for _ in range(250):
        g.step(0)
        all_pads.append(0)
        if g.grounded and g.tile()[1] >= 40:
            break
    print("landed", g.tile(), "frame", g.frame)
    for gx, gy, name in WPS[1:]:
        g2 = g.clone()
        pads, ok = follow_greedy(g2, (gx, gy), 1500)
        if not ok:
            print("FAIL", name, "from", g.tile(), "end", g2.tile(), "frames", g2.frame)
            return all_pads, False
        g = g2
        all_pads.extend(pads)
        print("ok", name, g.tile(), "frame", g.frame, "won", g.won)
        if g.won:
            return all_pads, True
    return all_pads, g.won


def ship_search():
    """Controller-only ship route through A, B, C to the cup."""
    g = Game()
    pads = []

    def step(p):
        g.step(p)
        pads.append(p)
        if g.dead:
            raise RuntimeError(f"dead {g.tile()} f{g.frame}")

    def hold_alt(target_y):
        tx, ty = g.tile()
        return 4 if ty >= target_y else 0

    def go_x(gx, alt, frames=900):
        print("go_x", gx, "alt", alt, "from", g.tile())
        for t in range(frames):
            tx, ty = g.tile()
            if abs(tx - gx) <= 1 and abs(ty - alt) <= 4:
                print("  xok", g.tile(), g.frame)
                return True
            p = hold_alt(alt)
            if tx < gx:
                p |= 1
            elif tx > gx:
                p |= 2
            step(p)
        print("timeout", g.tile())
        return False

    def drop_to(gy, gx, frames=220):
        print("drop", gy, "from", g.tile())
        for t in range(frames):
            tx, ty = g.tile()
            if abs(tx - gx) <= 1 and abs(ty - gy) <= 1:
                print("  yok", g.tile(), g.frame, "cd", g.portal_cd)
                return True
            p = 0
            if tx < gx:
                p |= 1
            elif tx > gx:
                p |= 2
            if g.grounded and ty < gy - 2:
                p = 2 if tx > 4 else 1
            elif ty >= gy - 1:
                p |= 4
            elif ty > gy - 10:
                p |= 4  # hover into portal; do not dive into spikes
            step(p)
        print("timeout drop", g.tile())
        return False

    def enter_portal(gx, gy):
        for _ in range(90):
            tx, ty = g.tile()
            p = 0
            if tx < gx:
                p |= 1
            elif tx > gx:
                p |= 2
            if ty > gy:
                p |= 4
            step(p)
            if g.portal_cd:
                print("PORT", g.tile(), g.frame)
                return True
        print("no port", g.tile(), g.portal_cd)
        return False

    go_x(104, 8)
    drop_to(30, 104)
    enter_portal(104, 30)
    for _ in range(18):
        step(hold_alt(48))
    go_x(41, 48)
    drop_to(57, 41)
    enter_portal(41, 57)
    for _ in range(18):
        step(hold_alt(90))
    go_x(4, 90)
    drop_to(117, 4)
    enter_portal(8, 117)
    for _ in range(18):
        step(hold_alt(165))
    go_x(75, 165)
    drop_to(171, 75)
    for _ in range(180):
        tx, ty = g.tile()
        p = 1 if tx < 75 else (2 if tx > 75 else 0)
        if ty > 171:
            p |= 4
        step(p)
        if g.won:
            break
    print("end", g.tile(), "won", g.won, "f", g.frame)
    return pads, g.won


def main():
    pads, ok = ship_search()
    g = run_pads(pads)
    print("final", g.tile(), "won", g.won, "dead", g.dead, "frames", g.frame, "search_ok", ok)
    if not pads:
        return
    comp = compress(pads)
    outp = OUT / "build" / "auto_route.bas"
    outp.parent.mkdir(exist_ok=True)
    lines = ["\tSEGMENT 3", "", "auto_script:"]
    for n, p in comp:
        lines.append(f"\tDATA {n},{p}")
    outp.write_text("\n".join(lines) + "\n")
    print("pairs", len(comp), "->", outp)
    if g.won:
        print("ROUTE OK")
    else:
        print("ROUTE INCOMPLETE")


if __name__ == "__main__":
    main()
