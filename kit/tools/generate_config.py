"""Generated the first Config modules, the content tables and the test vectors from the design data.

Reference only once the build has started: Config is hand maintained from then on and this script would overwrite it.
Run without arguments to check the data and print counts. Files are written only with --write.
"""
import json
import math
import os
import random
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))
import data_core as C  # noqa: E402
import data_systems as S  # noqa: E402
import data_world as W  # noqa: E402
import check_world  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
WRITE = "--write" in sys.argv
CFG = os.path.join(REPO, "src", "replicated", "Shared", "Config")
KIT = os.path.join(REPO, "kit")

IDENT = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*$")
LUA_KEYWORDS = {"and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in", "local", "nil", "not", "or", "repeat", "return", "then", "true", "until", "while", "continue", "export", "type"}


def lua_str(s):
    out = s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
    out = "".join(ch if ord(ch) < 127 else "\\u{%X}" % ord(ch) for ch in out)
    return '"' + out + '"'


def lua_num(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, int):
        return str(v)
    if v == int(v) and abs(v) < 1e15:
        return str(int(v))
    if abs(v) >= 1e15:
        return ("%e" % v).replace("e+", "e").replace(".000000", "")
    return repr(round(v, 6))


def lua(v, ind=0):
    pad = "\t" * ind
    if v is None:
        return "nil"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return lua_num(v)
    if isinstance(v, str):
        return lua_str(v)
    if isinstance(v, (list, tuple)):
        if not v:
            return "{}"
        simple = all(isinstance(x, (int, float, str, bool)) for x in v)
        if simple and len(lua_join := ", ".join(lua(x) for x in v)) < 100:
            return "{ " + lua_join + " }"
        return "{\n" + "".join(pad + "\t" + lua(x, ind + 1) + ",\n" for x in v) + pad + "}"
    if isinstance(v, dict):
        if not v:
            return "{}"
        parts = []
        for k, x in v.items():
            if x is None:
                continue
            key = k if (isinstance(k, str) and IDENT.match(k) and k not in LUA_KEYWORDS) else "[" + lua(k) + "]"
            parts.append((key, lua(x, ind + 1)))
        flat = "{ " + ", ".join(f"{k} = {x}" for k, x in parts) + " }"
        if "\n" not in flat and len(flat) < 110:
            return flat
        return "{\n" + "".join(f"{pad}\t{k} = {x},\n" for k, x in parts) + pad + "}"
    raise TypeError(type(v))


WRITTEN = {}


def write_cfg(name, table):
    body = "--!nonstrict\n-- Constants for " + name + ". Each value lives here once; read it from this module, never retype it.\n-- Nonstrict on purpose: rows differ in shape, so strict inference would flag valid data.\nreturn " + lua(table) + "\n"
    if WRITE:
        os.makedirs(CFG, exist_ok=True)
        with open(os.path.join(CFG, name + ".luau"), "w", encoding="utf-8", newline="\n") as f:
            f.write(body)
    WRITTEN[name] = table


# ---------- derived content ----------
RAR_ORDER = [r[0] for r in C.RARITIES]
RAR_MULT = {r[0]: r[1] for r in C.RARITIES}
DIST = [dict(zip(["Order", "Id", "Name", "Habitat", "EggName", "Guardian", "BaseIncome", "GuardianSpeed", "GuardianCount", "HatchSeconds", "MinCarSpeed", "MinRank"], d)) for d in C.DISTRICTS]
DIST_BY_ID = {d["Id"]: d for d in DIST}


def sprint_required(gspeed):
    need = gspeed + S.BALANCE["SprintRecommendMargin"] - S.BALANCE["WalkSpeedBase"]
    return max(0, math.ceil(need / S.BALANCE["WalkSpeedPerSprintLevel"]))


def sprint_xp_to_next(level):
    return S.SPRINT_XP_BASE + S.SPRINT_XP_PER_LEVEL * level


def sprint_total_xp(level):
    return sum(sprint_xp_to_next(n) for n in range(level))


def build_pets():
    by_id, by_district = {}, {}
    for did, pets in C.PETS_BY_DISTRICT.items():
        assert len(pets) == 14, (did, len(pets))
        day = [p for p in pets if p["Time"] == "day"]
        night = [p for p in pets if p["Time"] == "night"]
        anyt = [p for p in pets if p["Time"] == "any"]
        assert [p["Rarity"] for p in day] == ["Common", "Common", "Uncommon", "Uncommon", "Rare", "Rare", "Epic", "Legendary"], did
        assert [p["Rarity"] for p in night] == ["Uncommon", "Rare", "Epic", "Legendary"], did
        assert [p["Rarity"] for p in anyt] == ["Mythic", "Secret"], did
        by_district[did] = []
        for p in pets:
            assert p["Id"].startswith(did + "_"), p["Id"]
            assert p["Rig"] in C.RIGS and p["Ears"] in C.EARS and p["Tail"] in C.TAILS and p["Vfx"] in C.VFX, p["Id"]
            for e in p["Extras"]:
                assert e in C.EXTRAS, (p["Id"], e)
            q = dict(p)
            q.update({"District": did, "Source": "wild", "Scales": False, "Bonded": False, "PaidSource": False})
            assert q["Id"] not in by_id
            by_id[q["Id"]] = q
            by_district[did].append(q["Id"])
    for p in C.SPECIAL_PETS:
        assert p["Rig"] in C.RIGS and p["Ears"] in C.EARS and p["Tail"] in C.TAILS and p["Vfx"] in C.VFX, p["Id"]
        for e in p["Extras"]:
            assert e in C.EXTRAS, (p["Id"], e)
        q = dict(p)
        q["District"] = None
        assert q["Id"] not in by_id
        by_id[q["Id"]] = q
    return by_id, by_district


PETS, PETS_BY_DISTRICT = build_pets()
DISTRICT_PET_COUNT = sum(len(v) for v in PETS_BY_DISTRICT.values())
TOTAL_PET_COUNT = len(PETS)
assert DISTRICT_PET_COUNT == 126 and DISTRICT_PET_COUNT // 2 == 63, DISTRICT_PET_COUNT


def build_eggs():
    eggs = {}
    for d in DIST:
        did = d["Id"]
        pets = [PETS[i] for i in PETS_BY_DISTRICT[did]]
        day = [p for p in pets if p["Time"] == "day"]
        night = [p for p in pets if p["Time"] == "night"]
        myth = [p for p in pets if p["Rarity"] == "Mythic"][0]
        sec = [p for p in pets if p["Rarity"] == "Secret"][0]

        def split(pool, table):
            odds = []
            for rar in RAR_ORDER:
                group = [p for p in pool if p["Rarity"] == rar]
                if not group:
                    continue
                each = table[rar] / len(group)
                for p in group:
                    odds.append({"Pet": p["Id"], "Percent": round(each, 6)})
            return odds

        day_pool = day + [myth, sec]
        night_pool = [p for p in day if p["Rarity"] == "Common"] + night + [myth, sec]
        golden_pool = [p for p in day + night if p["Rarity"] in ("Epic", "Legendary")] + [myth, sec]
        golden_table = {"Epic": 60.0, "Legendary": 35.0, "Mythic": 4.5, "Secret": 0.5}
        base = d["EggName"]
        eggs[did + "_egg"] = {"Name": base, "District": did, "Kind": "day", "HatchSeconds": d["HatchSeconds"], "LuckMultiplier": 1, "Paid": False, "Odds": split(day_pool, C.DAY_ODDS)}
        eggs[did + "_egg_night"] = {"Name": "Moonlit " + base, "District": did, "Kind": "night", "HatchSeconds": d["HatchSeconds"], "LuckMultiplier": 1, "Paid": False, "Odds": split(night_pool, C.NIGHT_ODDS)}
        eggs[did + "_egg_golden"] = {"Name": "Golden " + base, "District": did, "Kind": "golden", "HatchSeconds": d["HatchSeconds"], "LuckMultiplier": 1, "Paid": False, "Odds": split(golden_pool, golden_table)}
        eggs[did + "_egg_meteor"] = {"Name": "Meteor Egg", "District": did, "Kind": "meteor", "HatchSeconds": d["HatchSeconds"], "LuckMultiplier": 3, "Paid": False, "Odds": split(night_pool, C.NIGHT_ODDS)}
    for eid, e in S.PREMIUM_EGGS.items():
        for pid in e["Odds"]:
            assert pid in PETS, pid
        eggs[eid] = {"Name": e["Name"], "District": None, "Kind": "premium", "HatchSeconds": e["HatchSeconds"], "LuckMultiplier": 1, "Paid": e["Paid"],
                     "Odds": [{"Pet": k, "Percent": v} for k, v in e["Odds"].items()]}
    for eid, e in eggs.items():
        tot = sum(o["Percent"] for o in e["Odds"])
        assert abs(tot - 100.0) < 1e-6, (eid, tot)
    return eggs


