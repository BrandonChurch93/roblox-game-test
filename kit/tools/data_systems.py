"""Systems content for Hatch Bay: homes, vehicles, sprint, upgrades, social rules, roles, jobs, quests,
season, rewards, events, monetization, audio, balance."""

BALANCE = {
    "RankCashBonusPerRank": 0.5,
    "RankLuckBonusPerRank": 0.05,
    "ShowcaseBonus": 1.5,
    "VipCashBonus": 0.2,
    "CashPassMultiplier": 2,
    "FriendBonusEach": 0.1,
    "FriendBonusMaxFriends": 3,
    "GroupCashBonus": 0.1,
    "OfflineIncomeRate": 0.5,
    "MemberOfflineIncomeRate": 1.0,
    "EggSellSecondsOfIncome": 30,
    "PetSellSecondsOfIncome": 120,
    "JobPayBaseIncomeSeconds": 800,
    "StartingCash": 0,
    "StartingGems": 0,
    "PetStorageBase": 60,
    "FollowerSlotsBase": 3,
    "EggInventoryMax": 40,
    "WalkSpeedBase": 18,
    "WalkSpeedPerSprintLevel": 0.5,
    "SprintMaxLevel": 44,
    "SprintRecommendMargin": 2.5,
    "CarryEggSpeedFactor": 0.95,
    "CarryPetSpeedFactor": 0.85,
    "GuardianLeashStuds": 60,
    "GuardianBonkStunSeconds": 1.5,
    "GuardianBonkImmunitySeconds": 3,
    "GetawayXpSeconds": 20,
    "LuckAppliesFromRarityOrder": 3,
    "CashMinutesFloorIncomeMult": 16,
    "BoostMultiplierCap": 4,
    "TradeMinPlaytimeMinutes": 30,
    "TradeMaxPetsPerSide": 8,
    "TradeCountdownSeconds": 5,
    "NestRespawnSeconds": 10,
    "NestGrabHoldSeconds": 0.4,
    "NestGrabRangeStuds": 10,
    "ContestedEggHotSeconds": 15,
    "GuardianChaseSeconds": 12,
    "GuardianTouchStuds": 5,
    "GuardianLungeFromDistrictOrder": 5,
    "GuardianLungeSpeedFactor": 1.6,
    "GuardianLungeWindupSeconds": 0.4,
    "GuardianLungeSeconds": 0.6,
    "GuardianLungeEverySeconds": 4,
    "TrunkStashRangeStuds": 12,
    "GoHomeCooldownSeconds": 60,
    "ValetCooldownSeconds": 10,
    "VehicleAbandonSeconds": 300,
    "VehicleSpeedTolerance": 1.25,
    "IncomeTickSeconds": 1,
    "AutosaveSeconds": 120,
    "LeaderboardRefreshSeconds": 300,
    "TutorialExtraEggs": 3,
    "CarryCapacityBase": 1,
    "LuckyHatcherLuckBonus": 0.25,
    "DroppedEggReturnSeconds": 20,
    "DroppedEggBonkedLockSeconds": 2,
    "VehicleAutoFlipSeconds": 2,
    "VehicleBrakeSecondsMax": 2.5,
    "SkyLaunchSeconds": 6,
    "TutorialHomeStepSkipSeconds": 180,
    "TutorialSprintLevel": 2,
    "TradeLogMax": 50,
    "GuardianTickHz": 10,
    "PassExtraIncubators": 2,
    "PassExtraFollowers": 3,
    "FastHatchFactor": 0.5,
    "CrateOpenHoldSeconds": 1.5,
    "ReceiptHistoryMax": 200,
    "ReceiptSaveWaitSeconds": 15,
    "GoldenEggCrateChance": 0.1,
    "GlobalCashMultiplier": 1,
    "GlobalLuckBonus": 0,
    "FirstSession": {"EggInHandSeconds": 45, "FirstPetEarningSeconds": 90, "DrivingSeconds": 240, "SecondDistrictSeconds": 480},
}

# tier, name, price, interiorSlots, showcaseSlots, incubators, garageSlots, offlineHours, minRank, style
HOMES = [
    (1, "Starter Bungalow", 0, 6, 2, 2, 2, 2, 0, "single story, pitched roof, small porch, pastel siding"),
    (2, "Beach Cottage", 2000, 8, 2, 2, 2, 2, 0, "raised cottage, wraparound deck, striped awning"),
    (3, "Townhouse", 30000, 10, 3, 3, 3, 3, 0, "two story brick, bay window, roof terrace"),
    (4, "Family Home", 400000, 12, 3, 3, 3, 3, 0, "two story suburban, double garage, dormers"),
    (5, "Modern Loft", 5000000, 14, 4, 4, 4, 4, 0, "flat roof cubes, floor to ceiling glass, timber slats"),
    (6, "Hillside Villa", 120000000, 17, 4, 4, 5, 4, 0, "split level, terracotta roof, arches, plunge pool"),
    (7, "Glass Mansion", 1500000000, 20, 5, 5, 6, 6, 0, "three story glass and white concrete, infinity pool"),
    (8, "Mega Mansion", 15000000000, 24, 6, 5, 8, 6, 2, "grand entrance, two wings, fountain court"),
    (9, "Skyline Estate", 200000000000, 28, 7, 6, 10, 8, 4, "tower residence, helipad roof, light columns"),
    (10, "Bay Palace", 3000000000000, 32, 8, 6, 12, 8, 7, "palace scale modern compound, gold accents, grand stair"),
]

# id, name, gem price, pass that also unlocks it (or None)
HOME_DECOR_THEMES = [
    ("coastal", "Coastal", 0, None), ("cozy", "Cozy", 400, None), ("modern", "Modern", 600, None),
    ("tropical", "Tropical", 800, None), ("neon", "Neon", 1200, None), ("royal", "Royal", 1500, "designer_homes"),
]
HOME_PREMIUM_STYLES = [("designer_a", "Skyline White"), ("designer_b", "Midnight Timber"), ("designer_c", "Coral Deco")]

