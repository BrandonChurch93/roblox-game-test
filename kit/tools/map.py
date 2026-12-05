"""Renders the Hatch Bay world layout to kit/reference/world-map.jpg from data_world.py."""
import math
import os
import sys

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib.patches import Circle, FancyBboxPatch, Polygon, Rectangle, Wedge  # noqa: E402

sys.path.insert(0, os.path.dirname(__file__))
import data_core as C  # noqa: E402
import data_world as W  # noqa: E402

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(REPO, "kit", "reference")
os.makedirs(OUT, exist_ok=True)

MAT = {"Sand": "#F3E2B3", "Rock": "#9AA3AD", "Grass": "#8CD17D", "Pavement": "#C9CED6", "Basalt": "#4A4A55", "Cloud": "#FFFFFF", None: "#9BD88A"}
ROAD = "#4B5563"


def seg_poly(a, b, w):
    dx, dz = b[0] - a[0], b[1] - a[1]
    n = math.hypot(dx, dz) or 1
    px, pz = -dz / n * w / 2, dx / n * w / 2
    return [(a[0] + px, a[1] + pz), (b[0] + px, b[1] + pz), (b[0] - px, b[1] - pz), (a[0] - px, a[1] - pz)]


def rot_rect(cx, cz, w, d, deg):
    t = math.radians(deg)
    pts = []
    for sx, sz in [(-1, -1), (1, -1), (1, 1), (-1, 1)]:
        x, z = sx * w / 2, sz * d / 2
        pts.append((cx + x * math.cos(t) - z * math.sin(t), cz + x * math.sin(t) + z * math.cos(t)))
    return pts


