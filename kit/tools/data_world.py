"""World layout for Hatch Bay. X is east, Z is south (north is -Z), Y is up. Units are studs."""
import math

WORLD = {
    "GroundY": 0,
    "WaterY": -5,
    "SeaFloorY": -40,
    "Bounds": {"MinX": -2100, "MaxX": 2800, "MinZ": -1750, "MaxZ": 1750},
    "LoopCenter": [0, 0],
    "ParkRadius": 150,
    "RingRoadRadius": 182,
    "RingRoadWidth": 44,
    "PlotInnerRadius": 226,
    "PlotDepth": 150,
    "PlotFrontWidth": 96,
    "PlotCount": 12,
    "BoulevardWidth": 48,
    "StreetWidth": 44,
    "SidewalkWidth": 10,
    "LaneWidth": 16,
    "BlockLampSpacing": 60,
    "TreeSpacing": 36,
    "CurbHeight": 1,
    "MedianWidth": 8,
    "HabitatWallHeight": 3,
    "SpawnHeightOffset": 4,
    "ShoulderWidth": 6,
    "BoulevardShoulderWidth": 4,
    "FloorHeight": 12,
    "BankSlope": 1.0,
    "ShoreSkirtStuds": 12,
    "ShoreSkirtDepthStuds": 3,
    "CurbCornerRadius": 10,
    "DeckSeamMaxStuds": 0.2,
    "RoadCutMarginStuds": 6,
    "PadMarginStuds": 8,
    "HillBendRadius": 40,
    "RingSegmentMaxDeg": 12,
    "MarkingThicknessStuds": 0.1,
    "FunShortcutsMin": 6,
    "DealershipTurntables": 6,
    "HeightCheckToleranceStuds": 3,
    "HeightCheckMathToleranceStuds": 0.01,
    "ProxyInsetStuds": 20,
    # Where the Cloud Slide sets a returning player down: on the runway, west of the cloud gate, clear of the cradle.
    "SkyReturn": {"Position": [1830, -1320], "FacingDeg": 270},
}

# Plot local frame: origin at the plot's FrontCenter on the ground, +X to the right when you face the home from the street,
# +Z from the street into the plot (0 at the sidewalk edge, PlotDepth at the back fence). Rect is [minX, minZ, maxX, maxZ].
PLOT_LAYOUT = {
    "Driveway": [-46, 0, -22, 58],
    "GarageDoor": [-46, 58, -22, 60],
    "ShowcaseYard": [-10, 6, 46, 46],
    "ShowcaseStandSpacing": 12,
    "ShowcaseStandsPerRow": 4,
    "Porch": [-18, 48, 46, 60],
    "House": [-46, 60, 46, 132],
    "Backyard": [-46, 132, 46, 150],
    "FrontGate": [0, 2],
    "GateLockButton": [6, 3],
    "Mailbox": [-16, 3],
    "HomeSign": [34, 4],
    "Doormat": [14, 57],
    "SpawnPoint": [14, 40],
    "PathFromGate": [[0, 2], [0, 44], [14, 57]],
}

PLOT_QUADRANT_ANGLES_DEG = [19.75, 45.0, 70.25]
PLOT_ANGLES_DEG = [q * 90 + a for q in range(4) for a in PLOT_QUADRANT_ANGLES_DEG]


def plots():
    r_mid = WORLD["PlotInnerRadius"] + WORLD["PlotDepth"] / 2
    r_front = WORLD["PlotInnerRadius"]
    out = []
    for i, a in enumerate(PLOT_ANGLES_DEG, start=1):
        t = math.radians(a)
        cx, cz = r_mid * math.sin(t), -r_mid * math.cos(t)
        fx, fz = r_front * math.sin(t), -r_front * math.cos(t)
        out.append({
            "Index": i,
            "AngleDeg": a,
            "Center": [round(cx, 1), round(cz, 1)],
            "FrontCenter": [round(fx, 1), round(fz, 1)],
            "FacingDeg": round((a + 180) % 360, 1),
            "Width": WORLD["PlotFrontWidth"],
            "Depth": WORLD["PlotDepth"],
        })
    return out