# id, name, class, body, topSpeed, accelSeconds, handling, nitroSeconds, trunk, seats, price
VEHICLES_CASH = [
    ("bean", "Bean", "D", "micro", 50, 4.0, 6, 0, 2, 2, 0),
    ("scoot", "Scoot", "D", "kart", 56, 3.2, 8, 0, 1, 1, 150),
    ("biscuit", "Biscuit", "D", "compact", 55, 3.8, 6, 0, 2, 4, 400),
    ("puddle_jumper", "Puddle Jumper", "D", "minitruck", 52, 4.4, 5, 0, 4, 2, 600),
    ("dune_bug", "Dune Bug", "D", "buggy", 60, 3.4, 7, 0, 2, 2, 900),
    ("mailbox", "Mailbox", "D", "van", 54, 4.8, 4, 0, 6, 2, 1500),
    ("tidepool", "Tidepool", "C", "hatch", 72, 3.6, 7, 1.0, 3, 4, 6000),
    ("coastline", "Coastline", "C", "sedan", 70, 3.8, 6, 1.0, 3, 4, 9000),
    ("longboard", "Longboard", "C", "wagon", 68, 4.0, 6, 1.0, 5, 4, 14000),
    ("sandpiper", "Sandpiper", "C", "pickup", 66, 4.2, 5, 1.0, 7, 2, 22000),
    ("boardwalker", "Boardwalker", "C", "suv", 76, 4.0, 5, 1.0, 5, 4, 35000),
    ("wahoo", "Wahoo", "C", "coupe", 86, 3.2, 8, 1.5, 2, 2, 60000),
    ("harbor_hauler", "Harbor Hauler", "B", "pickup", 90, 4.0, 5, 1.5, 8, 2, 2500000),
    ("ridgeback", "Ridgeback", "B", "suv", 94, 3.8, 6, 1.5, 6, 4, 3500000),
    ("gull_gt", "Gull GT", "B", "coupe", 98, 3.2, 7, 2.0, 2, 2, 5000000),
    ("breaker", "Breaker", "B", "muscle", 102, 3.0, 6, 2.0, 2, 2, 7000000),
    ("skiff", "Skiff", "B", "roadster", 106, 2.9, 8, 2.0, 1, 2, 9000000),
    ("cutter", "Cutter", "B", "sedan", 110, 3.0, 8, 2.0, 3, 4, 12000000),
    ("cargo_king", "Cargo King", "A", "van", 115, 3.6, 5, 2.0, 9, 2, 80000000),
    ("switchback_xr", "Switchback XR", "A", "suv", 118, 3.2, 7, 2.0, 5, 4, 110000000),
    ("undertow", "Undertow", "A", "muscle", 122, 2.8, 6, 2.5, 2, 2, 150000000),
    ("riptide", "Riptide", "A", "sport", 126, 2.6, 8, 2.5, 2, 2, 200000000),
    ("glowline", "Glowline", "A", "tuner", 132, 2.5, 9, 2.5, 2, 2, 280000000),
    ("glider", "Glider", "A", "sport", 138, 2.5, 8, 2.5, 2, 2, 400000000),
    ("rampart", "Rampart", "S", "suv", 140, 3.0, 6, 2.5, 6, 4, 1500000000),
    ("halo_gt", "Halo GT", "S", "super", 146, 2.4, 8, 3.0, 2, 2, 2000000000),
    ("thunderclap", "Thunderclap", "S", "muscle", 150, 2.3, 7, 3.0, 2, 2, 2800000000),
    ("nightjar", "Nightjar", "S", "super", 156, 2.2, 9, 3.0, 2, 2, 4000000000),
    ("vortex", "Vortex", "S", "super", 162, 2.1, 9, 3.0, 1, 2, 5500000000),
    ("arrowhead", "Arrowhead", "S", "track", 168, 2.0, 10, 3.0, 1, 1, 7500000000),
    ("apex_one", "Apex One", "X", "hyper", 172, 2.0, 9, 3.5, 1, 2, 20000000000),
    ("starfall", "Starfall", "X", "hyper", 186, 1.9, 9, 3.5, 1, 2, 35000000000),
    ("zenith", "Zenith", "X", "hyper", 198, 1.8, 9, 3.5, 1, 2, 70000000000),
    ("skybreaker", "Skybreaker", "X", "hyper", 205, 1.8, 9, 4.0, 2, 2, 200000000000),
    ("supernova", "Supernova", "X", "hyper", 222, 1.7, 10, 4.0, 1, 2, 800000000000),
    ("bay_legend", "Bay Legend", "X", "hyper", 240, 1.6, 10, 4.0, 2, 2, 5000000000000),
]

# id, name, role, body, topSpeed, accel, handling, nitro, trunk, seats
VEHICLES_ROLE = [
    ("patrol_cruiser", "Patrol Cruiser", "patrol", "sedan", 96, 3.2, 7, 2.0, 2, 4),
    ("rascal_rod", "Rascal Rod", "rascal", "hotrod", 92, 3.0, 6, 2.0, 1, 2),
    ("zipdrop_van", "ZipDrop Van", "courier", "van", 78, 4.0, 5, 1.0, 8, 2),
    ("baycab", "BayCab", "cabbie", "sedan", 82, 3.6, 6, 1.0, 2, 4),
    ("rescue_rover", "Rescue Rover", "rescuer", "suv", 80, 3.8, 6, 1.0, 4, 4),
    ("circuit_racer", "Circuit Racer", "racer", "track", 100, 2.8, 9, 3.0, 1, 1),
]

# id, name, source, body, topSpeed, accel, handling, nitro, trunk, seats
VEHICLES_PREMIUM = [
    ("goldline", "Goldline", "pass_vip", "sport", 125, 2.7, 8, 2.5, 3, 2),
    ("prism", "Prism", "pass_supercars", "super", 150, 2.3, 8, 3.0, 2, 2),
    ("umbra", "Umbra", "pass_supercars", "super", 160, 2.2, 9, 3.0, 1, 2),
    ("halcyon", "Halcyon", "pass_supercars", "hyper", 175, 2.0, 9, 3.5, 1, 2),
    ("keymaster", "Keymaster", "membership", "sport", 130, 2.6, 8, 2.5, 4, 4),
    ("festival_cruiser", "Festival Cruiser", "season_premium", "convertible", 104, 3.0, 7, 2.0, 3, 4),
]

VEHICLE_BODIES = [
    "micro", "kart", "compact", "minitruck", "buggy", "van", "hatch", "sedan", "wagon", "pickup", "suv", "coupe",
    "muscle", "roadster", "sport", "tuner", "super", "track", "hyper", "hotrod", "convertible",
]

NITRO_SPEED_BONUS = 0.25
NITRO_RECHARGE_SECONDS = 12

PAINT_COLORS = [
    ("Sunset Coral", "#FF6B5B"), ("Bay Teal", "#1FB5AC"), ("Lemon", "#FFD23F"), ("Sky", "#5BB8FF"),
    ("Mint", "#7CE0B5"), ("Lilac", "#B79CFF"), ("Bubblegum", "#FF8FC7"), ("Tangerine", "#FF9A2E"),
    ("Cherry", "#E63946"), ("Royal Blue", "#2F5BEA"), ("Forest", "#2E8B57"), ("Plum", "#7B2CBF"),
    ("Sand", "#E8D3A8"), ("Cloud", "#F4F6F9"), ("Graphite", "#3B4252"), ("Midnight", "#1B2238"),
    ("Cocoa", "#7A4F2E"), ("Olive", "#8A9A3B"), ("Ice", "#CFEFFF"), ("Peach", "#FFC6A8"),
    ("Aqua", "#39D5E6"), ("Rose Gold", "#E8A598"), ("Lime", "#B6F03B"), ("Slate", "#6B7A90"),
]
# id, name, gemPrice
PAINT_FINISHES = [("gloss", "Gloss", 0), ("matte", "Matte", 150), ("metallic", "Metallic", 250), ("pearl", "Pearl", 400), ("chrome", "Chrome", 600), ("neon", "Neon", 600)]
RIMS = [("stock", "Stock", 0), ("five_spoke", "Five Spoke", 100), ("mesh", "Mesh", 150), ("turbine", "Turbine", 200), ("deep_dish", "Deep Dish", 200), ("star", "Star", 250), ("aero", "Aero", 250), ("gold", "Gold", 300)]
UNDERGLOW = [("none", "None", 0), ("teal", "Teal", 200), ("coral", "Coral", 200), ("violet", "Violet", 200), ("lime", "Lime", 200), ("white", "White", 200), ("gold", "Gold", 200), ("rainbow", "Rainbow", 500)]
HORNS = [("classic", "Classic", 0), ("duck", "Duck", 100), ("melody", "Melody", 100), ("train", "Train", 100), ("squeak", "Squeak", 100), ("fanfare", "Fanfare", 100)]
NITRO_TRAILS = [("flame", "Flame", 0), ("bubbles", "Bubbles", 250), ("sparks", "Sparks", 250), ("stars", "Stars", 250), ("petals", "Petals", 250), ("neon", "Neon", 250), ("confetti", "Confetti", 250), ("rainbow", "Rainbow", 500)]

# Sprint training. tier, name, xpPerSecond, price
TREADMILLS = [
    (1, "Starter Belt", 1.0, 0), (2, "Bronze Belt", 2.0, 300), (3, "Silver Belt", 3.5, 5000), (4, "Gold Belt", 5.5, 80000),
    (5, "Platinum Belt", 8.0, 1200000), (6, "Turbo Belt", 11.0, 20000000), (7, "Hyper Belt", 15.0, 300000000), (8, "Legend Belt", 20.0, 5000000000),
]
GYM_BAYS = 8
SPRINT_XP_BASE = 40
SPRINT_XP_PER_LEVEL = 12

