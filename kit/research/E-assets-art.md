# E · Assets, generators and art sources for an agent-built stylized Roblox city

Research date: 2026-12-05. Labels: **MEASURED** = seen on an official Roblox page, in Roblox's own docs source (github.com/Roblox/creator-docs), or returned live by a Roblox API during this research. **STATED** = secondary source or a publisher's own claim that Roblox does not back. **UNKNOWN** = could not verify.

Access notes: devforum.roblox.com redirected every thread to `create.roblox.com/maintenance` during this session, so DevForum posts could not be read live (stored copies were used where available, and dated). These URLs were blocked by the fetch tool and are not cited: `create.roblox.com/docs/.../InsertService(.md)`, `create.roblox.com/docs/en-us/studio/texture-generator`, `create.roblox.com/docs/en-us/cloud/reference/features/assets`, `en.help.roblox.com/.../Roblox-Terms-of-Use`. Where possible the same content was read from github.com/Roblox/creator-docs (raw files), which is the source of create.roblox.com/docs.

How the Creator Store data below was measured: unauthenticated HTTP calls (no cookie, no key) to
- `GET https://apis.roblox.com/toolbox-service/v1/marketplace/10?keyword=…&num=30&creatorTargetId=1&creatorType=1` (search, returns IDs)
- `GET https://apis.roblox.com/toolbox-service/v1/items/details?assetIds=id1,id2,…` (up to 30 IDs; returns name, description, creator, `isEndorsed`, `hasScripts`, script/mesh/audio counts, triangle count, votes, `isFree`, `capabilities.shouldSandbox`)
- `GET https://apis.roblox.com/toolbox-service/v2/assets:search?searchCategoryType=Model|Audio|Decal&query=…&userId=…&maxPageSize=…&sortCategory=Top` (full results in one call)

---

## 1. Free asset packs from trusted publishers

### 1.1 Key trust signals (read these before picking any pack)

1. **`isEndorsed` is the useful trust flag; `isVerifiedCreator` is not.** MEASURED (API, 2026-12-05). In keyword sweeps of up to 90 results each for city, building, house, car, vehicle, furniture, tree, nature, pet, dog, animal, street, road, "low poly", stylized, props, lamp, bench, park, beach, boat, shop, restaurant, kitchen, chassis, truck and bus, only 12 endorsed models came back, nearly all published by the `Roblox` account (userId 1). Nearly every creator in results showed `isVerifiedCreator: true`, including a deleted group ("Content Deleted - 158552482") that has mass-uploaded "Synty" copies with scripts inside. Per the Creator Store doc, "verified" only means the account passed an age or government-ID check. Source: https://create.roblox.com/docs/production/creator-store (last updated 2026-12-01). MEASURED.
2. **Re-uploads exist.** "Low poly city Pack" (15220197111, Beacon studios.) has exactly the same triangle count (256,709) and MeshPart count (332) as the official Synty City Pack, and the API flags it `shouldSandbox: true`. MEASURED (API). Always prefer the original Roblox-published ID.
3. **Licensing.** The Creator Store doc says creators may "distribute and make freely available" models, meshes, decals and audio. It does not give an explicit license for monetized use. Paid models load only if the experience owner bought them. Source: https://create.roblox.com/docs/production/creator-store (2026-12-01). MEASURED. Whether free Creator Store assets may be used in monetized experiences is not stated on any page I could read: **UNKNOWN (no explicit text)**. In practice the Roblox-published packs below are offered as free building blocks for any experience, and the Synty packs' descriptions say they are "officially licensed for use in any Roblox game" (MEASURED, asset description).

### 1.2 Roblox-published packs (creator `Roblox`, userId 1, all free, all `isEndorsed: true`) · MEASURED via API 2026-12-05

