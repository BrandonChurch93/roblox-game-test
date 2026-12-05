"""Pacing simulation for a free player with no passes. Used to tune prices; results go in kit/07-ECONOMY.md."""
import math
import os
import random
import statistics
import sys

sys.path.insert(0, os.path.dirname(__file__))
import data_core as C  # noqa: E402
import data_systems as S  # noqa: E402
import generate_config as E  # noqa: E402

DIST_ONE_WAY = [230, 820, 1150, 1050, 2400, 2500, 3000, 2700, 3700]
EXTRA_TRIP_SECONDS = [0, 0, 0, 25, 0, 0, 0, 20, 30]
PER_EGG_SECONDS = 9
TRIP_OVERHEAD = 12
AVG_SPEED_FACTOR = 0.72

HOMES = [dict(zip(["Tier", "Name", "Price", "Interior", "Showcase", "Incubators", "Garage", "Offline", "MinRank", "Style"], h)) for h in S.HOMES]
CARS = sorted([dict(zip(["Id", "Name", "Class", "Body", "Top", "Accel", "Handling", "Nitro", "Trunk", "Seats", "Price"], v)) for v in S.VEHICLES_CASH], key=lambda c: c["Price"])
TREAD = [dict(zip(["Tier", "Name", "Rate", "Price"], t)) for t in S.TREADMILLS]
UPG = {u[0]: {"Values": u[3], "Prices": u[4]} for u in S.UPGRADES}
REQ = [E.sprint_required(d["GuardianSpeed"]) for d in E.DIST]


def roll_pet(rng, did, night):
    egg = E.EGGS[did + ("_egg_night" if night else "_egg")]
    r = rng.random() * 100
    acc = 0
    for o in egg["Odds"]:
        acc += o["Percent"]
        if r <= acc:
            return E.PETS[o["Pet"]]
    return E.PETS[egg["Odds"][0]["Pet"]]