# Zones for location detection and district music. Shape is rect [minX, minZ, maxX, maxZ] or circle [x, z, r].
# Test them in this order. The first zone that holds the point wins. A point in no zone keeps the zone the player was in before.
ZONES = [
    {"Id": "green", "Name": "The Green", "Shape": "circle", "Circle": [0, 0, 150], "MinY": -20, "MaxY": 120},
    {"Id": "loop", "Name": "Sunset Loop", "Shape": "rect", "Rect": [-456, -456, 456, 456], "MinY": -20, "MaxY": 200},
    {"Id": "hills", "Name": "Uptown Hills", "Shape": "rect", "Rect": [-2100, -1700, -800, -640], "MinY": -40, "MaxY": 420},
    {"Id": "downtown", "Name": "Downtown", "Shape": "rect", "Rect": [-830, -1200, 504, -504], "MinY": -20, "MaxY": 500},
    {"Id": "neon", "Name": "Neon Arcade", "Shape": "circle", "Circle": [-1500, 1200, 420], "MinY": -40, "MaxY": 400},
    {"Id": "boardwalk", "Name": "Boardwalk Beach", "Shape": "rect", "Rect": [-1180, 504, 1180, 1120], "MinY": -40, "MaxY": 200},
    {"Id": "harbor", "Name": "Harbor Docks", "Shape": "rect", "Rect": [504, -750, 1270, 504], "MinY": -40, "MaxY": 300},
    {"Id": "westside", "Name": "Westside", "Shape": "rect", "Rect": [-1240, -504, -504, 504], "MinY": -40, "MaxY": 300},
    {"Id": "skyport", "Name": "Skyport", "Shape": "rect", "Rect": [1040, -1480, 1980, -920], "MinY": -40, "MaxY": 300},
    {"Id": "ember", "Name": "Ember Isle", "Shape": "circle", "Circle": [1700, 1150, 500], "MinY": -40, "MaxY": 500},
    {"Id": "cloud", "Name": "Cloud Garden", "Shape": "circle", "Circle": [2400, -1320, 340], "MinY": 560, "MaxY": 900},
]

# Land. The ground height at a point is the highest value any entry gives there (04-WORLD.md section 4 has the exact rule).
# rect: flat at Y inside the rounded rectangle. With SlopeToY the surface is a straight ramp: Y on the side opposite SlopeLowSide, SlopeToY on SlopeLowSide.
# circle: flat at Y. mound: TopY inside TopRadius, a straight slope down to Y at the circle's radius.
# cone: a straight flank from Y at the circle's radius toward PeakY at the center; inside CraterRadius the ground is flat at CraterY.
# Edge says how the land ends: shore (a skirt into the water), seawall (a straight wall), bank (falls away at World.BankSlope).
# Floating entries are not ground: they are built from parts at Y.
LAND = [
    {"Id": "main_west", "Shape": "rect", "Rect": [-1200, -1190, 560, 560], "Y": 0, "CornerRadius": 60, "Edge": "shore", "Material": "Grass"},
    {"Id": "main_east", "Shape": "rect", "Rect": [440, -620, 1200, 560], "Y": 0, "CornerRadius": 100, "Edge": "shore", "SeaWallSides": ["east"], "Material": "Grass"},
    {"Id": "beach", "Shape": "rect", "Rect": [-1200, 560, 1200, 790], "Y": 0, "SlopeToY": -6, "SlopeLowSide": "south", "Edge": "shore", "Material": "Sand"},
    {"Id": "tide_pool_spit", "Shape": "circle", "Circle": [-620, 720, 120], "Y": -1, "Edge": "shore", "Material": "Rock"},
    {"Id": "lighthouse_rock", "Shape": "circle", "Circle": [1190, -670, 60], "Y": 6, "Edge": "shore", "Material": "Rock"},
    {"Id": "hills_slope", "Shape": "rect", "Rect": [-1360, -1190, -800, -640], "Y": 140, "SlopeToY": 0, "SlopeLowSide": "east", "Edge": "bank", "Material": "Grass"},
    {"Id": "hills_plateau", "Shape": "rect", "Rect": [-1950, -1550, -1360, -640], "Y": 140, "CornerRadius": 120, "Edge": "bank", "Material": "Grass"},
    {"Id": "observatory_knoll", "Shape": "mound", "Circle": [-1790, -960, 135], "Y": 140, "TopY": 200, "TopRadius": 80, "Material": "Grass"},
    {"Id": "neon_isle", "Shape": "circle", "Circle": [-1500, 1200, 390], "Y": 0, "Edge": "seawall", "Material": "Pavement"},
    {"Id": "skyport_isle", "Shape": "rect", "Rect": [1060, -1470, 1960, -930], "Y": 0, "CornerRadius": 80, "Edge": "seawall", "Material": "Pavement"},
    {"Id": "ember_isle", "Shape": "circle", "Circle": [1700, 1150, 470], "Y": 0, "Edge": "shore", "Material": "Basalt"},
    {"Id": "ember_cone", "Shape": "cone", "Circle": [1700, 1150, 360], "Y": 0, "PeakY": 245, "CraterRadius": 120, "CraterY": 130, "Material": "Basalt"},
    {"Id": "cloud_main", "Shape": "circle", "Circle": [2400, -1320, 200], "Y": 650, "Floating": True, "Material": "Cloud"},
    {"Id": "cloud_islet_1", "Shape": "circle", "Circle": [2494, -1578, 40], "Y": 656, "Floating": True, "Material": "Cloud"},
    {"Id": "cloud_islet_2", "Shape": "circle", "Circle": [2675, -1320, 40], "Y": 662, "Floating": True, "Material": "Cloud"},
    {"Id": "cloud_islet_3", "Shape": "circle", "Circle": [2538, -1082, 40], "Y": 644, "Floating": True, "Material": "Cloud"},
    {"Id": "cloud_islet_4", "Shape": "circle", "Circle": [2263, -1082, 40], "Y": 650, "Floating": True, "Material": "Cloud"},
    {"Id": "cloud_islet_5", "Shape": "circle", "Circle": [2263, -1558, 40], "Y": 668, "Floating": True, "Material": "Cloud"},
]