EGGS = build_eggs()


def luck_adjusted(odds, luck):
    """Reference implementation. Rare and better are multiplied by luck, then all are scaled to 100."""
    floor = S.BALANCE["LuckAppliesFromRarityOrder"]
    w = []
    for o in odds:
        order = RAR_ORDER.index(PETS[o["Pet"]]["Rarity"]) + 1
        w.append(o["Percent"] * (luck if order >= floor else 1.0))
    tot = sum(w)
    return [x / tot * 100.0 for x in w]


def variant_chances(table, luck, cap=50.0):
    """table: list of (name, mult, chancePercent or None). Returns dict name->percent, first entry takes the rest."""
    out, used = {}, 0.0
    for name, _m, ch, *_ in reversed(table):
        if ch is None:
            continue
        p = min(ch * luck, cap - used)
        out[name] = p
        used += p
    out[table[0][0]] = 100.0 - used
    return out


def pet_income(pet, owner_reach, finish="Normal", size="Regular", auras=(), showcase=False):
    order = owner_reach if pet["Scales"] else min(DIST_BY_ID[pet["District"]]["Order"], owner_reach)
    base = DIST[order - 1]["BaseIncome"]
    fin = {f[0]: f[1] for f in C.FINISHES}[finish]
    siz = {s[0]: s[1] for s in C.SIZES}[size]
    aur = 1 + sum({a[0]: a[2] for a in C.AURAS}[a] for a in auras)
    return base * RAR_MULT[pet["Rarity"]] * fin * siz * aur * (S.BALANCE["ShowcaseBonus"] if showcase else 1)


def player_mult(rank=0, cash_pass=False, vip=False, friends=0, group=False, index_bonus=0.0, boosts=1, global_cash=None):
    add = 1 + (S.BALANCE["VipCashBonus"] if vip else 0) + S.BALANCE["FriendBonusEach"] * min(friends, S.BALANCE["FriendBonusMaxFriends"]) + (S.BALANCE["GroupCashBonus"] if group else 0) + index_bonus
    glob = S.BALANCE["GlobalCashMultiplier"] if global_cash is None else global_cash
    return (1 + S.BALANCE["RankCashBonusPerRank"] * rank) * (S.BALANCE["CashPassMultiplier"] if cash_pass else 1) * add * min(boosts, S.BALANCE["BoostMultiplierCap"]) * glob


