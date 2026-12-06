"""Core content for Hatch Bay: rarities, districts, pets, finishes.

Design source for kit/tools/generate_config.py. Edit here, regenerate, never hand-edit numbers in docs.
"""

GAME = {
    "Name": "Hatch Bay",
    "ListingTagline": "Race, Hatch, Collect",
    "Tagline": "Race for rare eggs. Hatch pets. Build the best home on the block.",
    "MaxPlayers": 12,
    "DataStoreName": "PlayerData_v1",
    "SchemaVersion": 1,
    "AdminUserIds": [],
    "GroupId": 0,
    "UseMockStoreInStudio": True,
    "DebugToolsInStudioOnly": True,
    "MaintenanceMessage": "",
    # The credits list in Settings shows these lines and nothing else. Add a line for every outside asset pack the build really uses.
    "Credits": [
        "Made in Roblox Studio.",
        "Music and sound from the Roblox Creator Store.",
    ],
    # Lines shown on the loading screen, three at a time. They follow the copy rules.
    "LoadingTips": [
        "Hold the grab button at a nest to take an egg.",
        "A guardian gives up when you leave its habitat.",
        "Train Sprint at the gym to outrun bigger guardians.",
        "Eggs in your trunk are safe from guardians.",
        "Showcase stands earn more. Neighbors can snatch from them.",
        "Bonk a carrier to get your pet back.",
        "Night eggs hold pets you cannot find by day.",
        "A faster car opens the next Speed Gate.",
        "Fuse matching pets for a rarer finish.",
        "Lock your gate before you leave home.",
    ],
    # What the copy audit looks for in every player facing string. Words match whole and without case.
    "CopyRules": {
        "BannedCharacters": ["!", "\u2014"],
        "BannedWords": ["hangout", "vibe", "vibes", "chill", "bet", "bets", "jackpot", "hurry", "rob", "steal", "thief", "criminal", "burglar", "heist", "arrest", "jail"],
        "BannedPhrases": ["spin to win", "lucky draw", "buy now", "last chance"],
        # Config strings no player ever reads: notes for the builder, asset titles, this list itself. A star stands for any key.
        "NotPlayerFacing": [
            "Game.CopyRules", "Game.LiveKeys", "Audio.Tracks.*.Title", "Audio.Tracks.*.Source", "Audio.SearchNeeded", "Pets.ById.*.Prompt",
            "World.Landmarks.*.Notes", "World.Habitats.*.Look", "World.HeightChecks.*.Name", "Homes.Tiers.*.Style", "Finishes.Finishes.*.Look", "Stats.List.*.CountsWhen",
        ],
    },
}

# id, name, incomeMult, color, order
RARITIES = [
    ("Common", 1, "#AEB8C4"),
    ("Uncommon", 2, "#4FD67B"),
    ("Rare", 4, "#3FA0FF"),
    ("Epic", 10, "#A866FF"),
    ("Legendary", 30, "#FFAE1A"),
    ("Mythic", 100, "#FF4470"),
    ("Secret", 400, "#20232E"),
]

# Odds in percent. Day egg: two commons, two uncommons, two rares, one epic, one legendary, mythic, secret.
DAY_ODDS = {"Common": 62.0, "Uncommon": 26.0, "Rare": 9.0, "Epic": 2.4, "Legendary": 0.5, "Mythic": 0.09, "Secret": 0.01}
# Night egg: the two day commons plus the four night-only pets, mythic, secret.
NIGHT_ODDS = {"Common": 50.0, "Uncommon": 30.0, "Rare": 14.0, "Epic": 5.0, "Legendary": 0.9, "Mythic": 0.09, "Secret": 0.01}

# order, id, name, habitat, egg, guardian, baseIncome, guardianSpeed, guardianCount, hatchSeconds, minCarSpeed, minRank
DISTRICTS = [
    (1, "green", "The Green", "Lily Pond", "Pond Egg", "Mama Goose", 1, 14.0, 1, 8, 0, 0),
    (2, "boardwalk", "Boardwalk Beach", "Tide Pools", "Tide Egg", "Boss Crab", 5, 16.5, 1, 20, 0, 0),
    (3, "harbor", "Harbor Docks", "Dock 9", "Harbor Egg", "Captain Walrus", 25, 19.0, 1, 45, 0, 0),
    (4, "downtown", "Downtown", "Skyline Garden", "Skyline Egg", "Big Tom", 120, 21.5, 1, 90, 0, 0),
    (5, "hills", "Uptown Hills", "Redwood Grove", "Grove Egg", "Old Grizzly", 600, 24.0, 2, 180, 90, 0),
    (6, "neon", "Neon Arcade", "Glow Alley", "Neon Egg", "Lucky Cat Mech", 3000, 27.0, 2, 360, 115, 0),
    (7, "skyport", "Skyport", "Hangar Nest", "Jet Egg", "Storm Eagle", 15000, 30.0, 2, 720, 140, 0),
    (8, "ember", "Ember Isle", "The Caldera", "Ember Egg", "Magma Rex", 80000, 33.0, 3, 1200, 170, 3),
    (9, "cloud", "Cloud Garden", "Star Nursery", "Cloud Egg", "Sky Whale", 400000, 36.0, 3, 1800, 200, 6),
]

DISTRICT_PALETTES = {
    "green": {"Primary": "#6FCF7A", "Secondary": "#F6E7B4", "Accent": "#FF8A5B", "Sky": "#8FD3FF"},
    "boardwalk": {"Primary": "#33C4C9", "Secondary": "#FFE6A8", "Accent": "#FF6F91", "Sky": "#7FD0FF"},
    "harbor": {"Primary": "#2F6FA8", "Secondary": "#E9EEF2", "Accent": "#FF9F1C", "Sky": "#9CC8E8"},
    "downtown": {"Primary": "#3D8BFD", "Secondary": "#F2F5FA", "Accent": "#FF5A5F", "Sky": "#8EC5FF"},
    "hills": {"Primary": "#2E8B57", "Secondary": "#F4E3C1", "Accent": "#C8553D", "Sky": "#A6D8F7"},
    "neon": {"Primary": "#7A3CFF", "Secondary": "#141627", "Accent": "#00E5FF", "Sky": "#2B1B5A"},
    "skyport": {"Primary": "#F5F7FA", "Secondary": "#3B4B63", "Accent": "#FF7A1A", "Sky": "#B9E2FF"},
    "ember": {"Primary": "#2B2B33", "Secondary": "#FF6A2B", "Accent": "#FFD23F", "Sky": "#FFB38A"},
    "cloud": {"Primary": "#FFFBF2", "Secondary": "#BFD9FF", "Accent": "#FFD86B", "Sky": "#CFE8FF"},
}