def run(seed, hours=40, verbose=False):
    rng = random.Random(seed)
    t, dt = 0.0, 2.0
    cash, rank, home, level, xp, tread = 0.0, 0, 1, 0, 0.0, 1
    cars = [CARS[0]]
    upg = {k: 0 for k in UPG}
    pets = []  # income values at reach (recomputed)
    pet_objs = []
    queue = []  # eggs waiting: district ids
    incub = []  # (finish_time, did, night)
    reach = 1
    marks = {}
    gather_acc = 0.0
    lifetime = 0.0

    def best_car():
        return max(cars, key=lambda c: c["Top"])

    def hauler():
        return max(cars, key=lambda c: (c["Trunk"], c["Top"]))

    def unlocked(i):
        d = E.DIST[i]
        return best_car()["Top"] >= d["MinCarSpeed"] and rank >= d["MinRank"]

    def farm_district():
        best = 0
        for i in range(9):
            if unlocked(i) and level >= REQ[i]:
                best = i
        return best

    def income():
        h = HOMES[home - 1]
        vals = sorted((E.pet_income(p, reach) for p in pet_objs), reverse=True)
        vals = vals[: h["Interior"] + h["Showcase"]]
        tot = sum(v * (S.BALANCE["ShowcaseBonus"] if i < h["Showcase"] else 1) for i, v in enumerate(vals))
        return tot * E.player_mult(rank=rank)

    while t < hours * 3600:
        t += dt
        inc = income()
        early = t < 1800
        g_frac, j_frac = (0.5, 0.3) if early else (0.55, 0.12)
        fd = farm_district()
        need_train = level < min(S.BALANCE["SprintMaxLevel"], max(REQ[min(fd + 1, 8)], REQ[fd]))
        t_frac = 0.25 if need_train else 0.0
        g_frac -= t_frac * 0.6
        job_pay = S.BALANCE["JobPayBaseIncomeSeconds"] * E.DIST[reach - 1]["BaseIncome"] * (1 + 0.5 * rank) / 45.0
        gain = (inc + job_pay * j_frac) * dt
        cash += gain
        lifetime += gain
        if need_train:
            xp += TREAD[tread - 1]["Rate"] * dt * t_frac
            while level < S.BALANCE["SprintMaxLevel"] and xp >= E.sprint_xp_to_next(level):
                xp -= E.sprint_xp_to_next(level)
                level += 1
        # gathering
        car = best_car()
        hc = hauler() if fd > 0 else car
        speed = (S.BALANCE["WalkSpeedBase"] + 0.5 * level) if fd == 0 else max(car["Top"], hc["Top"] * 0.9) * AVG_SPEED_FACTOR
        n = (1 + upg["backpack"]) + (0 if fd == 0 else hc["Trunk"])
        trip = 2 * DIST_ONE_WAY[fd] / speed + TRIP_OVERHEAD + EXTRA_TRIP_SECONDS[fd] + PER_EGG_SECONDS * n
        gather_acc += n / trip * dt * g_frac
        while gather_acc >= 1:
            gather_acc -= 1
            night = rng.random() < 8 / 24
            if len(queue) < S.BALANCE["EggInventoryMax"]:
                queue.append((fd, night))
            else:
                cash += S.BALANCE["EggSellSecondsOfIncome"] * E.DIST[fd]["BaseIncome"] * 2.02
        # incubation
        h = HOMES[home - 1]
        hatch_factor = 1 - (UPG["hatch_speed"]["Values"][upg["hatch_speed"] - 1] / 100 if upg["hatch_speed"] else 0)
        queue.sort(key=lambda e: -e[0])
        while len(incub) < h["Incubators"] and queue:
            di, night = queue.pop(0)
            incub.append((t + E.DIST[di]["HatchSeconds"] * hatch_factor, di, night))
        done = [x for x in incub if x[0] <= t]
        incub = [x for x in incub if x[0] > t]
        for _ft, di, night in done:
            p = roll_pet(rng, E.DIST[di]["Id"], night)
            pet_objs.append(p)
            if di + 1 > reach:
                reach = di + 1
                marks.setdefault("D%d" % reach, t)
        slots = h["Interior"] + h["Showcase"]
        if len(pet_objs) > slots:
            pet_objs.sort(key=lambda p: -E.pet_income(p, reach))
            for p in pet_objs[slots:]:
                cash += S.BALANCE["PetSellSecondsOfIncome"] * E.pet_income(p, reach)
            pet_objs = pet_objs[:slots]
        # purchases
        if tread < len(TREAD) and need_train and cash >= TREAD[tread]["Price"] * 1.5:
            cash -= TREAD[tread]["Price"]
            tread += 1
        nxt = fd + 1
        if nxt < 9:
            d = E.DIST[nxt]
            if best_car()["Top"] < d["MinCarSpeed"] and rank >= d["MinRank"]:
                opts = [c for c in CARS if c["Top"] >= d["MinCarSpeed"] and c not in cars]
                if opts and cash >= opts[0]["Price"]:
                    cash -= opts[0]["Price"]
                    cars.append(opts[0])
                    marks.setdefault("Car>=%d" % d["MinCarSpeed"], t)
        for c in CARS:
            if c not in cars and c["Class"] in ("D", "C") and cash >= c["Price"] * 4 and (c["Trunk"] > hauler()["Trunk"] or c["Top"] > best_car()["Top"]):
                cash -= c["Price"]
                cars.append(c)
        if home < 10 and len(pet_objs) >= slots:
            nh = HOMES[home]
            if rank >= nh["MinRank"] and cash >= nh["Price"]:
                cash -= nh["Price"]
                home += 1
                marks.setdefault("Home%d" % home, t)
        for k in ("backpack", "hatch_speed"):
            if upg[k] < len(UPG[k]["Prices"]) and cash >= UPG[k]["Prices"][upg[k]] * 4:
                cash -= UPG[k]["Prices"][upg[k]]
                upg[k] += 1
        if rank < len(S.RANK_COSTS):
            cost = S.RANK_COSTS[rank]
            needs_rank = any(E.DIST[i]["MinRank"] > rank and best_car()["Top"] >= E.DIST[i]["MinCarSpeed"] for i in range(9)) or (home < 10 and HOMES[home]["MinRank"] > rank)
            if cash >= cost and (needs_rank or cost <= inc * 60 * 45):
                cash = 0.0
                rank += 1
                marks.setdefault("Rank%d" % rank, t)
                keep = min(S.RANK["FavoriteSlotsMax"], S.RANK["FavoriteSlotsBase"] + S.RANK["FavoriteSlotsPerRank"] * rank)
                pet_objs.sort(key=lambda p: -E.pet_income(p, reach))
                pet_objs = pet_objs[:keep]
                queue, incub = [], []
        if verbose and int(t) % 600 == 0:
            print(f"t={t/60:6.0f}m cash={cash:14.3e} inc={inc:12.3e}/s home={home} lvl={level} tread={tread} fd=D{fd+1} reach=D{reach} rank={rank} cars={len(cars)} top={best_car()['Top']}")
    marks["final"] = dict(rank=rank, home=home, reach=reach, level=level, income=income(), cars=len(cars), top=best_car()["Top"])
    return marks


if __name__ == "__main__":
    runs = [run(s) for s in range(7)]
    keys = ["D2", "D3", "D4", "Home2", "Home3", "Home4", "Car>=90", "D5", "Home5", "Rank1", "Car>=115", "D6", "Home6", "Rank2", "Car>=140", "D7", "Home7", "Rank3",
            "Car>=170", "D8", "Home8", "Rank4", "Rank5", "Rank6", "Car>=200", "D9", "Home9", "Rank7", "Home10", "Rank8", "Rank9", "Rank10"]
    for k in keys:
        vals = [r[k] / 60 for r in runs if k in r]
        if vals:
            m = statistics.median(vals)
            print(f"{k:10s} median {m:8.1f} min ({m/60:5.2f} h)  [{min(vals):.0f}..{max(vals):.0f}]  n={len(vals)}")
        else:
            print(f"{k:10s} not reached in 40 h")
    print(runs[0]["final"])