# Roads. Kind: ring, boulevard, street, hill, bridge, spiral, runway, pier, rail, link. Points are [x, z] or [x, z, y].
# Cross sections by kind are in 04-WORLD.md section 5.
ROADS = [
    {"Id": "sunset_loop", "Name": "Sunset Loop", "Kind": "ring", "Center": [0, 0], "Radius": 182, "Width": 44},
    {"Id": "loop_ave_n", "Name": "Main Street", "Kind": "street", "Points": [[0, -204], [0, -456]], "Width": 44},
    {"Id": "loop_ave_e", "Name": "Pier Road", "Kind": "street", "Points": [[204, 0], [456, 0]], "Width": 44},
    {"Id": "loop_ave_s", "Name": "Beach Walk", "Kind": "street", "Points": [[0, 204], [0, 456]], "Width": 44},
    {"Id": "loop_ave_w", "Name": "Market Row", "Kind": "street", "Points": [[-204, 0], [-456, 0]], "Width": 44},
    {"Id": "north_blvd", "Name": "North Boulevard", "Kind": "boulevard", "Points": [[-1100, -480], [1100, -480]], "Width": 48},
    {"Id": "ocean_drive", "Name": "Ocean Drive", "Kind": "boulevard", "Points": [[-1100, 480], [1100, 480]], "Width": 48},
    {"Id": "west_ave", "Name": "West Avenue", "Kind": "boulevard", "Points": [[-480, -1140], [-480, 480]], "Width": 48},
    {"Id": "east_ave", "Name": "East Avenue", "Kind": "boulevard", "Points": [[480, -1140], [480, 480]], "Width": 48},
    {"Id": "market_st", "Name": "Market Street", "Kind": "street", "Points": [[-480, -700], [480, -700]], "Width": 44},
    {"Id": "civic_st", "Name": "Civic Street", "Kind": "street", "Points": [[-480, -920], [480, -920]], "Width": 44},
    {"Id": "shoreline_dr", "Name": "Shoreline Drive", "Kind": "street", "Points": [[-480, -1140], [540, -1140]], "Width": 44},
    {"Id": "second_ave", "Name": "2nd Avenue", "Kind": "street", "Points": [[-240, -1140], [-240, -480]], "Width": 44},
    {"Id": "main_st", "Name": "Main Street", "Kind": "street", "Points": [[0, -920], [0, -480]], "Width": 44},
    {"Id": "fourth_ave", "Name": "4th Avenue", "Kind": "street", "Points": [[240, -1140], [240, -480]], "Width": 44},
    {"Id": "dock_rd", "Name": "Dock Road", "Kind": "street", "Points": [[800, -480], [800, 480]], "Width": 44},
    {"Id": "pier_rd", "Name": "Pier Road", "Kind": "street", "Points": [[480, 0], [1100, 0]], "Width": 44},
    {"Id": "quay_rd", "Name": "Quay Road", "Kind": "street", "Points": [[1100, -480], [1100, 480]], "Width": 44},
    {"Id": "marina_rd", "Name": "Marina Road", "Kind": "street", "Points": [[-800, -480], [-800, 480]], "Width": 44},
    {"Id": "market_row", "Name": "Market Row", "Kind": "street", "Points": [[-1100, 0], [-480, 0]], "Width": 44},
    {"Id": "coast_rd", "Name": "Coast Road", "Kind": "street", "Points": [[-1100, -480], [-1100, 480]], "Width": 44},
    {"Id": "hill_rd", "Name": "Redwood Road", "Kind": "hill", "Width": 40,
     "Points": [[-800, -504, 0], [-800, -640, 0], [-1080, -1080, 70], [-1360, -800, 140], [-1500, -1000, 140], [-1700, -1100, 140], [-1640, -1160, 140]]},
    {"Id": "neon_causeway", "Name": "Neon Causeway", "Kind": "bridge", "Width": 40,
     "Points": [[-1100, 504, 0], [-1130, 600, 14], [-1260, 880, 14], [-1332, 1028, 0]]},
    {"Id": "neon_ring", "Name": "Arcade Loop", "Kind": "ring", "Center": [-1500, 1200], "Radius": 230, "Width": 40},
    {"Id": "skyport_bridge", "Name": "Skyport Bridge", "Kind": "bridge", "Width": 44,
     "Points": [[540, -1140, 0], [700, -1140, 18], [960, -1140, 18], [1080, -1140, 0]]},
    {"Id": "terminal_rd", "Name": "Terminal Road", "Kind": "street", "Points": [[1080, -1140], [1780, -1140]], "Width": 44},
    {"Id": "runway", "Name": "Runway 9", "Kind": "runway", "Points": [[1120, -1320], [1900, -1320]], "Width": 90},
    {"Id": "runway_link", "Name": "Taxiway", "Kind": "runway", "Points": [[1780, -1140], [1780, -1320]], "Width": 44},
    {"Id": "ember_bridge", "Name": "Ember Bridge", "Kind": "bridge", "Width": 40,
     "Points": [[1100, 504, 0], [1157, 569, 14], [1360, 802, 14], [1417, 867, 0]]},
    {"Id": "ember_landing", "Name": "Landing Road", "Kind": "link", "Points": [[1417, 867], [1445, 895]], "Width": 40},
    {"Id": "ember_spiral", "Name": "Caldera Road", "Kind": "spiral", "Center": [1700, 1150], "StartRadius": 360, "EndRadius": 140, "Turns": 1.75,
     "StartBearingDeg": 315, "Clockwise": True, "StartY": 0, "EndY": 150, "Width": 36},
    {"Id": "pier", "Name": "Bay Pier", "Kind": "pier", "Points": [[0, 504, 0], [0, 566, 0], [0, 650, 10], [0, 935, 10]], "Width": 44},
    {"Id": "cloud_rail", "Name": "Sky Launch", "Kind": "rail", "Points": [[1900, -1320, 0], [2030, -1320, 160], [2130, -1320, 560], [2180, -1320, 680], [2215, -1320, 650]], "Width": 30},
]