# Upgrades bought with cash. id, name, effect description, per level value, prices
UPGRADES = [
    ("backpack", "Backpack", "Eggs carried on foot", [2, 3, 4, 5], [1000, 50000, 5000000, 500000000]),
    ("hatch_speed", "Warm Lamps", "Hatch time reduction percent", [8, 16, 24, 32, 40], [2000, 40000, 800000, 16000000, 320000000]),
    ("lucky_charm", "Lucky Charm", "Luck bonus percent", [5, 10, 15, 20, 25, 30, 35, 40, 45, 50], [3000, 24000, 192000, 1500000, 12000000, 98000000, 786000000, 6300000000, 50000000000, 400000000000]),
    ("nest_radar", "Nest Radar", "Seconds of early warning for rare nests", [10, 20, 30], [10000, 1000000, 100000000]),
    ("bonker", "Bonker Grip", "Bonk stun seconds on carriers", [2.25, 2.5, 2.75, 3.0, 3.25], [5000, 100000, 2000000, 40000000, 800000000]),
    ("gate_lock_time", "Gate Lock Timer", "Gate lock seconds", [70, 80, 90, 100, 110, 120], [4000, 40000, 400000, 4000000, 40000000, 400000000]),
    ("gate_lock_cooldown", "Gate Lock Recharge", "Gate lock cooldown seconds", [165, 150, 135, 120], [20000, 600000, 18000000, 540000000]),
]

SHOWCASE = {
    "SnatchChannelSeconds": 3.0,
    "SnatchCooldownSeconds": 30,
    "CarrierCanDrive": False,
    "GateLockSeconds": 60,
    "GateLockCooldownSeconds": 180,
    "BonkRangeStuds": 9,
    "BonkCooldownSeconds": 1.0,
    "BonkStunSeconds": 2.0,
    "ReturnedPetSafeSeconds": 30,
    "NewPlayerProtectionMinutes": 20,
    "RevengeMinutes": 10,
    "RevengeChannelSeconds": 1.5,
    "RescueBountyIncomeSeconds": 60,
    "SnatchAnnounceMinRarity": "Rare",
    "ResidentPetRespawnSeconds": 480,
    "ResidentRevisitCooldownSeconds": 300,
    "ResidentLockOpenSeconds": 30,
    "ResidentLockClosedSeconds": 45,
    "ResidentMaxRarity": "Epic",
    "ResidentChaseSpeedBonus": 1.0,
    "RaccoonChannelSeconds": 4.0,
    "RaccoonCarrySpeed": 17,
    "RaccoonHoldMinutes": 10,
    "RaccoonBonksToFreeStash": 3,
}

# Wealth tiers for NPC resident homes by plot fill order (home tier, pet district order).
RESIDENT_PROFILES = [
    ("Nia", 1, 1), ("Otis", 2, 1), ("Pilar", 2, 2), ("Jun", 3, 2), ("Mabel", 4, 3), ("Dev", 4, 3),
    ("Sol", 5, 4), ("Greta", 6, 5), ("Amari", 6, 5), ("Hugo", 7, 6), ("Yuki", 8, 7), ("Bea", 9, 8),
]

# id, name, tag color, perk text (placeholders resolved through fill), fill, numeric perks, vehicle, mastery pet, mastery metric, mastery goal
def _perk(role, key, kind="percent"):
    return {"From": "Roles.ById.%s.Perks.%s" % (role, key), "As": kind}


ROLES = [
    ("citizen", "Citizen", "#F4F6F9", "No perk. The default.", {}, {}, None, None, None, 0),
    ("courier", "Courier", "#FF9A2E", "Deliveries pay {bonus} percent more.", {"bonus": _perk("courier", "DeliveryPayBonus")}, {"DeliveryPayBonus": 0.25}, "zipdrop_van", "role_parcel_pigeon", "deliveries", 25),
    ("cabbie", "Cabbie", "#FFD23F", "Fares pay {bonus} percent more.", {"bonus": _perk("cabbie", "TaxiPayBonus")}, {"TaxiPayBonus": 0.25}, "baycab", "role_meter_mouse", "taxi_fares", 25),
    ("rescuer", "Rescuer", "#7CE0B5", "Rescues pay {bonus} percent more and strays show on the map.", {"bonus": _perk("rescuer", "RescuePayBonus")}, {"RescuePayBonus": 0.25}, "rescue_rover", "role_shelter_mutt", "rescues", 10),
    ("racer", "Racer", "#E63946", "Nitro recharges {nitro} percent faster and race prizes pay {bonus} percent more.", {"nitro": _perk("racer", "NitroRechargeBonus"), "bonus": _perk("racer", "RacePayBonus")}, {"NitroRechargeBonus": 0.3, "RacePayBonus": 0.25}, "circuit_racer", "role_turbo_tortoise", "race_medals", 12),
    ("patrol", "Bay Patrol", "#5BB8FF", "Earn a bigger bounty for every pet you save. Cannot snatch.", {}, {"BountyBonus": 1.0, "CanSnatch": False}, "patrol_cruiser", "role_k9_buddy", "pets_saved", 25),
    ("rascal", "Rascal", "#B79CFF", "Snatch {bonus} percent faster. You show on the map while carrying.", {"bonus": _perk("rascal", "SnatchSpeedBonus")}, {"SnatchSpeedBonus": 0.3, "ShownOnMapWhenCarrying": True}, "rascal_rod", "role_sneaky_ferret", "snatches", 25),
]
ROLE_SWITCH_COOLDOWN_SECONDS = 60

JOBS = {
    "delivery": {"Name": "ZipDrop Delivery", "PayFactor": 1.0, "ParSecondsPer100Studs": 3.2, "SpeedBonusMax": 0.5, "StreakBonusEach": 0.05, "StreakBonusMax": 0.5, "MinDoorPoints": 40},
    "taxi": {"Name": "BayCab Fare", "PayFactor": 1.1, "ParSecondsPer100Studs": 3.0, "SpeedBonusMax": 0.5, "StreakBonusEach": 0.05, "StreakBonusMax": 0.5, "MinSeats": 2, "Stands": 6},
    "rescue": {"Name": "Paws Rescue", "PayFactor": 1.3, "GemReward": 1, "FreeEggEvery": 10, "MinStraySpots": 30, "ActiveStrays": 3},
    "patrol": {"Name": "Bay Patrol Beat", "PayFactor": 0.25, "Checkpoints": 10},
}

RACE_MEDAL_PACE = {"Bronze": 0.5, "Silver": 0.62, "Gold": 0.74}
RACE_COUNTDOWN_SECONDS = 3
RACE_REWARDS = {"BronzeGems": 5, "SilverGems": 10, "GoldGems": 20, "CashIncomeSeconds": 600, "GrandPrixCashIncomeSeconds": 1800, "GrandPrixGems": [25, 15, 10]}

# Rank up (prestige). Costs for rank 1..20.
RANK_COSTS = [5_000_000, 60_000_000, 600_000_000, 6_000_000_000, 50_000_000_000, 400_000_000_000, 3_000_000_000_000,
              20_000_000_000_000, 120_000_000_000_000, 700_000_000_000_000, 4e15, 2.2e16, 1.2e17, 6.5e17, 3.5e18,
              1.9e19, 1e20, 5.5e20, 3e21, 1.6e22]
RANK_TITLE_NAMES = ["Newcomer", "Local", "Regular", "Neighbor", "Bay Native", "Collector", "Big Shot", "Tycoon", "Mogul", "Icon",
                    "Champion I", "Champion II", "Champion III", "Champion IV", "Champion V", "Legend I", "Legend II", "Legend III", "Legend IV", "Legend V", "Bay Royalty"]
RANK = {
    # Rank is bought with cash, and cash can be bought, so the luck a Rank gives counts as bought luck (07-ECONOMY.md section 4).
    "LuckIsPaidRandomModifier": True,
    "FavoriteSlotsBase": 2,
    "FavoriteSlotsPerRank": 1,
    "FavoriteSlotsMax": 12,
    "ReleaseGemsByRarity": {"Common": 1, "Uncommon": 2, "Rare": 4, "Epic": 8, "Legendary": 20, "Mythic": 50, "Secret": 150},
    "Keeps": ["home", "vehicles", "sprint", "upgrades", "index", "gems", "cosmetics", "bonded pets", "pets from paid eggs", "eggs bought with Robux, in the inventory and in incubators", "favorite pets", "roles", "season", "district unlocks", "reach"],
    "Resets": ["cash", "placed and stored pets that are not favorite, bonded or from a paid egg", "eggs in the inventory that were not bought with Robux", "incubators that hold an egg not bought with Robux", "trunk"],
}