RIGS = ["quad", "bird", "fish", "crab", "blob", "shell", "drake", "hover"]
EARS = ["none", "round", "pointy", "floppy", "long", "tufted"]
TAILS = ["none", "stub", "bushy", "long", "curl", "fin", "fan", "flame"]
EXTRAS = [
    "horns", "antlers", "wings", "mane", "tuft", "crown", "halo", "scarf", "glasses", "bandana", "spikes",
    "stripes", "spots", "whiskers", "tusks", "antennae", "bowtie", "cap", "fins", "mask", "collar", "star",
    "cloud", "visor", "headphones", "goggles", "tentacles", "frills", "horn", "beak_big", "lantern", "key",
    "confetti", "balloon", "badge", "parcel", "meter", "helmet", "leaf", "pearl", "flame_mane", "crescent",
]
VFX = ["none", "sparkle", "glow", "flame", "frost", "electric", "stardust", "rainbow", "shadow", "petals", "bubbles", "neon"]


def P(pid, name, rig, rarity, time, body, accent, belly, ears="none", tail="none", extras=(), vfx="none", prompt=""):
    return {
        "Id": pid, "Name": name, "Rig": rig, "Rarity": rarity, "Time": time,
        "Body": body, "Accent": accent, "Belly": belly, "Ears": ears, "Tail": tail,
        "Extras": list(extras), "Vfx": vfx, "Prompt": prompt,
    }