| # | Pack | Asset ID | Contents (from description) | Style | Scripts | Tris |
|---|---|---|---|---|---|---|
| 1 | Synty City Pack | 6933556508 | Modular vintage and modern office buildings, apartments, road set, shop fronts, park set, prop vehicles (not drivable) | Synty low poly, flat colour | 0 | 256,709 |
| 2 | Synty Nature Pack | 6933438443 | Trees, plants, bushes, flowers, logs, boulders, rocks, outdoor props | Synty low poly | 0 | 108,816 |
| 3 | Synty Dungeon: Weapons & Props | 6933790012 | Dungeon props | Synty | 0 | - |
| 4 | Synty Dungeon: Basement & Goblin Camp | 6933905899 | Dungeon | Synty | 0 | - |
| 5 | Synty Dungeon: Cave & Castle Interiors | 6934021345 | Dungeon | Synty | 0 | - |
| 6 | Synty Dungeon: Skeletons & Bones | 6934081776 | Dungeon | Synty | 0 | - |
| 7 | City Road Pack | 6432233485 | Snapping road and sidewalk tiles with PBR SurfaceAppearance, decal overlays, stop sign, animated traffic lights that sync by rotation | Semi-realistic PBR | 10 | 69,002 |
| 8 | City Props Pack | 6370681139 | Telephone pole, street light, pylon, planters, statue, bus shelter, bin, AC unit, railing, bench, mailbox, lamp, newspaper box, barrel, hydrant | PBR | 2 | 66,318 |
| 9 | City Building Pack | 6418277837 | Full skyscrapers plus stackable base/middle/roof sections | PBR | 0 | 517,932 |
| 10 | Modular Building Kit - Modern City | 13168370735 | 4 styles of lower walls, upper walls, cornices; awnings, balconies, fire escapes, AC units, stairs, decals (from the Modern City template) | PBR realistic | 8 | 796,055 |
| 11 | Modern City Materials Pack | 13168345645 | 8 MaterialVariants: CarPaint_A, Concrete_Board_Formed, Concrete_Ribbed_A, Concrete_Tile_Holes_A, Concrete_Tiles_A, PaintedBrick, Plaster_A, Sidewalk_A | PBR | 0 | 0 |
| 12 | House Furniture Pack - Duvall Drive | 10847897579 | Chairs, tables, beds, cabinets, lamps with switches, rugs, interactive doors and windows; tintable leather couches | PBR realistic (Victorian) | 101 | 345,162 |
| 13 | House Props Pack - Duvall Drive | 10840642581 | Kitchenware, books, games, antiques, statues, taxidermy, sewing, framed art | PBR | 1 | 243,941 |
| 14 | Landscaping Pack - Duvall Drive | 10840661513 | Statues, potted plants, stonework, hedges, shed, dog house, fencing, treehouse, puddles and leaf decals | PBR | 4 | 912,716 |
| 15 | Realistic Material Variants - Duvall Drive | 10841357434 | 16 MaterialVariants (brushed stainless, wet concrete, granite, fabric, flagstone, gravel, mud, mulch, pebbles, wallpaper, wood floor, puddle variants) | PBR | 0 | 0 |
| 16 | Forest Pack | 6432306802 | Trees and bushes split into trunk, soil plane and leaf cards; rocks, logs, stump, ground details | PBR | 13 | 153,252 |
| 17 | Police Car | 6418230807 | Drivable car "with realistic physics" | PBR | 14 | 18,969 |
| 18 | Sports Car | 6433323089 | Drivable car (includes 24 audio, 6 animations) | PBR | 42 | 54,816 |
| 19 | Light Utility Vehicle | 6418221666 | Drivable | PBR | 56 | 41,647 |
| 20 | Pickup Truck | 6418225759 | Drivable | PBR | 42 | - |
| 21 | Space Station Architecture / Interior Prop packs - Beyond the Dark | 10980780693 / 10981024261 | Sci-fi kit | PBR sci-fi | 93 / 58 | - |
| 22 | Portal templates (City, Storefront, Forest, etc.) | 12930997548, 12931234517, 12931195430 … | Portal props | - | 3 each | - |

Notes:
- The Roblox-account Synty packs are the only fully stylized, script-free city plus nature set from an official publisher. Their art style is consistent and they mix well. The 2021 DevForum announcement (posted by Roblox staff on June 10, 2021) says they are "completely free to use in anything you want to create on Roblox." Source: https://devforum.roblox.com/t/free-synty-asset-packs-released-in-the-marketplace/1283755 (stored copy). STATED (DevForum staff post) plus MEASURED (the asset descriptions say "officially licensed for use in any Roblox game").
- Everything else from Roblox (City Road/Props/Building, Modern City kit, Duvall Drive) is **PBR semi-realistic**, not stylized. It will clash with Synty unless it is restyled (for example, by swapping MaterialVariants or tinting).
- No Roblox-published pet or animal pack was found (searches for "pet", "dog", "cat" and "animal" under userId 1 returned only 2012-2014 gear pets and a 2018 robot dog). MEASURED.

### 1.3 Roblox showcase templates (places, not insertable models) · MEASURED
Source: https://github.com/Roblox/creator-docs/blob/main/content/en-us/resources/templates.md (same content as create.roblox.com/docs/resources/templates). The place IDs come from the page's "Edit in Studio" buttons. These are places: they can't be loaded with LoadAsset into another place. Open them in Studio, then copy the content across, or use the matching kit models above.
- Modern City 13165709401 (modular walls, windows, doors) · Suburban 366130569 (homes, playground, gas station) · Village 520390648 · Racing 16078915506 (race car plus modular track) · Classic Racing 215383192 · Castle 203810088 · Pirate Island 264719325 · Platformer 18636963376 · Laser Tag 17823019220 · Concert 10275826693 · Move It Simulator 5353920686 · Mansion of Wonder 6936227200 · Flat Terrain 95206192.
- No "Mall" template exists in the current list. MEASURED (absent).