# Quests. id, text with {n}, metric, targets by tier, gem reward, season xp, optional condition that must hold when the quest is drawn
QUEST_POOL_DAILY = [
    ("d_grab", "Grab {n} eggs", "eggs_grabbed", [10, 15, 20], 5, 100),
    ("d_hatch", "Hatch {n} eggs", "eggs_hatched", [8, 12, 16], 5, 100),
    ("d_night", "Hatch {n} night eggs", "night_eggs_hatched", [3, 5, 8], 6, 100),
    ("d_rare", "Hatch {n} Rare or better pets", "rare_plus_hatched", [2, 3, 5], 6, 100),
    ("d_fuse", "Fuse pets {n} times", "pets_fused", [1, 2, 3], 6, 100),
    ("d_deliver", "Complete {n} deliveries", "deliveries", [3, 5, 8], 5, 100),
    ("d_taxi", "Complete {n} fares", "taxi_fares", [3, 5, 8], 5, 100),
    ("d_rescue", "Rescue {n} strays", "rescues", [2, 3, 5], 6, 100),
    ("d_medal", "Earn {n} race medals", "race_medals", [1, 2, 3], 6, 100),
    ("d_train", "Gain {n} Sprint levels", "sprint_levels", [1, 2, 3], 5, 100),
    ("d_snatch", "Snatch {n} showcase pets", "snatches", [1, 2, 3], 6, 100),
    ("d_save", "Save {n} pets from carriers or raccoons", "pets_saved", [1, 2, 3], 6, 100),
    ("d_play", "Play for {n} minutes", "minutes_played", [15, 30, 45], 5, 100),
    ("d_drive", "Drive {n} studs", "studs_driven", [8000, 15000, 25000], 5, 100),
    ("d_visit", "Visit {n} districts", "districts_visited", [2, 3, 4], 5, 100),
    ("d_event", "Take part in {n} city events", "events_joined", [1, 2, 3], 6, 100),
    ("d_guardian", "Escape a guardian {n} times", "getaways", [8, 12, 16], 5, 100),
    ("d_showcase", "Keep a pet on a showcase stand for {n} minutes", "showcase_minutes", [10, 20, 30], 5, 100),
]
QUEST_POOL_WEEKLY = [
    ("w_hatch", "Hatch {n} eggs", "eggs_hatched", [80, 120, 160], 25, 400),
    ("w_index", "Discover {n} new pets", "index_new", [5, 8, 12], 30, 400),
    ("w_legend", "Hatch {n} Legendary or better pets", "legendary_plus_hatched", [1, 2, 3], 35, 400),
    ("w_jobs", "Complete {n} jobs of any kind", "jobs_done", [25, 40, 60], 25, 400),
    ("w_gold", "Earn {n} gold medals", "gold_medals", [2, 4, 6], 30, 400),
    ("w_fuse", "Fuse pets {n} times", "pets_fused", [6, 10, 15], 25, 400),
    ("w_days", "Play on {n} different days", "days_played", [3, 4, 5], 30, 400),
    ("w_friends", "Play {n} minutes with a friend in your server", "friend_minutes", [20, 40, 60], 30, 400, "friend_in_server"),
    ("w_events", "Take part in {n} city events", "events_joined", [8, 12, 16], 25, 400),
    ("w_aura", "Earn {n} auras on your pets", "auras_gained", [2, 4, 6], 30, 400),
]
QUESTS = {"DailyCount": 3, "WeeklyCount": 5, "DailyResetHourUtc": 0, "WeeklyResetWeekdayUtc": 2, "TierByReach": [1, 1, 1, 2, 2, 2, 3, 3, 3]}

SEASON = {
    # Reward kinds that are paid only on a tier reached with XP, never on a tier added by the tier skip (09-MONETIZATION.md section 5).
    "EarnedOnlyKinds": ["tokens", "potion_luck"],
    "Id": "s1_grand_opening",
    "Name": "Grand Opening",
    "Tiers": 30,
    "XpPerTier": 300,
    "PlaytimeXpPer10Minutes": 20,
    "PlaytimeXpDailyCap": 120,
    "StartUtc": 0,
    "EndUtc": 0,
    "TokenName": "Festival Tokens",
}
# tier, free reward, premium reward. Reward: (kind, value)
SEASON_REWARDS = [
    (1, ("cash_minutes", 5), ("gems", 20)),
    (2, ("gems", 10), ("paint_finish", "pearl")),
    (3, ("tokens", 20), ("cash_minutes", 15)),
    (4, ("cash_minutes", 5), ("gems", 20)),
    (5, ("potion_luck", 1), ("nitro_trail", "confetti")),
    (6, ("gems", 10), ("rims", "turbine")),
    (7, ("tokens", 20), ("cash_minutes", 20)),
    (8, ("cash_minutes", 10), ("gems", 25)),
    (9, ("gems", 15), ("rims", "star")),
    (10, ("title", "opening_day"), ("decor_theme", "tropical")),
    (11, ("tokens", 25), ("gems", 25)),
    (12, ("cash_minutes", 10), ("cash_minutes", 25)),
    (13, ("gems", 15), ("underglow", "violet")),
    (14, ("potion_luck", 1), ("cash_minutes", 30)),
    (15, ("pet", "season_scout_beagle"), ("underglow", "gold")),
    (16, ("tokens", 25), ("gems", 30)),
    (17, ("cash_minutes", 15), ("horn", "fanfare")),
    (18, ("gems", 20), ("horn", "melody")),
    (19, ("tokens", 30), ("cash_minutes", 40)),
    (20, ("title", "parade_marshal"), ("pet", "season_captain_capybara")),
    (21, ("cash_minutes", 15), ("gems", 35)),
    (22, ("gems", 20), ("gems", 35)),
    (23, ("tokens", 30), ("paint_finish", "chrome")),
    (24, ("potion_luck", 1), ("nitro_trail", "stars")),
    (25, ("gems", 25), ("vehicle", "festival_cruiser")),
    (26, ("cash_minutes", 20), ("gems", 40)),
    (27, ("tokens", 40), ("nitro_trail", "rainbow")),
    (28, ("gems", 30), ("cash_minutes", 60)),
    (29, ("tokens", 50), ("title", "grand_marshal")),
    (30, ("title", "founder"), ("pet", "season_opal_phoenix")),
]

DAILY_REWARDS = [
    (1, ("cash_minutes", 5)), (2, ("gems", 10)), (3, ("potion_luck", 1)), (4, ("gems", 20)),
    (5, ("cash_minutes", 20)), (6, ("gems", 30)), (7, ("pet_or_gems", "daily_sunny_sloth", 60)),
]
DAILY_STREAK_GRACE_HOURS = 48
PLAYTIME_GIFTS = [
    (5, ("cash_minutes", 2)), (10, ("egg_best_district", 1)), (20, ("cash_minutes", 8)),
    (30, ("gems", 10)), (45, ("potion_luck", 1)), (60, ("gems_and_egg", 20)),
]
INDEX_MILESTONES = [
    (10, ("cash_bonus_percent", 5)), (25, ("gems", 50)), (40, ("luck_bonus_percent", 5)), (63, ("pet", "index_archivist_owl")),
    (80, ("cash_bonus_percent", 10)), (100, ("gems", 150)), (126, ("pet", "index_curator_cat")),
]
CODES = [("WELCOME", ("gems", 10)), ("OPENING", ("potion_luck", 1)), ("GOOSE", ("gems", 25))]
# A Luck Potion counts as bought luck (07-ECONOMY.md section 4): gems can come from paid rewards.
POTION_LUCK = {"Minutes": 15, "LuckBonus": 0.5, "GemPrice": 60, "IsPaidRandomModifier": True}
# Upgrades that change odds. Cash can be bought, so these count as bought luck too.
PAID_LUCK_UPGRADES = ["lucky_charm"]