# Habitats where eggs spawn. Center [x, z], Y, radius, nest count.
HABITATS = [
    {"District": "green", "Name": "Lily Pond", "Center": [0, 0], "Y": 0, "Radius": 70, "Nests": 8, "Look": "round pond, lily pads, reeds, stepping stones, a small island with the nest tree"},
    {"District": "boardwalk", "Name": "Tide Pools", "Center": [-620, 720], "Y": -1, "Radius": 90, "Nests": 8, "Look": "rock shelf with shallow pools, shells, driftwood, a wrecked rowboat"},
    {"District": "harbor", "Name": "Dock 9", "Center": [940, 180], "Y": 0, "Radius": 100, "Nests": 8, "Look": "container maze two high, pallets, nets, buoys, a forklift"},
    {"District": "downtown", "Name": "Skyline Garden", "Center": [-360, -810], "Y": 96, "Radius": 64, "Nests": 8, "Look": "rooftop garden, planter boxes, pergola, water tank, pigeon lofts"},
    {"District": "hills", "Name": "Redwood Grove", "Center": [-1620, -1300], "Y": 140, "Radius": 110, "Nests": 10, "Look": "giant redwoods, ferns, fallen log bridge, a creek"},
    {"District": "neon", "Name": "Glow Alley", "Center": [-1585, 1300], "Y": 0, "Radius": 66, "Nests": 10, "Look": "narrow neon alleys, vending machines, arcade cabinets, hanging lanterns"},
    {"District": "skyport", "Name": "Hangar Nest", "Center": [1785, -1030], "Y": 0, "Radius": 76, "Nests": 10, "Look": "two open hangars and the yard between them, parked biplane, crates, a wind sock, catwalks"},
    {"District": "ember", "Name": "The Caldera", "Center": [1700, 1150], "Y": 130, "Radius": 110, "Nests": 10, "Look": "crater floor inside the rim cliff, lava pools, basalt columns, ember vents"},
    {"District": "cloud", "Name": "Star Nursery", "Center": [2400, -1320], "Y": 650, "Radius": 120, "Nests": 12, "Look": "cloud meadow, star trees, crystal arches, floating islets"},
]