def main():
    b = W.WORLD["Bounds"]
    fig, ax = plt.subplots(figsize=(22, 16), dpi=110)
    ax.set_facecolor("#58C4DD")
    for land in W.LAND:
        col = MAT.get(land.get("Material"), "#9BD88A")
        if land["Shape"] == "rect":
            x0, z0, x1, z1 = land["Rect"]
            r = land.get("CornerRadius", 0)
            if land.get("Edge") == "bank":
                # the bank that falls away from raised land
                m = max(land["Y"], land.get("SlopeToY", 0)) / W.WORLD["BankSlope"]
                ax.add_patch(FancyBboxPatch((x0 + r, z0 + r), x1 - x0 - 2 * r, z1 - z0 - 2 * r, boxstyle=f"round,pad={r + m * 0.35}", fc="#A9B4A0", ec="none", zorder=0.9))
            ax.add_patch(FancyBboxPatch((x0 + r, z0 + r), x1 - x0 - 2 * r, z1 - z0 - 2 * r, boxstyle=f"round,pad={r}", fc=col if land["Y"] < 20 else "#7CC670", ec="none", zorder=1))
            if "SlopeToY" in land and abs(land["Y"] - land["SlopeToY"]) > 20:
                # contour lines every quarter of the climb
                for q in (0.25, 0.5, 0.75):
                    side = land["SlopeLowSide"]
                    y = land["SlopeToY"] + (land["Y"] - land["SlopeToY"]) * q
                    if side in ("east", "west"):
                        x = (x1 - (x1 - x0) * q) if side == "east" else (x0 + (x1 - x0) * q)
                        ax.plot([x, x], [z0, z1], color="#3F7F3A", lw=0.6, ls="--", zorder=1.1)
                        ax.text(x + 6, z0 + 22, f"Y {y:.0f}", fontsize=5, color="#2F5F2A", zorder=1.1)
                    else:
                        z = (z1 - (z1 - z0) * q) if side == "south" else (z0 + (z1 - z0) * q)
                        ax.plot([x0, x1], [z, z], color="#3F7F3A", lw=0.6, ls="--", zorder=1.1)
            if land["Y"] >= 20:
                ax.text(x0 + 30, z1 - 24, f"{land['Id']} · Y {land['Y']}" + (f" down to {land['SlopeToY']} on the {land['SlopeLowSide']} side" if "SlopeToY" in land else ""), fontsize=5.5, color="#1F4F1A", zorder=1.2)
        elif land["Shape"] in ("circle", "cone", "mound"):
            x, z, r = land["Circle"]
            ax.add_patch(Circle((x, z), r, fc=col if land["Shape"] != "mound" else "#6FBB63", ec="#B9C6D6" if land.get("Floating") else "none", zorder={"circle": 1.2, "cone": 1.4, "mound": 1.3}[land["Shape"]]))
            if land["Shape"] == "cone":
                ax.add_patch(Circle((x, z), land["CraterRadius"], fc="#FF7A2E", ec="none", zorder=1.5))
                rim = land["Y"] + (land["PeakY"] - land["Y"]) * (1 - land["CraterRadius"] / r)
                ax.text(x, z + land["CraterRadius"] + 22, f"rim Y {rim:.0f} · crater floor Y {land['CraterY']}", ha="center", fontsize=5.5, color="#FFE9D6", zorder=7)
            if land["Shape"] == "mound":
                ax.add_patch(Circle((x, z), land["TopRadius"], fc="#63AE58", ec="none", zorder=1.35))
                ax.text(x, z + r - 14, f"knoll · Y {land['TopY']}", ha="center", fontsize=5.5, color="#1F4F1A", zorder=7)
            if land.get("Floating"):
                ax.text(x, z + r + 16, f"Y {land['Y']}", ha="center", fontsize=5, color="#0B3954", zorder=7)
    ax.add_patch(Circle((0, 0), W.WORLD["ParkRadius"], fc="#7BD389", ec="none", zorder=2))
    for r in W.ROADS:
        w = r["Width"]
        if r["Kind"] == "ring":
            cx, cz = r["Center"]
            ax.add_patch(Wedge((cx, cz), r["Radius"] + w / 2, 0, 360, width=w, fc=ROAD, ec="none", zorder=3))
        elif r["Kind"] == "spiral":
            cx, cz = r["Center"]
            pts = []
            for i in range(121):
                f = i / 120
                rad = r["StartRadius"] + (r["EndRadius"] - r["StartRadius"]) * f
                bearing = math.radians(r["StartBearingDeg"]) + f * r["Turns"] * 2 * math.pi * (1 if r["Clockwise"] else -1)
                pts.append((cx + rad * math.sin(bearing), cz - rad * math.cos(bearing)))
            for i in range(len(pts) - 1):
                ax.add_patch(Polygon(seg_poly(pts[i], pts[i + 1], w), fc=ROAD, ec="none", zorder=3))
        else:
            pts = [(p[0], p[1]) for p in r["Points"]]
            col = {"bridge": "#8B95A5", "pier": "#C8A27A", "runway": "#3A404C", "rail": "#FFD86B", "hill": "#6B7280"}.get(r["Kind"], ROAD)
            for i in range(len(pts) - 1):
                ax.add_patch(Polygon(seg_poly(pts[i], pts[i + 1], w), fc=col, ec="none", zorder=3))
    for p in W.plots():
        ax.add_patch(Polygon(rot_rect(p["Center"][0], p["Center"][1], p["Width"], p["Depth"], p["AngleDeg"]), fc="#FFE9C7", ec="#C98B4A", lw=1, zorder=4))
        ax.text(p["Center"][0], p["Center"][1], str(p["Index"]), ha="center", va="center", fontsize=8, color="#7A4F2E", zorder=6)
    kind_col = {"shop": "#FF8FC7", "showroom": "#FF6B5B", "depot": "#FF9A2E", "tower": "#5BB8FF", "plaza": "#E8D3A8", "civic": "#B79CFF", "filler": "#CBD2DC", "park": "#A8E6A1",
                "kiosk": "#FFD23F", "wheel": "#FF6F91", "hideout": "#6B5B4A", "prop": "#FFFFFF", "crane": "#FF9F1C", "marina": "#DCEBFF", "hangar": "#AEB8C4", "launcher": "#FFD86B"}
    for l in W.LANDMARKS:
        x, z = l["Position"]
        ax.add_patch(Polygon(rot_rect(x, z, l["Size"][0], l["Size"][1], l["RotationDeg"]), fc=kind_col.get(l["Kind"], "#DDD"), ec="#2B2F3A", lw=0.6, zorder=5))
        ax.text(x, z, l["Name"], ha="center", va="center", fontsize=5.2, color="#111", zorder=7)
    for h in W.HABITATS:
        x, z = h["Center"]
        ax.add_patch(Circle((x, z), h["Radius"], fc="none", ec="#E63946", lw=2, ls="--", zorder=8))
        ax.text(x, z - h["Radius"] - 14, f"{h['Name']} (habitat)", ha="center", va="center", fontsize=7, color="#B3200F", weight="bold", zorder=9)
    for g in W.GATES:
        x, z = g["Position"]
        d = [d for d in C.DISTRICTS if d[1] == g["District"]][0]
        ax.plot([x], [z], marker="s", ms=9, color="#FFD23F", mec="#111", zorder=10)
        ax.text(x + 18, z + 30, f"GATE {d[10]}+" + (f" R{d[11]}" if d[11] else ""), fontsize=6.5, color="#111", weight="bold", zorder=10)
    for s in W.STATIONS:
        x, z = s["Position"]
        ax.plot([x], [z], marker="o", ms=5, color="#1FB5AC", mec="#fff", zorder=10)
    for x, z in W.SEWER_GRATES:
        ax.plot([x], [z], marker="x", ms=4, color="#111", zorder=10)
    for zn in W.ZONES:
        if zn["Shape"] == "rect":
            x0, z0, x1, z1 = zn["Rect"]
            ax.add_patch(Rectangle((x0, z0), x1 - x0, z1 - z0, fc="none", ec="#ffffff", lw=0.8, ls=":", zorder=2.5))
            lx, lz = (x0 + x1) / 2, z0 + 22
        else:
            x, z, r = zn["Circle"]
            lx, lz = x, z - r + 26
        if zn["Id"] not in ("green",):
            ax.text(lx, lz, zn["Name"].upper(), ha="center", va="center", fontsize=9, color="#0B3954", weight="bold", alpha=0.85, zorder=11)
    ax.text(0, -30, "THE GREEN", ha="center", fontsize=7, color="#1F6B3A", weight="bold", zorder=11)
    ax.annotate("N", xy=(b["MinX"] + 120, b["MinZ"] + 90), xytext=(b["MinX"] + 120, b["MinZ"] + 260), arrowprops=dict(arrowstyle="->", lw=2), ha="center", fontsize=14, weight="bold")
    ax.plot([b["MinX"] + 250, b["MinX"] + 750], [b["MaxZ"] - 80, b["MaxZ"] - 80], color="#111", lw=3)
    ax.text(b["MinX"] + 500, b["MaxZ"] - 110, "500 studs", ha="center", fontsize=9)
    ax.set_xlim(b["MinX"], b["MaxX"])
    ax.set_ylim(b["MaxZ"], b["MinZ"])
    ax.set_aspect("equal")
    ax.set_xlabel("X (east is +)")
    ax.set_ylabel("Z (south is +)")
    ax.set_title("Hatch Bay world layout (generated from Config/World). Plots 1 to 12 ring The Green. Dashed red circles are egg habitats. Heights are marked where the ground is not flat.", fontsize=12)
    ax.grid(True, color="#ffffff", alpha=0.25, lw=0.4)
    png = os.path.join(OUT, "world-map.png")
    fig.savefig(png, bbox_inches="tight")
    from PIL import Image
    im = Image.open(png).convert("RGB")
    im.save(os.path.join(OUT, "world-map.jpg"), quality=82, optimize=True)
    os.remove(png)
    print("map", im.size, os.path.getsize(os.path.join(OUT, "world-map.jpg")) // 1024, "KB")


if __name__ == "__main__":
    main()