# Lifetime counters kept in player data under Stats. Quests, role mastery, titles, badges and leaderboards read these ids.
STATS = [
    ("eggs_grabbed", "An egg leaves a nest in the player's hands, or the player picks up a crate egg or a Meteor egg"),
    ("eggs_hatched", "A hatch reveal finishes"),
    ("night_eggs_hatched", "A hatch reveal of an egg of kind night finishes"),
    ("rare_plus_hatched", "A hatch reveals a pet of rarity Rare or better"),
    ("legendary_plus_hatched", "A hatch reveals a pet of rarity Legendary or better"),
    ("pets_fused", "A fuse completes"),
    ("index_new", "A pet id is added to the player's Index"),
    ("deliveries", "A ZipDrop delivery is completed"),
    ("taxi_fares", "A BayCab fare is completed"),
    ("rescues", "A stray is handed in at Paws Shelter"),
    ("patrol_loops", "A full Bay Patrol Beat loop is completed"),
    ("jobs_done", "A delivery, a fare, a rescue or a patrol loop is completed"),
    ("race_medals", "A time trial or Grand Prix run finishes at Bronze pace or better. Repeat runs count"),
    ("gold_medals", "A time trial or Grand Prix run finishes at Gold pace. Repeat runs count"),
    ("sprint_levels", "A Sprint level is gained by training or getaways. Levels from a Sprint Shake do not count"),
    ("getaways", "The player leaves a habitat carrying at least one egg from it"),
    ("snatches", "A snatched pet is scored at the snatcher's own gate"),
    ("pets_saved", "The player bonks a carrier or a raccoon that holds a pet, or frees a pet from the raccoon stash. Saving your own pet counts"),
    ("auras_gained", "One of the player's showcased pets gains an aura"),
    ("showcase_minutes", "Each full minute in game with at least one pet on a showcase stand"),
    ("minutes_played", "Each full minute in game"),
    ("friend_minutes", "Each full minute in game with at least one friend in the same server"),
    ("days_played", "The first join on a new UTC day"),
    ("studs_driven", "Distance covered while driving, measured by the server, in studs"),
    ("districts_visited", "A district zone is entered for the first time that UTC day"),
    ("events_joined", "The player takes part in a city event: opens a crate, picks up a Meteor egg, starts the Grand Prix, bonks a raccoon or bonks the rampaging guardian. Once per event"),
    ("vehicles_bought", "A car is bought with cash"),
]
# id, name, value read from player data, one board per route
LEADERBOARDS = [
    ("richest", "Richest", "LifetimeCash", False),
    ("collectors", "Collectors", "IndexCount", False),
    ("good_neighbors", "Good Neighbors", "Stat:pets_saved", False),
    ("rascals", "Rascals", "Stat:snatches", False),
    ("racers", "Racers", "RaceBestTime", True),
]

# Titles shown on the nameplate. id, name, unlock rule. Rank titles are added in front by the generator.
# Unlock kinds: rank (Rank at least Value), index_count, sprint_max, vehicles_owned, gold_all_routes, stat (Stat at least Value),
# season_reward (granted by a Bay Pass tier), pass (owned while the pass is owned), membership_once (granted at first membership, kept).
TITLES = [
    ("naturalist", "Naturalist", {"Kind": "index_count", "Value": 40}),
    ("curator", "Curator", {"Kind": "index_count", "Value": 126}),
    ("speedster", "Speedster", {"Kind": "sprint_max"}),
    ("gearhead", "Gearhead", {"Kind": "vehicles_owned", "Value": 12}),
    ("road_king", "Road King", {"Kind": "gold_all_routes"}),
    ("guardian_dodger", "Guardian Dodger", {"Kind": "stat", "Stat": "getaways", "Value": 500}),
    ("night_owl", "Night Owl", {"Kind": "stat", "Stat": "night_eggs_hatched", "Value": 100}),
    ("good_neighbor", "Good Neighbor", {"Kind": "stat", "Stat": "pets_saved", "Value": 50}),
    ("rascal_supreme", "Rascal Supreme", {"Kind": "stat", "Stat": "snatches", "Value": 100}),
    ("top_courier", "Top Courier", {"Kind": "stat", "Stat": "deliveries", "Value": 200}),
    ("meter_master", "Meter Master", {"Kind": "stat", "Stat": "taxi_fares", "Value": 200}),
    ("best_friend", "Best Friend", {"Kind": "stat", "Stat": "rescues", "Value": 100}),
    ("opening_day", "Opening Day", {"Kind": "season_reward"}),
    ("parade_marshal", "Parade Marshal", {"Kind": "season_reward"}),
    ("grand_marshal", "Grand Marshal", {"Kind": "season_reward"}),
    ("founder", "Founder", {"Kind": "season_reward"}),
    ("vip", "VIP", {"Kind": "pass", "Pass": "vip"}),
    ("key_holder", "Key Holder", {"Kind": "membership_once"}),
]

# Roblox badges to create later. id, name, description (placeholders resolved through fill), trigger, fill.
# Trigger kinds: join, stat, home_tier, reach, hatch_rarity (exactly that rarity), own_finish, hatch_size, rank, index_count, gold_all_routes.
_SELF_VALUE = {"count": {"From": "Self.Trigger.Value"}}
BADGES = [
    ("welcome", "New in Town", "Join the game.", {"Kind": "join"}, {}),
    ("first_hatch", "First Hatch", "Hatch your first egg.", {"Kind": "stat", "Stat": "eggs_hatched", "Value": 1}, {}),
    ("first_car", "Keys in Hand", "Buy your first car.", {"Kind": "stat", "Stat": "vehicles_bought", "Value": 1}, {}),
    ("first_home", "Moving Up", "Upgrade your home.", {"Kind": "home_tier", "Value": 2}, {}),
    ("d2", "Beach Day", "Hatch an egg from Boardwalk Beach.", {"Kind": "reach", "Value": 2}, {}),
    ("d3", "Dock Worker", "Hatch an egg from Harbor Docks.", {"Kind": "reach", "Value": 3}, {}),
    ("d4", "City Lights", "Hatch an egg from Downtown.", {"Kind": "reach", "Value": 4}, {}),
    ("d5", "Hill Climber", "Hatch an egg from Uptown Hills.", {"Kind": "reach", "Value": 5}, {}),
    ("d6", "Arcade Star", "Hatch an egg from Neon Arcade.", {"Kind": "reach", "Value": 6}, {}),
    ("d7", "Cleared for Takeoff", "Hatch an egg from Skyport.", {"Kind": "reach", "Value": 7}, {}),
    ("d8", "Hot Stuff", "Hatch an egg from Ember Isle.", {"Kind": "reach", "Value": 8}, {}),
    ("d9", "Above the Clouds", "Hatch an egg from Cloud Garden.", {"Kind": "reach", "Value": 9}, {}),
    ("legendary", "Legendary", "Hatch a Legendary pet.", {"Kind": "hatch_rarity", "Value": "Legendary"}, {}),
    ("mythic", "Mythic", "Hatch a Mythic pet.", {"Kind": "hatch_rarity", "Value": "Mythic"}, {}),
    ("secret", "Secret Keeper", "Hatch a Secret pet.", {"Kind": "hatch_rarity", "Value": "Secret"}, {}),
    ("rainbow", "Full Spectrum", "Own a Rainbow pet.", {"Kind": "own_finish", "Value": "Rainbow"}, {}),
    ("huge", "Big Friend", "Hatch a Huge pet.", {"Kind": "hatch_size", "Value": "Huge"}, {}),
    ("rank1", "Local", "Reach Rank {count}.", {"Kind": "rank", "Value": 1}, _SELF_VALUE),
    ("rank5", "Collector", "Reach Rank {count}.", {"Kind": "rank", "Value": 5}, _SELF_VALUE),
    ("rank10", "Champion", "Reach Rank {count}.", {"Kind": "rank", "Value": 10}, _SELF_VALUE),
    ("index_half", "Halfway There", "Discover {count} pets.", {"Kind": "index_count", "Value": 63}, _SELF_VALUE),
    ("index_full", "Curator", "Discover every district pet.", {"Kind": "index_count", "Value": 126}, {}),
    ("gold_all", "Road King", "Earn a gold medal on every route.", {"Kind": "gold_all_routes"}, {}),
    ("good_neighbor", "Good Neighbor", "Save {count} pets from carriers or raccoons.", {"Kind": "stat", "Stat": "pets_saved", "Value": 50}, _SELF_VALUE),
]