# Speed gates. A district unlocks for good when the player owns a car at or above MinCarSpeed and has MinRank.
# The arch stands across Road at Position, Width studs wide, and is entered travelling along FacingDeg.
GATES = [
    {"District": "hills", "Position": [-800, -600], "FacingDeg": 0, "Road": "hill_rd", "Width": 40},
    {"District": "neon", "Position": [-1118, 560], "FacingDeg": 197, "Road": "neon_causeway", "Width": 40},
    {"District": "skyport", "Position": [600, -1140], "FacingDeg": 90, "Road": "skyport_bridge", "Width": 44},
    {"District": "ember", "Position": [1123, 530], "FacingDeg": 139, "Road": "ember_bridge", "Width": 40},
    {"District": "cloud", "Position": [1868, -1320], "FacingDeg": 90, "Road": "runway", "Width": 30},
]


def L(lid, name, zone, x, z, w, d, kind, floors=1, rot=0, y=0, notes="", follows=False):
    return {"Id": lid, "Name": name, "Zone": zone, "Position": [x, z], "Y": y, "Size": [w, d], "RotationDeg": rot, "Floors": floors, "Kind": kind, "FollowsTerrain": follows, "Notes": notes}


LANDMARKS = [
    # Downtown service buildings (every one has an interior counter and a door facing the nearest street)
    L("thread", "Thread", "downtown", -412, -590, 86, 150, "shop", 2, notes="clothing store, glass front on North Boulevard side, mannequin window"),
    L("tune_shop", "Tune Shop", "downtown", -308, -590, 86, 150, "shop", 1, notes="garage with two roll doors and a paint booth, cars drive in"),
    L("gym", "PowerHouse Gym", "downtown", -172, -590, 86, 150, "shop", 2, notes="glass front, eight treadmill bays inside facing the street"),
    L("egg_lab", "Egg Lab", "downtown", -68, -590, 86, 150, "shop", 2, notes="white lab with a giant egg sign, upgrade counter, egg sell hatch"),
    L("dealership", "Bayline Motors", "downtown", 120, -590, 180, 150, "showroom", 1, notes="glass showroom, a row of turntables, test drive ramp to Main Street"),
    L("job_center", "Job Center", "downtown", 360, -590, 180, 150, "depot", 1, notes="ZipDrop loading dock, BayCab stand, job board wall"),
    L("skyline_tower", "Skyline Garden Tower", "downtown", -360, -810, 150, 150, "tower", 8, notes="roof garden habitat at Y 96 with a walkway around it; a lift pad at the door and switchback ramps set into the east face, all inside the lot"),
    L("trading_plaza", "Trading Plaza", "downtown", -120, -810, 190, 170, "plaza", 0, notes="open plaza, trade kiosks, event stage, fountain"),
    L("bay_tower", "Bay Tower", "downtown", 120, -810, 110, 110, "tower", 22, notes="tallest building, VIP lounge on the roof, VIP lift"),
    L("patrol_hq", "Bay Patrol HQ", "downtown", 312, -810, 86, 150, "shop", 2, notes="blue and white station, cruiser bay"),
    L("shelter", "Paws Shelter", "downtown", 412, -810, 86, 150, "shop", 1, notes="rescue drop off, paw sign, small yard"),
    L("apartments_c1", "Harborview Apartments", "downtown", -360, -1030, 190, 170, "filler", 9, notes="three mid rise slabs"),
    L("city_hall", "City Hall", "downtown", 0, -1040, 260, 130, "civic", 3, notes="clock tower, front steps, Rank desk, Hall of Pets, leaderboards on the lawn"),
    L("museum", "Bay Museum", "downtown", 360, -1030, 190, 170, "filler", 3, notes="museum with banner columns"),
    # Loop corners
    L("corner_market", "Corner Market", "loop", 350, -350, 110, 90, "filler", 1, rot=45),
    L("playground", "Loop Playground", "loop", -350, -350, 120, 120, "park", 0),
    L("splash_park", "Splash Park", "loop", 350, 350, 120, 120, "park", 0),
    L("ball_court", "Ball Court", "loop", -350, 350, 120, 120, "park", 0),
    # Boardwalk
    L("scoops", "Scoops", "boardwalk", -170, 532, 70, 40, "kiosk", 1, notes="ice cream stand with a giant cone"),
    L("surf_shack", "Surf Shack", "boardwalk", 170, 532, 70, 40, "kiosk", 1, notes="surfboards on a rack"),
    L("bay_eye", "Bay Eye", "boardwalk", 0, 1000, 130, 130, "wheel", 0, y=10, notes="ferris wheel on the pier head: a square deck on piles the size of this lot, at the pier's height, where the pier ends; slow rotation, rideable gondolas"),
    L("raccoon_hideout", "Raccoon Hideout", "boardwalk", 0, 700, 40, 60, "hideout", 0, y=-4, notes="on the sand under the raised pier deck, between its piles, crates and stolen trinkets; reached on foot from the beach"),
    L("lifeguard_w", "Lifeguard Tower", "boardwalk", -300, 680, 20, 20, "prop", 1, follows=True, notes="on stilts in the sloping sand"),
    L("lifeguard_e", "Lifeguard Tower", "boardwalk", 300, 680, 20, 20, "prop", 1, follows=True, notes="on stilts in the sloping sand"),
    L("volleyball", "Volleyball Court", "boardwalk", 230, 640, 70, 40, "park", 0, follows=True, notes="a net and rope lines laid on the sloping sand"),
    # Harbor
    L("warehouse_a", "Warehouse A", "harbor", 640, -330, 150, 100, "filler", 2),
    L("warehouse_b", "Warehouse B", "harbor", 640, -180, 150, 100, "filler", 2),
    L("diner", "Dockside Diner", "harbor", 600, 330, 90, 70, "filler", 1, notes="retro diner, neon sign, no alcohol anywhere"),
    L("crane_n", "Gantry Crane", "harbor", 1160, -140, 40, 120, "crane", 0),
    L("crane_s", "Gantry Crane", "harbor", 1160, 120, 40, 120, "crane", 0),
    L("lighthouse", "Bay Lighthouse", "harbor", 1190, -670, 40, 40, "tower", 6, y=6, notes="red and white stripes, rotating beam at night"),
    L("ferry_terminal", "Ferry Terminal", "harbor", 1175, 330, 70, 100, "filler", 1, notes="ticket hall on the quay, a ramp to a moored ferry over the water"),
    L("fuel_depot", "Fuel Depot", "harbor", 960, -330, 130, 110, "filler", 1, notes="three round tanks"),
    # Westside
    L("westside_market", "Westside Market", "westside", -640, -250, 190, 170, "plaza", 0, notes="market stalls with striped awnings"),
    L("bay_academy", "Bay Academy", "westside", -640, 250, 220, 170, "filler", 2, notes="school front, flag, bike racks, exterior only"),
    L("kickoff_park", "Kickoff Park", "westside", -950, -250, 200, 170, "park", 0, notes="soccer pitch and bleachers"),
    L("west_apartments", "Marina Apartments", "westside", -950, 250, 200, 170, "filler", 6),
    L("marina", "Bay Marina", "westside", -1190, 60, 90, 320, "marina", 0, notes="three jetties with sailboats and a boathouse"),
    L("foothill_woods", "Foothill Woods", "downtown", -670, -870, 220, 600, "park", 0, notes="oak woods on the flat ground east of Redwood Road, a picnic clearing, a footpath"),
    L("north_shore_park", "North Shore Park", "harbor", 830, -560, 560, 90, "park", 0, notes="lawn strip, benches and kites along the water north of North Boulevard"),
    # Hills
    L("observatory", "Hilltop Observatory", "hills", -1790, -960, 110, 110, "civic", 2, y=200, notes="white dome, telescope slit, a terrace; on the knoll, reached by a stair path from Redwood Road"),
    L("lookout", "Bay Lookout", "hills", -1415, -750, 60, 60, "park", 0, y=140, notes="on the plateau rim outside the top bend of Redwood Road: railing, coin telescope, bench, a pull off"),
    L("villa_row", "Hillside Villas", "hills", -1565, -850, 150, 160, "filler", 2, y=140, notes="eight villas in two rows, terracotta roofs, driveways onto Redwood Road"),
    L("vineyard", "Terrace Vineyard", "hills", -1170, -750, 200, 140, "park", 0, y=92, notes="rows of vines on low stone terraces that step up the slope between the two legs of Redwood Road", follows=True),
    # Neon Isle (an arcade and night market district, never a club or bar)
    L("arcade_tower", "Arcade Tower", "neon", -1500, 1170, 110, 110, "tower", 12, notes="hero tower wrapped in a giant animated neon sign"),
    L("pixel_plaza", "Pixel Plaza", "neon", -1500, 1060, 160, 70, "plaza", 0, notes="light up floor tiles, giant joystick sculpture"),
    L("night_market", "Night Market", "neon", -1385, 1215, 80, 200, "plaza", 0, notes="food stalls with lanterns, noodles, bubble tea, snacks"),
    L("claw_palace", "Claw Palace", "neon", -1815, 1200, 100, 100, "shop", 2, notes="giant claw machine facade"),
    L("bay_cinema", "Bay Cinema", "neon", -1500, 1505, 150, 90, "filler", 2, notes="marquee with chasing bulbs"),
    # Skyport
    L("terminal", "Skyport Terminal", "skyport", 1400, -1060, 280, 90, "civic", 2, notes="curved roof, glass front, departures board"),
    L("control_tower", "Control Tower", "skyport", 1620, -1050, 40, 40, "tower", 9, notes="mushroom cab with green glass"),
    L("hangar_a", "Hangar A", "skyport", 1710, -1010, 110, 90, "hangar", 2),
    L("hangar_b", "Hangar B", "skyport", 1860, -1010, 110, 90, "hangar", 2),
    L("sky_launch", "Sky Launch", "skyport", 1900, -1320, 60, 60, "launcher", 0, notes="launch cradle at the runway end, the rail to Cloud Garden"),
    # Ember Isle
    L("ember_village", "Ember Village", "ember", 1330, 962, 140, 80, "filler", 1, rot=117, notes="stone huts with ember lanterns on the shore ring beside the bridge landing"),
    L("obsidian_arch", "Obsidian Arch", "ember", 1950, 940, 80, 40, "prop", 0, rot=140, y=23, follows=True, notes="natural arch that spans Caldera Road on its first turn; its feet stand on the flank each side of the road and the road passes under it"),
    # Cloud Garden
    L("sky_temple", "Sky Temple", "cloud", 2400, -1485, 80, 50, "civic", 1, y=650, notes="white gazebo with gold trim and a star lantern"),
    L("cloud_slide", "Cloud Slide", "cloud", 2225, -1320, 36, 36, "launcher", 0, y=650, notes="where the Sky Launch rail lands; the guided return glide to the runway starts here"),
]