# Per district: 8 day (C,C,U,U,R,R,E,L), 4 night (U,R,E,L), 1 Mythic (any time), 1 Secret (any time).
PETS_BY_DISTRICT = {
    "green": [
        P("green_duckling", "Duckling", "bird", "Common", "day", "#FFD84D", "#FF9A2E", "#FFF2B8", tail="stub", extras=["tuft"], prompt="a chubby yellow duckling"),
        P("green_pond_frog", "Pond Frog", "blob", "Common", "day", "#5FCB5A", "#2F8F3A", "#D9F5B0", extras=["spots"], prompt="a round green frog"),
        P("green_koi", "Koi", "fish", "Uncommon", "day", "#FF7A2E", "#FFFBF2", "#FFE9D6", tail="fan", extras=["spots"], prompt="an orange and white koi fish"),
        P("green_park_squirrel", "Park Squirrel", "quad", "Uncommon", "day", "#B5733C", "#7A4A21", "#F3DDBE", ears="round", tail="bushy", prompt="a brown squirrel with a big tail"),
        P("green_painted_turtle", "Painted Turtle", "shell", "Rare", "day", "#3E9B5F", "#F2C230", "#F8E9A8", tail="stub", extras=["stripes"], prompt="a small turtle with a yellow striped shell"),
        P("green_mallard", "Mallard", "bird", "Rare", "day", "#8A5A3C", "#1F8A4C", "#EDE3D0", tail="stub", extras=["collar"], prompt="a mallard duck with a green head"),
        P("green_silver_swan", "Silver Swan", "bird", "Epic", "day", "#F4F7FB", "#C9D3E0", "#FFFBF2", tail="fan", vfx="sparkle", prompt="an elegant white swan with silver feather tips"),
        P("green_golden_goose", "Golden Goose", "bird", "Legendary", "day", "#FFC93C", "#FF8F1F", "#FFF1B0", tail="fan", extras=["crown"], vfx="glow", prompt="a proud golden goose wearing a tiny crown"),
        P("green_firefly", "Firefly", "hover", "Uncommon", "night", "#3A3F52", "#D8FF5A", "#2A2E3D", extras=["antennae", "wings"], vfx="glow", prompt="a cute firefly with a glowing tail"),
        P("green_night_heron", "Night Heron", "bird", "Rare", "night", "#4A5E7A", "#1E2A3D", "#DDE6F0", tail="stub", extras=["tuft"], prompt="a small slate blue heron"),
        P("green_moon_toad", "Moon Toad", "blob", "Epic", "night", "#4B3FA8", "#B9A8FF", "#D9D2FF", extras=["spots"], vfx="glow", prompt="an indigo toad with glowing moon spots"),
        P("green_lantern_koi", "Lantern Koi", "fish", "Legendary", "night", "#E8372C", "#FFD15C", "#FFE9C2", tail="fan", extras=["lantern"], vfx="glow", prompt="a red and gold koi carrying a paper lantern glow"),
        P("green_lotus_drake", "Lotus Drake", "drake", "Mythic", "any", "#3FBF9A", "#FF9CC2", "#E6FFF5", ears="tufted", tail="long", extras=["wings", "leaf"], vfx="petals", prompt="a small jade dragon with lotus petal wings"),
        P("green_gosling_supreme", "Gosling Supreme", "bird", "Secret", "any", "#FFFBF2", "#FF8A1F", "#FFF6E0", tail="stub", extras=["crown", "scarf"], vfx="rainbow", prompt="a fluffy white gosling with a crown and a tiny scarf"),
    ],
    "boardwalk": [
        P("boardwalk_sand_crab", "Sand Crab", "crab", "Common", "day", "#E8B37A", "#C9834A", "#F8E2C4", prompt="a tan beach crab"),
        P("boardwalk_seagull", "Seagull", "bird", "Common", "day", "#F5F7FA", "#9AA6B5", "#FFFBF2", tail="stub", prompt="a round white seagull"),
        P("boardwalk_starfish", "Starfish", "blob", "Uncommon", "day", "#FF7F8E", "#FFB3A8", "#FFD9D2", extras=["star"], prompt="a smiling coral pink starfish"),
        P("boardwalk_hermit_crab", "Hermit Crab", "shell", "Uncommon", "day", "#E4573D", "#F4D7A6", "#FFE6C9", extras=["antennae"], prompt="a red hermit crab in a spiral shell"),
        P("boardwalk_sea_turtle", "Sea Turtle", "shell", "Rare", "day", "#2FB5A3", "#1B7F78", "#D8F7EE", tail="stub", extras=["fins"], prompt="a teal sea turtle"),
        P("boardwalk_pelican", "Pelican", "bird", "Rare", "day", "#FFFBF2", "#FFB02E", "#F3F3F3", tail="stub", extras=["beak_big"], prompt="a white pelican with a big orange beak"),
        P("boardwalk_dolphin", "Dolphin", "fish", "Epic", "day", "#6FA8DC", "#3D6FA8", "#E6F2FF", tail="fin", extras=["fins"], vfx="bubbles", prompt="a playful blue dolphin"),
        P("boardwalk_pearl_otter", "Pearl Otter", "quad", "Legendary", "day", "#F1E4D0", "#C9A77A", "#FFFBF2", ears="round", tail="long", extras=["pearl", "whiskers"], vfx="glow", prompt="a cream otter hugging a glowing pearl"),
        P("boardwalk_glow_jelly", "Glow Jelly", "hover", "Uncommon", "night", "#5CE1E6", "#B8FFF9", "#E8FFFF", extras=["tentacles"], vfx="glow", prompt="a cyan glowing jellyfish"),
        P("boardwalk_moon_crab", "Moon Crab", "crab", "Rare", "night", "#7B5BD6", "#C7B5FF", "#E9E2FF", extras=["crescent"], vfx="glow", prompt="a violet crab with a crescent mark"),
        P("boardwalk_angler", "Angler", "fish", "Epic", "night", "#2B3350", "#FFE066", "#3D4770", tail="fin", extras=["lantern"], vfx="glow", prompt="a cute dark anglerfish with a glowing lure"),
        P("boardwalk_aurora_ray", "Aurora Ray", "fish", "Legendary", "night", "#2D6CDF", "#7CFFCB", "#D6F6FF", tail="long", extras=["fins"], vfx="stardust", prompt="a manta ray shimmering with aurora colors"),
        P("boardwalk_coral_seadragon", "Coral Seadragon", "drake", "Mythic", "any", "#FF6F91", "#FFC75F", "#FFE8EC", tail="long", extras=["frills", "fins"], vfx="bubbles", prompt="a small sea dragon covered in coral frills"),
        P("boardwalk_crabby_jr", "Crabby Jr.", "crab", "Secret", "any", "#FF3B3B", "#FFD23F", "#FFE0D6", extras=["crown", "glasses"], vfx="rainbow", prompt="a tiny red boss crab with sunglasses and a crown"),
    ],
    "harbor": [
        P("harbor_wharf_mouse", "Wharf Mouse", "quad", "Common", "day", "#A9B0BA", "#7C8490", "#E9ECF0", ears="round", tail="long", prompt="a small gray mouse"),
        P("harbor_sardine", "Sardine", "fish", "Common", "day", "#C7D3E0", "#7F93AB", "#F2F6FA", tail="fin", prompt="a shiny silver sardine"),
        P("harbor_seal", "Harbor Seal", "fish", "Uncommon", "day", "#8D99A6", "#5E6A78", "#DDE3EA", tail="fin", extras=["whiskers", "spots"], prompt="a round gray spotted seal"),
        P("harbor_puffin", "Puffin", "bird", "Uncommon", "day", "#22262E", "#FF7A1A", "#FFFBF2", tail="stub", extras=["beak_big"], prompt="a puffin with an orange beak"),
        P("harbor_otter", "Otter", "quad", "Rare", "day", "#8B5E3C", "#5E3D25", "#E8D3B9", ears="round", tail="long", extras=["whiskers"], prompt="a brown river otter"),
        P("harbor_penguin", "Penguin", "bird", "Rare", "day", "#1F2530", "#FFB02E", "#FFFBF2", tail="stub", extras=["scarf"], prompt="a penguin wearing a scarf"),
        P("harbor_octopus", "Octopus", "blob", "Epic", "day", "#9B5DE5", "#6A3FB5", "#E6D4FF", extras=["tentacles"], vfx="bubbles", prompt="a purple octopus with curly arms"),
        P("harbor_admiral_parrot", "Admiral Parrot", "bird", "Legendary", "day", "#E63946", "#2A9DF4", "#FFD166", tail="fan", extras=["cap", "badge"], vfx="sparkle", prompt="a red parrot wearing an admiral cap"),
        P("harbor_ink_squid", "Ink Squid", "blob", "Uncommon", "night", "#8C2F39", "#461220", "#F1C0C8", extras=["tentacles"], prompt="a dark red squid"),
        P("harbor_foghorn_owl", "Foghorn Owl", "bird", "Rare", "night", "#7D8794", "#4B5563", "#E5E9EE", ears="tufted", tail="stub", prompt="a gray owl with big eyes"),
        P("harbor_phantom_shark", "Phantom Shark", "fish", "Epic", "night", "#9FE8E0", "#4FB8B0", "#E9FFFD", tail="fin", extras=["fins"], vfx="glow", prompt="a pale teal ghostly baby shark"),
        P("harbor_beacon_narwhal", "Beacon Narwhal", "fish", "Legendary", "night", "#EAF4FF", "#6FB1FF", "#FFFBF2", tail="fin", extras=["horn"], vfx="glow", prompt="a white narwhal with a glowing horn"),
        P("harbor_kraken_kid", "Kraken Kid", "blob", "Mythic", "any", "#1FA89A", "#FFD23F", "#C9FFF5", extras=["tentacles", "crown"], vfx="bubbles", prompt="a teal baby kraken wearing a gold crown"),
        P("harbor_walrus_pup", "Walrus Pup", "fish", "Secret", "any", "#B07A56", "#FFFBF2", "#F1D9C4", tail="fin", extras=["tusks", "cap", "whiskers"], vfx="rainbow", prompt="a baby walrus in a captain hat"),
    ],
    "downtown": [
        P("downtown_pigeon", "Pigeon", "bird", "Common", "day", "#8E99A8", "#5B6B8C", "#DCE2EA", tail="stub", prompt="a plump gray city pigeon"),
        P("downtown_sparrow", "Sparrow", "bird", "Common", "day", "#A9774B", "#6B4A2E", "#EFE2D0", tail="stub", prompt="a small brown sparrow"),
        P("downtown_alley_cat", "Alley Cat", "quad", "Uncommon", "day", "#F29B38", "#C06A12", "#FFE3BF", ears="pointy", tail="long", extras=["stripes", "whiskers"], prompt="an orange tabby cat"),
        P("downtown_pug", "Pug", "quad", "Uncommon", "day", "#E3C08D", "#3B2F2A", "#F6E4C8", ears="floppy", tail="curl", extras=["mask"], prompt="a fawn pug with a black face"),
        P("downtown_raccoon", "Raccoon", "quad", "Rare", "day", "#8C929B", "#2E3138", "#E4E7EB", ears="round", tail="bushy", extras=["mask", "stripes"], prompt="a gray raccoon with a striped tail"),
        P("downtown_corgi", "Corgi", "quad", "Rare", "day", "#F2A65A", "#FFFBF2", "#FFF4E6", ears="pointy", tail="stub", prompt="an orange and white corgi"),
        P("downtown_city_falcon", "City Falcon", "bird", "Epic", "day", "#56657A", "#2D3748", "#F1E9D8", tail="fan", extras=["mask"], vfx="sparkle", prompt="a sleek slate falcon"),
        P("downtown_penthouse_poodle", "Penthouse Poodle", "quad", "Legendary", "day", "#FFFBF2", "#F7C6D9", "#FFF7FB", ears="floppy", tail="stub", extras=["crown", "collar"], vfx="sparkle", prompt="a fluffy white poodle with a jeweled collar"),
        P("downtown_bat", "Bat", "hover", "Uncommon", "night", "#4B3F72", "#2B2244", "#C9BEEB", ears="pointy", extras=["wings"], prompt="a small purple bat"),
        P("downtown_subway_possum", "Subway Possum", "quad", "Rare", "night", "#C9CED6", "#6B7280", "#FFFBF2", ears="round", tail="long", prompt="a white and gray possum"),
        P("downtown_midnight_fox", "Midnight Fox", "quad", "Epic", "night", "#1F2A44", "#FF8A3D", "#DCE6FF", ears="pointy", tail="bushy", vfx="glow", prompt="a navy city fox with orange paws"),
        P("downtown_skyline_gargoyle", "Skyline Gargoyle", "drake", "Legendary", "night", "#7C8794", "#49525E", "#C7CFD9", ears="pointy", tail="long", extras=["wings", "horns"], vfx="shadow", prompt="a friendly stone gargoyle with glowing eyes"),
        P("downtown_chrome_bulldog", "Chrome Bulldog", "quad", "Mythic", "any", "#C9D1DB", "#7F8B99", "#F2F5F8", ears="floppy", tail="stub", extras=["collar", "spikes"], vfx="sparkle", prompt="a chrome plated bulldog with a spiked collar"),
        P("downtown_tiny_tom", "Tiny Tom", "quad", "Secret", "any", "#3A3A44", "#FFD23F", "#EDEDF2", ears="pointy", tail="long", extras=["bandana", "whiskers"], vfx="rainbow", prompt="a tiny black alley kitten with a gold bandana"),
    ],
    "hills": [
        P("hills_bunny", "Bunny", "quad", "Common", "day", "#F1E7DA", "#C9A889", "#FFFBF2", ears="long", tail="stub", prompt="a soft cream bunny"),
        P("hills_chipmunk", "Chipmunk", "quad", "Common", "day", "#C68A4E", "#5E3B1E", "#F5E1C4", ears="round", tail="bushy", extras=["stripes"], prompt="a striped chipmunk"),
        P("hills_red_fox", "Red Fox", "quad", "Uncommon", "day", "#F2702E", "#FFFBF2", "#FFE9D9", ears="pointy", tail="bushy", prompt="a bright orange fox"),
        P("hills_fawn", "Fawn", "quad", "Uncommon", "day", "#C99A62", "#8A6238", "#F7E8CF", ears="pointy", tail="stub", extras=["spots"], prompt="a spotted baby deer"),
        P("hills_hedgehog", "Hedgehog", "quad", "Rare", "day", "#8B6A4A", "#F1DDBF", "#FBEFD9", ears="round", tail="none", extras=["spikes"], prompt="a round hedgehog"),
        P("hills_barn_owl", "Barn Owl", "bird", "Rare", "day", "#E9D3A8", "#B38B52", "#FFFBF2", tail="stub", extras=["mask"], prompt="a barn owl with a heart shaped face"),
        P("hills_stag", "Stag", "quad", "Epic", "day", "#9C6B3F", "#5E3F22", "#F0DFC6", ears="pointy", tail="stub", extras=["antlers"], vfx="petals", prompt="a noble stag with tall antlers"),
        P("hills_honey_bear", "Honey Bear", "quad", "Legendary", "day", "#F2B544", "#B5741A", "#FFE7A8", ears="round", tail="stub", extras=["bowtie"], vfx="glow", prompt="a golden bear cub with a honey pot"),
        P("hills_luna_moth", "Luna Moth", "hover", "Uncommon", "night", "#BFEFA8", "#7FC97A", "#F0FFE6", extras=["wings", "antennae"], vfx="glow", prompt="a pale green luna moth"),
        P("hills_badger", "Badger", "quad", "Rare", "night", "#3B3F47", "#FFFBF2", "#D9DCE1", ears="round", tail="stub", extras=["stripes"], prompt="a black and white badger"),
        P("hills_grey_wolf", "Grey Wolf", "quad", "Epic", "night", "#8C97A6", "#4B5563", "#EEF1F5", ears="pointy", tail="bushy", vfx="frost", prompt="a gray wolf pup"),
        P("hills_spirit_stag", "Spirit Stag", "quad", "Legendary", "night", "#DDF3FF", "#7CC8FF", "#FFFBF2", ears="pointy", tail="stub", extras=["antlers"], vfx="stardust", prompt="a glowing white spirit stag"),
        P("hills_emerald_lynx", "Emerald Lynx", "quad", "Mythic", "any", "#1FAF7A", "#0B6B4A", "#D6FFEF", ears="tufted", tail="stub", extras=["spots", "collar"], vfx="glow", prompt="an emerald green lynx with glowing spots"),
        P("hills_grizzly_cub", "Grizzly Cub", "quad", "Secret", "any", "#7A4F2E", "#F2C230", "#E7CFB3", ears="round", tail="stub", extras=["scarf", "leaf"], vfx="rainbow", prompt="a tiny grizzly cub with a ranger scarf"),
    ],
    "neon": [
        P("neon_pixel_pup", "Pixel Pup", "quad", "Common", "day", "#28D7FF", "#0A8FBF", "#D6F8FF", ears="floppy", tail="stub", vfx="neon", prompt="a blocky cyan pixel art puppy"),
        P("neon_byte_bunny", "Byte Bunny", "quad", "Common", "day", "#FF4FD8", "#B81F9A", "#FFD9F7", ears="long", tail="stub", vfx="neon", prompt="a magenta neon bunny"),
        P("neon_glow_gecko", "Glow Gecko", "quad", "Uncommon", "day", "#B6FF3B", "#4FBF1F", "#F0FFD1", tail="long", extras=["spots"], vfx="neon", prompt="a lime green glowing gecko"),
        P("neon_arcade_axolotl", "Arcade Axolotl", "blob", "Uncommon", "day", "#FF9ACD", "#FF4F9A", "#FFE3F1", tail="fin", extras=["frills"], vfx="neon", prompt="a pink axolotl with neon frills"),
        P("neon_synth_cat", "Synth Cat", "quad", "Rare", "day", "#8B5CF6", "#4C1D95", "#E9DDFF", ears="pointy", tail="long", extras=["headphones"], vfx="neon", prompt="a purple cat wearing headphones"),
        P("neon_laser_llama", "Laser Llama", "quad", "Rare", "day", "#FFFBF2", "#00E5FF", "#F5FBFF", ears="pointy", tail="stub", extras=["scarf"], vfx="neon", prompt="a white llama with neon stripes"),
        P("neon_robo_panda", "Robo Panda", "quad", "Epic", "day", "#F4F6F9", "#1E222B", "#DDE3EA", ears="round", tail="stub", extras=["visor"], vfx="electric", prompt="a robot panda with a glowing visor"),
        P("neon_holo_tiger", "Holo Tiger", "quad", "Legendary", "day", "#FF8A1F", "#00E5FF", "#FFF0DC", ears="round", tail="long", extras=["stripes"], vfx="neon", prompt="a holographic orange and cyan tiger cub"),
        P("neon_jelly", "Neon Jelly", "hover", "Uncommon", "night", "#FF5CA8", "#5CE1FF", "#FFE6F3", extras=["tentacles"], vfx="neon", prompt="a pink and cyan neon jellyfish"),
        P("neon_glitch_fox", "Glitch Fox", "quad", "Rare", "night", "#7C3AED", "#22D3EE", "#EDE4FF", ears="pointy", tail="bushy", vfx="electric", prompt="a violet fox with glitch pixels"),
        P("neon_vapor_shark", "Vapor Shark", "fish", "Epic", "night", "#2DD4BF", "#FF6FD8", "#E6FFFA", tail="fin", extras=["fins", "glasses"], vfx="neon", prompt="a teal and pink baby shark with sunglasses"),
        P("neon_prism_peacock", "Prism Peacock", "bird", "Legendary", "night", "#1E3A8A", "#22D3EE", "#C7D2FE", tail="fan", extras=["crown"], vfx="rainbow", prompt="a peacock with a rainbow neon tail"),
        P("neon_cyber_dragon", "Cyber Dragon", "drake", "Mythic", "any", "#12141F", "#FF2E97", "#3A3F5C", ears="pointy", tail="long", extras=["wings", "visor", "horns"], vfx="electric", prompt="a black cyber dragon with pink neon lines"),
        P("neon_lucky_kitten", "Lucky Kitten", "quad", "Secret", "any", "#FFD23F", "#E63946", "#FFF3C4", ears="pointy", tail="curl", extras=["collar", "bowtie"], vfx="rainbow", prompt="a golden lucky cat kitten waving a paw"),
    ],
    "skyport": [
        P("skyport_swift", "Swift", "bird", "Common", "day", "#27406B", "#FFFBF2", "#DCE8FA", tail="fan", prompt="a navy and white swift bird"),
        P("skyport_runway_hare", "Runway Hare", "quad", "Common", "day", "#B7BEC8", "#7A8494", "#F0F2F5", ears="long", tail="stub", extras=["goggles"], prompt="a gray hare wearing pilot goggles"),
        P("skyport_kite_hawk", "Kite Hawk", "bird", "Uncommon", "day", "#B5542A", "#6E2F14", "#F4DCC8", tail="fan", prompt="a rust colored hawk"),
        P("skyport_pilot_pup", "Pilot Pup", "quad", "Uncommon", "day", "#D9B382", "#8A5A2B", "#F7E8D0", ears="floppy", tail="stub", extras=["cap", "goggles"], prompt="a tan puppy with a pilot cap"),
        P("skyport_flying_squirrel", "Flying Squirrel", "quad", "Rare", "day", "#9A6B4B", "#F1E0CC", "#FFF5E8", ears="round", tail="bushy", extras=["wings"], prompt="a flying squirrel with glide flaps"),
        P("skyport_albatross", "Albatross", "bird", "Rare", "day", "#FFFBF2", "#2F3A4D", "#F2F5F9", tail="fan", extras=["wings"], prompt="a white albatross with wide wings"),
        P("skyport_jet_falcon", "Jet Falcon", "bird", "Epic", "day", "#C9D1DB", "#E63946", "#F5F7FA", tail="fan", extras=["goggles"], vfx="electric", prompt="a silver falcon with red jet stripes"),
        P("skyport_thunderbird", "Thunderbird", "bird", "Legendary", "day", "#2B4C9B", "#FFD23F", "#DCE6FF", tail="fan", extras=["tuft", "wings"], vfx="electric", prompt="a storm blue thunderbird crackling with lightning"),
        P("skyport_radar_bat", "Radar Bat", "hover", "Uncommon", "night", "#6B7280", "#34D399", "#E5E7EB", ears="pointy", extras=["wings", "antennae"], prompt="a gray bat with radar dish ears"),
        P("skyport_comet_moth", "Comet Moth", "hover", "Rare", "night", "#FF9F1C", "#FFE066", "#FFF3D6", extras=["wings", "antennae"], vfx="glow", prompt="an orange moth with a comet tail"),
        P("skyport_aurora_owl", "Aurora Owl", "bird", "Epic", "night", "#34D399", "#8B5CF6", "#E6FFF5", ears="tufted", tail="stub", vfx="stardust", prompt="an owl glowing green and violet"),
        P("skyport_night_griffin", "Night Griffin", "drake", "Legendary", "night", "#2A2F6B", "#FFD23F", "#C9CEFF", ears="tufted", tail="long", extras=["wings"], vfx="shadow", prompt="a small indigo griffin with gold wingtips"),
        P("skyport_mach_cheetah", "Mach Cheetah", "quad", "Mythic", "any", "#FFD23F", "#1E222B", "#FFF3C4", ears="round", tail="long", extras=["spots", "goggles"], vfx="electric", prompt="a yellow cheetah cub with jet trails"),
        P("skyport_stormchick", "Stormchick", "bird", "Secret", "any", "#3B4B8F", "#FFFBF2", "#E0E6FF", tail="stub", extras=["tuft", "scarf"], vfx="rainbow", prompt="a fluffy baby storm eagle with a lightning tuft"),
    ],
    "ember": [
        P("ember_newt", "Ember Newt", "quad", "Common", "day", "#FF5A2E", "#B32A0F", "#FFD2B8", tail="long", extras=["spots"], vfx="flame", prompt="a red orange newt"),
        P("ember_ash_rabbit", "Ash Rabbit", "quad", "Common", "day", "#4A4A52", "#FF7A2E", "#C8C8CE", ears="long", tail="stub", prompt="a charcoal rabbit with ember ear tips"),
        P("ember_lava_crab", "Lava Crab", "crab", "Uncommon", "day", "#26262C", "#FF6A1A", "#55555E", extras=["spikes"], vfx="flame", prompt="a black crab with glowing lava cracks"),
        P("ember_cinder_fox", "Cinder Fox", "quad", "Uncommon", "day", "#9B2C1F", "#FFB02E", "#FFD9C2", ears="pointy", tail="flame", vfx="flame", prompt="a dark red fox with a flame tail"),
        P("ember_magma_turtle", "Magma Turtle", "shell", "Rare", "day", "#3A3A42", "#FF7A1A", "#7A7A85", tail="stub", extras=["spikes"], vfx="flame", prompt="a basalt turtle with a magma shell"),
        P("ember_scorch_boar", "Scorch Boar", "quad", "Rare", "day", "#6B3A2A", "#FF9F1C", "#D9B8A6", ears="pointy", tail="curl", extras=["tusks"], vfx="flame", prompt="a small boar with ember tusks"),
        P("ember_salamander_king", "Salamander King", "quad", "Epic", "day", "#FF8A1F", "#FFE066", "#FFF0C9", tail="long", extras=["crown", "frills"], vfx="flame", prompt="an orange salamander wearing a crown"),
        P("ember_phoenix", "Phoenix", "bird", "Legendary", "day", "#FF3B1F", "#FFC93C", "#FFE7B3", tail="flame", extras=["tuft", "wings"], vfx="flame", prompt="a baby phoenix with flame feathers"),
        P("ember_soot_sprite", "Soot Sprite", "hover", "Uncommon", "night", "#1E1E24", "#FF7A2E", "#3A3A44", vfx="shadow", prompt="a fuzzy black soot ball with ember eyes"),
        P("ember_obsidian_wolf", "Obsidian Wolf", "quad", "Rare", "night", "#17171C", "#8B5CF6", "#4A4A57", ears="pointy", tail="bushy", vfx="shadow", prompt="a glossy black wolf pup with violet eyes"),
        P("ember_inferno_bat", "Inferno Bat", "hover", "Epic", "night", "#B3200F", "#FFB02E", "#FFD1C2", ears="pointy", extras=["wings"], vfx="flame", prompt="a red bat with burning wing edges"),
        P("ember_volcano_drake", "Volcano Drake", "drake", "Legendary", "night", "#2B2B33", "#FF5A1F", "#6A6A78", ears="pointy", tail="flame", extras=["wings", "horns"], vfx="flame", prompt="a small black dragon with magma veins"),
        P("ember_solar_lion", "Solar Lion", "quad", "Mythic", "any", "#FFC93C", "#FF6A1A", "#FFF1B8", ears="round", tail="flame", extras=["flame_mane"], vfx="flame", prompt="a golden lion cub with a mane of fire"),
        P("ember_rexling", "Rexling", "drake", "Secret", "any", "#C2371F", "#FFD23F", "#FFD9C2", tail="long", extras=["spikes", "bandana"], vfx="rainbow", prompt="a tiny lava t-rex with a bandana"),
    ],
    "cloud": [
        P("cloud_lamb", "Cloud Lamb", "quad", "Common", "day", "#FFFBF2", "#DCEBFF", "#F5FAFF", ears="floppy", tail="stub", extras=["cloud"], prompt="a lamb made of fluffy cloud wool"),
        P("cloud_sun_finch", "Sun Finch", "bird", "Common", "day", "#FFE066", "#FF9F1C", "#FFF8D6", tail="stub", vfx="glow", prompt="a glowing yellow finch"),
        P("cloud_sky_bunny", "Sky Bunny", "quad", "Uncommon", "day", "#BFE3FF", "#FFFBF2", "#EAF6FF", ears="long", tail="stub", extras=["cloud"], prompt="a pale blue bunny with a cloud tail"),
        P("cloud_rainbow_koi", "Rainbow Koi", "fish", "Uncommon", "day", "#FF8FB1", "#7CFFCB", "#FFF3F8", tail="fan", vfx="rainbow", prompt="a floating koi with rainbow scales"),
        P("cloud_halo_kitten", "Halo Kitten", "quad", "Rare", "day", "#FFFBF2", "#FFD86B", "#FFFBEB", ears="pointy", tail="long", extras=["halo"], vfx="sparkle", prompt="a white kitten with a golden halo"),
        P("cloud_wind_fox", "Wind Fox", "quad", "Rare", "day", "#B8F2E6", "#5EC4B6", "#F0FFFB", ears="pointy", tail="bushy", extras=["scarf"], vfx="sparkle", prompt="a mint green fox with swirling fur"),
        P("cloud_pegasus", "Pegasus", "quad", "Epic", "day", "#FFFBF2", "#C4B5FD", "#F8F5FF", ears="pointy", tail="long", extras=["wings", "mane"], vfx="rainbow", prompt="a white pegasus foal with a rainbow mane"),
        P("cloud_starlight_unicorn", "Starlight Unicorn", "quad", "Legendary", "day", "#F5EEFF", "#B28DFF", "#FFFBF2", ears="pointy", tail="long", extras=["horn", "mane", "star"], vfx="stardust", prompt="a lavender unicorn foal sparkling with stars"),
        P("cloud_twinkle_bat", "Twinkle Bat", "hover", "Uncommon", "night", "#1E2A5A", "#FFE066", "#C7D2FE", ears="pointy", extras=["wings", "star"], vfx="sparkle", prompt="a navy bat dotted with tiny stars"),
        P("cloud_moon_rabbit", "Moon Rabbit", "quad", "Rare", "night", "#DDE3F0", "#9AA6C4", "#FFFBF2", ears="long", tail="stub", extras=["crescent"], vfx="glow", prompt="a silver rabbit with a crescent moon mark"),
        P("cloud_nebula_cat", "Nebula Cat", "quad", "Epic", "night", "#3B1F6B", "#FF6FD8", "#C9B8FF", ears="pointy", tail="long", extras=["star"], vfx="stardust", prompt="a deep purple cat with galaxy fur"),
        P("cloud_comet_whale", "Comet Whale", "fish", "Legendary", "night", "#1F3A6B", "#5CE1E6", "#D6ECFF", tail="fin", extras=["fins", "star"], vfx="stardust", prompt="a small navy whale trailing comet dust"),
        P("cloud_celestial_dragon", "Celestial Dragon", "drake", "Mythic", "any", "#FFFBF2", "#FFD86B", "#FFF8E1", ears="tufted", tail="long", extras=["wings", "halo", "horns"], vfx="stardust", prompt="a white and gold dragon with a halo"),
        P("cloud_whalelet", "Whalelet", "fish", "Secret", "any", "#8FD3FF", "#FFFBF2", "#EAF7FF", tail="fin", extras=["cloud", "crown", "fins"], vfx="rainbow", prompt="a baby sky whale wearing a cloud crown"),
    ],
}