EVENTS = {
    "DayLengthMinutes": 16,
    "NightLengthMinutes": 8,
    "DayStartClock": 6.0,
    "NightStartClock": 18.0,
    "GoldenNestAtDawn": True,
    "RainHatchSpeedBonus": 0.2,
    "RainGripFactor": 0.85,
    "FogHidesNestMarkers": True,
    "WeatherRollMinutes": 6,
    "WeatherChance": 0.35,
    "CityEventEveryMinutes": 10,
    "CityEventWarningSeconds": 60,
    "AuraChancePerMinute": 0.2,
    "WeatherLeadInSeconds": 20,
    "FirstEventDelayMinutes": 3,
    "NoticeMinGapSeconds": 3,
    "NoticeFeedMax": 8,
    "FogMinVisibilityStuds": 60,
}
# id, name, minutes, weight, night only, aura id or None, effect (placeholders resolved through fill), fill
WEATHER = [
    ("heatwave", "Heatwave", 4, 30, False, "sunkissed", "Warm haze. Showcase pets can turn Sunkissed.", {}),
    ("fog", "Sea Fog", 4, 25, False, "misty", "Low fog. Nest markers hide on the minimap. Showcase pets can turn Misty.", {}),
    ("rain", "Rain", 4, 20, False, None, "Wet roads, less grip. Eggs hatch {faster} percent faster.", {"faster": {"From": "Events.RainHatchSpeedBonus", "As": "percent"}}),
    ("thunderstorm", "Thunderstorm", 4, 15, False, "stormcharged", "Lightning. Showcase pets can turn Stormcharged.", {}),
    ("aurora", "Aurora", 5, 10, True, "aurora", "Sky ribbons at night. Showcase pets can turn Aurora.", {}),
]
# id, name, minutes, weight, aura id or None, summary (placeholders resolved through fill), fill
CITY_EVENTS = [
    ("egg_rush", "Egg Rush", 3, 30, None, "The Stork Express airship drops egg crates across one district. First to open a crate keeps the egg.", {}),
    ("meteor_shower", "Meteor Shower", 3, 20, "stardust", "Meteor eggs land around the city. Grab one and get it home. Showcase pets can turn Stardust.", {}),
    ("grand_prix", "Grand Prix", 4, 20, None, "A race on a random route. Drive into the start grid to join. The fastest drivers earn gems.", {}),
    ("raccoon_raid", "Raccoon Raid", 3, 20, None, "Raccoons sneak toward showcase stands. Bonk them to save pets and earn rewards.", {}),
    ("guardian_rampage", "Guardian Rampage", 4, 10, None, "A giant guardian stomps into Trading Plaza. Bonk it together for Boss Tokens.", {}),
]
EVENT_REWARDS = {
    "EggRushCrates": 8, "MeteorEggs": 6, "RaccoonBonkCashIncomeSeconds": 120, "RaccoonBonkGems": 1,
    "RampageBonksNeededPerPlayer": 12, "RaccoonMax": 6, "GrandPrixSignupSeconds": 60, "RampageBossTokens": 5, "RampageTopBonkerBonusTokens": 3, "GuardianEggTokenPrice": 15,
    "FestivalEggTokenPrice": 60,
}

# Monetization. Reference prices are planning numbers. Live prices come from MarketplaceService at runtime.
# Names and descriptions may hold {placeholders}. Each row's fill table says where the number comes from, so no number is typed twice.
def _bal(key, kind="number"):
    return {"From": "Balance." + key, "As": kind}


def _self(path, kind="number"):
    return {"From": "Self." + path, "As": kind}


# id, name, reference price, description, fill, changes odds
PASSES = [
    ("vip", "VIP", 599, "A crown on your nameplate, {cash} percent more cash, the Goldline car, the VIP rooftop lounge and a second daily gift.", {"cash": _bal("VipCashBonus", "percent")}, False),
    ("cash_x2", "Double Cash", 399, "Your pets and jobs earn {times} times as much.", {"times": _bal("CashPassMultiplier")}, False),
    ("fast_hatch", "Fast Hatch", 349, "Eggs hatch {times} times as fast.", {"times": _bal("FastHatchFactor", "inverse")}, False),
    ("lucky_hatcher", "Lucky Hatcher", 449, "{luck} percent more luck on every egg you hatch. Odds on screen update to show it.", {"luck": _bal("LuckyHatcherLuckBonus", "percent")}, True),
    ("entourage", "Entourage", 199, "{count} more pets can follow you.", {"count": _bal("PassExtraFollowers")}, False),
    ("fast_travel", "Fast Travel", 299, "Travel between the stations of districts you have unlocked.", {}, False),
    ("supercars", "Supercar Pack", 899, "The Prism, Umbra and Halcyon supercars.", {}, False),
    ("designer_homes", "Designer Homes", 499, "Extra exterior styles for every home tier and the Royal decor theme.", {}, False),
    ("incubators", "Extra Incubators", 299, "{count} more incubators at your home.", {"count": _bal("PassExtraIncubators")}, False),
]
_ROYAL = "Royal pets earn at your furthest district. Check Details for the chances."
_FEST = "Festival pets earn at your furthest district. Also earned with Festival Tokens. Check Details for the chances."
_EGGN = {"count": _self("Payload.Count")}
_CASHM = ("Cash worth {minutes} minutes of your own income.", {"minutes": _self("Payload")})
_CASHH = ("Cash worth {hours} hours of your own income.", {"hours": _self("Payload", "div60")})
# id, name, reference price, kind, payload, isPaidRandom, giftable, description, fill
PRODUCTS = [
    ("cash_s", "Pocket Change", 49, "cash_minutes", 20, False, False) + _CASHM,
    ("cash_m", "Payday", 99, "cash_minutes", 60, False, False) + _CASHM,
    ("cash_l", "Windfall", 249, "cash_minutes", 240, False, False) + _CASHH,
    ("cash_xl", "Fortune", 499, "cash_minutes", 720, False, False) + _CASHH,
    ("cash_xxl", "Treasury", 999, "cash_minutes", 2160, False, False) + _CASHH,
    ("royal_egg_1", "Royal Egg", 99, "egg", {"Egg": "royal_egg", "Count": 1}, True, False, _ROYAL, {}),
    ("royal_egg_3", "Royal Egg x{count}", 249, "egg", {"Egg": "royal_egg", "Count": 3}, True, False, _ROYAL, _EGGN),
    ("royal_egg_10", "Royal Egg x{count}", 799, "egg", {"Egg": "royal_egg", "Count": 10}, True, False, _ROYAL, _EGGN),
    ("festival_egg_1", "Festival Egg", 79, "egg", {"Egg": "festival_egg", "Count": 1}, True, False, _FEST, {}),
    ("festival_egg_3", "Festival Egg x{count}", 199, "egg", {"Egg": "festival_egg", "Count": 3}, True, False, _FEST, _EGGN),
    ("festival_egg_10", "Festival Egg x{count}", 649, "egg", {"Egg": "festival_egg", "Count": 10}, True, False, _FEST, _EGGN),
    ("lucky_hour", "Lucky Hour", 149, "server_luck", {"Minutes": 15, "LuckBonus": 1.0}, True, False,
     "Players on this server get {luck} percent more luck for {minutes} minutes, wherever luck boosts are allowed.", {"luck": _self("Payload.LuckBonus", "percent"), "minutes": _self("Payload.Minutes")}),
    ("luck_boost", "Luck Boost", 79, "personal_luck", {"Minutes": 30, "LuckBonus": 1.0}, True, False,
     "{luck} percent more luck for {minutes} minutes of play.", {"luck": _self("Payload.LuckBonus", "percent"), "minutes": _self("Payload.Minutes")}),
    ("cash_boost", "Cash Boost", 79, "personal_cash", {"Minutes": 30, "Multiplier": 2}, False, False,
     "Earn {times} times the cash for {minutes} minutes of play.", {"times": _self("Payload.Multiplier"), "minutes": _self("Payload.Minutes")}),
    ("party_cash", "Party Cash", 129, "server_cash", {"Minutes": 15, "Multiplier": 2}, False, False,
     "Everyone here earns {times} times the cash for {minutes} minutes. Runs on this server.", {"times": _self("Payload.Multiplier"), "minutes": _self("Payload.Minutes")}),
    ("hatch_now_1", "Hatch Now ({minutes} min or less)", 19, "hatch_now", {"MaxSeconds": 900}, False, False,
     "Finishes every egg with {minutes} minutes or less to go.", {"minutes": _self("Payload.MaxSeconds", "div60")}),
    ("hatch_now_2", "Hatch Now ({minutes} min or less)", 39, "hatch_now", {"MaxSeconds": 3600}, False, False,
     "Finishes every egg with {minutes} minutes or less to go.", {"minutes": _self("Payload.MaxSeconds", "div60")}),
    ("hatch_now_3", "Hatch Now ({hours} hours or less)", 79, "hatch_now", {"MaxSeconds": 14400}, False, False,
     "Finishes every egg with {hours} hours or less to go.", {"hours": _self("Payload.MaxSeconds", "div3600")}),
    ("hatch_now_4", "Hatch Now (any)", 149, "hatch_now", {"MaxSeconds": 0}, False, False, "Finishes every egg in your incubators.", {}),
    ("sprint_shake", "Sprint Shake", 59, "sprint_levels", 3, False, False, "Gain {levels} Sprint levels at once.", {"levels": _self("Payload")}),
    ("lockdown", "Gate Lockdown", 39, "gate_lock_minutes", 10, False, False, "Locks your gate for {minutes} minutes.", {"minutes": _self("Payload")}),
    ("showcase_slot", "Showcase Stand", 199, "showcase_slot", 1, False, False, "Adds a showcase stand to your home. Yours for good.", {}),
    ("pet_storage", "Pet Storage +{count}", 99, "pet_storage", 5, False, False, "Room for {count} more pets in storage. Yours for good.", {"count": _self("Payload")}),
    ("starter_pack", "Starter Pack", 149, "starter_pack", {"Pet": "starter_lucky_hatchling", "SprintLevels": 9, "CashBoostMinutes": 60, "CashBoostMultiplier": 2, "PaintFinish": "metallic"}, False, False,
     "The Lucky Hatchling pet, {levels} Sprint levels, {times} times the cash for {minutes} minutes and Metallic paint.",
     {"levels": _self("Payload.SprintLevels"), "times": _self("Payload.CashBoostMultiplier"), "minutes": _self("Payload.CashBoostMinutes")}),
    ("bay_pass", "Bay Pass", 449, "season_premium", "s1_grand_opening", False, False, "Unlocks the premium track of this season's Bay Pass.", {}),
    ("bay_pass_tiers", "Bay Pass +{tiers} Tiers", 199, "season_tiers", 10, False, False, "Adds {tiers} Bay Pass tiers. Festival Tokens and Luck Potions on those tiers still need their XP.", {"tiers": _self("Payload")}),
    ("gift_vip", "Gift: VIP", 599, "gift_pass", "vip", False, True, "Gives VIP to a player in your server.", {}),
    ("gift_cash_x2", "Gift: Double Cash", 399, "gift_pass", "cash_x2", False, True, "Gives Double Cash to a player in your server.", {}),
    ("gift_fast_hatch", "Gift: Fast Hatch", 349, "gift_pass", "fast_hatch", False, True, "Gives Fast Hatch to a player in your server.", {}),
    ("gift_entourage", "Gift: Entourage", 199, "gift_pass", "entourage", False, True, "Gives Entourage to a player in your server.", {}),
    ("ad_double_offline", "Ad Reward: Double Welcome Back", 0, "ad_reward", "double_offline", False, False, "Watch a short video to double your Welcome Back cash.", {}),
]
PRODUCT_LIMITS = {"showcase_slot": 2, "pet_storage": 10, "starter_pack": 1}
FEATURED_ITEM = "starter_pack"