### 1.4 Synty Studios on the Creator Store
1. The six free Synty packs were published under the **Roblox** account (above), not by Synty. MEASURED.
2. An account named **`syntystudio` (userId 673636437)** has published 51 **paid** POLYGON packs since March 2026 (for example, Polygon Palm City Vehicles 126310921263211 at $16.99, 60 vehicles, "No Scripts Included"; Polygon Playground Pack 127229691647124 at $3.99; Polygon Kids Props Pack 96823635930037 at $14.99; Polygon Farm Vehicles 77025872465326 at $9.99). The one free pack is **Polygon Xmas Pack 70407785519675**. MEASURED (API). The account has **no verified badge** (`hasVerifiedBadge: false`, users.roblox.com), and no Synty or Roblox page found confirms that it is Synty's official account: **authenticity UNKNOWN**. Paid models also need the experience owner to buy them (see 1.1).
3. Many third-party re-uploads titled "Synty …" exist, several with injected scripts (for example, 105662302814040 and 126781904987057, both script-bearing copies of Roblox's script-free Synty packs). Avoid them. MEASURED.

### 1.5 Other verified-creator packs (not endorsed, so treat as untrusted and sanitize)
MEASURED (API, 2026-12-05). These are free, have no scripts unless noted, and have decent vote counts:
- "City Buildings" 18408766607, GnomeCode, 96% of 90 votes, 0 scripts.
- "Big City" 9834322901, BLOXXERanim, 93%, 0 scripts.
- "Pine Tree" 183435411, Quenty, endorsed, 0 scripts.
- "Low Poly Cars" 113700576399250, Dandan042899, 94%, 0 scripts.
- "Alien Plants Pack - Beyond the Dark" 10980935233 (CurbMandrill, the original Roblox showcase artist), 0 scripts.
Most well-made 2026 stylized city, pet and furniture packs are **paid** ($3-$30), for example "Low Poly City: Suburbs - 50 Models, 20 Houses" 98381928799336 and "Stylized Modern Home Furniture Pack - 180 Models" 94193573072444. Quality and licensing for these are UNKNOWN.

---

## 2. Inserting assets programmatically (2026)

1. **Built-in Studio MCP server tools.** These include `search_asset` (searches the Creator Store and Creator Inventory; filters for asset type, price, tags, scope), `insert_asset` (inserts by numeric asset ID), `generate_mesh`, `generate_material`, `generate_procedural_model` plus `wait_job_finished`, `generate_animation`, `generate_avatar`, `upload_image` (batch from HTTP URLs, returns path→assetId map), `store_image` (local file to image URI), `execute_luau` (needs `datamodel_type` Edit/Client/Server), `screen_capture`, `save_place` and others. Every tool takes `studio_id`. Source: https://create.roblox.com/docs/studio/mcp (last updated 2026-12-04). MEASURED. The exact parameter names beyond these are not documented on the page: **UNKNOWN**. Whether `insert_asset` sandboxes the model: **UNKNOWN**.
2. The older open-source `Roblox/studio-rust-mcp-server` (which had a tool named `insert_model`) was archived on April 3, 2026 in favor of the built-in server. https://github.com/Roblox/studio-rust-mcp-server. MEASURED.
3. **InsertService:LoadAsset(assetId)** (security None, runtime scripts). The asset must be created or owned by the game creator, shared by its owner, or owned by Roblox. Clothing and accessories are OpenUse. Free Store models from others are not loadable this way. Source: creator-docs `InsertService.yaml`. MEASURED.
4. **AssetService:LoadAssetAsync(assetId)** is the modern replacement. It returns a Model that is **sandboxed by default with no script Capabilities**. It can load any public free Creator Store asset only if "Allow Loading Third Party Assets" is enabled in Experience Settings (`AssetService.AllowInsertFreeAssets`, default false). Source: creator-docs `AssetService.yaml`. MEASURED.
5. **game:GetObjects("rbxassetid://ID")** works only at PluginSecurity (plugins or the command bar). It needs no ownership, but the asset must be freely available. It is now marked **deprecated** in the docs. Source: creator-docs `DataModel.yaml`. MEASURED. Whether `execute_luau` runs at plugin security level (and so can call GetObjects) is **UNKNOWN**. Prefer `insert_asset`.
6. **HTTP search with no login.** MEASURED by live calls, 2026-12-05:
   - `GET https://apis.roblox.com/toolbox-service/v2/assets:search?searchCategoryType=Model&query=city%20pack&maxPageSize=30&userId=1&sortCategory=Top` works with no auth. Each result includes `creator{userId|groupId,name,verified}`, `asset{hasScripts,scriptCount,instanceCounts,objectMeshSummary,capabilities.shouldSandbox}`, voting and price.
   - The official reference documents only the POST form (`POST /toolbox-service/v2/assets:search`). Auth options are API key, OAuth, cookie, or "None". Scope `creator-store-product:read`. Rate limit 1000/min per key owner. Body fields: `searchCategoryType` (Audio, Place, Model, Decal, Plugin, MeshPart, Video, FontFamily), `query` or `image`, `userId` or `groupId`, `pageToken`/`pageNumber`, `maxPageSize` ≤100, `sortCategory` (Relevance, Trending, Top, AudioDuration, CreateTime, UpdatedTime, Ratings), `includeOnlyVerifiedCreators`, `minPriceCents`/`maxPriceCents`, `facets`, `tags`, `audioSearchFilters` (audioTypes, min/maxDurationSeconds, artist, album, musicChartType), `modelSearchFilters` (included/excludedSubTypes, includedInstanceTypes). Source: https://create.roblox.com/docs/cloud/reference/features/creator-store. MEASURED. An unauthenticated POST returned "XSRF token invalid". Use GET.
   - The legacy `GET /toolbox-service/v1/marketplace/10?keyword=&num=&creatorTargetId=&creatorType=1&includeOnlyVerifiedCreators=true` plus `GET /toolbox-service/v1/items/details?assetIds=` also work without auth, and the details call exposes **`isEndorsed`**. MEASURED, but these endpoints are undocumented.
7. **Reading the creator and trust signals.** Use `creator.name`/`creator.id` (Roblox = userId 1), `isEndorsed`, `hasScripts`, `instanceCounts.script`, `capabilities.shouldSandbox`, and votes. Verified badge for a user: `GET https://users.roblox.com/v1/users/{id}` → `hasVerifiedBadge`. MEASURED.

---

## 3. Malicious or junk scripts in free models

1. Roblox's own guidance: Creator Store models can contain backdoors that give their authors server access, often hidden in legitimate-looking models, sometimes triggered by a specific player or command, and sometimes hidden by whitespace pushed off-screen. Toolbox flags models that contain scripts. Moderation does not guarantee removal. Mitigation: set `Workspace.SandboxedInstance` to Experimental, set the model's `Sandboxed = true`, and grant only the Capabilities it needs. Be wary of Network, DataStore, AssetRequire, CapabilityControl and LoadString. Roblox plans to auto-sandbox Store assets in the future. Source: https://create.roblox.com/docs/scripting/security/third-party-vulnerabilities (updated 2026-11-20). MEASURED.
2. Observed in the data: script-bearing "Synty" re-uploads of script-free originals, and a deleted group still showing as "verified". MEASURED.

**Concrete sanitization procedure.** This is a recommendation built from the above, not an official Roblox procedure.
1. Before insert, call the details API. If the asset is meant to be pure art (`instanceCounts.script > 0` on a building, tree or prop pack), prefer another source or plan to strip it.
2. Insert into a quarantine Folder in ServerStorage (or load via `AssetService:LoadAssetAsync`, which comes back sandboxed).
3. For art packs, **delete every `Script`, `LocalScript`, `ModuleScript`** and every `BaseScript` descendant, wherever it sits (inside Welds, Attachments, Configuration, Sounds, MeshParts, Humanoids, or deeply nested). Then re-add behavior from your own code (traffic lights, doors, lamp switches).
4. For packs that must keep scripts (vehicle chassis), read every script's `Source` and flag anything matching: `require%(%s*%d+` (require by asset ID), `require%(` of anything not a local child, `getfenv`, `setfenv`, `loadstring`, `string.char`/`\x`/`\d\d\d` escape runs, `string.reverse`, long base64-like strings, very long lines (more than 500 characters) or large leading whitespace, `HttpService`, `:GetAsync`/`:PostAsync`/`RequestAsync`, `MarketplaceService` (`PromptPurchase`, `PromptProductPurchase`, `PromptGamePassPurchase`), `TeleportService`, `InsertService`/`LoadAsset`, `game:GetService("Players")` combined with `Kick` or admin checks on specific user IDs, `RemoteEvent`/`RemoteFunction` creation inside the model, `DataStoreService`, `Chat`/`TextChatService` messages, `ServerScriptService` or `ReplicatedFirst` parenting at runtime (`.Parent = game:GetService(...)`), `Destroy()` on services, and `MaxPlayers` or `Workspace` wipes.
5. Also check non-script carriers: delete `ObjectValue`/`StringValue` objects holding code, `Plugin` objects, `Tool` scripts, `ProximityPrompt`/`ClickDetector` with attached scripts, and `Sound` objects with remote IDs you did not choose. Reset `Archivable` and look for hidden `Name` tricks (names like "Weld", "ThumbnailCamera", "Configuration" are often used to disguise scripts).
6. Grep the whole place afterwards with the MCP `script_grep` for the same patterns, and record the asset IDs used in a manifest.

---

## 4. Generative tools in Studio (late 2026)

1. **Mesh generation (Cube 3D).**
   - In Assistant and MCP: `/generate_mesh` (Assistant) and the `generate_mesh` MCP tool take a text prompt *or* a reference image. A selected Part sets the bounding box. Default maximum is 10,000 triangles (lower gives a lower-poly result), and you can edit a segmentation plan of up to 8 parts. Output is a textured MeshPart. Source: https://create.roblox.com/docs/assistant/guide (updated 2026-12-04) and https://create.roblox.com/docs/studio/mcp. MEASURED.
   - Persistence. The AI overview page calls the output "a textured MeshPart" (https://create.roblox.com/docs/ai/accelerated-workflows). Whether Studio-generated meshes become normal uploaded assets owned by the user that persist on publish: **UNKNOWN (no explicit statement)**. Verify by saving, reopening and checking `MeshId` is an `rbxassetid`.
   - Limits for meshes: UNKNOWN. Procedural models are capped at 50 per rolling 24 hours (MEASURED, Assistant guide).
2. **Runtime API, `GenerationService`.**
   - `GenerateMeshAsync(inputs{Prompt}, player, options{SuggestedSize}, callback)` must be called from the server, then `LoadGeneratedMeshAsync(generationId)` from the client. The result is **not replicated**, and each generation ID can be loaded only once. It is not a persistent asset.
   - **4D:** `GenerateModelAsync(inputs{TextPrompt, Image, Size, MaxTriangles, GenerateTextures}, schema{PredefinedSchema "Car5" | "Body1" | SchemaDefinition{Groups}})`. The class description says it can make "vehicles that drive, planes that fly, and weapons that shoot."
   - `SegmentMeshAsync` works in Studio and plugin context only. All methods need the `DynamicGeneration` capability.
   - Source: https://create.roblox.com/docs/reference/engine/classes/GenerationService plus creator-docs `GenerationService.yaml`. MEASURED.
   - 4D early-access post (Nov 6, 2025, updated Jan 8, 2026): access was by survey sign-up, typical generation takes 20-40 seconds, and persistence of generated objects was "planned for later in 2026". https://devforum.roblox.com/t/early-access-introducing-in-experience-4d-functional-objects-and-enhanced-3d-generation/4050893 (stored copy). STATED. Current access status: UNKNOWN.
3. **Procedural models.** The `generate_procedural_model` MCP tool builds a ProceduralModel from primitive parts with attributes, reference images and custom schemas. Output goes to `GeneratedFolder`. Limit 50 per 24 hours. MEASURED (MCP and Assistant docs). This is the best fit for parametric buildings and furniture.
4. **Material Generator.** In the UI: Window ⟩ 3D, or Generate in the Material widget. Keywords produce tiling materials. "Save & Apply Variant" saves the result to Material Manager (a MaterialVariant). Source: https://create.roblox.com/docs/studio/material-generator. MEASURED. Agent access: the `generate_material` MCP tool "creates a custom material variant and returns the base material and variant name". MEASURED. Assistant has a "lightweight" restyle mode (MEASURED).
5. **Texture Generator.** Geometry-aware textures for meshes. MEASURED (AI overview page). The docs page was blocked. Script or MCP access: **UNKNOWN** (no MCP tool is listed for it).
6. **Avatar.** The `generate_avatar` MCP tool makes a rigged R15 avatar from a prompt. Avatar Auto-Setup rigs, cages and segments models (UI). MEASURED. Script access to Auto-Setup: UNKNOWN.
7. **Animation.** The `generate_animation` MCP tool makes R15 animation from text, up to 10 seconds, or converts R6 to R15. MEASURED.
8. **Assistant.** It can generate meshes, materials and models, playtest, and accept your own Anthropic, OpenAI or Google keys. Studio MCP is enabled via Assistant → … → Manage MCP Servers. MEASURED (https://create.roblox.com/docs/ai/accelerated-workflows). Planning Mode, Playtesting Agent (beta) and Procedural Models were announced in April 2026 (https://about.roblox.com/newsroom/2026/04/roblox-studio-going-agentic). MEASURED.
9. **Quality.** No official benchmarks. DevForum replies to the 4D post were "mostly skeptical" (STATED). A secondary blog (3daistudio.com, November 2026) wrongly claims MCP can't make meshes, which contradicts official docs, so treat secondary guides with caution.

---

## 5. Vehicle starting points

1. **A-Chassis 1.7.2** (MPL-2.0): https://github.com/lisphm/A-Chassis. Roblox model **13999609938** ("A-Chassis 1.7.2", creator "A-Chassis Official" 5515266, free, 19 scripts, updated 2026-04-27) and bike **113746229283884** ("A-Chassis 1.7.2M"). MEASURED (GitHub page plus API). Not endorsed, and it contains scripts: audit them.
2. **Project Roadwork fork** (MPL-2.0, last commit 2026-07-12, small project): https://codeberg.org/project-roadwork/chassis. MEASURED.
3. **Roblox endorsed drivable cars:** Police Car 6418230807, Sports Car 6433323089, Light Utility Vehicle 6418221666, Pickup Truck 6418225759. PBR art, scripts included. MEASURED. They are a good reference implementation, and their embedded engine sounds are usable.
4. **Racing template** (place 16078915506) contains Roblox's working race car. MEASURED. Third-party copies such as "Roblox Racing Template Car" 16137566919 are not official.
5. **Stylized car bodies:** the Synty City Pack's prop vehicles (6933556508, not drivable; attach them to your own chassis), and "Low Poly Cars" 113700576399250 (third party, free, 0 scripts). Paid alternatives: Polygon Palm City Vehicles 126310921263211 (authenticity UNKNOWN). MEASURED.
6. NGChassis, SL-Chassis and MotorVehicle exist as open-source DevForum releases (found in search titles only). Their license and maintenance: UNKNOWN.

---

## 6. Animation

1. **Default and catalog packs.** The docs list asset IDs per pack: Astronaut, Bubbly, Cartoony, Elder, Knight, Levitation, Mage, Ninja, Pirate, Robot, Rthro, Stylish, Superhero, Toy, Vampire, Werewolf, Zombie. Swap them via the `Animate` script values. Example, **Cartoony**: run 742638842, walk 742640026, jump 742637942, idle 742637544/742638445/885477856, fall 742637151, swim 742639220, swim-idle 742639812, climb 742636889. Source: creator-docs `animation/using.md` (https://create.roblox.com/docs/animation/using). MEASURED.
2. **Emotes.** Roblox's "Emote Bar [Dev Module]" 11337892497 (Roblox, free, endorsed status not checked). MEASURED (exists).
3. **Authoring in code.** `KeyframeSequenceProvider:RegisterKeyframeSequence` and `AnimationClipProvider:RegisterAnimationClip` give **temporary IDs for local testing only**. MEASURED (creator-docs yaml). A published game needs an uploaded Animation asset. `AssetService:CreateAssetAsync` (plugin context) supports Model, Plugin, Mesh, Image and Audio, **not Animation**. MEASURED. So an agent can't publish a code-built KeyframeSequence by script: **UNKNOWN whether any other API route exists**. The MCP `generate_animation` tool is the agent path for humanoid animation (MEASURED). Whether its output is a published asset: UNKNOWN.
4. **Recommendation:** animate pets, doors, vehicles, UI and props procedurally (CFrame, TweenService, `RunService` springs, bobbing and hop cycles). Use catalog packs for characters, and `generate_animation` for a few bespoke humanoid emotes.

---

## 7. Audio

1. Policy. Creator Store audio is "free-to-use", with "more than 100,000 professionally-produced sound effects and music tracks from top audio and music partners". Imported audio is private to the uploader until shared. Monetized-use wording is not on the page. Source: https://create.roblox.com/docs/audio/assets (updated 2026-12-04). MEASURED.
2. Partner uploader accounts identified from live search (MEASURED, API): **APMOfficial (userId 7462718749)** for music, **ProSoundEffects (userId 7462895450)** for SFX, and **DistrokidOfficial (7135127272)** for music and many SFX-tagged tracks. Epidemic Sound music began rolling into the Creator Store on December 2, 2026 (musicbusinessworldwide.com, 2026-12-03, STATED). Its uploader account: UNKNOWN. Monstercat account: not found, UNKNOWN.
3. **Confirmed IDs.** Each one is public, free, typeId 3 (Audio), and has the creator shown, per the v1 details or v2 search API on 2026-12-05 (MEASURED existence and creator). In-game playback was not tested.

| Need | ID | Title (creator) | Length |
|---|---|---|---|
| Upbeat daytime city | 1842914685 | Summer Feels Good (APMOfficial) | 177 s |
| Upbeat alt | 1847758889 | We Go Round And Round C (APM) | 177 s |
| Chill lo-fi | 9043887091 | Lo-fi Chill A (APM) | 137 s |
| Chill lo-fi alt | 9046862941 | Sunset Chill (Bed Version) (APM) | 134 s |
| Night drive / synth | 1837257253 | Night Drive (APM) | 148 s |
| Synth alt | 1842960025 | Infinite Void (APM) | 172 s |
| Shop / menu | 1840383905 | Happy Shoppers (APM) | 165 s |
| Shop alt | 1845764031 | Bossa Nova Party (APM) | 167 s |
| Event / boss | 1837301451 | Epic Battle Simulator (APM) | 232 s |
| Level-up stinger | 139130415724627 | In the Game to Win (stinger) (APM) | 3 s |
| UI click | 9119717529 | Switch Click On Or Off Toggle Button 1 (ProSoundEffects) | <1 s |
| UI click alt | 9120231959 | Trackball Mouse Clicking 2 (PSE) | 1 s |
| Purchase success / cash register | 9113728049 | Cash Register 2 (PSE) | 2 s |
| Coin pickup | 9113849492 | Coins Or Keys Jingle 6 (PSE) | 1 s |
| Level up / sparkle | 9126073001 | Synth Sparkle Tone High Pitch Bell Tone Ding (PSE) | 1 s |
| Magic chime | 9116395089 | Magic Glows Soft Clusters Of Chiming Hits 4 (PSE) | 2 s |
| Car engine | 9125556863 | Ferrari 308 Car Hollow Ticking Engine Start… (PSE) | 58 s |
| Car horn | 9114402619 | Ferrari 308 Car Honking Dual Air Horns 9 (PSE) | 2 s |
| Door open | 9114539628 | Front Door Latch 1 (PSE) | 3 s |
| Door creak | 9120839010 | Wood Door Creak Squeak 2 (PSE) | 2 s |
| Ambient city | 9112758500 | City Ambience 3 (PSE) | 48 s |
| Ambient city night | 9112759731 | City Night Ambience 3 (PSE) | 62 s |
| Ambient birds | 9119383684 | Sonoma Morning Birds California Chirping 2 (PSE) | 128 s |
| Rain | 9112852836 | Rain Continuous Drizzle 2 (PSE) | 36 s |
| Thunder | 9120016037 | Thunder Cracks Big Rumbling Blasts Booming 1 (PSE) | 9 s |
| Alarm | 9113085764 | Alarm Buzzer 5 (PSE) | 1 s |
| Siren | 9117810961 | Police Siren Slow Vehicle Away 2 (PSE) | 11 s |
| Egg crack | 9113959343 | Crack Egg Crunchy 11 (PSE) | 1 s |

Gaps: there is no clean PSE human footstep on pavement (top results were robot or dinosaur steps), and no seamless engine idle loop. For these, search `footsteps` with `userId=7135127272` or use the sounds embedded in Roblox's Sports Car 6433323089. UNKNOWN quality.

4. **Search procedure an agent can run.**
   - By HTTP, no auth: `GET https://apis.roblox.com/toolbox-service/v2/assets:search?searchCategoryType=Audio&query=<kw>&userId=7462895450&maxPageSize=30&sortCategory=Top`. Use 7462718749 for APM music. Read `asset.durationSeconds`, `asset.audioType`, `asset.artist`.
   - In Studio: MCP `search_asset` (asset type Audio), or `AssetService:SearchAudioAsync(AudioSearchParams)` (low request limit, wrap in pcall). MEASURED (creator-docs yaml).
5. **Verify usability before depending on an ID.**
   1. Details API returns the asset with the expected creator and `isFree: true`.
   2. `AssetService:GetAudioMetadataAsync({ids})` (max 30): a missing `AudioType` suggests private audio. MEASURED (docs).
   3. In a playtest, create a `Sound`, call `ContentProvider:PreloadAsync({sound})` and check `sound.IsLoaded`/`TimeLength > 0`, and watch output for "not authorized" load failures. This step is a recommendation.
   - There is a reported issue of some DistroKid tracks "lacking permission" in Studio (DevForum title only, STATED), so prefer APM and PSE.

---

## 8. UI art

1. **No-image UI.** UICorner, UIStroke, UIGradient, UIAspectRatioConstraint, UIListLayout, UIPadding, rich text, and built-in fonts can produce polished pills, cards and glows with zero uploads. Common practice, not verified against a specific page in this session, so STATED.
2. **Icon sources.**
   - `latte-soft/lucide-roblox` (MIT, Lucide icons ISC) serves icons from sprite sheets via `GetAsset(name,size)` (Id, ImageRectSize, ImageRectOffset). The repo was **archived on July 21, 2026**. https://github.com/latte-soft/lucide-roblox. MEASURED. Its sprite asset IDs and uploader: UNKNOWN (GitHub API access to the repo was unavailable here).
   - Creator Store icon packs (third party): "Game UI Icon Pack [25 Icons] - Free" 120805418386773 (Asprekt, 96% of 100 votes, 1 script). Others are paid ("Simulator Icon Pack" 72859083217455). MEASURED.
   - Emoji in TextLabels renders on Roblox: STATED (not verified here).
3. **Uploading generated icons.**
   - Inside Studio: MCP `upload_image` (from HTTP URLs, returns asset IDs) and `store_image` (local file to image URI). MEASURED. Also `AssetService:CreateAssetAsync(EditableImage, Enum.AssetType.Image, {...})` from locally loaded plugins, which "uploads assets without prompting". MEASURED (creator-docs).
   - From the command line (Open Cloud): `POST https://apis.roblox.com/assets/v1/assets` (multipart: `request` JSON with assetType "Image" or "Decal", displayName, description, `creationContext.creator.userId|groupId`; `fileContent` png/jpeg/bmp/tga, under 8000×8000, 20 MB max), header `x-api-key`. Poll `GET /assets/v1/operations/{id}` for `moderationResult.moderationState` ("Approved"). API key needs the **Assets** permission with Read and Write. OAuth scopes are `asset:read asset:write`. Endpoint stability is BETA. Images can't be updated after upload. Source: https://create.roblox.com/docs/cloud/guides/usage-assets and creator-docs `reference/cloud/assets/v1.json`. MEASURED.
   - Rate limits for Create Asset: **UNKNOWN** (not in the spec or guide). Typical moderation delay: **UNKNOWN**.
4. **Recommendation:** generate one SVG→PNG **sprite sheet** per icon family, so a single image (one moderation pass) covers many icons. Address each icon with ImageRectOffset and ImageRectSize.

---

## 9. Materials and surfaces

1. **Built-in `Enum.Material`:** Plastic, SmoothPlastic, Neon, Wood, WoodPlanks, Marble, Basalt, Slate, CrackedLava, Concrete, Limestone, Granite, Pavement, Brick, Pebble, Cobblestone, Rock, Sandstone, CorrodedMetal, DiamondPlate, Foil, Metal, Grass, LeafyGrass, Sand, Fabric, Snow, Mud, Ground, Asphalt, Salt, Ice, Glacier, Glass, ForceField, Air, Water, **Cardboard, Carpet, CeramicTiles, ClayRoofTiles, RoofShingles, Leather, Plaster, Rubber** (the last 8 are newer). Source: creator-docs `enums/Material.yaml`. MEASURED.
2. **MaterialService and MaterialVariant.** A MaterialVariant overrides a built-in material when its name is assigned to `MaterialService.<Material>Name`; the BaseMaterial must match. These properties are not scriptable directly: use `MaterialService:SetBaseMaterialOverride()`/`GetBaseMaterialOverride()`. Mixing legacy (pre-2022) terrain materials with variants has a performance cost. Source: creator-docs `MaterialService.yaml`. MEASURED. Free official variant sets: Modern City Materials Pack 13168345645 and Realistic Material Variants - Duvall Drive 10841357434 (MEASURED). The `generate_material` MCP tool makes new ones (MEASURED).
3. **SurfaceAppearance.** PBR maps (Color, Normal, Roughness, Metalness, EmissiveMask) on MeshParts. It can be created in code with `AssetService:CreateSurfaceAppearanceAsync({ColorMap=…,…})`; maps can't be reassigned afterwards. MEASURED (creator-docs). Free PBR sources: Roblox's own packs (City Road/Props/Building, Forest, Duvall Drive all use SurfaceAppearance, MEASURED via descriptions). External CC0 libraries (ambientCG, Poly Haven) would need uploading as images via Open Cloud: their suitability is STATED/UNKNOWN (not researched here).
4. **Terrain water for a coastal city.** `Terrain.WaterColor` (default [0.05,0.33,0.36] dark teal), `WaterTransparency` (0-1, default 0.3), `WaterReflectance` (0-1), `WaterWaveSize` (0-1), `WaterWaveSpeed` (0-100). Also `Terrain.Decoration` (animated grass) and `GrassLength`. Terrain materials include Sand, Rock, Grass, LeafyGrass, Ground, Mud, Asphalt, Pavement, Salt, Sandstone, Limestone, Basalt, Water. Source: creator-docs `Terrain.yaml`. MEASURED. For a stylized coast, a bright turquoise WaterColor, transparency around 0.4-0.6, low wave size, and Sand plus Grass with Decoration on are recommendations, not measured.

---

## Recommended asset strategy (for an agent-built, top-tier stylized city)

Art direction: commit to **one** look, namely the Synty low-poly flat-colour style, because that is the only free, script-free, official stylized set that covers buildings, roads, shops, parks, nature and prop vehicles. Everything else is either restyled to match it or built in code in the same palette.

Order to try for each need:
1. **Official Roblox-account Synty packs first** (6933556508 City, 6933438443 Nature). Insert with MCP `insert_asset` into a quarantine folder, confirm 0 scripts, split into a categorized asset library in ServerStorage, and reuse by cloning. These cover modular buildings, shop fronts, roads, park set, trees, rocks and prop cars.
2. **Build from Parts in code** whatever the packs lack, in the same flat style: road network layout, sidewalks, curbs, crosswalk stripes, lamp posts, benches, fences, signage, interiors, house variants, the shop counters and the whole UI. Use SmoothPlastic or Plastic with a strict palette, beveled shapes via UICorner-like part tricks (wedges, cylinders, unions sparingly), and the newer built-in materials (ClayRoofTiles, RoofShingles, CeramicTiles, Plaster, Carpet) for detail. Use `generate_procedural_model` for parametric buildings and furniture (50 per day cap).
3. **Generate** only the hero pieces that parts can't do well: pets, mascots, special props and vehicle bodies, via `generate_mesh` with a low triangle cap (2-5k for a low-poly match) and a selected bounding Part. Re-texture or tint toward the palette, and confirm the result persists after save and reopen before depending on it. Use `generate_material` for a few stylized MaterialVariants (toon grass, stylized asphalt) and apply them via `SetBaseMaterialOverride`.
4. **Vehicles:** A-Chassis 1.7.2 (13999609938, MPL-2.0, audited) or Roblox's endorsed Sports Car 6433323089 as the drivetrain, with Synty prop car bodies or generated bodies welded on.
5. **Characters, pets and animation:** catalog animation pack IDs (Cartoony or Toy fit stylized) for players. Pets animated procedurally (hop, bob, follow with springs and tweens). `generate_animation` for a few emotes.
6. **Audio:** only APMOfficial (7462718749) and ProSoundEffects (7462895450) IDs, verified with the details API and an in-Studio preload check. The table in section 7 gives the starting set.
7. **UI:** pure-code UI (UICorner, UIStroke, UIGradient, fonts) plus one or two generated icon sprite sheets uploaded through MCP `upload_image` or Open Cloud, addressed with ImageRectOffset.
8. **Third-party Store models last**, only when nothing else works. Prefer `isEndorsed`, high vote counts and zero scripts, and always run the sanitization procedure in section 3. Avoid the paid `syntystudio` packs until their authenticity is confirmed, and avoid every "Synty …" re-upload.