# Special pets. Source says how they are obtained. Scales=True means income uses the owner's best district.
def S(pid, name, rig, rarity, source, body, accent, belly, ears="none", tail="none", extras=(), vfx="none", prompt="", bonded=True, paid=False):
    d = P(pid, name, rig, rarity, "any", body, accent, belly, ears, tail, extras, vfx, prompt)
    d.update({"Source": source, "Scales": True, "Bonded": bonded, "PaidSource": paid})
    return d


SPECIAL_PETS = [
    # Royal Egg (paid random item)
    S("royal_corgi", "Royal Corgi", "quad", "Rare", "royal_egg", "#F2A65A", "#7B2CBF", "#FFF4E6", "pointy", "stub", ["crown"], "sparkle", "a corgi in a purple royal cape", bonded=False, paid=True),
    S("royal_velvet_cat", "Velvet Cat", "quad", "Rare", "royal_egg", "#5A189A", "#FFD23F", "#E0C3FC", "pointy", "long", ["collar"], "sparkle", "a velvet purple cat with a gold collar", bonded=False, paid=True),
    S("royal_crown_swan", "Crown Swan", "bird", "Epic", "royal_egg", "#FFFBF2", "#FFD23F", "#FFF9E0", "none", "fan", ["crown"], "sparkle", "a white swan with a golden crown", bonded=False, paid=True),
    S("royal_gem_tortoise", "Gem Tortoise", "shell", "Epic", "royal_egg", "#2EC4B6", "#FF6B6B", "#CBF3F0", "none", "stub", ["spikes"], "sparkle", "a tortoise with gemstones on its shell", bonded=False, paid=True),
    S("royal_king_lion", "King Lion", "quad", "Legendary", "royal_egg", "#F4B942", "#9D4EDD", "#FFE8A3", "round", "long", ["mane", "crown"], "glow", "a lion cub king with a purple cape", bonded=False, paid=True),
    S("royal_diamond_dragon", "Diamond Dragon", "drake", "Mythic", "royal_egg", "#BDE0FE", "#FFFBF2", "#EAF6FF", "pointy", "long", ["wings", "horns", "crown"], "sparkle", "a crystal blue dragon made of diamond facets", bonded=False, paid=True),
    # Festival Egg (launch event; tokens or Robux)
    S("festival_confetti_pup", "Confetti Pup", "quad", "Rare", "festival_egg", "#FF6B6B", "#FFD93D", "#FFF0F0", "floppy", "stub", ["confetti"], "sparkle", "a puppy covered in confetti", bonded=False, paid=False),
    S("festival_balloon_bear", "Balloon Bear", "quad", "Epic", "festival_egg", "#4D96FF", "#FF6B6B", "#DCEBFF", "round", "stub", ["balloon"], "sparkle", "a blue bear holding a red balloon", bonded=False, paid=False),
    S("festival_parade_peacock", "Parade Peacock", "bird", "Epic", "festival_egg", "#6BCB77", "#FFD93D", "#E8FBEA", "none", "fan", ["crown"], "sparkle", "a green peacock with a parade ribbon tail", bonded=False, paid=False),
    S("festival_firework_fox", "Firework Fox", "quad", "Legendary", "festival_egg", "#FF4D6D", "#FFD23F", "#FFE3EA", "pointy", "bushy", ["star"], "stardust", "a fox with a tail like a firework burst", bonded=False, paid=False),
    S("festival_mayor_mallard", "Mayor Mallard", "bird", "Mythic", "festival_egg", "#1F8A4C", "#FFD23F", "#EDE3D0", "none", "stub", ["cap", "bowtie", "badge"], "sparkle", "a mallard duck in a top hat with a mayor sash", bonded=False, paid=False),
    # Guardian Egg (Boss Tokens from Guardian Rampage)
    S("guardian_pup", "Guardian Pup", "quad", "Epic", "guardian_egg", "#4B5563", "#FFD23F", "#E5E7EB", "pointy", "stub", ["helmet"], "glow", "a puppy in a tiny knight helmet", bonded=False, paid=False),
    S("guardian_honk_knight", "Honk Knight", "bird", "Legendary", "guardian_egg", "#FFFBF2", "#9CA3AF", "#F9FAFB", "none", "stub", ["helmet", "badge"], "glow", "a goose in shining knight armor", bonded=False, paid=False),
    S("guardian_titan_tamer", "Titan Tamer", "drake", "Mythic", "guardian_egg", "#374151", "#F59E0B", "#D1D5DB", "pointy", "long", ["wings", "horns", "helmet"], "electric", "an armored dragon with a gold visor", bonded=False, paid=False),
    # Direct rewards (bonded)
    S("starter_lucky_hatchling", "Lucky Hatchling", "bird", "Legendary", "starter_pack", "#7CFFCB", "#FFD23F", "#EFFFF8", "none", "stub", ["tuft", "star"], "sparkle", "a mint green chick still wearing its eggshell hat", paid=True),
    S("member_key_keeper", "Key Keeper", "quad", "Mythic", "membership", "#FFD23F", "#1E222B", "#FFF3C4", "pointy", "bushy", ["key", "collar"], "glow", "a golden fox carrying a large key", paid=True),
    S("season_scout_beagle", "Scout Beagle", "quad", "Rare", "season_free", "#C68A4E", "#FFFBF2", "#F5E1C4", "floppy", "long", ["bandana"], "none", "a beagle with a scout bandana"),
    S("season_captain_capybara", "Captain Capybara", "quad", "Legendary", "season_premium", "#A9744F", "#2A9DF4", "#E8D3B9", "round", "none", ["cap"], "sparkle", "a relaxed capybara in a captain hat", paid=True),
    S("season_opal_phoenix", "Opal Phoenix", "bird", "Mythic", "season_premium", "#B8F2E6", "#FF8FB1", "#F0FFFB", "none", "flame", ["tuft", "wings"], "rainbow", "a phoenix with shimmering opal feathers", paid=True),
    S("index_archivist_owl", "Archivist Owl", "bird", "Epic", "index_half", "#8B6A4A", "#F1DDBF", "#FBEFD9", "tufted", "stub", ["glasses"], "none", "an owl with round reading glasses"),
    S("index_curator_cat", "Curator Cat", "quad", "Legendary", "index_full", "#2B2B33", "#FFD23F", "#EDEDF2", "pointy", "long", ["bowtie", "glasses"], "sparkle", "a black cat in a bow tie holding a tiny trophy"),
    S("daily_sunny_sloth", "Sunny Sloth", "quad", "Epic", "daily_streak", "#C9A77A", "#FFD23F", "#F1E4D0", "round", "none", ["glasses"], "glow", "a smiling sloth with sunglasses"),
    S("group_buddy_bee", "Buddy Bee", "hover", "Rare", "group_join", "#FFD23F", "#1E222B", "#FFF3C4", "none", "none", ["wings", "antennae", "stripes"], "none", "a round friendly bumblebee"),
    # Role mastery pets (bonded)
    S("role_parcel_pigeon", "Parcel Pigeon", "bird", "Rare", "role_courier", "#8E99A8", "#FF7A1A", "#DCE2EA", "none", "stub", ["cap", "parcel"], "none", "a pigeon carrying a small parcel"),
    S("role_meter_mouse", "Meter Mouse", "quad", "Rare", "role_cabbie", "#FFD23F", "#1E222B", "#FFF3C4", "round", "long", ["cap", "meter"], "none", "a yellow mouse in a taxi cap"),
    S("role_shelter_mutt", "Shelter Mutt", "quad", "Rare", "role_rescuer", "#B5895A", "#FFFBF2", "#F2E2CC", "floppy", "long", ["bandana"], "none", "a scruffy happy rescue dog"),
    S("role_turbo_tortoise", "Turbo Tortoise", "shell", "Rare", "role_racer", "#3FBF7A", "#E63946", "#DFF7EA", "none", "stub", ["helmet", "stripes"], "electric", "a tortoise with a racing helmet"),
    S("role_k9_buddy", "K-9 Buddy", "quad", "Rare", "role_patrol", "#3B4B63", "#FFD23F", "#DCE3EC", "pointy", "long", ["badge", "collar"], "none", "a patrol puppy with a shiny badge"),
    S("role_sneaky_ferret", "Sneaky Ferret", "quad", "Rare", "role_rascal", "#6B5B4A", "#1E222B", "#EADFD2", "round", "long", ["mask"], "none", "a ferret with a dark eye mask"),
]

# Finish: name, mult, hatchChancePercent, look
FINISHES = [
    ("Normal", 1, None, "default colors"),
    ("Gold", 2, 2.0, "all body colors replaced by gold with a soft reflectance"),
    ("Diamond", 4, 0.2, "pale blue faceted glass look with sparkle particles"),
    ("Rainbow", 8, 0.02, "animated hue cycle across body with a rainbow trail"),
]
FUSE_COUNT = 3

# Size: name, mult, chancePercent, scale
SIZES = [
    ("Regular", 1.0, None, 1.0),
    ("Big", 1.5, 4.0, 1.35),
    ("Huge", 3.0, 0.3, 1.9),
]

# Aura: id, name, bonus. Which weather or city event grants an aura is set on that weather or event row in data_systems.py.
AURAS = [
    ("sunkissed", "Sunkissed", 0.25),
    ("misty", "Misty", 0.25),
    ("stormcharged", "Stormcharged", 0.5),
    ("stardust", "Stardust", 0.75),
    ("aurora", "Aurora", 1.0),
]
MAX_AURAS_PER_PET = 2