def luminance(hex_color):
    """Relative luminance of a color, the WCAG way."""
    h = hex_color.lstrip("#")
    out = 0.0
    for i, k in zip((0, 2, 4), (0.2126, 0.7152, 0.0722)):
        c = int(h[i:i + 2], 16) / 255
        out += k * (c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return out


def contrast_ratio(a, b):
    la, lb = luminance(a), luminance(b)
    if la < lb:
        la, lb = lb, la
    return (la + 0.05) / (lb + 0.05)


def route_length(r):
    if "Ring" in r:
        return 2 * math.pi * r["Ring"]["Radius"] * r["Laps"]
    pts = r["Points"]
    return sum(math.dist(pts[i], pts[i + 1]) for i in range(len(pts) - 1)) * r["Laps"]


# ---------- copy templates ----------
PLACEHOLDER = re.compile(r"\{([A-Za-z]+)\}")
COPY_FIELDS = ("Description", "PerkText", "Effect", "Summary", "Benefits")
FILL_KINDS = {"number": lambda x: x, "percent": lambda x: x * 100, "inverse": lambda x: 1 / x, "div60": lambda x: x / 60, "div3600": lambda x: x / 3600}


def fill_number(x):
    x = math.floor(float(x) * 100 + 0.5) / 100
    if x == int(x):
        return str(int(x))
    return ("%.2f" % x).rstrip("0").rstrip(".")


def resolve_path(path, self_row):
    parts = path.split(".")
    node = self_row if parts[0] == "Self" else WRITTEN[parts[0]]
    for key in parts[1:]:
        node = node[key]
    assert isinstance(node, (int, float)) and not isinstance(node, bool), (path, node)
    return node


def fill_copy(text, fill, self_row):
    """Reference implementation of Shared/Copy.fill. Every {name} must have a fill entry."""
    def sub(m):
        entry = fill[m.group(1)]
        return fill_number(FILL_KINDS[entry.get("As", "number")](resolve_path(entry["From"], self_row)))
    return PLACEHOLDER.sub(sub, text)


COPY_CASES = []


def check_copy(module, label, row, fields, fill_key="Fill"):
    """Validates the copy strings of one row and records resolved text for the vectors and tables."""
    fill = row.get(fill_key, {})
    used = set()
    for field in fields:
        val = row.get(field)
        if val is None:
            continue
        for i, text in enumerate(val if isinstance(val, list) else [val]):
            assert not re.search(r"\d", text), ("digit typed in copy", module, label, field, text)
            assert "!" not in text and "\u2014" not in text, (module, label, text)
            used |= set(PLACEHOLDER.findall(text))
            out = fill_copy(text, fill, row)
            if PLACEHOLDER.search(text):
                COPY_CASES.append({"module": module, "row": label, "field": field, "index": i + 1 if isinstance(val, list) else 0, "template": text, "text": out})
    assert used == set(fill.keys()), ("fill keys do not match placeholders", module, label, used, set(fill.keys()))


def copy_text(row, field, fill_key="Fill"):
    return fill_copy(row[field], row.get(fill_key, {}), row)


# ---------- config emission ----------
def emit_all():
    WRITTEN["Balance"] = {k: v for k, v in S.BALANCE.items() if k != "SprintMaxLevel"}
    WRITTEN["Game"] = dict(C.GAME)
    col = S.THEME["Color"]
    rar_tbl = {}
    for i, r in enumerate(C.RARITIES):
        # TextOn: the theme color for a label on this rarity's fill. NameOnDark: the color for this rarity's name on Ink or Shade.
        text_on = "Ink" if contrast_ratio(col["Ink"], r[2]) >= S.THEME["ContrastMinSmall"] else "TextOnDark"
        on_dark = r[2] if contrast_ratio(r[2], col["Ink"]) >= S.THEME["ContrastMinSmall"] else col["TextOnDark"]
        assert contrast_ratio(col[text_on], r[2]) >= S.THEME["ContrastMinSmall"], r
        rar_tbl[r[0]] = {"Order": i + 1, "IncomeMult": r[1], "Color": r[2], "TextOn": text_on, "NameOnDark": on_dark}
    write_cfg("Rarities", {"Order": RAR_ORDER, "ById": rar_tbl})
    dist_tbl = {}
    for d in DIST:
        e = {k: v for k, v in d.items() if k != "HatchSeconds"}
        e["RecommendedSprintLevel"] = sprint_required(d["GuardianSpeed"])
        e["Palette"] = C.DISTRICT_PALETTES[d["Id"]]
        e["Eggs"] = {"Day": d["Id"] + "_egg", "Night": d["Id"] + "_egg_night", "Golden": d["Id"] + "_egg_golden", "Meteor": d["Id"] + "_egg_meteor"}
        dist_tbl[d["Id"]] = e
    write_cfg("Districts", {"Order": [d["Id"] for d in DIST], "ById": dist_tbl})
    pets_out = {}
    for pid, p in PETS.items():
        q = {k: p[k] for k in ["Name", "Rig", "Rarity", "Time", "Source", "Scales", "Bonded", "PaidSource", "Body", "Accent", "Belly", "Ears", "Tail", "Extras", "Vfx", "Prompt"]}
        if p["District"]:
            q["District"] = p["District"]
        pets_out[pid] = q
    write_cfg("Pets", {"DistrictPetCount": DISTRICT_PET_COUNT, "TotalCount": TOTAL_PET_COUNT, "ByDistrict": PETS_BY_DISTRICT, "ById": pets_out,
                       "Rigs": C.RIGS, "EarKinds": C.EARS, "TailKinds": C.TAILS, "ExtraKinds": C.EXTRAS, "VfxKinds": C.VFX})
    write_cfg("Eggs", {"ById": EGGS})
    write_cfg("Finishes", {
        "Finishes": [{"Id": f[0], "IncomeMult": f[1], "HatchChancePercent": f[2] or 0, "Look": f[3]} for f in C.FINISHES],
        "FuseCount": C.FUSE_COUNT,
        "Sizes": [{"Id": s[0], "IncomeMult": s[1], "HatchChancePercent": s[2] or 0, "Scale": s[3]} for s in C.SIZES],
        "Auras": [{"Id": a[0], "Name": a[1], "IncomeBonus": a[2]} for a in C.AURAS],
        "MaxAurasPerPet": C.MAX_AURAS_PER_PET,
        "VariantChanceCapPercent": 50,
    })
    write_cfg("Homes", {
        "Tiers": [dict(zip(["Tier", "Name", "Price", "InteriorSlots", "ShowcaseSlots", "Incubators", "GarageSlots", "OfflineHours", "MinRank", "Style"], h)) for h in S.HOMES],
        "DecorThemes": [{"Id": t[0], "Name": t[1], "GemPrice": t[2], "FreeWithPass": t[3]} for t in S.HOME_DECOR_THEMES],
        "PremiumStyles": [{"Id": t[0], "Name": t[1]} for t in S.HOME_PREMIUM_STYLES],
    })
    veh = {}
    for v in S.VEHICLES_CASH:
        d = dict(zip(["Id", "Name", "Class", "Body", "TopSpeed", "AccelSeconds", "Handling", "NitroSeconds", "Trunk", "Seats", "Price"], v))
        d["Source"] = "cash"
        veh[d.pop("Id")] = d
    for v in S.VEHICLES_ROLE:
        d = dict(zip(["Id", "Name", "Role", "Body", "TopSpeed", "AccelSeconds", "Handling", "NitroSeconds", "Trunk", "Seats"], v))
        d.update({"Source": "role", "Class": "Role", "Price": 0})
        veh[d.pop("Id")] = d
    for v in S.VEHICLES_PREMIUM:
        d = dict(zip(["Id", "Name", "Grant", "Body", "TopSpeed", "AccelSeconds", "Handling", "NitroSeconds", "Trunk", "Seats"], v))
        d.update({"Source": "premium", "Class": "Premium", "Price": 0})
        veh[d.pop("Id")] = d
    for vid, v in veh.items():
        assert v["Body"] in S.VEHICLE_BODIES, vid
    write_cfg("Vehicles", {
        "CashOrder": [v[0] for v in S.VEHICLES_CASH], "RoleOrder": [v[0] for v in S.VEHICLES_ROLE], "PremiumOrder": [v[0] for v in S.VEHICLES_PREMIUM],
        "TotalCount": len(veh), "StarterVehicle": "bean", "ById": veh, "Bodies": S.VEHICLE_BODIES,
        "NitroSpeedBonus": S.NITRO_SPEED_BONUS, "NitroRechargeSeconds": S.NITRO_RECHARGE_SECONDS,
        "ClassOrder": ["D", "C", "B", "A", "S", "X"],
    })
    write_cfg("VehicleCosmetics", {
        "PaintColors": [{"Name": n, "Color": c} for n, c in S.PAINT_COLORS],
        "PaintFinishes": [{"Id": i, "Name": n, "GemPrice": g} for i, n, g in S.PAINT_FINISHES],
        "Rims": [{"Id": i, "Name": n, "GemPrice": g} for i, n, g in S.RIMS],
        "Underglow": [{"Id": i, "Name": n, "GemPrice": g} for i, n, g in S.UNDERGLOW],
        "Horns": [{"Id": i, "Name": n, "GemPrice": g} for i, n, g in S.HORNS],
        "NitroTrails": [{"Id": i, "Name": n, "GemPrice": g} for i, n, g in S.NITRO_TRAILS],
    })
    write_cfg("Sprint", {
        "Treadmills": [dict(zip(["Tier", "Name", "XpPerSecond", "Price"], t)) for t in S.TREADMILLS],
        "XpBase": S.SPRINT_XP_BASE, "XpPerLevel": S.SPRINT_XP_PER_LEVEL, "MaxLevel": S.BALANCE["SprintMaxLevel"], "GymBays": S.GYM_BAYS,
    })
    write_cfg("Upgrades", {"Order": [u[0] for u in S.UPGRADES],
                           "ById": {u[0]: {"Name": u[1], "Effect": u[2], "Values": u[3], "Prices": u[4], "IsPaidRandomModifier": u[0] in S.PAID_LUCK_UPGRADES} for u in S.UPGRADES}})
    assert set(S.PAID_LUCK_UPGRADES) <= {u[0] for u in S.UPGRADES}
    for u in S.UPGRADES:
        assert len(u[3]) == len(u[4]), u[0]
    write_cfg("Showcase", {"Rules": S.SHOWCASE, "Residents": [{"Name": r[0], "HomeTier": r[1], "PetDistrictOrder": r[2]} for r in S.RESIDENT_PROFILES]})
    assert len(S.RESIDENT_PROFILES) == W.WORLD["PlotCount"] == C.GAME["MaxPlayers"]
    roles = {}
    stat_ids = {x[0] for x in S.STATS}
    for r in S.ROLES:
        if r[6]:
            assert r[6] in veh
        if r[7]:
            assert r[7] in PETS
        assert not r[8] or r[8] in stat_ids, r[8]
        roles[r[0]] = {"Name": r[1], "TagColor": r[2], "PerkText": r[3], "Fill": r[4], "Perks": r[5], "Vehicle": r[6] or "", "MasteryPet": r[7] or "", "MasteryMetric": r[8] or "", "MasteryGoal": r[9]}
    write_cfg("Roles", {"Order": [r[0] for r in S.ROLES], "ById": roles, "SwitchCooldownSeconds": S.ROLE_SWITCH_COOLDOWN_SECONDS})
    for rid, row in roles.items():
        check_copy("Roles", rid, row, ["PerkText"])
    write_cfg("Jobs", S.JOBS)
    races = []
    for r in W.RACES:
        q = dict(r)
        q["LengthStuds"] = round(route_length(r))
        races.append(q)
    write_cfg("Races", {"Routes": races, "MedalPace": S.RACE_MEDAL_PACE, "Rewards": S.RACE_REWARDS, "CountdownSeconds": S.RACE_COUNTDOWN_SECONDS})
    assert len(S.RANK_COSTS) + 1 == len(S.RANK_TITLE_NAMES)
    write_cfg("Rank", dict(S.RANK, Costs=S.RANK_COSTS, MaxRank=len(S.RANK_COSTS)))

    def quest(q):
        assert q[2] in stat_ids, q[2]
        assert "{n}" in q[1] and not re.search(r"\d", q[1]), q[1]
        assert len(q) == 6 or q[6] in ("friend_in_server",), q
        return dict(zip(["Id", "Text", "Metric", "Targets", "Gems", "SeasonXp", "Requires"], q))

    write_cfg("Quests", dict(S.QUESTS, Daily=[quest(q) for q in S.QUEST_POOL_DAILY], Weekly=[quest(q) for q in S.QUEST_POOL_WEEKLY]))

    def reward(r):
        if r[0] == "pet_or_gems":
            assert r[1] in PETS
            return {"Kind": r[0], "Pet": r[1], "Gems": r[2]}
        if r[0] == "pet":
            assert r[1] in PETS
        if r[0] == "vehicle":
            assert r[1] in veh
        cosmetic_lists = {"paint_finish": S.PAINT_FINISHES, "rims": S.RIMS, "underglow": S.UNDERGLOW, "horn": S.HORNS, "nitro_trail": S.NITRO_TRAILS, "decor_theme": S.HOME_DECOR_THEMES, "title": S.TITLES}
        if r[0] in cosmetic_lists:
            assert r[1] in {x[0] for x in cosmetic_lists[r[0]]}, r
        return {"Kind": r[0], "Value": r[1]}

    assert [t[0] for t in S.SEASON_REWARDS] == list(range(1, S.SEASON["Tiers"] + 1))
    write_cfg("Season", dict(S.SEASON, Rewards=[{"Tier": t, "Free": reward(f), "Premium": reward(p)} for t, f, p in S.SEASON_REWARDS]))
    write_cfg("Rewards", {
        "Daily": [{"Day": d, "Reward": reward(r)} for d, r in S.DAILY_REWARDS], "DailyStreakGraceHours": S.DAILY_STREAK_GRACE_HOURS,
        "Playtime": [{"Minutes": m, "Reward": reward(r)} for m, r in S.PLAYTIME_GIFTS],
        "IndexMilestones": [{"Count": c, "Reward": reward(r)} for c, r in S.INDEX_MILESTONES],
        "Codes": [{"Code": c, "Reward": reward(r)} for c, r in S.CODES],
        "PotionLuck": S.POTION_LUCK,
        "GroupJoin": {"Pet": "group_buddy_bee"},
    })
    assert S.INDEX_MILESTONES[-1][0] == DISTRICT_PET_COUNT
    titles = [{"Id": "rank_%d" % i, "Name": n, "Unlock": {"Kind": "rank", "Value": i}} for i, n in enumerate(S.RANK_TITLE_NAMES)]
    titles += [{"Id": t[0], "Name": t[1], "Unlock": t[2]} for t in S.TITLES]
    assert len({t["Id"] for t in titles}) == len(titles) and len({t["Name"] for t in titles}) == len(titles), "title ids and names must be unique"
    season_titles = {r[1] for _t, f, p in S.SEASON_REWARDS for r in (f, p) if r[0] == "title"}
    for t in titles:
        u = t["Unlock"]
        if u["Kind"] == "stat":
            assert u["Stat"] in stat_ids, u
        if u["Kind"] == "index_count":
            assert u["Value"] in [c for c, _r in S.INDEX_MILESTONES], u
        if u["Kind"] == "vehicles_owned":
            assert u["Value"] <= len(S.VEHICLES_CASH), u
        if u["Kind"] == "season_reward":
            assert t["Id"] in season_titles, t
        if u["Kind"] == "pass":
            assert u["Pass"] in {x[0] for x in S.PASSES}, u
    assert S.SUBSCRIPTION["GrantsOnce"]["Title"] in {t["Id"] for t in titles}
    assert S.SUBSCRIPTION["GrantsOnce"]["Vehicle"] in veh and S.SUBSCRIPTION["GrantsOnce"]["Pet"] in PETS
    write_cfg("Titles", {"DefaultTitle": "rank_0", "List": titles})
    badges = [{"Id": b[0], "Name": b[1], "Description": b[2], "Trigger": b[3], "Fill": b[4], "BadgeId": 0} for b in S.BADGES]
    for b in badges:
        tr = b["Trigger"]
        if tr["Kind"] == "stat":
            assert tr["Stat"] in stat_ids, tr
        if tr["Kind"] == "reach":
            assert DIST[tr["Value"] - 1]["Name"] in b["Description"], b
        if tr["Kind"] == "rank":
            assert S.RANK_TITLE_NAMES[tr["Value"]].startswith(b["Name"]), b
        if tr["Kind"] == "index_count":
            assert tr["Value"] in (DISTRICT_PET_COUNT, DISTRICT_PET_COUNT // 2), tr
        check_copy("Badges", b["Id"], b, ["Description"])
    write_cfg("Badges", {"List": badges})
    boards = [{"Id": b[0], "Name": b[1], "Source": b[2], "PerRoute": b[3]} for b in S.LEADERBOARDS]
    for b in boards:
        if b["Source"].startswith("Stat:"):
            assert b["Source"][5:] in stat_ids, b
    write_cfg("Stats", {"List": [{"Id": x[0], "CountsWhen": x[1]} for x in S.STATS], "Leaderboards": boards})
    write_cfg("Events", dict(S.EVENTS,
                             Weather=[dict(zip(["Id", "Name", "Minutes", "Weight", "NightOnly", "Aura", "Effect", "Fill"], [x if x is not None else "" for x in w])) for w in S.WEATHER],
                             CityEvents=[dict(zip(["Id", "Name", "Minutes", "Weight", "Aura", "Summary", "Fill"], [x if x is not None else "" for x in e])) for e in S.CITY_EVENTS],
                             Rewards=S.EVENT_REWARDS))
    for w in WRITTEN["Events"]["Weather"]:
        check_copy("Events", w["Id"], w, ["Effect"])
    for e in WRITTEN["Events"]["CityEvents"]:
        check_copy("Events", e["Id"], e, ["Summary"])
    granted = [x["Aura"] for x in WRITTEN["Events"]["Weather"] + WRITTEN["Events"]["CityEvents"] if x["Aura"]]
    assert sorted(granted) == sorted(a[0] for a in C.AURAS), ("every aura is granted by exactly one weather or city event", granted)
    passes = [{"Id": p[0], "Name": p[1], "ReferencePrice": p[2], "Description": p[3], "Fill": p[4], "IsPaidRandomModifier": p[5], "GamePassId": 0} for p in S.PASSES]
    products = [{"Id": p[0], "Name": p[1], "ReferencePrice": p[2], "Kind": p[3], "Payload": p[4], "IsPaidRandom": p[5], "Giftable": p[6], "Description": p[7], "Fill": p[8], "ProductId": 0} for p in S.PRODUCTS]
    pass_ids = {p["Id"] for p in passes}
    for v in S.VEHICLES_PREMIUM:
        if v[2].startswith("pass_"):
            assert v[2][5:] in pass_ids, v
            desc = [p for p in passes if p["Id"] == v[2][5:]][0]["Description"]
            assert v[1] in desc, ("pass description must name its cars", v[1])
    for t in S.HOME_DECOR_THEMES:
        assert t[3] is None or t[3] in pass_ids
    for p in products:
        if p["Kind"] == "gift_pass":
            assert p["Payload"] in pass_ids, p
        if p["Kind"] == "egg":
            assert p["Payload"]["Egg"] in EGGS, p
        if p["Kind"] == "season_premium":
            assert p["Payload"] == S.SEASON["Id"], p
        if p["Kind"] == "starter_pack":
            assert p["Payload"]["Pet"] in PETS and p["Payload"]["PaintFinish"] in {x[0] for x in S.PAINT_FINISHES}, p
    write_cfg("Monetization", {
        "Enabled": False,
        "Passes": passes,
        "Products": products,
        "ProductLimits": S.PRODUCT_LIMITS,
        "FeaturedItem": S.FEATURED_ITEM,
        "Subscription": dict(S.SUBSCRIPTION, SubscriptionId=""),
        "RewardedAdsEnabled": False,
        "RobloxPlusPromptEnabled": False,
        "PrivateServerReferencePrice": 99,
    })
    for p in passes:
        check_copy("Monetization.Passes", p["Id"], p, ["Name", "Description"])
    for p in products:
        check_copy("Monetization.Products", p["Id"], p, ["Name", "Description"])
    check_copy("Monetization.Subscription", "subscription", WRITTEN["Monetization"]["Subscription"], ["Benefits"])
    write_cfg("Audio", {"Verified": False, "Tracks": {k: {"AssetId": v[0], "Title": v[1], "Source": v[2]} for k, v in S.AUDIO.items()}, "SearchNeeded": S.AUDIO_SEARCH_NEEDED})
    assert S.FEATURED_ITEM in {p["Id"] for p in passes + products}
    write_cfg("Balance", {k: v for k, v in S.BALANCE.items() if k != "SprintMaxLevel"})
    theme = dict(S.THEME)
    theme["TextPairs"] = []
    for pair in S.THEME["TextPairs"]:
        ratio = contrast_ratio(col[pair["Text"]], col[pair["On"]])
        need = S.THEME["ContrastMinSmall"] if pair["Small"] else S.THEME["ContrastMinLarge"]
        assert ratio >= need, ("text pair is below its contrast minimum", pair, round(ratio, 2))
        theme["TextPairs"].append(dict(pair))
    for fill, text in S.THEME["TextOn"].items():
        assert any(q["Text"] == text and q["On"] == fill for q in S.THEME["TextPairs"]), ("TextOn pair is not in TextPairs", fill, text)
    # Text over the 3D world: every text color allowed on Shade must still read on the most see-through strip over the brightest scene.
    strip_worst = blend(col["Shade"], col["Paper"], S.THEME["TextStripTransparency"])
    for pair in S.THEME["TextPairs"]:
        if pair["On"] == "Shade":
            assert contrast_ratio(col[pair["Text"]], strip_worst) >= S.THEME["ContrastMinSmall"], ("text on a world strip is below the minimum", pair, strip_worst)
    # A rarity's name on a dark fill: only Ink and Shade count as dark fills for it.
    for name, row in WRITTEN["Rarities"]["ById"].items():
        for fill in ("Ink", "Shade"):
            assert contrast_ratio(row["NameOnDark"], col[fill]) >= S.THEME["ContrastMinSmall"], ("rarity name on dark is below the minimum", name, fill)
    for name, value in col.items():
        assert value.upper() not in ("#000000", "#FFFFFF"), name
    write_cfg("Theme", theme)
    for entry in S.NEWS:
        assert len(entry["Lines"]) <= 5
        for text in [entry["Title"]] + entry["Lines"]:
            assert not re.search(r"\d", text) and "!" not in text and "\u2014" not in text, text
    write_cfg("News", {"Entries": S.NEWS})
    world_problems = check_world.problems()
    assert not world_problems, world_problems
    write_cfg("World", dict(W.WORLD, PlotLayout=W.PLOT_LAYOUT, Plots=W.plots(), Zones=W.ZONES, Land=W.LAND, Roads=W.ROADS, Habitats=W.HABITATS, Gates=W.GATES, Landmarks=W.LANDMARKS,
                            Proxies=W.PROXIES, Stations=W.STATIONS, SewerGrates=W.SEWER_GRATES, ServicePoints=W.SERVICE_POINTS, HeightChecks=check_world.height_checks()))
    for key in S.LIVE_KEYS:
        node = WRITTEN
        for part in key["From"].split("."):
            node = node[part]
        if "Field" in key:
            assert all(key["Field"] in row for row in node), key
    game = dict(C.GAME, LiveKeys=S.LIVE_KEYS)
    write_cfg("Game", game)
    ids = {l["Id"] for l in W.LANDMARKS} | {e["Id"] for e in W.LAND}
    for pr in W.PROXIES:
        assert pr["For"] in ids, pr
    findings = copy_audit()
    assert not findings, findings


def copy_audit():
    """Reference implementation of the copy audit over Config: every string value outside the NotPlayerFacing paths."""
    rules = C.GAME["CopyRules"]
    skip = [p.split(".") for p in rules["NotPlayerFacing"]]

    def skipped(path):
        for pat in skip:
            if len(pat) <= len(path) and all(a == "*" or a == str(b) for a, b in zip(pat, path)):
                return True
        return False

    found = []

    def walk(node, path):
        if skipped(path):
            return
        if isinstance(node, dict):
            for k, v in node.items():
                walk(v, path + [k])
        elif isinstance(node, (list, tuple)):
            for i, v in enumerate(node, start=1):
                walk(v, path + [i])
        elif isinstance(node, str):
            low = node.lower()
            for ch in rules["BannedCharacters"]:
                if ch in node:
                    found.append((".".join(map(str, path)), "character", ch, node))
            for w in rules["BannedWords"]:
                if re.search(r"(?<![a-z])" + re.escape(w) + r"(?![a-z])", low):
                    found.append((".".join(map(str, path)), "word", w, node))
            for ph in rules["BannedPhrases"]:
                if ph in low:
                    found.append((".".join(map(str, path)), "phrase", ph, node))

    for name, table in WRITTEN.items():
        walk(table, [name])
    return found
    seen = {}
    for kind, names in [("pet", [p["Name"] for p in PETS.values()]), ("vehicle", [v["Name"] for v in veh.values()]), ("home", [h[1] for h in S.HOMES]),
                        ("guardian", [d["Guardian"] for d in DIST]), ("egg", sorted({e["Name"] for e in EGGS.values()})), ("role", [r[1] for r in S.ROLES])]:
        for n in names:
            assert n not in seen or seen[n] == kind and kind == "egg", ("the same name is used twice", n, kind, seen.get(n))
            seen[n] = kind
    lm_ids = {l["Id"] for l in W.LANDMARKS}
    for sp in W.SERVICE_POINTS:
        assert sp["Landmark"] in lm_ids, sp
    for h in W.HABITATS:
        assert h["District"] in DIST_BY_ID
    for g in W.GATES:
        assert DIST_BY_ID[g["District"]]["MinCarSpeed"] > 0


# ---------- validation with a Lua runtime ----------
def validate_lua():
    from lupa import LuaRuntime
    n = 0
    for fn in sorted(os.listdir(CFG)):
        if not fn.endswith(".luau"):
            continue
        src = open(os.path.join(CFG, fn), encoding="utf-8").read()
        lua_rt = LuaRuntime(unpack_returned_tuples=True)
        t = lua_rt.execute(src)
        assert t is not None, fn
        n += 1
    rt = LuaRuntime(unpack_returned_tuples=True)
    eggs = rt.execute(open(os.path.join(CFG, "Eggs.luau"), encoding="utf-8").read())
    for eid in list(eggs.ById.keys()):
        tot = sum(o.Percent for o in eggs.ById[eid].Odds.values())
        assert abs(tot - 100) < 1e-6, (eid, tot)
    return n


# ---------- reference vectors for the Builder's unit tests ----------
SUFFIX = ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]


def fmt_number(n):
    n = max(float(n), 0.0)
    if n < 1000:
        return str(int(math.floor(n)))
    exp = min(int(math.floor(math.log10(n) / 3)), len(SUFFIX) - 1)
    val = n / (1000 ** exp)
    if val >= 1000:
        exp = min(exp + 1, len(SUFFIX) - 1)
        val = n / (1000 ** exp)
    if val >= 100:
        txt = str(int(math.floor(val + 1e-9)))
    elif val >= 10:
        txt = ("%.1f" % (math.floor(val * 10 + 1e-9) / 10)).rstrip("0").rstrip(".")
    else:
        txt = ("%.2f" % (math.floor(val * 100 + 1e-9) / 100)).rstrip("0").rstrip(".")
    return txt + SUFFIX[exp]


def fmt_rate(n):
    """Per second values. Below 1000 they keep up to three significant digits, cut not rounded. From 1000 up they follow fmt_number."""
    n = max(float(n), 0.0)
    if n >= 1000:
        return fmt_number(n)
    if n >= 100:
        return str(int(math.floor(n + 1e-9)))
    if n >= 10:
        return ("%.1f" % (math.floor(n * 10 + 1e-9) / 10)).rstrip("0").rstrip(".")
    return ("%.2f" % (math.floor(n * 100 + 1e-9) / 100)).rstrip("0").rstrip(".")


def offline_earnings(income, elapsed, home_tier, member=False):
    h = S.HOMES[home_tier - 1]
    cap = h[7] * 3600 * (S.SUBSCRIPTION["OfflineHoursMultiplier"] if member else 1)
    rate = S.BALANCE["MemberOfflineIncomeRate"] if member else S.BALANCE["OfflineIncomeRate"]
    return income * rate * min(elapsed, cap)


def job_pay(job, reach, speed_bonus=0.0, streak_bonus=0.0, role_bonus=0.0, mult=1.0):
    return S.BALANCE["JobPayBaseIncomeSeconds"] * DIST[reach - 1]["BaseIncome"] * S.JOBS[job]["PayFactor"] * (1 + speed_bonus + streak_bonus + role_bonus) * mult


PRODUCT_PAYLOAD = {p[0]: p[4] for p in S.PRODUCTS}


def blend(over, under, transparency):
    """The color seen when a fill of color `over` with this transparency lies on `under`. Each channel is rounded half up."""
    o = [int(over[i:i + 2], 16) for i in (1, 3, 5)]
    u = [int(under[i:i + 2], 16) for i in (1, 3, 5)]
    return "#%02X%02X%02X" % tuple(int(math.floor(o[i] * (1 - transparency) + u[i] * transparency + 0.5)) for i in range(3))


def season_state(xp, bought_tiers):
    """Bay Pass position. Tiers bought with the tier skip never pay tokens or Luck Potions: those wait for the XP (09-MONETIZATION.md section 5)."""
    tiers, per = S.SEASON["Tiers"], S.SEASON["XpPerTier"]
    earned = min(tiers, int(xp // per))
    tier = min(tiers, earned + bought_tiers)
    earned_only = [t for t, free, premium in S.SEASON_REWARDS if free[0] in S.SEASON["EarnedOnlyKinds"] and t <= earned]
    return earned, tier, earned_only


def luck_parts(charm_percent=0, index_percent=0, rank=0, lucky_hatcher=False, potion=False, personal_boost=False, server_boost=False, global_bonus=None, restricted=False):
    """Returns (free luck, bought luck). Bought luck is zero for a restricted player."""
    free = index_percent / 100 + (S.BALANCE["GlobalLuckBonus"] if global_bonus is None else global_bonus)
    bought = (S.BALANCE["RankLuckBonusPerRank"] * rank + charm_percent / 100 + (S.BALANCE["LuckyHatcherLuckBonus"] if lucky_hatcher else 0) + (S.POTION_LUCK["LuckBonus"] if potion else 0)
              + (PRODUCT_PAYLOAD["luck_boost"]["LuckBonus"] if personal_boost else 0) + (PRODUCT_PAYLOAD["lucky_hour"]["LuckBonus"] if server_boost else 0))
    return free, (0.0 if restricted else bought)


def total_luck(**args):
    free, bought = luck_parts(**args)
    return 1 + free + bought


def cash_minutes_value(minutes, income, reach):
    floor_income = S.BALANCE["CashMinutesFloorIncomeMult"] * DIST[reach - 1]["BaseIncome"]
    return minutes * 60 * max(income, floor_income)


def emit_vectors():
    v = {"note": "Reference results computed by kit/tools/generate_config.py. Unit tests must reproduce every value within 1e-6 relative error (strings exactly). "
                 "What each group's fields mean is listed in kit/07-ECONOMY.md section 10."}
    v["luckAdjustedOdds"] = []
    for egg in ["green_egg", "green_egg_night", "green_egg_golden", "harbor_egg_meteor", "cloud_egg", "royal_egg"]:
        for luck in [1.0, 1.25, 2.0, 3.5]:
            eff = luck * EGGS[egg]["LuckMultiplier"]
            v["luckAdjustedOdds"].append({"egg": egg, "luck": luck, "effectiveLuck": eff,
                                          "percents": [{"pet": o["Pet"], "percent": round(p, 9)} for o, p in zip(EGGS[egg]["Odds"], luck_adjusted(EGGS[egg]["Odds"], eff))]})
    v["finishChances"] = [{"luck": L, "percents": {k: round(x, 9) for k, x in variant_chances(C.FINISHES, L).items()}} for L in [1.0, 2.0, 10.0, 40.0]]
    v["sizeChances"] = [{"luck": L, "percents": {k: round(x, 9) for k, x in variant_chances(C.SIZES, L).items()}} for L in [1.0, 2.0, 10.0, 40.0]]
    cases = [
        ("green_duckling", 1, "Normal", "Regular", [], False),
        ("green_golden_goose", 1, "Gold", "Big", [], True),
        ("cloud_whalelet", 9, "Rainbow", "Huge", ["aurora", "stardust"], True),
        ("cloud_whalelet", 3, "Normal", "Regular", [], False),
        ("royal_king_lion", 5, "Normal", "Regular", ["sunkissed"], False),
        ("ember_phoenix", 8, "Diamond", "Regular", ["stormcharged"], True),
        ("harbor_octopus", 2, "Normal", "Big", [], False),
    ]
    v["petIncomePerSecond"] = [{"pet": c[0], "ownerReach": c[1], "finish": c[2], "size": c[3], "auras": c[4], "showcase": c[5], "income": pet_income(PETS[c[0]], c[1], c[2], c[3], c[4], c[5])} for c in cases]
    pm = [dict(rank=0), dict(rank=3), dict(rank=6, cash_pass=True), dict(rank=2, vip=True, friends=5, group=True, index_bonus=0.15), dict(rank=20, cash_pass=True, vip=True, friends=3, group=True, index_bonus=0.15, boosts=4),
          dict(rank=1, boosts=8), dict(rank=4, friends=2, global_cash=2)]
    v["playerMultiplier"] = [{"args": a, "mult": player_mult(**a)} for a in pm]
    v["sprint"] = {"xpToNext": {str(n): sprint_xp_to_next(n) for n in [0, 1, 10, 43]}, "totalXpToLevel": {str(n): sprint_total_xp(n) for n in [2, 7, 12, 44]},
                   "recommendedLevelByDistrict": {d["Id"]: sprint_required(d["GuardianSpeed"]) for d in DIST},
                   "walkSpeedAtLevel": {str(n): S.BALANCE["WalkSpeedBase"] + S.BALANCE["WalkSpeedPerSprintLevel"] * n for n in [0, 10, 44]}}
    v["raceParSeconds"] = []
    for r in W.RACES:
        for car in ["bean", "gull_gt", "bay_legend"]:
            top = [x for x in S.VEHICLES_CASH if x[0] == car][0][4]
            v["raceParSeconds"].append({"route": r["Id"], "car": car, "length": round(route_length(r)), **{m: round(route_length(r)) / (pace * top) for m, pace in S.RACE_MEDAL_PACE.items()}})
    v["offlineEarnings"] = [{"income": 100, "elapsedSeconds": 3600, "homeTier": 1, "member": False, "cash": offline_earnings(100, 3600, 1)},
                            {"income": 100, "elapsedSeconds": 86400, "homeTier": 1, "member": False, "cash": offline_earnings(100, 86400, 1)},
                            {"income": 5000, "elapsedSeconds": 86400, "homeTier": 7, "member": True, "cash": offline_earnings(5000, 86400, 7, True)}]
    v["cashMinutesValue"] = [{"minutes": 5, "income": 0, "reach": 1, "cash": cash_minutes_value(5, 0, 1)}, {"minutes": 60, "income": 2500, "reach": 4, "cash": cash_minutes_value(60, 2500, 4)},
                             {"minutes": 20, "income": 10, "reach": 3, "cash": cash_minutes_value(20, 10, 3)}]
    v["jobPay"] = [{"job": "delivery", "reach": 1, "speedBonus": 0, "streakBonus": 0, "roleBonus": 0, "playerMult": 1, "cash": job_pay("delivery", 1)},
                   {"job": "taxi", "reach": 4, "speedBonus": 0.5, "streakBonus": 0.25, "roleBonus": 0.25, "playerMult": 2.5, "cash": job_pay("taxi", 4, 0.5, 0.25, 0.25, 2.5)},
                   {"job": "rescue", "reach": 9, "speedBonus": 0, "streakBonus": 0, "roleBonus": 0.25, "playerMult": 22, "cash": job_pay("rescue", 9, 0, 0, 0.25, 22)},
                   {"job": "patrol", "reach": 3, "speedBonus": 0, "streakBonus": 0, "roleBonus": 0, "playerMult": 1.5, "cash": job_pay("patrol", 3, 0, 0, 0, 1.5)}]
    lk = [dict(), dict(charm_percent=50, index_percent=5, rank=20, lucky_hatcher=True, potion=True, personal_boost=True, server_boost=True), dict(charm_percent=15, rank=3), dict(potion=True, server_boost=True),
          dict(charm_percent=50, index_percent=5, rank=20, lucky_hatcher=True, potion=True, personal_boost=True, server_boost=True, restricted=True),
          dict(charm_percent=10, rank=2, global_bonus=0.5), dict(index_percent=5, rank=1, global_bonus=0.25, restricted=True),
          dict(rank=4), dict(rank=4, restricted=True), dict(index_percent=5)]
    v["totalLuck"] = [{"args": a, "luck": total_luck(**a), "boughtLuck": luck_parts(**a)[1]} for a in lk]
    v["formatNumber"] = [{"n": n, "text": fmt_number(n)} for n in [0, 7, 999, 999.99, 1000, 1234, 12345, 123456, 999999, 1000000, 1500000000, 2.5e12, 4e15, 1.6e22, 9.99e35, 123456789, 1.5e36, 2.5e40, -5]]
    v["formatRate"] = [{"n": n, "text": fmt_rate(n)} for n in [0, 1, 1.5, 2.25, 7.129, 12.345, 99.99, 123.9, 999.99, 1000, 1234.5, 18400, -0.5]]
    col = S.THEME["Color"]
    v["contrastRatio"] = [{"text": col[p["Text"]], "on": col[p["On"]], "ratio": contrast_ratio(col[p["Text"]], col[p["On"]])} for p in S.THEME["TextPairs"]]
    v["contrastRatio"] += [{"text": a, "on": b, "ratio": contrast_ratio(a, b)} for a, b in [("#FFFFFF", "#000000"), ("#777777", "#FFFFFF"), ("#1D2233", "#1D2233")]]
    for name in RAR_ORDER:
        row = WRITTEN["Rarities"]["ById"][name]
        v["contrastRatio"] += [{"text": row["NameOnDark"], "on": col[fill], "ratio": contrast_ratio(row["NameOnDark"], col[fill])} for fill in ("Ink", "Shade")]
    strip_t = S.THEME["TextStripTransparency"]
    strip_worst = blend(col["Shade"], col["Paper"], strip_t)
    v["contrastRatio"] += [{"text": col[p["Text"]], "on": strip_worst, "ratio": contrast_ratio(col[p["Text"]], strip_worst)} for p in S.THEME["TextPairs"] if p["On"] == "Shade"]
    v["blend"] = [{"over": a, "under": b, "transparency": t, "color": blend(a, b, t)} for a, b, t in
                  [(col["Shade"], col["Paper"], strip_t), (col["Scrim"], col["Paper"], S.THEME["ScrimTransparency"]), ("#000000", "#FFFFFF", 0.5), ("#1FB5AC", "#FFD23F", 0.25)]]
    v["seasonTier"] = []
    for xp, bought in [(0, 0), (950, 0), (950, 10), (3300, 10), (6000, 20), (9000, 10), (12000, 0)]:
        earned, tier, earned_only = season_state(xp, bought)
        v["seasonTier"].append({"xp": xp, "boughtTiers": bought, "earnedTier": earned, "tier": tier, "earnedOnlyTiers": earned_only})
    v["copyFill"] = COPY_CASES
    v["fillNumber"] = [{"value": x, "text": fill_number(x)} for x in [3, 25.0, 2.5, 0.3 * 100, 1 / 0.5, 14400 / 3600, 0.4, 33.333, 1250]]
    if WRITE:
        os.makedirs(os.path.join(KIT, "data"), exist_ok=True)
        with open(os.path.join(KIT, "data", "test-vectors.json"), "w", encoding="utf-8", newline="\n") as f:
            json.dump(v, f, indent=1)
        tests = os.path.join(REPO, "src", "replicated", "Shared", "Tests")
        os.makedirs(tests, exist_ok=True)
        with open(os.path.join(tests, "Vectors.luau"), "w", encoding="utf-8", newline="\n") as f:
            f.write("--!nonstrict\n-- Reference results for the unit tests. The same values as kit/data/test-vectors.json, written by the same script.\n"
                    "-- Never edit by hand. kit/07-ECONOMY.md section 10 says what each field means.\nreturn " + lua_exact(v) + "\n")
    return v


def lua_exact(v, ind=0):
    """Like lua(), but numbers keep every digit so tests can compare within 1e-6."""
    pad = "\t" * ind
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, int):
        return str(v)
    if isinstance(v, float):
        return str(int(v)) if v == int(v) and abs(v) < 1e15 else repr(v)
    if isinstance(v, str):
        return lua_str(v)
    if isinstance(v, (list, tuple)):
        if not v:
            return "{}"
        return "{\n" + "".join(pad + "\t" + lua_exact(x, ind + 1) + ",\n" for x in v) + pad + "}"
    if isinstance(v, dict):
        if not v:
            return "{}"
        out = []
        for k, x in v.items():
            key = k if (isinstance(k, str) and IDENT.match(k) and k not in LUA_KEYWORDS) else "[" + lua_str(str(k)) + "]"
            out.append(f"{pad}\t{key} = {lua_exact(x, ind + 1)},\n")
        return "{\n" + "".join(out) + pad + "}"
    raise TypeError(type(v))


# ---------- generated content tables (kit/06-CONTENT-TABLES.md) ----------
def md_table(headers, rows):
    out = ["| " + " | ".join(headers) + " |", "|" + "|".join("---" for _ in headers) + "|"]
    for r in rows:
        out.append("| " + " | ".join(str(x) for x in r) + " |")
    return "\n".join(out)


def money(n):
    return "$" + fmt_number(n) if n else "free"


def emit_tables():
    L = []
    A = L.append
    A("# 06 · Content tables")
    A("")
    A("Generated by `kit/tools/generate_config.py` from the same data that wrote `src/replicated/Shared/Config`. Read it to understand the content. Never copy a number out of this file into code: read the Config module instead. If this file and a Config module ever disagree, the Config module wins and this file is stale.")
    A("")
    A("## Counts")
    A("")
    cash_n, role_n, prem_n = len(S.VEHICLES_CASH), len(S.VEHICLES_ROLE), len(S.VEHICLES_PREMIUM)
    A(md_table(["Thing", "Count", "Config module"], [
        ["Districts with a habitat", len(DIST), "Districts"],
        ["Rarities", len(C.RARITIES), "Rarities"],
        ["Pets in total", TOTAL_PET_COUNT, "Pets.TotalCount"],
        ["District pets (the Index goal)", DISTRICT_PET_COUNT, "Pets.DistrictPetCount"],
        ["Special pets", TOTAL_PET_COUNT - DISTRICT_PET_COUNT, "Pets (District is nil)"],
        ["Eggs", len(EGGS), "Eggs"],
        ["Vehicles in total", cash_n + role_n + prem_n, "Vehicles.TotalCount"],
        ["Vehicles bought with cash", cash_n, "Vehicles.CashOrder"],
        ["Role vehicles", role_n, "Vehicles.RoleOrder"],
        ["Premium vehicles", prem_n, "Vehicles.PremiumOrder"],
        ["Home tiers", len(S.HOMES), "Homes.Tiers"],
        ["Home plots and max players", C.GAME["MaxPlayers"], "Game.MaxPlayers, World.PlotCount"],
        ["Roles", len(S.ROLES), "Roles"],
        ["Race routes", len(W.RACES), "Races.Routes"],
        ["Ranks", len(S.RANK_COSTS), "Rank.MaxRank"],
        ["Sprint levels", S.BALANCE["SprintMaxLevel"], "Sprint.MaxLevel"],
        ["Treadmill tiers", len(S.TREADMILLS), "Sprint.Treadmills"],
        ["Daily quest pool", len(S.QUEST_POOL_DAILY), "Quests.Daily"],
        ["Weekly quest pool", len(S.QUEST_POOL_WEEKLY), "Quests.Weekly"],
        ["Season tiers", S.SEASON["Tiers"], "Season.Tiers"],
        ["Passes", len(S.PASSES), "Monetization.Passes"],
        ["Developer products", len(S.PRODUCTS), "Monetization.Products"],
        ["Landmarks", len(W.LANDMARKS), "World.Landmarks"],
        ["Badges", len(S.BADGES), "Badges"],
        ["Titles (Rank titles included)", len(WRITTEN["Titles"]["List"]), "Titles"],
        ["Lifetime stats", len(S.STATS), "Stats"],
        ["Land shapes", len(W.LAND), "World.Land"],
        ["Roads", len(W.ROADS), "World.Roads"],
        ["Ground height checks", len(WRITTEN["World"]["HeightChecks"]), "World.HeightChecks"],
        ["Allowed text and fill pairs", len(S.THEME["TextPairs"]), "Theme.TextPairs"],
    ]))
    A("")
    A("## Districts")
    A("")
    A(md_table(["#", "District", "Habitat", "Egg", "Guardian", "Guardians", "Guardian speed", "Sprint level to keep up", "Base income per second", "Hatch time", "Needs a car at", "Needs Rank"],
               [[d["Order"], d["Name"], d["Habitat"], d["EggName"], d["Guardian"], d["GuardianCount"], d["GuardianSpeed"], sprint_required(d["GuardianSpeed"]), fmt_number(d["BaseIncome"]),
                 f"{d['HatchSeconds']} s", d["MinCarSpeed"] or "none", d["MinRank"] or "none"] for d in DIST]))
    A("")
    A("## Rarities and base odds")
    A("")
    A(md_table(["Rarity", "Income multiplier", "Day egg percent", "Night egg percent", "Color"], [[r[0], r[1], C.DAY_ODDS[r[0]], C.NIGHT_ODDS[r[0]], r[2]] for r in C.RARITIES]))
    A("")
    A("Day eggs split Common, Uncommon and Rare between two pets each. Night eggs keep the two day Commons and add four night pets. Golden eggs hold only Epic and better. Meteor eggs use the night table at three times luck. Exact per pet numbers are in `Config/Eggs`.")
    A("")
    A("## Pets by district")
    for d in DIST:
        A("")
        A(f"### {d['Order']}. {d['Name']} · {d['EggName']}")
        A("")
        rows = []
        for pid in PETS_BY_DISTRICT[d["Id"]]:
            p = PETS[pid]
            rows.append([p["Name"], p["Rarity"], p["Time"], p["Rig"], ", ".join([x for x in [p["Ears"] + " ears" if p["Ears"] != "none" else "", p["Tail"] + " tail" if p["Tail"] != "none" else ""] + p["Extras"] if x]) or "plain",
                         p["Vfx"], fmt_number(pet_income(p, d["Order"]))])
        A(md_table(["Pet", "Rarity", "Time", "Rig", "Features", "Effect", "Income per second"], rows))
    A("")
    A("## Special pets")
    A("")
    A("These scale: they earn as a pet of the owner's furthest reached district.")
    A("")
    A(md_table(["Pet", "Rarity", "Source", "Bonded", "From a paid product", "Rig"], [[p["Name"], p["Rarity"], p["Source"], "yes" if p["Bonded"] else "no", "yes" if p["PaidSource"] else "no", p["Rig"]] for p in C.SPECIAL_PETS]))
    A("")
    A("## Finishes, sizes and auras")
    A("")
    A(md_table(["Finish", "Income multiplier", "Chance on hatch (percent, before luck)"], [[f[0], f[1], f[2] if f[2] is not None else "the rest"] for f in C.FINISHES]))
    A("")
    A(md_table(["Size", "Income multiplier", "Chance on hatch (percent, before luck)", "Model scale"], [[s[0], s[1], s[2] if s[2] is not None else "the rest", s[3]] for s in C.SIZES]))
    A("")
    during = {x["Aura"]: x["Name"] for x in WRITTEN["Events"]["Weather"] + WRITTEN["Events"]["CityEvents"] if x["Aura"]}
    A(md_table(["Aura", "Income bonus", "Granted during"], [[a[1], f"+{int(a[2]*100)} percent", during[a[0]]] for a in C.AURAS]))
    A("")
    A("## Homes")
    A("")
    A(md_table(["Tier", "Home", "Price", "Interior slots", "Showcase stands", "Incubators", "Cars on show", "Welcome Back hours", "Rank needed", "Style"],
               [[h[0], h[1], money(h[2]), h[3], h[4], h[5], h[6], h[7], h[8] or "none", h[9]] for h in S.HOMES]))
    A("")
    A("## Vehicles bought with cash")
    A("")
    A(md_table(["Car", "Class", "Body", "Top speed", "0 to top (s)", "Handling", "Nitro (s)", "Trunk", "Seats", "Price"],
               [[v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9], money(v[10])] for v in S.VEHICLES_CASH]))
    A("")
    A("## Role and premium vehicles")
    A("")
    A(md_table(["Car", "From", "Body", "Top speed", "0 to top (s)", "Handling", "Nitro (s)", "Trunk", "Seats"],
               [[v[1], "role: " + v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9]] for v in S.VEHICLES_ROLE] + [[v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9]] for v in S.VEHICLES_PREMIUM]))
    A("")
    A("## Treadmills and Sprint")
    A("")
    A(md_table(["Tier", "Treadmill", "XP per second", "Price"], [[t[0], t[1], t[2], money(t[3])] for t in S.TREADMILLS]))
    A("")
    A(f"XP to the next level is `{S.SPRINT_XP_BASE} + {S.SPRINT_XP_PER_LEVEL} x level`. Walk speed is `{S.BALANCE['WalkSpeedBase']} + {S.BALANCE['WalkSpeedPerSprintLevel']} x level` studs per second. Level {S.BALANCE['SprintMaxLevel']} is the cap ({S.BALANCE['WalkSpeedBase'] + S.BALANCE['WalkSpeedPerSprintLevel'] * S.BALANCE['SprintMaxLevel']} studs per second). Total XP to the cap: {fmt_number(sprint_total_xp(S.BALANCE['SprintMaxLevel']))}.")
    A("")
    A("## Upgrades")
    A("")
    A(md_table(["Upgrade", "What it changes", "Values by level", "Prices by level"], [[u[1], u[2], ", ".join(str(x) for x in u[3]), ", ".join(money(x) for x in u[4])] for u in S.UPGRADES]))
    A("")
    A("## Roles")
    A("")
    A(md_table(["Role", "Perk", "Vehicle", "Mastery pet", "Mastery goal"],
               [[r[1], copy_text(WRITTEN["Roles"]["ById"][r[0]], "PerkText"), r[6] or "none", PETS[r[7]]["Name"] if r[7] else "none", f"{r[9]} {r[8]}" if r[8] else "none"] for r in S.ROLES]))
    A("")
    A("## Race routes")
    A("")
    rows = []
    for r in W.RACES:
        ln = round(route_length(r))
        rows.append([r["Name"], r["Zone"], r["Laps"], ln] + [f"{ln / (S.RACE_MEDAL_PACE[m] * 100):.1f} s" for m in ["Bronze", "Silver", "Gold"]])
    A(md_table(["Route", "Zone", "Laps", "Length (studs)", "Bronze at 100 top speed", "Silver at 100", "Gold at 100"], rows))
    A("")
    A("A medal time is `length / (pace x the car's top speed)`. Pace values are in `Config/Races.MedalPace`.")
    A("")
    A("## Rank")
    A("")
    A(md_table(["Rank", "Title", "Cost", "Cash multiplier", "Favorite pets kept"],
               [[i + 1, S.RANK_TITLE_NAMES[i + 1], money(c), f"x{1 + S.BALANCE['RankCashBonusPerRank'] * (i + 1):g}", min(S.RANK["FavoriteSlotsMax"], S.RANK["FavoriteSlotsBase"] + S.RANK["FavoriteSlotsPerRank"] * (i + 1))] for i, c in enumerate(S.RANK_COSTS)]))
    A("")
    A("## Quests")
    A("")
    A(md_table(["Pool", "Quest", "Metric", "Targets (easy, medium, hard)", "Gems", "Season XP"],
               [["daily", q[1], q[2], ", ".join(map(str, q[3])), q[4], q[5]] for q in S.QUEST_POOL_DAILY] + [["weekly", q[1], q[2], ", ".join(map(str, q[3])), q[4], q[5]] for q in S.QUEST_POOL_WEEKLY]))
    A("")
    A("## Season rewards")
    A("")
    A(md_table(["Tier", "Free", "Premium"], [[t, f"{f[0]}: {f[1]}", f"{p[0]}: {p[1]}"] for t, f, p in S.SEASON_REWARDS]))
    A("")
    A("## Daily, playtime and Index rewards")
    A("")
    A(md_table(["Day", "Reward"], [[d, ": ".join(map(str, r))] for d, r in S.DAILY_REWARDS]))
    A("")
    A(md_table(["Minutes in session", "Gift"], [[m, ": ".join(map(str, r))] for m, r in S.PLAYTIME_GIFTS]))
    A("")
    A(md_table(["Pets discovered", "Reward"], [[c, ": ".join(map(str, r))] for c, r in S.INDEX_MILESTONES]))
    A("")
    A("## Weather and city events")
    A("")
    A(md_table(["Weather", "Minutes", "Weight", "Night only", "Aura", "Effect"], [[w["Name"], w["Minutes"], w["Weight"], "yes" if w["NightOnly"] else "no", w["Aura"] or "none", copy_text(w, "Effect")] for w in WRITTEN["Events"]["Weather"]]))
    A("")
    A(md_table(["City event", "Minutes", "Weight", "Aura", "Summary"], [[e["Name"], e["Minutes"], e["Weight"], e["Aura"] or "none", copy_text(e, "Summary")] for e in WRITTEN["Events"]["CityEvents"]]))
    A("")
    A("## Passes")
    A("")
    A("Names and descriptions are shown here with their placeholders filled in from Config.")
    A("")
    A(md_table(["Pass", "Reference price (Robux)", "What it gives", "Changes odds"], [[p["Name"], p["ReferencePrice"], copy_text(p, "Description"), "yes" if p["IsPaidRandomModifier"] else "no"] for p in WRITTEN["Monetization"]["Passes"]]))
    A("")
    A("## Developer products")
    A("")
    A(md_table(["Product", "Reference price (Robux)", "Kind", "What it says", "Paid random item", "Giftable"],
               [[copy_text(p, "Name"), p["ReferencePrice"] or "ad reward", p["Kind"], copy_text(p, "Description"), "yes" if p["IsPaidRandom"] else "no", "yes" if p["Giftable"] else "no"] for p in WRITTEN["Monetization"]["Products"]]))
    A("")
    A("## Membership")
    A("")
    A(f"{S.SUBSCRIPTION['Name']}: {S.SUBSCRIPTION['ReferencePrice']} a month in local currency (Robux alternative {S.SUBSCRIPTION['RobuxAlternative']}).")
    A("")
    sub = WRITTEN["Monetization"]["Subscription"]
    for b in sub["Benefits"]:
        A("- " + fill_copy(b, sub["Fill"], sub))
    A("")
    A("## Titles")
    A("")
    A(md_table(["Title", "Id", "Unlocked by"], [[t["Name"], t["Id"], ", ".join(f"{k}: {v}" for k, v in t["Unlock"].items())] for t in WRITTEN["Titles"]["List"]]))
    A("")
    A("## Badges")
    A("")
    A(md_table(["Badge", "Description", "Awarded when"], [[b["Name"], copy_text(b, "Description"), ", ".join(f"{k}: {v}" for k, v in b["Trigger"].items())] for b in WRITTEN["Badges"]["List"]]))
    A("")
    A("## Lifetime stats")
    A("")
    A(md_table(["Stat id", "Counts when"], [[x[0], x[1]] for x in S.STATS]))
    A("")
    A(md_table(["Leaderboard", "Value", "One board per route"], [[b[1], b[2], "yes" if b[3] else "no"] for b in S.LEADERBOARDS]))
    A("")
    if WRITE:
        with open(os.path.join(KIT, "06-CONTENT-TABLES.md"), "w", encoding="utf-8", newline="\n") as f:
            f.write("\n".join(L) + "\n")
    return len(L)


if __name__ == "__main__":
    emit_all()
    print("mode:", "WRITE" if WRITE else "check only (pass --write to write files)")
    try:
        print("config modules:", len(WRITTEN), "| lua-validated:", validate_lua())
    except ImportError:
        print("config modules:", len(WRITTEN), "| lupa is not installed, so the Lua syntax check was skipped")
    print("pets:", TOTAL_PET_COUNT, "district pets:", DISTRICT_PET_COUNT, "eggs:", len(EGGS), "vehicles:", len(S.VEHICLES_CASH) + len(S.VEHICLES_ROLE) + len(S.VEHICLES_PREMIUM),
          "titles:", len(WRITTEN["Titles"]["List"]), "badges:", len(S.BADGES), "stats:", len(S.STATS))
    vec = emit_vectors()
    print("vectors:", {k: (len(x) if hasattr(x, "__len__") else 1) for k, x in vec.items() if k != "note"})
    print("content table lines:", emit_tables())
