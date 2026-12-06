# kit/tools

The scripts that wrote the first version of the data in this repo. They are here so the numbers can be traced and the pacing can be rechecked. They are **reference only** once the build has started.

| File | What it does |
|---|---|
| `data_core.py`, `data_systems.py`, `data_world.py` | The design data: districts, pets, eggs, homes, vehicles, rules, rewards, monetization, theme, the world layout |
| `generate_config.py` | Checks the data and, with `--write`, writes `src/replicated/Shared/Config/*.luau`, `kit/06-CONTENT-TABLES.md`, `kit/data/test-vectors.json` and the same vectors as `src/replicated/Shared/Tests/Vectors.luau`. It also holds the reference versions of the formulas |
| `sim.py` | The pacing simulation behind `kit/07-ECONOMY.md` section 8 |
| `check_world.py` | Checks the world layout against itself (zones, roads, landmarks, habitats, gates, heights) and holds the reference version of the ground height rule of `kit/04-WORLD.md` section 4. The generator refuses to write if it finds a problem |
| `check_refs.py` | Checks that every Config key named in the kit's documents exists in the data |
| `check_shots.py` | Checks the world shot list in `kit/13-QUALITY-BAR.md` against the layout: no camera inside a building or under the ground, no sight line through a building or a hill |
| `map.py` | Draws `kit/reference/world-map.jpg` |
| `ui_boards.py` | Draws the boards in `kit/reference/ui/` |

Rules:

- **Builder: never run `generate_config.py --write`.** From your first edit, the Config modules are hand maintained and they are the truth. The generator would overwrite them from this older data.
- Running `generate_config.py` with no arguments only checks the Python data and prints counts. It changes nothing.
- `sim.py` reads the Python data, not the Luau Config. If Config prices change, the simulation no longer describes the game until the Python data is changed to match.
- Needs Python 3 with `lupa`, `matplotlib` and `Pillow`, and `rsvg-convert` for the boards. None of this is needed to build the game.