# Skyline proxies: persistent low part count silhouettes so far districts are visible from anywhere.
# For names a landmark id or a land id. The hills proxy covers the plateau and the slope as one bluff.
PROXIES = [
    {"Id": "proxy_bay_tower", "For": "bay_tower", "MaxParts": 12},
    {"Id": "proxy_bay_eye", "For": "bay_eye", "MaxParts": 20},
    {"Id": "proxy_lighthouse", "For": "lighthouse", "MaxParts": 8},
    {"Id": "proxy_observatory", "For": "observatory", "MaxParts": 12},
    {"Id": "proxy_arcade_tower", "For": "arcade_tower", "MaxParts": 16},
    {"Id": "proxy_control_tower", "For": "control_tower", "MaxParts": 8},
    {"Id": "proxy_hills", "For": "hills_plateau", "MaxParts": 16},
    {"Id": "proxy_volcano", "For": "ember_cone", "MaxParts": 20},
    {"Id": "proxy_cloud", "For": "cloud_main", "MaxParts": 24},
]

STATIONS = [
    {"Zone": "loop", "Name": "Loop Station", "Position": [300, -300]},
    {"Zone": "downtown", "Name": "Plaza Station", "Position": [-120, -738]},
    {"Zone": "boardwalk", "Name": "Pier Station", "Position": [60, 520]},
    {"Zone": "harbor", "Name": "Dock Station", "Position": [540, 40]},
    {"Zone": "westside", "Name": "Market Station", "Position": [-540, -40]},
    {"Zone": "hills", "Name": "Lookout Station", "Position": [-1425, -800], "Y": 140},
    {"Zone": "neon", "Name": "Arcade Station", "Position": [-1270, 1000]},
    {"Zone": "skyport", "Name": "Terminal Station", "Position": [1230, -1090]},
    {"Zone": "ember", "Name": "Village Station", "Position": [1363, 867]},
    {"Zone": "cloud", "Name": "Temple Station", "Position": [2290, -1410], "Y": 650},
]