# The "What is new" card. One entry per release, newest last. Lines follow the copy rules: no digits, no exclamation points.
NEWS = [
    {"Version": "v1", "Title": "Grand Opening", "Lines": [
        "The city is open. Grab eggs, hatch pets and build your home.",
        "Nine districts to reach, each with its own eggs and guardian.",
        "Cars, races, jobs and roles across the bay.",
        "Show off your best pets. Keep an eye on them.",
    ]},
]

# Values that can be changed on live servers without a new release. Key is the live name, From is the Config value used when nothing is set.
LIVE_KEYS = [
    {"Key": "GlobalCashMultiplier", "From": "Balance.GlobalCashMultiplier"},
    {"Key": "GlobalLuckBonus", "From": "Balance.GlobalLuckBonus"},
    {"Key": "WeatherChance", "From": "Events.WeatherChance"},
    {"Key": "CityEventWeights", "From": "Events.CityEvents", "Field": "Weight"},
    {"Key": "FeaturedItem", "From": "Monetization.FeaturedItem"},
    {"Key": "Codes", "From": "Rewards.Codes"},
    {"Key": "SeasonEndUtc", "From": "Season.EndUtc"},
    {"Key": "MaintenanceMessage", "From": "Game.MaintenanceMessage"},
]
SUBSCRIPTION = {
    "Id": "key_to_the_city",
    "Name": "Key to the City",
    "PriceKind": "LocalCurrency",
    "ReferencePrice": "$2.99",
    "RobuxAlternative": 299,
    "Benefits": [
        "A daily Key Chest: {cashMinutes} minutes of cash and {gems} gems.",
        "Extra incubators: {incubators}. Extra followers: {followers}.",
        "Welcome Back pays {rate} percent of your income for {times} times the hours.",
        "The Keymaster car and the Key Keeper pet, yours to keep.",
        "A gold key on your nameplate and the Key Holder title.",
    ],
    "Fill": {
        "cashMinutes": {"From": "Self.DailyChest.CashMinutes", "As": "number"},
        "gems": {"From": "Self.DailyChest.Gems", "As": "number"},
        "incubators": {"From": "Self.ExtraIncubators", "As": "number"},
        "followers": {"From": "Self.ExtraFollowers", "As": "number"},
        "rate": {"From": "Balance.MemberOfflineIncomeRate", "As": "percent"},
        "times": {"From": "Self.OfflineHoursMultiplier", "As": "number"},
    },
    "GrantsOnce": {"Vehicle": "keymaster", "Pet": "member_key_keeper", "Title": "key_holder"},
    "DailyChest": {"CashMinutes": 30, "Gems": 25},
    "ExtraIncubators": 1,
    "ExtraFollowers": 1,
    "OfflineHoursMultiplier": 2,
}
PREMIUM_EGGS = {
    "royal_egg": {"Name": "Royal Egg", "HatchSeconds": 60, "Odds": {"royal_corgi": 35.0, "royal_velvet_cat": 35.0, "royal_crown_swan": 14.0, "royal_gem_tortoise": 14.0, "royal_king_lion": 1.8, "royal_diamond_dragon": 0.2}, "Paid": True},
    "festival_egg": {"Name": "Festival Egg", "HatchSeconds": 60, "Odds": {"festival_confetti_pup": 45.0, "festival_balloon_bear": 24.0, "festival_parade_peacock": 24.0, "festival_firework_fox": 6.0, "festival_mayor_mallard": 1.0}, "Paid": False},
    "guardian_egg": {"Name": "Guardian Egg", "HatchSeconds": 60, "Odds": {"guardian_pup": 80.0, "guardian_honk_knight": 18.0, "guardian_titan_tamer": 2.0}, "Paid": False},
}

