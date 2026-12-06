"""Checks the world layout in data_world.py against itself and prints the ground heights the build is tested with.

Reference only. It mirrors the ground height rule of 04-WORLD.md section 4 so the numbers in Config/World.HeightChecks
come from the same rule the Builder implements."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import data_world as W  # noqa: E402

BANK = W.WORLD["BankSlope"]
# Road kinds that carry a curb and a sidewalk outside their paved width (04-WORLD.md section 5).
SIDEWALK_KINDS = ("street", "boulevard", "ring")


def dist_rounded_rect(x, z, rect, r=0):
    """Distance from a point to a rounded rectangle. Zero inside."""
    x0, z0, x1, z1 = rect
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    hx, hz = (x1 - x0) / 2 - r, (z1 - z0) / 2 - r
    dx, dz = abs(x - cx) - hx, abs(z - cz) - hz
    outside = math.hypot(max(dx, 0), max(dz, 0))
    return max(outside - r, 0)


def entry_height(e, x, z):
    """Ground height this entry gives at a point, or None when it gives none."""
    if e.get("Floating"):
        return None
    if e["Shape"] == "rect":
        x0, z0, x1, z1 = e["Rect"]
        d = dist_rounded_rect(x, z, e["Rect"], e.get("CornerRadius", 0))
        px, pz = min(max(x, x0), x1), min(max(z, z0), z1)
        top = e["Y"]
        if "SlopeToY" in e:
            side = e["SlopeLowSide"]
            f = {"east": (px - x0) / (x1 - x0), "west": (x1 - px) / (x1 - x0), "south": (pz - z0) / (z1 - z0), "north": (z1 - pz) / (z1 - z0)}[side]
            top = e["Y"] + (e["SlopeToY"] - e["Y"]) * f
        if d == 0:
            return top
        if e.get("Edge") == "bank":
            h = top - BANK * d
            return h if h > W.WORLD["SeaFloorY"] else None
        return None
    x, z0 = x, z
    cx, cz, r = e["Circle"]
    d = math.hypot(x - cx, z0 - cz)
    if e["Shape"] == "circle":
        return e["Y"] if d <= r else None
    if e["Shape"] == "mound":
        if d <= e["TopRadius"]:
            return e["TopY"]
        if d <= r:
            return e["Y"] + (e["TopY"] - e["Y"]) * (r - d) / (r - e["TopRadius"])
        return None
    if e["Shape"] == "cone":
        if d <= e["CraterRadius"]:
            return e["CraterY"]
        if d <= r:
            return e["Y"] + (e["PeakY"] - e["Y"]) * (1 - d / r)
        return None
    raise ValueError(e["Shape"])


def ground(x, z):
    hs = [h for h in (entry_height(e, x, z) for e in W.LAND) if h is not None]
    return max(hs) if hs else None


def floating(x, z):
    for e in W.LAND:
        if e.get("Floating"):
            cx, cz, r = e["Circle"]
            if math.hypot(x - cx, z - cz) <= r:
                return e["Y"]
    return None


def spiral_point(road, f):
    cx, cz = road["Center"]
    rad = road["StartRadius"] + (road["EndRadius"] - road["StartRadius"]) * f
    turn = f * road["Turns"] * 360 * (1 if road["Clockwise"] else -1)
    b = math.radians(road["StartBearingDeg"] + turn)
    y = road["StartY"] + (road["EndY"] - road["StartY"]) * f
    return cx + rad * math.sin(b), cz - rad * math.cos(b), y


def in_zone(zn, x, z):
    if zn["Shape"] == "rect":
        x0, z0, x1, z1 = zn["Rect"]
        return x0 <= x <= x1 and z0 <= z <= z1
    cx, cz, r = zn["Circle"]
    return math.hypot(x - cx, z - cz) <= r


def zone_at(x, z):
    for zn in W.ZONES:
        if in_zone(zn, x, z):
            return zn["Id"]
    return None


def corners(l):
    x, z = l["Position"]
    w, d = l["Size"]
    t = math.radians(l["RotationDeg"])
    out = []
    for sx, sz in [(-1, -1), (1, -1), (1, 1), (-1, 1)]:
        lx, lz = sx * w / 2, sz * d / 2
        out.append((x + lx * math.cos(t) - lz * math.sin(t), z + lx * math.sin(t) + lz * math.cos(t)))
    return out


def seg_dist(p, a, b):
    ax, az, bx, bz = a[0], a[1], b[0], b[1]
    dx, dz = bx - ax, bz - az
    n = dx * dx + dz * dz
    t = 0 if n == 0 else max(0, min(1, ((p[0] - ax) * dx + (p[1] - az) * dz) / n))
    return math.hypot(p[0] - ax - t * dx, p[1] - az - t * dz)


def road_polyline(r, step=None):
    if r["Kind"] == "ring":
        cx, cz = r["Center"]
        return [(cx + r["Radius"] * math.sin(math.radians(a)), cz - r["Radius"] * math.cos(math.radians(a)), None) for a in range(0, 361, 6)]
    if r["Kind"] == "spiral":
        return [spiral_point(r, i / 240) for i in range(241)]
    return [(p[0], p[1], p[2] if len(p) > 2 else None) for p in r["Points"]]


def sat_overlap(a, b):
    """True when two convex polygons overlap."""
    for poly in (a, b):
        for i in range(len(poly)):
            x0, z0 = poly[i]
            x1, z1 = poly[(i + 1) % len(poly)]
            nx, nz = z1 - z0, x0 - x1
            pa = [nx * x + nz * z for x, z in a]
            pb = [nx * x + nz * z for x, z in b]
            if max(pa) <= min(pb) + 1e-6 or max(pb) <= min(pa) + 1e-6:
                return False
    return True


def height_checks():
    """Named points and the ground height the build must show there."""
    out = []
    hill = [r for r in W.ROADS if r["Id"] == "hill_rd"][0]
    for i, p in enumerate(hill["Points"], start=1):
        out.append((f"hill_rd point {i}", p[0], p[1]))
    for lid in ["lookout", "villa_row", "vineyard", "observatory", "foothill_woods", "city_hall", "ember_village"]:
        l = [x for x in W.LANDMARKS if x["Id"] == lid][0]
        out.append((lid, l["Position"][0], l["Position"][1]))
    for h in W.HABITATS:
        if h["District"] in ("green", "boardwalk", "harbor", "hills", "neon", "skyport", "ember"):
            out.append((f"habitat {h['District']}", h["Center"][0], h["Center"][1]))
    sp = [r for r in W.ROADS if r["Id"] == "ember_spiral"][0]
    for name, f in [("caldera road start", 0), ("caldera road quarter", 0.25), ("caldera road half", 0.5), ("caldera road three quarters", 0.75), ("caldera road end", 1)]:
        x, z, _ = spiral_point(sp, f)
        out.append((name, round(x, 1), round(z, 1)))
    out += [("hills slope middle", -1080, -900), ("hills south bank", -1100, -600), ("beach middle", 0, 675), ("volcano rim", 1700 + 130, 1150)]
    return [{"Name": n, "At": [x, z], "Y": round(ground(x, z), 3)} for n, x, z in out]


def problems():
    """Every way the layout disagrees with itself. Empty when it is sound."""
    problems = []

    # 1. every landmark corner lies in the landmark's zone and on land (or is meant to hang over water)
    over_water_ok = {"marina", "ferry_terminal", "bay_eye", "raccoon_hideout", "lighthouse"}
    for l in W.LANDMARKS:
        for cx, cz in corners(l) + [tuple(l["Position"])]:
            zn = [z for z in W.ZONES if z["Id"] == l["Zone"]][0]
            if not in_zone(zn, cx, cz):
                problems.append(f"landmark {l['Id']} corner ({cx:.0f},{cz:.0f}) is outside zone {l['Zone']}")
            g = floating(cx, cz) if l["Zone"] == "cloud" else ground(cx, cz)
            if g is None and l["Id"] not in over_water_ok:
                problems.append(f"landmark {l['Id']} corner ({cx:.0f},{cz:.0f}) is off land")
        if not l["FollowsTerrain"] and l["Zone"] != "cloud" and l["Id"] not in over_water_ok:
            g = ground(*l["Position"])
            if g is not None and abs(g - l["Y"]) > 12 and l["Kind"] not in ("prop",):
                problems.append(f"landmark {l['Id']} Y {l['Y']} but ground is {g:.1f}")

    # 2. landmarks do not overlap each other
    allowed = {frozenset(p) for p in [("bay_eye", "raccoon_hideout")]}
    ls = W.LANDMARKS
    for i in range(len(ls)):
        for j in range(i + 1, len(ls)):
            if frozenset((ls[i]["Id"], ls[j]["Id"])) in allowed:
                continue
            if sat_overlap(corners(ls[i]), corners(ls[j])):
                problems.append(f"landmarks {ls[i]['Id']} and {ls[j]['Id']} overlap")

    # 3. landmarks keep clear of road decks (kiosks and props on purpose stand at the roadside)
    through_ok = {"obsidian_arch", "sky_launch", "cloud_slide", "bay_eye", "raccoon_hideout"}
    for l in W.LANDMARKS:
        if l["Id"] in through_ok:
            continue
        poly = corners(l)
        for r in W.ROADS:
            if r["Kind"] == "rail":
                continue
            pts = road_polyline(r)
            half = r["Width"] / 2
            for a, b in zip(pts, pts[1:]):
                # sample the segment
                n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) // 4))
                for k in range(n + 1):
                    px, pz = a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n
                    inside = sat_overlap(poly, [(px - 0.01, pz - 0.01), (px + 0.01, pz - 0.01), (px + 0.01, pz + 0.01), (px - 0.01, pz + 0.01)])
                    dmin = 0 if inside else min(seg_dist((px, pz), poly[m], poly[(m + 1) % 4]) for m in range(4))
                    if dmin < half - 0.5:
                        problems.append(f"landmark {l['Id']} is {half - dmin:.0f} studs into road {r['Id']} near ({px:.0f},{pz:.0f})")
                        break
                else:
                    continue
                break

    # 4. road points lie on land at their height (bridges, the pier and the rail may hang over water)
    for r in W.ROADS:
        if r["Kind"] in ("rail", "pier"):
            continue
        pts = road_polyline(r)
        for idx, (x, z, y) in enumerate(pts):
            g = ground(x, z)
            end = idx in (0, len(pts) - 1)
            if r["Kind"] == "bridge":
                if end and g is None:
                    problems.append(f"bridge {r['Id']} end ({x:.0f},{z:.0f}) is off land")
                continue
            if g is None:
                problems.append(f"road {r['Id']} point ({x:.0f},{z:.0f}) is off land")
            elif y is not None and abs(g - y) > 2.5:
                problems.append(f"road {r['Id']} point ({x:.0f},{z:.0f}) Y {y:.1f} but ground is {g:.1f}")
            elif y is None and abs(g) > 0.5:
                problems.append(f"flat road {r['Id']} point ({x:.0f},{z:.0f}) but ground is {g:.1f}")

    # 5. flat streets end on another road
    def on_any_road(p, skip):
        for r in W.ROADS:
            if r["Id"] == skip or r["Kind"] in ("rail",):
                continue
            pts = road_polyline(r)
            for a, b in zip(pts, pts[1:]):
                if seg_dist(p, a, b) <= r["Width"] / 2 + 0.5:
                    return True
        return False
    dead_end_ok = {("hill_rd", 1), ("pier", 1), ("runway", 0), ("runway", 1), ("ember_spiral", 1), ("cloud_rail", 0), ("cloud_rail", 1)}
    for r in W.ROADS:
        if r["Kind"] == "ring":
            continue
        pts = road_polyline(r)
        for k, p in ((0, pts[0]), (1, pts[-1])):
            if (r["Id"], k) in dead_end_ok:
                continue
            if not on_any_road(p, r["Id"]):
                problems.append(f"road {r['Id']} end ({p[0]:.0f},{p[1]:.0f}) meets no other road")

    # 6. habitats: on land at their Y, inside their zone, clear of roads and of landmarks other than their own
    own = {"downtown": {"skyline_tower"}, "skyport": {"hangar_a", "hangar_b"}, "cloud": set(), "green": set()}
    for h in W.HABITATS:
        x, z = h["Center"]
        zid = h["District"]
        zn = [q for q in W.ZONES if q["Id"] == zid][0]
        for a in range(0, 360, 15):
            px, pz = x + h["Radius"] * math.sin(math.radians(a)), z - h["Radius"] * math.cos(math.radians(a))
            if not in_zone(zn, px, pz):
                problems.append(f"habitat {zid} edge ({px:.0f},{pz:.0f}) is outside its zone")
                break
        g = floating(x, z) if zid == "cloud" else ground(x, z)
        if zid != "downtown" and (g is None or abs(g - h["Y"]) > 1.5):
            problems.append(f"habitat {zid} Y {h['Y']} but ground is {g}")
        for r in W.ROADS:
            if r["Kind"] == "rail" or (zid == "green"):
                continue
            pts = road_polyline(r)
            for a, b in zip(pts, pts[1:]):
                reach = r["Width"] / 2 + (W.WORLD["SidewalkWidth"] if r["Kind"] in SIDEWALK_KINDS else 0)
                # 1.5 studs of room: a ring built from straight segments cuts a little inside its circle
                if seg_dist((x, z), a, b) < h["Radius"] + reach + 1.5:
                    problems.append(f"habitat {zid} is {h['Radius'] + reach - seg_dist((x, z), a, b):.1f} studs into road {r['Id']} or its sidewalk")
                    break
        for l in W.LANDMARKS:
            if l["Id"] in own.get(zid, set()):
                continue
            poly = corners(l)
            inside = sat_overlap(poly, [(x - 0.01, z - 0.01), (x + 0.01, z - 0.01), (x + 0.01, z + 0.01), (x - 0.01, z + 0.01)])
            d = 0 if inside else min(seg_dist((x, z), poly[m], poly[(m + 1) % 4]) for m in range(4))
            if d < h["Radius"]:
                problems.append(f"habitat {zid} overlaps landmark {l['Id']} by {h['Radius'] - d:.0f} studs")

    # 7. gates sit on their road and outside the zone they guard; stations sit in their zone on land
    for g in W.GATES:
        r = [q for q in W.ROADS if q["Id"] == g["Road"]][0]
        pts = road_polyline(r)
        d = min(seg_dist(g["Position"], a, b) for a, b in zip(pts, pts[1:]))
        if d > 3:
            problems.append(f"gate {g['District']} is {d:.0f} studs off road {g['Road']}")
        if zone_at(*g["Position"]) == g["District"]:
            problems.append(f"gate {g['District']} stands inside the zone it guards")
    for s in W.STATIONS:
        x, z = s["Position"]
        if zone_at(x, z) != s["Zone"]:
            problems.append(f"station {s['Name']} is in zone {zone_at(x, z)}, not {s['Zone']}")
        g = floating(x, z) if s["Zone"] == "cloud" else ground(x, z)
        if g is None or abs(g - s.get("Y", 0)) > 1.5:
            problems.append(f"station {s['Name']} Y {s.get('Y', 0)} but ground is {g}")
        for r in W.ROADS:
            if r["Kind"] == "rail":
                continue
            pts = road_polyline(r)
            for a, b in zip(pts, pts[1:]):
                if seg_dist((x, z), a, b) < r["Width"] / 2 + 8:
                    problems.append(f"station {s['Name']} is within 8 studs of road {r['Id']}")
                    break
        for l in W.LANDMARKS:
            poly = corners(l)
            if l["Kind"] in ("plaza", "park"):
                continue
            if sat_overlap(poly, [(x - 8, z - 5), (x + 8, z - 5), (x + 8, z + 5), (x - 8, z + 5)]):
                problems.append(f"station {s['Name']} overlaps landmark {l['Id']}")

    # 8. race routes run on roads
    for race in W.RACES:
        if "Ring" in race:
            continue
        for p in race["Points"]:
            if not on_any_road(p, None):
                problems.append(f"race {race['Id']} point {p} is not on a road")

    # 9. sewer grates sit on the ring road or its inner sidewalk
    ring = [r for r in W.ROADS if r["Id"] == "sunset_loop"][0]
    for x, z in W.SEWER_GRATES:
        d = math.hypot(x, z)
        if not (W.WORLD["ParkRadius"] <= d <= ring["Radius"] + ring["Width"] / 2):
            problems.append(f"sewer grate ({x},{z}) is at radius {d:.0f}")

    # 10. everything is inside the world bounds
    b = W.WORLD["Bounds"]
    for e in W.LAND:
        if e["Shape"] == "rect":
            x0, z0, x1, z1 = e["Rect"]
        else:
            cx, cz, r = e["Circle"]
            x0, z0, x1, z1 = cx - r, cz - r, cx + r, cz + r
        m = e["Y"] / BANK + 10 if e.get("Edge") == "bank" else 0
        if x0 - m < b["MinX"] or x1 + m > b["MaxX"] or z0 - m < b["MinZ"] or z1 + m > b["MaxZ"]:
            problems.append(f"land {e['Id']} reaches outside the world bounds")

    # 11. the full width of every flat road, sidewalks included, lies on land at street level
    side = W.WORLD["SidewalkWidth"]
    for r in W.ROADS:
        if r["Kind"] not in ("street", "boulevard", "link", "runway", "ring"):
            continue
        reach = r["Width"] / 2 + (side if r["Kind"] in SIDEWALK_KINDS else 0)
        pts = road_polyline(r)
        bad = None
        for a, b in zip(pts, pts[1:]):
            length = math.hypot(b[0] - a[0], b[1] - a[1])
            if length == 0:
                continue
            ux, uz = (b[0] - a[0]) / length, (b[1] - a[1]) / length
            n = max(1, int(length // 8))
            for k in range(n + 1):
                cx, cz = a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n
                for sgn in (-1, 1):
                    ex, ez = cx - uz * reach * sgn, cz + ux * reach * sgn
                    g = ground(ex, ez)
                    if g is None or abs(g) > 0.5:
                        bad = (ex, ez, g)
            if bad:
                break
        if bad:
            problems.append(f"road {r['Id']} edge ({bad[0]:.0f},{bad[1]:.0f}) is not on street level land (ground {bad[2]})")

    # 12. land that belongs to one district is never read as another zone
    owner = {"neon_isle": "neon", "skyport_isle": "skyport", "ember_isle": "ember", "ember_cone": "ember", "hills_plateau": "hills", "hills_slope": "hills",
             "observatory_knoll": "hills", "beach": "boardwalk", "tide_pool_spit": "boardwalk", "lighthouse_rock": "harbor"}
    for e in W.LAND:
        if e["Id"] not in owner:
            continue
        if e["Shape"] == "rect":
            x0, z0, x1, z1 = e["Rect"]
        else:
            cx, cz, rad = e["Circle"]
            x0, z0, x1, z1 = cx - rad, cz - rad, cx + rad, cz + rad
        wrong = None
        x = x0
        while x <= x1 and not wrong:
            z = z0
            while z <= z1:
                if entry_height(dict(e, Edge="none"), x, z) is not None and zone_at(x, z) not in (owner[e["Id"]], None):
                    wrong = (x, z, zone_at(x, z))
                    break
                z += 20
            x += 20
        if wrong:
            problems.append(f"land {e['Id']} at ({wrong[0]:.0f},{wrong[1]:.0f}) is read as zone {wrong[2]}, not {owner[e['Id']]}")

    # 13. a gate's arch stands clear of every road but its own
    for g in W.GATES:
        b = math.radians(g["FacingDeg"])
        px, pz = math.cos(b), math.sin(b)  # unit vector across the road
        for off in (-g["Width"] / 2, 0, g["Width"] / 2):
            q = (g["Position"][0] + px * off, g["Position"][1] + pz * off)
            for r in W.ROADS:
                if r["Id"] == g["Road"] or r["Kind"] == "rail":
                    continue
                pts = road_polyline(r)
                if min(seg_dist(q, a, c) for a, c in zip(pts, pts[1:])) < r["Width"] / 2:
                    problems.append(f"gate {g['District']} stands in road {r['Id']}")

    # 14. only the roads that belong there touch a launcher, the arch, the wheel or the hideout
    may_touch = {"sky_launch": {"runway", "cloud_rail"}, "cloud_slide": {"cloud_rail"}, "obsidian_arch": {"ember_spiral"}, "bay_eye": {"pier"}, "raccoon_hideout": {"pier"}}
    for l in W.LANDMARKS:
        if l["Id"] not in may_touch:
            continue
        poly = corners(l)
        for r in W.ROADS:
            if r["Id"] in may_touch[l["Id"]]:
                continue
            pts = road_polyline(r)
            half = r["Width"] / 2
            hit = False
            for a, c in zip(pts, pts[1:]):
                n = max(1, int(math.hypot(c[0] - a[0], c[1] - a[1]) // 4))
                for k in range(n + 1):
                    qx, qz = a[0] + (c[0] - a[0]) * k / n, a[1] + (c[1] - a[1]) * k / n
                    inside = sat_overlap(poly, [(qx - 0.01, qz - 0.01), (qx + 0.01, qz - 0.01), (qx + 0.01, qz + 0.01), (qx - 0.01, qz + 0.01)])
                    d = 0 if inside else min(seg_dist((qx, qz), poly[m], poly[(m + 1) % 4]) for m in range(4))
                    if d < half:
                        hit = True
            if hit:
                problems.append(f"road {r['Id']} runs into {l['Id']}")

    # 15. a race never passes the gate of a district other than its own
    for race in W.RACES:
        if "Ring" in race:
            continue
        pts = race["Points"]
        for g in W.GATES:
            if g["District"] == race["Zone"]:
                continue
            road = [q for q in W.ROADS if q["Id"] == g["Road"]][0]
            if min(seg_dist(g["Position"], a, c) for a, c in zip(pts, pts[1:])) <= road["Width"] / 2:
                problems.append(f"race {race['Id']} passes the {g['District']} gate")

    # 16. a roof habitat fits on its roof with room for the wall and a walkway
    for h in W.HABITATS:
        for lid in own.get(h["District"], set()) if h["District"] == "downtown" else ():
            l = [q for q in W.LANDMARKS if q["Id"] == lid][0]
            if h["Radius"] + W.WORLD["HabitatWallHeight"] + 4 > min(l["Size"]) / 2:
                problems.append(f"habitat {h['District']} radius {h['Radius']} does not fit the roof of {lid}")
            if l["Floors"] * W.WORLD["FloorHeight"] != h["Y"]:
                problems.append(f"habitat {h['District']} Y {h['Y']} is not the roof of {lid}")

    # 17. a landmark that is padded flat stands where a pad makes sense: its Y is the ground under its center,
    #     and the ground under its corners is within a pad's reach. Anything else needs FollowsTerrain.
    roof_or_deck = over_water_ok | {"sky_temple", "cloud_slide"}
    for l in W.LANDMARKS:
        if l["FollowsTerrain"] or l["Zone"] == "cloud" or l["Id"] in roof_or_deck:
            continue
        g = ground(*l["Position"])
        if g is None or abs(g - l["Y"]) > 1.0:
            problems.append(f"landmark {l['Id']} Y {l['Y']} but the ground under its center is {g}")
            continue
        spread = [ground(cx, cz) for cx, cz in corners(l)]
        spread = [q for q in spread if q is not None]
        if spread and max(abs(q - l["Y"]) for q in spread) > 1.0 and l["Id"] not in ("observatory",):
            problems.append(f"landmark {l['Id']} stands on sloping ground (corners {min(spread):.1f} to {max(spread):.1f}, Y {l['Y']}): give it FollowsTerrain")

    # 18. the pier starts on land at street level, and the hideout fits under its raised deck
    pier = [r for r in W.ROADS if r["Id"] == "pier"][0]
    p0 = pier["Points"][0]
    if ground(p0[0], p0[1]) is None or abs(ground(p0[0], p0[1]) - p0[2]) > 0.5:
        problems.append("the pier does not start on land at its height")
    hide = [q for q in W.LANDMARKS if q["Id"] == "raccoon_hideout"][0]
    if hide["Size"][0] > pier["Width"]:
        problems.append("the raccoon hideout is wider than the pier")

    def pier_y(z):
        pts = pier["Points"]
        for a, c in zip(pts, pts[1:]):
            if a[1] <= z <= c[1]:
                return a[2] + (c[2] - a[2]) * (z - a[1]) / (c[1] - a[1])
        return None
    for dz in (-hide["Size"][1] / 2, 0, hide["Size"][1] / 2):
        deck = pier_y(hide["Position"][1] + dz)
        if deck is None or deck - hide["Y"] < 10:
            problems.append(f"under the pier at z {hide['Position'][1] + dz:.0f} there is less than 10 studs between the hideout floor and the deck")
    eye = [q for q in W.LANDMARKS if q["Id"] == "bay_eye"][0]
    last = pier["Points"][-1]
    if last[2] != eye["Y"]:
        problems.append("the Bay Eye does not stand at the pier deck height")
    if abs(last[1] - (eye["Position"][1] - eye["Size"][1] / 2)) > 1 or abs(last[0] - eye["Position"][0]) > 1:
        problems.append("the pier does not end at the near edge of the Bay Eye's pier head")
    # 19. the Cloud Slide sets players down on the runway between the taxiway and the cloud gate
    ret = W.WORLD["SkyReturn"]["Position"]
    gate = [q for q in W.GATES if q["District"] == "cloud"][0]
    link = [q for q in W.ROADS if q["Id"] == "runway_link"][0]
    if not (link["Points"][-1][0] + link["Width"] / 2 + 10 <= ret[0] <= gate["Position"][0] - 20 and ret[1] == gate["Position"][1]):
        problems.append("World.SkyReturn is not on the runway between the taxiway and the cloud gate")

    return problems


def main():
    print("height checks")
    for h in height_checks():
        print("  ", h)
    print()
    found = problems()
    if found:
        print(len(found), "problems")
        for p in found:
            print("  -", p)
        sys.exit(1)
    print("world layout: no problems")


if __name__ == "__main__":
    main()