SEWER_GRATES = [[0, -198], [198, 0], [0, 198], [-198, 0], [110, -110], [-110, 110]]

# Race routes as checkpoint polylines [x, z]. Laps repeat the loop.
RACES = [
    {"Id": "loop_sprint", "Name": "Loop Sprint", "Zone": "loop", "Laps": 2, "Ring": {"Center": [0, 0], "Radius": 182}},
    {"Id": "downtown_circuit", "Name": "Downtown Circuit", "Zone": "downtown", "Laps": 1,
     "Points": [[0, -500], [0, -700], [240, -700], [240, -920], [-240, -920], [-240, -700], [0, -700], [0, -500]]},
    {"Id": "coast_run", "Name": "Coast Run", "Zone": "boardwalk", "Laps": 1, "Points": [[-1100, 480], [1100, 480]]},
    {"Id": "harbor_dash", "Name": "Harbor Dash", "Zone": "harbor", "Laps": 1,
     "Points": [[520, 0], [1100, 0], [1100, 480], [800, 480], [800, -480], [480, -480], [480, 0]]},
    {"Id": "hill_climb", "Name": "Hill Climb", "Zone": "hills", "Laps": 1,
     "Points": [[-800, -640], [-1080, -1080], [-1360, -800], [-1500, -1000], [-1700, -1100], [-1640, -1160]]},
    {"Id": "bridge_blitz", "Name": "Bridge Blitz", "Zone": "skyport", "Laps": 1, "Points": [[300, -1140], [1780, -1140], [1780, -1320], [1140, -1320]]},
]

SERVICE_POINTS = [
    {"Id": "dealership_desk", "Landmark": "dealership", "Service": "dealership"},
    {"Id": "tune_bay", "Landmark": "tune_shop", "Service": "vehicle_customize"},
    {"Id": "gym_desk", "Landmark": "gym", "Service": "treadmill_shop"},
    {"Id": "egg_lab_counter", "Landmark": "egg_lab", "Service": "upgrades_and_egg_sell"},
    {"Id": "thread_counter", "Landmark": "thread", "Service": "outfits"},
    {"Id": "job_board", "Landmark": "job_center", "Service": "jobs_and_roles"},
    {"Id": "rank_desk", "Landmark": "city_hall", "Service": "rank_and_index"},
    {"Id": "shelter_drop", "Landmark": "shelter", "Service": "rescue_drop"},
    {"Id": "patrol_desk", "Landmark": "patrol_hq", "Service": "patrol_beat"},
    {"Id": "trade_kiosk", "Landmark": "trading_plaza", "Service": "trading"},
    {"Id": "vip_lift", "Landmark": "bay_tower", "Service": "vip_lounge"},
]