# Audio. key -> (assetId, title, source). Every id is verified in Studio before use; replace failures through search.
AUDIO = {
    "music_day_a": (1842914685, "Summer Feels Good", "APM"),
    "music_day_b": (1847758889, "We Go Round And Round C", "APM"),
    "music_calm_a": (9043887091, "Lo-fi Chill A", "APM"),
    "music_calm_b": (9046862941, "Sunset Chill (Bed Version)", "APM"),
    "music_night_a": (1837257253, "Night Drive", "APM"),
    "music_night_b": (1842960025, "Infinite Void", "APM"),
    "music_shop_a": (1840383905, "Happy Shoppers", "APM"),
    "music_shop_b": (1845764031, "Bossa Nova Party", "APM"),
    "music_event": (1837301451, "Epic Battle Simulator", "APM"),
    "stinger_levelup": (139130415724627, "In the Game to Win (stinger)", "APM"),
    "ui_click": (9119717529, "Switch Click On Or Off Toggle Button 1", "ProSoundEffects"),
    "ui_click_alt": (9120231959, "Trackball Mouse Clicking 2", "ProSoundEffects"),
    "purchase": (9113728049, "Cash Register 2", "ProSoundEffects"),
    "coin": (9113849492, "Coins Or Keys Jingle 6", "ProSoundEffects"),
    "sparkle": (9126073001, "Synth Sparkle Tone High Pitch Bell Tone Ding", "ProSoundEffects"),
    "chime": (9116395089, "Magic Glows Soft Clusters Of Chiming Hits 4", "ProSoundEffects"),
    "engine": (9125556863, "Ferrari 308 Car Hollow Ticking Engine Start", "ProSoundEffects"),
    "horn_classic": (9114402619, "Ferrari 308 Car Honking Dual Air Horns 9", "ProSoundEffects"),
    "door": (9114539628, "Front Door Latch 1", "ProSoundEffects"),
    "ambient_city": (9112758500, "City Ambience 3", "ProSoundEffects"),
    "ambient_city_night": (9112759731, "City Night Ambience 3", "ProSoundEffects"),
    "ambient_birds": (9119383684, "Sonoma Morning Birds California Chirping 2", "ProSoundEffects"),
    "rain": (9112852836, "Rain Continuous Drizzle 2", "ProSoundEffects"),
    "thunder": (9120016037, "Thunder Cracks Big Rumbling Blasts Booming 1", "ProSoundEffects"),
    "alarm": (9113085764, "Alarm Buzzer 5", "ProSoundEffects"),
    "siren": (9117810961, "Police Siren Slow Vehicle Away 2", "ProSoundEffects"),
    "egg_crack": (9113959343, "Crack Egg Crunchy 11", "ProSoundEffects"),
}
AUDIO_SEARCH_NEEDED = [
    "footstep_pavement", "footstep_sand", "footstep_grass", "engine_loop_small", "engine_loop_sport", "tire_skid", "nitro_whoosh",
    "bonk", "goose_honk", "crab_click", "walrus_bark", "cat_hiss", "bear_growl", "robot_chirp", "eagle_screech", "rex_roar", "whale_call",
    "raccoon_chitter", "treadmill_loop", "hatch_reveal_common", "hatch_reveal_rare", "hatch_reveal_legendary", "rank_up_fanfare",
    "gate_lock_on", "gate_lock_off", "quest_complete", "notification_soft", "error_soft", "waves_loop", "wind_high_loop",
    "arcade_ambience", "airport_ambience", "lava_rumble_loop", "fountain_loop", "menu_open", "menu_close", "tab_switch",
]


# UI design tokens. Colors are hex. Sizes are pixels at a 1080 pixel tall reference viewport.
THEME = {
    "Color": {
        "Ink": "#1D2233", "InkSoft": "#3A4158", "Paper": "#FFF9EF", "Sand": "#F3E7D3", "Mist": "#E9EEF5", "Shade": "#141826",
        "Teal": "#1FB5AC", "TealDeep": "#12857E", "Coral": "#FF6B5B", "CoralDeep": "#D9483A", "Sun": "#FFD23F", "SunDeep": "#E0A800",
        "Sky": "#5BB8FF", "Violet": "#8B5CF6", "VioletDeep": "#6D3FE0", "Mint": "#4FD67B", "MintDeep": "#2FAE5A", "Warn": "#FF9A2E", "Danger": "#E5484D",
        "TextOnDark": "#FFF9EF", "TextMuted": "#5A6278", "TextGood": "#17703A", "TextBad": "#B92F36", "Scrim": "#141826",
    },
    # The label color for text that sits on each fill. Rarity fills have their own TextOn in Config/Rarities.
    "TextOn": {
        "Paper": "Ink", "Sand": "Ink", "Mist": "Ink", "Ink": "TextOnDark", "InkSoft": "TextOnDark", "Shade": "TextOnDark",
        "Teal": "Ink", "Coral": "Ink", "Sun": "Ink", "Mint": "Ink", "Sky": "Ink", "Warn": "Ink", "Violet": "TextOnDark", "VioletDeep": "TextOnDark",
    },
    # Every text and fill pair the UI may use. Small pairs may carry any text. The others carry only Bold or ExtraBold text at Label size and up.
    "TextPairs": [
        {"Text": "Ink", "On": "Paper", "Small": True}, {"Text": "Ink", "On": "Sand", "Small": True}, {"Text": "Ink", "On": "Mist", "Small": True},
        {"Text": "InkSoft", "On": "Paper", "Small": True}, {"Text": "InkSoft", "On": "Sand", "Small": True}, {"Text": "InkSoft", "On": "Mist", "Small": True},
        {"Text": "TextMuted", "On": "Paper", "Small": True}, {"Text": "TextMuted", "On": "Sand", "Small": True}, {"Text": "TextMuted", "On": "Mist", "Small": True},
        {"Text": "TextGood", "On": "Paper", "Small": True}, {"Text": "TextGood", "On": "Sand", "Small": True}, {"Text": "TextGood", "On": "Mist", "Small": True},
        {"Text": "TextBad", "On": "Paper", "Small": True}, {"Text": "TextBad", "On": "Sand", "Small": True}, {"Text": "TextBad", "On": "Mist", "Small": True},
        {"Text": "TextOnDark", "On": "Ink", "Small": True}, {"Text": "TextOnDark", "On": "InkSoft", "Small": True}, {"Text": "TextOnDark", "On": "Shade", "Small": True},
        {"Text": "TextOnDark", "On": "VioletDeep", "Small": True},
        {"Text": "Sun", "On": "Ink", "Small": True}, {"Text": "Sun", "On": "Shade", "Small": True}, {"Text": "Mint", "On": "Ink", "Small": True}, {"Text": "Mint", "On": "Shade", "Small": True},
        {"Text": "Ink", "On": "Teal", "Small": True}, {"Text": "Ink", "On": "Coral", "Small": True}, {"Text": "Ink", "On": "Sun", "Small": True}, {"Text": "Ink", "On": "SunDeep", "Small": True},
        {"Text": "Ink", "On": "Mint", "Small": True}, {"Text": "Ink", "On": "MintDeep", "Small": True}, {"Text": "Ink", "On": "Sky", "Small": True}, {"Text": "Ink", "On": "Warn", "Small": True},
        {"Text": "Ink", "On": "TealDeep", "Small": False}, {"Text": "Ink", "On": "CoralDeep", "Small": False}, {"Text": "TextOnDark", "On": "Violet", "Small": False},
    ],
    "ContrastMinSmall": 4.5,
    "ContrastMinLarge": 3.0,
    # The reaction wheel: glyph bubbles shown above the head. Icons only, no text.
    "Reactions": ["wave", "heart", "laugh", "thumbs_up", "question", "star", "paw", "sorry"],
    "ReactionSeconds": 3,
    "ToastSeconds": 3,
    "ToastMaxVisible": 3,
    "RequestTimeoutSeconds": 3,
    # The scrim dims the world behind a panel and never carries text.
    "ScrimTransparency": 0.45,
    # A Shade strip behind text that floats over the 3D world may be this see-through and no more (08-UI-UX.md section 10).
    "TextStripTransparency": 0.15,
    "Radius": {"Small": 8, "Medium": 14, "Large": 20, "Pill": 999},
    "Stroke": {"Thin": 2, "Regular": 3, "Heavy": 4},
    "Space": {"XS": 4, "S": 8, "M": 12, "L": 16, "XL": 24, "XXL": 32},
    "Shadow": {"OffsetY": 5, "Transparency": 0.72, "Blur": 0},
    "Font": {"Family": "BuilderSans", "Fallback": "Montserrat", "Display": "ExtraBold", "Heading": "Bold", "Body": "Medium", "Numbers": "Bold"},
    "TextSize": {"Caption": 14, "Body": 18, "Label": 20, "Title": 26, "Headline": 34, "Display": 48, "Mega": 72},
    "Motion": {"Fast": 0.12, "Base": 0.2, "Slow": 0.32, "PressScale": 0.95, "HoverScale": 1.04, "PopOvershoot": 1.08, "SpringDamping": 0.62, "SpringFrequency": 4.2},
    "Layout": {"ReferenceHeight": 1080, "MinScale": 0.62, "MaxScale": 1.15, "PanelMaxWidth": 1040, "PanelMaxHeight": 680, "TouchTargetMin": 72, "HudMargin": 16},
}
