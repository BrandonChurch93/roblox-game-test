# D · Roblox engine and API facts for the open-city build (verified December 5, 2026)

How this was verified
- Official docs: read from the `Roblox/creator-docs` GitHub repo (source of create.roblox.com/docs), snapshot commit dated 2026-12-05. Doc URLs below are the create.roblox.com paths of those files. "Source date" for docs = snapshot date 2026-12-05 unless a post date is given.
- DevForum announcements: read through the topic JSON endpoint (`devforum.roblox.com/t/<id>.json`), which gives exact post and edit dates.
- Libraries: cloned from GitHub (ProfileStore, ProfileService, Roblox/react-luau, jsdotlua/react-lua, dphfox/Fusion, centau/vide, lisphm/A-Chassis).
- Labels: MEASURED = official doc, release note or official announcement (or a live test I ran, marked as such). STATED = secondary or community source. UNKNOWN = could not verify.
- Blocked: WebFetch to devforum.roblox.com redirected to a maintenance page, and one WebFetch to topic 4739240 was refused by a permission timeout; the same topics were read via the JSON endpoint instead, so no content is missing because of that.

---

## 1. Lighting and rendering

1.1 Unified Lighting is live everywhere. `Lighting.Technology` is deprecated and replaced by two Studio-only (non-scriptable) properties: `Lighting.LightingStyle` (`Enum.LightingStyle.Realistic` = 0, `Enum.LightingStyle.Soft` = 1) and `Lighting.PrioritizeLightingQuality` (boolean). Old values were auto-mapped: Future → Realistic + Prioritize on; ShadowMap → Soft + Prioritize on; Voxel → Soft + Prioritize off. `Enum.Technology.Legacy`, `Compatibility` and `Unified` can no longer be selected. PrioritizeLightingQuality = true keeps shadows and high-quality shading at close range as quality drops, trading away view distance first; false sacrifices lighting first to keep view distance.
- https://devforum.roblox.com/t/let-there-be-unified-light-unified-lighting-is-fully-live/3401512 · beta 2025-01-21, full release update 2025-07-23 · MEASURED
- https://create.roblox.com/docs/reference/engine/classes/Lighting · 2026-12-05 · MEASURED

1.2 `Lighting.ShadowSoftness` (default 0.2) only applies when LightingStyle is Realistic. `Lighting.GlobalShadows` still exists. Soft + PrioritizeLightingQuality uses shadow maps rather than voxel lighting.
- https://create.roblox.com/docs/environment/lighting · 2026-12-05 · MEASURED

1.3 Local light range: PointLight, SpotLight and SurfaceLight `Range` is now always clamped to 120 studs (`Lighting.ExtendLightRangeTo120` is now "Unused", non-scriptable).
- https://create.roblox.com/docs/reference/engine/classes/Lighting · 2026-12-05 · MEASURED

1.4 Post-processing classes present: `BloomEffect`, `BlurEffect`, `ColorCorrectionEffect`, `ColorGradingEffect` (exists; property `ColorGradingEffect.TonemapperPreset`, `Enum.TonemapperPreset.Default` / `Retro`), `DepthOfFieldEffect`, `SunRaysEffect`, plus `Atmosphere`, `Clouds`, `Sky`. Global wind is `Workspace.GlobalWind` (affects particles, grass, clouds). `Workspace.AirDensity`, `Workspace.FluidForces` also exist.
- https://create.roblox.com/docs/environment/post-processing-effects · 2026-12-05 · MEASURED

1.5 Graphics quality and shadows on phones: "The Roblox engine automatically degrades shadow quality as client graphics quality level decreases, eventually disabling shadows altogether at quality levels below 4." Guidance: turn off `BasePart.CastShadow` on small or moving parts, turn off `Light.Shadows` where not needed, limit light Range and Angle, use fewer lights. Even at the lowest quality level, draw distance is at least 500 studs. Do not change effects based on `UserGameSettings.SavedQualityLevel`.
- https://create.roblox.com/docs/performance-optimization/improve · https://create.roblox.com/docs/performance-optimization/design · 2026-12-05 · MEASURED

1.6 Culling: the engine does frustum culling and occlusion culling (parts, meshes and terrain hidden behind other objects) by default. Instancing: MeshParts with the same `MeshContent` and the same SurfaceAppearance (or same TextureContent, or same Material when neither exists) batch into one draw call. Avoid partial transparency (anything other than 0 or 1) because of overdraw.
- https://create.roblox.com/docs/performance-optimization/improve · 2026-12-05 · MEASURED

1.7 SLIM (Scalable Lightweight Interactive Models): set `Model.LevelOfDetail = Enum.ModelLevelOfDetail.SLIM` on static models; set `Workspace.EnableSLIMAvatars = Enabled` (Studio-only, RolloutState) for player avatars. Requires StreamingEnabled, a place saved to Roblox, and Team Create on. Cloud transcodes a composite LOD mesh; distant streamed-out models still render. Works only for static models (no runtime part/material changes, no animation). Excluded avatars: R6, NPCs (even R15), custom proportions or scaling, changes after `CharacterAppearanceLoaded`. Keep each SLIM model's extent under about 64 studs. Official sample: ~2.6M → ~170K triangles and ~60K → ~4K client instances.
- https://create.roblox.com/docs/workspace/streaming/slim · 2026-12-05 · MEASURED
- https://about.roblox.com/newsroom/2025/12/introducing-roblox-slim-scalable-lightweight-interactive-models · Dec 2025 · MEASURED

1.8 Texture streaming is automatic (no setting). Loads low mips first, raises quality by screen importance within a memory budget. Supported on MeshPart, SurfaceAppearance, Texture, Decal, MaterialVariant, Beam, ParticleEmitter; UI textures, terrain and Sky were still work in progress at the 2026-03-23 update. Low-end phones (< 3.5 GB RAM) have 4K disabled. 4K textures (4096²) render in published games since 2026-01-30; images up to 8K can be imported and are transcoded to 4K.
- https://devforum.roblox.com/t/introducing-texture-streaming/4144855 · 2025-12-12, updated 2026-03-23 · MEASURED
- https://devforum.roblox.com/t/4k-texture-rendering/4316229 · 2026-01-30 · MEASURED

1.9 Mesh streaming and new LODs: `Workspace.MeshStreamingAndImprovedLods` (RolloutState, Studio-only) fetches the lowest LOD first ("Wild Mesh Simplifier"). A community bug report (Nov 2026) says meshes sometimes stay stuck at low LOD with it enabled.
- https://create.roblox.com/docs/reference/engine/classes/Workspace · 2026-12-05 · MEASURED
- https://devforum.roblox.com/t/meshes-intermittently-stuck-at-low-lod-in-live-sessions-with-meshstreamingandimprovedlods-enabled/4818992 · 2026 · STATED

1.10 Other render/perf toggles on Workspace: `RenderingCacheOptimizations` (`Enum.RenderingCacheOptimizationMode`), `ClientAnimatorThrottling`, `InterpolationThrottling`, `LayeredClothingCacheOptimizations`.
- https://create.roblox.com/docs/reference/engine/classes/Workspace · 2026-12-05 · MEASURED

1.11 Mobile budgets: Roblox publishes no hard numbers for draw calls, triangles, instance counts or lights. What it does publish: Android ≈ 65% of a typical player base; of those ~60% have 2-4 GB RAM, ~35% 4-8 GB, ~5% > 8 GB; over 50% of players are on devices scoring 10,000-20,000 on Passmark. Suggested test devices: Infinix Smart 9, Moto G05, Oppo A18, Fire HD 10 (2023), Galaxy S22 Ultra. Frame budget at 60 FPS = 16.67 ms. The Creator Analytics Performance page now shows Client CPU Time by category (Jul 2026).
- https://create.roblox.com/docs/performance-optimization/test-on-hardware · 2026-12-05 · MEASURED
- Hard per-category budgets: UNKNOWN

1.12 Water: no new water system found in 2025-2026 docs; terrain water stays transparent at all quality levels. UNKNOWN for any new ocean/wave feature.

## 2. Instance streaming

2.1 Officially recommended values (techniques page): `StreamingEnabled = true`; `StreamingMinRadius = 64` (default); `StreamingTargetRadius = 1024` (default); `StreamOutBehavior = Enum.StreamOutBehavior.Opportunistic`; `StreamingIntegrityMode = Enum.StreamingIntegrityMode.PauseOutsideLoadedArea`; `ModelStreamingBehavior = Enum.ModelStreamingBehavior.Improved`; `EnableSLIMAvatars = Enum.RolloutState.Enabled`. StreamingEnabled is not scriptable.
- https://create.roblox.com/docs/workspace/streaming/techniques · 2026-12-05 · MEASURED

2.2 `Model.ModelStreamingMode` values: `Default`, `Atomic` (model and descendants stream together, at first replication only; later-added children stream normally), `Persistent` (sent soon after join, never streams out, permanent memory), `PersistentPerPlayer` (persistent only for players added via `Model:AddPersistentPlayer()`), `Nonatomic`. `Workspace.PersistentLoaded(player)` fires when a player has received all persistent models; `DataModel.Loaded` does not mean persistent models are present. Nesting a persistent model inside an atomic one makes the atomic one effectively persistent.
- https://create.roblox.com/docs/workspace/streaming/index · https://create.roblox.com/docs/reference/engine/enums/ModelStreamingMode · 2026-12-05 · MEASURED

2.3 New: `Workspace.PredictiveStreamingMode` (`Default` currently = `Disabled`, `Enabled` pre-fetches along likely paths and predicted spawns). `Player.FrustumStreaming` (`Enum.FrustumStreamingMode` Default/Disabled/Automatic/Enabled) streams inside the camera view beyond the radius; additive, raises memory, no occlusion awareness.
- https://create.roblox.com/docs/reference/engine/classes/Workspace · https://create.roblox.com/docs/workspace/streaming/frustum · 2026-12-05 · MEASURED

2.4 Script pitfalls (official): never directly index streamed descendants; use `WaitForChild` on the atomic model root; property reads on streamed-out parts return stale values (do distance checks on the server, or test `FindFirstAncestorWhichIsA("Workspace")`); loading screens that wait for a map model hang forever because there is no replication focus before the character spawns; handle stream-in/out with `ChildAdded`/`DescendantRemoving` or CollectionService tag signals; spatial queries on the client only see streamed content.
- https://create.roblox.com/docs/workspace/streaming/techniques · 2026-12-05 · MEASURED

2.5 Preloading a player's home: server-side `Player:RequestStreamAroundAsync(position: Vector3, timeOut: number?)` before teleporting the character (official example teleports to "another player's house"); `Player:AddReplicationFocus(part)` / `RemoveReplicationFocus` for areas that must stay loaded, used sparingly. Before spawn, `AddReplicationFocus` at the spawn point gives the client a focus.
- https://create.roblox.com/docs/workspace/streaming/techniques · 2026-12-05 · MEASURED

2.6 Roblox ships an "AI streaming conversion skill" (Assistant or MCP) that applies these settings and fixes script patterns. Experimental.
- https://create.roblox.com/docs/workspace/streaming/techniques · 2026-12-05 · MEASURED

## 3. Data persistence

3.1 Per-key value limit 4,194,304 characters (4 MB); data store name, key and scope 50 characters each; metadata 300 characters total.
- https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits · 2026-12-05 · MEASURED

3.2 Storage limit per game (since 2026-07-29): `500 MB + 1 MB × lifetime users`, measured on the compressed size of the latest version of each key only. Do not pre-compress. Old versions do not count.
- https://devforum.roblox.com/t/unifying-data-stores-open-cloud-and-game-apis-and-increasing-storage-limits/4739240 · 2026-07-15, live 2026-07-29 · MEASURED

3.3 Request budgets are now per experience, per minute, and shared between game servers and Open Cloud. Standard: Read `300 + CCU×40`; Write `300 + CCU×20`; List `300 + CCU×2`; Remove `300 + CCU×40`. Ordered: Read `300 + CCU×40`, Write `300 + CCU×20`, List (`GetSortedAsync`) `300 + CCU×2`, Remove `300 + CCU×40`. `UpdateAsync` costs a read and a write.
- same doc · MEASURED

3.4 Per-server default limits (configurable with `DataStoreService:SetRateLimitForRequestType()`; read with `GetRequestBudgetForRequestType()`): StandardRead `60 + players×40`, StandardWrite `60 + players×40`, StandardList `5 + players×2`, StandardRemove `60 + players×40`; OrderedRead `60 + players×40`, OrderedWrite `30 + players×5`, OrderedList `5 + players×2`. Servers get a one-time startup burst. Each queue holds 30 requests; overflow fails with 301-306.
- same doc · MEASURED

3.5 Per-key throughput: 25 MB/min read, 4 MB/min write, rounded up per request to the next KB. Throttling errors: `DatastoreThrottled`, `KeyThrottled`, and `*GameServerThrottled` variants.
- same doc · MEASURED

3.6 Versioning: superseded versions are kept 30 days; the latest never expires. APIs: `GetVersionAsync`, `GetVersionAtTimeAsync`, `ListVersionsAsync`. New `GlobalDataStore:BatchGetAsync()` counts as OrderedRead.
- https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching · 2026-12-05 · MEASURED

3.7 Roblox has no built-in session locking; its own doc describes a `SessionLockedDataStoreWrapper` pattern.
- https://create.roblox.com/docs/cloud-services/data-stores/player-data-purchasing · 2026-12-05 · MEASURED

3.8 ProfileStore (loleris, MadStudioRoblox): version 1.0.3 (wally `lm-loleris/profilestore`), last commit 2025-07-31. ProfileService README: "This project is no longer supported ... FOR NEW PROJECTS - USE ProfileStore". API sketch:
```luau
local ProfileStore = require(path.ProfileStore)
local Store = ProfileStore.New("PlayerData_v1", TEMPLATE)
local profile = Store:StartSessionAsync(tostring(player.UserId), {
    Cancel = function() return player.Parent ~= Players end,
})
if profile then
    profile:AddUserId(player.UserId)
    profile:Reconcile()
    profile.OnSessionEnd:Connect(function() player:Kick("Data session ended") end)
    -- profile.Data is the live table; profile:IsActive(); profile:Save(); profile:EndSession()
end
-- Also: Store:GetAsync(key, version?), Store:VersionQuery(...), Store:MessageAsync(key, msg),
-- profile:MessageHandler(fn), profile.LastSavedData (use for receipt idempotency),
-- ProfileStore.OnError / OnCriticalToggle / IsClosing, Store.Mock for Studio tests.
```
- https://github.com/MadStudioRoblox/ProfileStore (ProfileStore.luau header, wally.toml) · last commit 2025-07-31 · MEASURED (library source)
- https://github.com/MadStudioRoblox/ProfileService README · 2024-10-13 · MEASURED

3.9 OrderedDataStore for leaderboards: `GetSortedAsync(ascending, pageSize, min?, max?)` is the "List" request type (`300 + CCU×2` per experience, `5 + players×2` per server), so cache leaderboards and refresh every few minutes. Values must be integers (long-standing; not re-checked here: STATED).
- error-codes-and-limits doc · MEASURED (budgets)

3.10 MemoryStoreService: `GetHashMap`, `GetSortedMap`, `GetQueue`. Memory quota `64 KB + 1.2 KB × users` per game (drops only after an 8-day traceback). Request units `1000 + 120 × CCU` per minute per game; `GetRangeAsync`/`ReadAsync` cost one unit per item returned; HashMap `UpdateAsync` costs at least 2; `ListItemsAsync` = partitions scanned + items. One sorted map or queue: max 1,000,000 items and 100 MB. A sorted map or queue lives on a single partition (throttling starts near ~30,000 units/min per partition); hash maps spread across partitions, with ~5,000 write / ~15,000 read units/min per key. Max expiration 3,888,000 s (45 days). Error `PartitionRequestsOverLimit`, `TotalMemoryOverLimit`. Prefer a HashMap for a global shop restock state; shard hot keys.
- https://create.roblox.com/docs/cloud-services/memory-stores · 2026-12-05 · MEASURED

3.11 MessagingService limits: message ≤ 1 kB; sent per server `600 + 240 × players`/min; received per topic `40 + 80 × servers`/min; received for whole game `400 + 200 × servers`/min; subscriptions per server `20 + 8 × players`; subscribe requests 240/min per server.
- https://create.roblox.com/docs/reference/engine/classes/MessagingService · 2026-12-05 · MEASURED

3.12 Live-ops values without republishing: `ConfigService:GetConfigAsync()` / `GetConfigForPlayerAsync(player)` → `ConfigSnapshot:GetValue(key)`, `ConfigSnapshot.UpdateAvailable`, `:Refresh()`, `:GetValueChangedSignal(key)`. Up to 1,000 active configs; string/JSON up to 100,000 characters; publish reaches servers in ~15 s to 1 min (or "Publish over 15 min"); supports per-player targeting and experiments.
- https://create.roblox.com/docs/production/configs · 2026-12-05 · MEASURED

## 4. Vehicles

4.1 Server Authority is fully released (2026-07-09). `Workspace.AuthorityMode = Enum.AuthorityMode.Server` auto-sets `NextGenerationReplication = Enabled`, `PlayerScriptsUseInputActionSystem = Enabled`, `SignalBehavior = Deferred`, `UseFixedSimulation = Enabled`, `StreamingEnabled = true`. Cars can stay server-owned while the driver's client predicts and rolls back; custom simulation goes in `RunService:BindToSimulation()` in a ModuleScript run on both sides; `RunService:SetPredictionMode()` / `GetPredictionStatus()`. Roblox ships Racing, Soccer and Laser Tag templates. Known issues at release: 8 active animation tracks per Animator, 64 attributes per instance, RemoteEvents are not on the shared timeline, custom emotes/strafing not supported in the Animate script. Opt-in.
- https://devforum.roblox.com/t/full-release-ship-fair-and-competitive-games-with-server-authority/4727993 · 2026-07-09 · MEASURED
- https://create.roblox.com/docs/projects/server-authority · 2026-12-05 · MEASURED

4.2 Without Server Authority (classic distributed physics): set `VehicleSeat:SetNetworkOwner(player)` when `Occupant` changes, `SetNetworkOwnershipAuto()` when empty; also give the driver ownership of loose parts on the car. Otherwise a passenger who sat first owns the whole car.
- https://create.roblox.com/docs/physics/network-ownership · 2026-12-05 · MEASURED

4.3 Physics replication: `Workspace.ImprovedPhysicsReplication` (eventual consistency). Roblox plans to remove the opt-out on 2027-01-11 and make it default-on for all games. It has no effect on Server Authority games (those use NextGenerationReplication).
- https://devforum.roblox.com/t/upcoming-improvements-to-physics-replication/4675512 · 2026-06-09, update 2026-12-04 · MEASURED

4.4 `Workspace.NextGenerationPhysicsSolver` (RolloutState) exists. Default state and vehicle impact: UNKNOWN.
- Workspace reference · MEASURED (existence)

4.5 No new official car chassis. `VehicleController` exists but has no documented properties or methods (it maps `Enum.PlayerActions` to a VehicleSeat). A-Chassis (community): stable 1.7.2 (car) and 1.7.2M (bike), repo active (last commit 2026-11-21, "Updating tire tuning and more tire flex values").
- https://github.com/lisphm/A-Chassis · last commit 2026-11-21 · STATED (community library)

4.6 Mover constraints for a custom raycast car: `VectorForce`, `LinearVelocity`, `AngularVelocity`, `AlignOrientation`, `AlignPosition`, `LineForce`, `Torque` (current); `BodyVelocity`/`BodyForce`/`BodyAngularVelocity` are legacy. Typical part and constraint counts per car: UNKNOWN (no official figure).
- https://create.roblox.com/docs/physics/mover-constraints · 2026-12-05 · MEASURED (classes)

4.7 Driving input: Input Action System (full release 2026-06-11). Throttle/brake as `Direction1D` actions (gamepad `ButtonR2`/`ButtonL2` with `PressedThreshold`/`ReleasedThreshold`), steering as `Direction1D`/`Direction2D` (thumbstick), touch via `InputBinding.UIButton` (on-screen button) plus new touch keycodes `TouchPosition`, `TouchPinch`, `TouchDelta`, and `InputBinding.UIModifier`. `InputBinding.ClampMagnitudeToOne` defaults true. `InputContext` with `Priority`/`Sink` lets a "Driving" context override on-foot controls. Input Action Manager (Window > Input) fully released 2026-10-29. Touch thumbstick and jump button default positions moved on 2026-04-30, so check overlap with custom HUD.
- https://devforum.roblox.com/t/full-release-input-action-system-ias-newly-converted-player-scripts/4678416 · 2026-06-11 · MEASURED
- https://devforum.roblox.com/t/full-release-input-action-manager/4965021 · 2026-10-29 · MEASURED
- https://create.roblox.com/docs/input/input-action-system · 2026-12-05 · MEASURED

## 5. NPCs at scale

5.1 PathfindingService limits: straight-line start-to-goal ≤ 3,000 studs; node budget 20,000 (can run out well before 3,000 studs in open worlds); waypoints outside Y ±65,536 ignored. `CreatePath({AgentRadius, AgentHeight, AgentCanJump, AgentCanClimb, WaypointSpacing, Costs, SupportPartialPath})`, `Path:ComputeAsync`, `Path.Blocked`, `PathfindingModifier`, `PathfindingLink`. `Workspace.PathfindingUseImprovedSearch` (Studio-only) enables an improved algorithm. Per-call CPU cost and rate limits: UNKNOWN.
- https://create.roblox.com/docs/characters/pathfinding · 2026-12-05 · MEASURED

5.2 Character Controller Library (full release 2026-04-08): Luau AvatarAbilities library on `ControllerManager` (+ `GroundController`, `AirController`, `SwimController`, `ClimbController`). Selected in Avatar Settings or `StarterPlayer.LuaCharacterController` (`Enum.CharacterControlMode`: `Default`, `Legacy`, `NoCharacterController`, `LuaCharacterController`). Roblox says performance ranges from equal to Humanoid up to 2x faster. Conserves momentum when leaving ground (helps standing on moving vehicles). Disables shift-lock by default (`Player.DevEnableMouseLock = false`).
- https://devforum.roblox.com/t/full-release-the-future-of-character-movement-character-controller-library/4565267 · 2026-04-08 · MEASURED

5.3 SLIM avatars exclude NPCs, so NPC crowds do not get SLIM stand-ins.
- https://create.roblox.com/docs/workspace/streaming/slim · MEASURED

5.4 Animation: `Workspace.ClientAnimatorThrottling` throttles animations on remote models by visibility, FPS and track count. Animation Graphs fully released (Jul 2026).
- Workspace reference · MEASURED; https://devforum.roblox.com/t/weekly-recap-july-13-17-animation-graphs-go-live-5-more-data-store-storage/4743286 · 2026-07-17 · MEASURED

5.5 Recommended crowd pattern (server owns simple state, clients render with AnimationController and lightweight movement): this is common community practice; no official doc found with numbers for Humanoid vs AnimationController cost. UNKNOWN (official figures).

## 6. UI

6.1 Libraries: React Luau is now maintained by Roblox at `Roblox/react-luau` (tag v17.1.3, last commit 2026-10-29; Wally `roblox/react`, Creator Store asset 15621638430). `jsdotlua/react-lua` last commit 2024-12-04 (v17.2.1) and looks stale. Fusion: latest tag v0.3-beta, last commit 2026-02-01. Vide: 0.4.1, last commit 2026-10-26 (added styling types). Plain Instances plus the native Styling system is a fully supported option.
- GitHub repos above · MEASURED (repo state)

6.2 UI Styling fully released 2026-01-20: `StyleSheet`, `StyleRule` (with `Selector`), `StyleLink`, `StyleDerive`, plus `StyleQuery` (full release 2026-04-09) and Styling Transitions (full release 2026-05-21). Style Editor under Studio UI tab; tokens and themes; tag selectors (`.tag`).
- https://devforum.roblox.com/t/full-release-ui-styling-is-officially-released/4275082 · 2026-01-20 · MEASURED
- https://devforum.roblox.com/t/full-release-stylequery-more-styling-features/4566519 · 2026-04-09 · MEASURED
- https://devforum.roblox.com/t/full-release-styling-transitions/4646870 · 2026-05-21 · MEASURED

6.3 New `UIShadow` (native shape and text shadows): `BlurRadius`, `Color`, `Transparency`, `Offset`, `Spread`, `Inset`, `ShowBehindParent`, `Mode` (text shadows), `ZIndex`, `Enabled`; multiple per parent; follows UICorner and rotation; child UIGradient tints it; no Path2D, no textures.
- https://create.roblox.com/docs/reference/engine/classes/UIShadow · 2026-12-05 · MEASURED

6.4 `UIStroke` now has `BorderOffset` (UDim), `BorderStrokePosition` (`Enum.BorderStrokePosition` Center/Inner/Outer), `StrokeSizingMode` (`FixedSize`/`ScaledSize`), `ZIndex`, and multiple UIStrokes per object are allowed, alongside `ApplyStrokeMode`, `LineJoinMode`, `Thickness`, `Color`, `Transparency`.
- https://create.roblox.com/docs/reference/engine/classes/UIStroke · 2026-12-05 · MEASURED

6.5 `CanvasGroup` (`GroupTransparency`, `GroupColor3`) uses extra texture memory capped by quality level; past the cap it renders blank. Use static sizes.
- https://create.roblox.com/docs/reference/engine/classes/CanvasGroup · 2026-12-05 · MEASURED

6.6 Safe areas: `ScreenGui.ScreenInsets` (`None`, `DeviceSafeInsets`, `CoreUISafeInsets` default, `TopbarSafeInsets`), `ScreenGui.SafeAreaCompatibility` (`None`, `FullscreenExtension`), `ScreenGui.ClipToDeviceSafeArea`, `GuiService.TopbarInset`, `GuiService:GetInsetArea()`. `StarterGui.ClipsDescendantsSupportsRotation` became default Aug 2026 and was slated for removal Nov 2026.
- https://create.roblox.com/docs/reference/engine/classes/ScreenGui · MEASURED; weekly recap 2026-07-17 · MEASURED

6.7 UIScale strategy: no official phone scale formula found. UNKNOWN; common practice is one `UIScale` per ScreenGui driven by viewport size (STATED). StyleQuery can switch styles by conditions such as orientation (styling announcement) · MEASURED.

6.8 `UIDragDetector` properties include `DragStyle`, `DragSpace`, `DragRelativity`, `BoundingUI`, `BoundingBehavior`, `ResponseStyle`, `Min/MaxDragTranslation`, `Min/MaxDragAngle`, `ReferenceUIInstance`, `SelectionModeDragSpeed`; events `DragStart`, `DragContinue`, `DragEnd`.
- https://create.roblox.com/docs/reference/engine/classes/UIDragDetector · 2026-12-05 · MEASURED

6.9 Gamepad selection: `GuiService.SelectedObject`, `GuiService:AddSelectionParent()`, `AddSelectionTuple()`, `GuiObject.Selectable`, `NextSelectionUp/Down/Left/Right`. Since the IAS release, gamepad-selected UI routes button presses into IAS.
- GuiService reference; IAS release post · MEASURED

6.10 `ProximityPrompt.Style = Enum.ProximityPromptStyle.Custom` hides default UI; build your own from `ProximityPromptService.PromptShown/PromptHidden/PromptTriggered/PromptButtonHoldBegan/Ended`. `ProximityPromptService.MaxPromptsVisible` exists.
- ProximityPrompt / ProximityPromptService reference · MEASURED

6.11 `ParticleEmitter2D` (UI particles) is in beta. Do not ship on it.
- https://create.roblox.com/docs/ui/2D-particle-emitters · 2026-12-05 · MEASURED

6.12 Fonts via `Font.fromName(<family>)` (families in `rbxasset://fonts/families/`): BuilderSans, BuilderExtended, BuilderMono, Montserrat, Roboto, RobotoCondensed, RobotoMono, Inconsolata, JosefinSans, Michroma, Oswald, TitilliumWeb, Ubuntu, Nunito, Jura, Zekton, Merriweather, SourceSansPro, Arimo and more. Premium-looking picks: BuilderSans/BuilderExtended (Roblox's own UI face), Montserrat, Michroma (wide display), Oswald (condensed headings), JosefinSans, RobotoMono/BuilderMono for numbers. Gotham is in `Enum.Font` (`Gotham`, `GothamMedium`, `GothamBold`, `GothamBlack`). Custom uploaded fonts via `Font.fromId`: not covered here.
- https://create.roblox.com/docs/reference/engine/datatypes/Font · 2026-12-05 · MEASURED

6.13 Rich text and emoji consistency across platforms: UNKNOWN (no doc statement found).

## 7. Avatar

7.1 AvatarEditorService: inventory needs `PromptAllowInventoryReadAccess()` once per session; catalog search with `SearchCatalogAsync(CatalogSearchParams)` (`SearchCatalog` deprecated); `GetItemDetailsAsync`, `GetBatchItemDetailsAsync`, `GetOutfitsAsync`, `PromptSaveAvatar(humanoidDescription, rigType)`, `PromptCreateOutfit`, `ConformToAvatarRulesAsync`, `CheckApplyDefaultClothingAsync`. Many non-Async names are now deprecated.
- https://create.roblox.com/docs/players/avatar-editor · reference · 2026-12-05 · MEASURED

7.2 Buying catalog items in game: `MarketplaceService:PromptPurchase(player, assetId)`, `PromptBundlePurchase(player, bundleId)`, `PromptBulkPurchase(player, lineItems, options)` (server-only, max 20 avatar items; timed purchase options now rejected). Commission: an in-game sale gives the item creator 30% and the game owner 40%; 30-day escrow.
- MarketplaceService reference; https://create.roblox.com/docs/marketplace/marketplace-fees-and-commissions · 2026-12-05 · MEASURED

7.3 Applying outfits: `Humanoid:ApplyDescriptionAsync(desc, assetTypeVerification)` and `ApplyDescriptionResetAsync` (the non-Async versions are deprecated); `Players:GetHumanoidDescriptionFromUserIdAsync(userId)`. Emotes: `HumanoidDescription:SetEmotes / GetEmotes / SetEquippedEmotes / AddEmote / RemoveEmote`, `Humanoid:PlayEmoteAsync`. Changes after `CharacterAppearanceLoaded` disable SLIM for that avatar.
- Humanoid, HumanoidDescription reference; SLIM doc · MEASURED

7.4 `StarterPlayer.AvatarJointUpgrade` (AnimationConstraint + BallSocketConstraint joints instead of Motor6D), `StarterPlayer.ClassicDeath`, `Workspace.AvatarUnificationMode`. Full-body animation rigs (fingers, clavicles) for R15 platform avatars launched spring 2026.
- StarterPlayer reference; https://devforum.roblox.com/t/creator-roadmap-2026-spring-update/4625473 · 2026-05-08 · MEASURED

7.5 How role-play games run clothing stores: build a catalog with `SearchCatalogAsync`, preview by applying a `HumanoidDescription` server-side, sell with `PromptPurchase`/`PromptBulkPurchase` (earning the 40% commission), save outfits with `PromptCreateOutfit`. This is a standard pattern assembled from the APIs above; no single official guide. STATED.

## 8. Audio

8.1 Both systems are supported; `Sound` is not deprecated. Newer API: `AudioPlayer` → `Wire` → `AudioEmitter` (3D) or `AudioDeviceOutput` (2D); `AudioListener` (usually on the camera), effects (`AudioEqualizer`, `AudioReverb`, `AudioCompressor`, `AudioFader`, `AudioLimiter`, etc.), `AudioTextToSpeech`, `AudioSpeechToText`.
- https://create.roblox.com/docs/audio · 2026-12-05 · MEASURED

8.2 Acoustic Simulation (occlusion, reflection, diffraction) is out of beta as of 2026-09-22: `SoundService.AcousticSimulationEnabled = true`; works only with the new Audio API (Sound support is being worked on).
- https://devforum.roblox.com/t/full-release-acoustic-simulation-emit-audio-with-presence/4307121 · created 2026-01-28, full release update 2026-09-22 · MEASURED

8.3 Asset rules: Creator Store has 100,000+ free, licensed SFX and music tracks usable in any game. Your own uploads are private to you until you grant use to specific experiences or users through asset privacy. Upload limits: < 20 MB, < 7 minutes; 2,000 per 30 days if ID-verified, 100 if not.
- https://create.roblox.com/docs/audio/assets · 2026-12-05 · MEASURED

8.4 Finding audio IDs without login: `GET https://apis.roblox.com/toolbox-service/v2/assets:search?searchCategoryType=Audio&query=<text>&maxPageSize=<n>` returned JSON with asset id, title, durationSeconds, artist and creator (for example `9112759731` "City Night Ambience 3 (SFX)" by ProSoundEffects) with no authentication on 2026-12-05. Undocumented; may change. In-engine option: `AssetService:SearchAudioAsync(AudioSearchParams)` (low rate limit; wrap in pcall).
- Live test 2026-12-05 · MEASURED (test only, undocumented)
- AssetService reference · MEASURED

## 9. Text and chat

9.1 All player-to-player chat must go through `TextChatService` (legacy chat is gone). "Chat" = any back-and-forth in under 60 seconds: phones, radios, DMs, custom chat windows count. Player-editable text (signs, pet names, plates) must be filtered and rate-limited to one submission per player per minute. Violations can trigger "temporary text limits" (all text features rate-limited to 1 per 60 s per player, at least 24 h, needs a game update to lift) or a takedown. By May 2027, all preset phrases must use Quick Words (Creator Hub > Configure > Chat > Quick Words; up to 4 categories of 3-12 phrases).
- https://create.roblox.com/docs/chat/guidelines · https://create.roblox.com/docs/ui/temporary-limits · 2026-12-05 · MEASURED

9.2 Filtering: `TextService:FilterStringAsync(text, fromUserId)` → `TextFilterResult:GetNonChatStringForBroadcastAsync()` for text everyone sees (signs, house names, plates), or `GetNonChatStringForUserAsync(toUserId)` for one viewer. Must run on the server.
- https://create.roblox.com/docs/ui/text-filtering · 2026-12-05 · MEASURED

9.3 Age check to chat live globally since 2026-01-07: users must pass facial age estimation or ID to chat; users can chat only with their own and adjacent age groups (example from the post: 9-12 can chat with under 9, 9-12 and 13-15; the full group list was not re-verified here; under 9 needs parental consent; the system is designed to stop under-16s chatting with adults); Trusted Connections bypass for 13+. Assume many players cannot chat with each other. APIs: `TextChatService:CanUserChatAsync`, `CanUsersChatAsync(from, to)`, `CanUsersDirectChatAsync`, `GetChatGroupsAsync(players)` (returns arrays of opaque group IDs; requires agreeing to usage terms). In-game social media links and `AllowedExternalLinkReferences` are no longer allowed (Feb 2026). A "Text Chat" matchmaking signal can group players who can chat.
- https://devforum.roblox.com/t/age-check-requirement-to-chat-now-live-globally/4226101 · 2026-01-07, update 2026-02-20 · MEASURED
- https://devforum.roblox.com/t/age-check-to-chat-update-fast-follow-roadmap/4238626 · 2026-01-09 · MEASURED
- Full list of age-group boundaries: UNKNOWN here (see https://about.roblox.com/newsroom/2026/01/roblox-age-checks-required-to-chat)

## 10. Engagement APIs

10.1 AnalyticsService (current names): `LogEconomyEvent(player, flowType: Enum.AnalyticsEconomyFlowType, currencyType, amount, endingBalance, transactionType, itemSku?, customFields?)`; `LogFunnelStepEvent(player, funnelName, funnelSessionId?, step, stepName?, customFields?)`; `LogOnboardingFunnelStepEvent(player, step, stepName?, customFields?)`; `LogCustomEvent(player, eventName, value?, customFields?)`; `LogProgressionEvent/StartEvent/CompleteEvent/FailEvent`; new `LogJourneyEvent(player, journeyName, nodeName, journeySessionId?, customFields?)` (non-linear paths, Sankey view); `GetPlayerSegmentsAsync(player)`. `FireCustomEvent`, `FireEvent`, `FireInGameEconomyEvent`, `FireLogEvent`, `FirePlayerProgressionEvent` are deprecated.
- https://create.roblox.com/docs/reference/engine/classes/AnalyticsService · 2026-12-05 · MEASURED

10.2 Experience Notifications: game needs ≥ 100 visits, not under moderation, and you must be able to manage it. Delivered only to opted-in users aged 13+. Opt-in prompt (client): `ExperienceNotificationService:CanPromptOptInAsync()` then `:PromptOptIn()`, event `OptInPromptClosed`. Sending: create a notification string in Creator Hub, then use the Open Cloud Luau package (`createUserNotification` with `messageId`, optional `parameters`, `launchData`) or the Open Cloud REST API.
- https://create.roblox.com/docs/production/promotion/experience-notifications · 2026-12-05 · MEASURED

10.3 Invites and friends: `SocialService:PromptGameInvite(player, experienceInviteOptions?)`, `CanSendGameInviteAsync(player, recipientId?)`, event `GameInvitePromptClosed`; also `PromptLinkSharingAsync`, `GetPartyAsync`. Friend join detection: `Player.FollowUserId` (who they followed in), `Player:IsFriendsWithAsync(userId)`, `GetFriendsInServerAsync`, `GetFriendsOnlineAsync`.
- SocialService and Player reference · MEASURED

10.4 BadgeService: `AwardBadgeAsync(userId, badgeId)` (old `AwardBadge` deprecated), `UserHasBadgeAsync`, `CheckUserBadgesAsync`, `GetBadgeInfoAsync`.
- BadgeService reference · MEASURED

10.5 MarketplaceService: `UserOwnsGamePassAsync(userId, gamePassId)`; `PromptGamePassPurchase(player, gamePassId)` + `PromptGamePassPurchaseFinished`; `PromptProductPurchase(player, productId)`; `ProcessReceipt` callback (return `Enum.ProductPurchaseDecision.PurchaseGranted`) still works, but new `BindReceiptHandler(Enum.ReceiptType.DeveloperProduct, handler, filter?)` (handler returns `Enum.ReceiptDecision.Processed` or `NotProcessedYet`; bound handlers take precedence and fall through to ProcessReceipt); `PromptSubscriptionPurchase(player, subscriptionId: string)`, `GetUserSubscriptionStatusAsync(player, subscriptionId)`, `GetUserSubscriptionDetailsAsync`, `GetSubscriptionProductInfoAsync`; `GetProductInfoAsync(id, infoType)` (old `GetProductInfo` deprecated); `GetDeveloperProductsAsync`, `GetUsersPriceLevelsAsync`, `RankProductsAsync`, `RecommendTopProductsAsync`. Concurrent calls to some APIs are now transparently batched.
- https://create.roblox.com/docs/reference/engine/classes/MarketplaceService · https://create.roblox.com/docs/scripting/transparent-batching · 2026-12-05 · MEASURED

10.6 PolicyService: `GetPolicyInfoForPlayerAsync(player)` returns `ArePaidRandomItemsRestricted`, `IsPaidItemTradingAllowed`, `AreAdsAllowed`, `IsSubjectToChinaPolicies`, `IsEligibleToPurchaseSubscription`, `IsEligibleToPurchaseCommerceProduct`, `IsContentSharingAllowed`, `IsEndlessContentAutoplayAllowed`, `IsEndlessContentLoadAllowed`, `IsPhotoToAvatarAllowed`, `AllowedExternalLinkReferences` (now returns empty). Gate loot boxes and trading on these.
- PolicyService reference · MEASURED; age-check post 2026-02-20 · MEASURED

## 11. Servers

11.1 Max players: set per place in Creator Dashboard; `Players.MaxPlayers` is read-only in scripts. Voice chat needs ≤ 100. Platform upper limit: UNKNOWN (not stated in current docs). 16 is fine.
- Players reference; https://create.roblox.com/docs/chat/voice-chat · MEASURED

11.2 Teleports: use `TeleportService:TeleportAsync(placeId, players, teleportOptions)`. Reserved servers now use `TeleportOptions.ReservedServerId` = any string you generate (e.g. `HttpService:GenerateGUID(false)`); first teleport creates the server, reusing the ID routes to it. `TeleportService:ReserveServer` and `ReserveServerAsync` are deprecated. VIP (private) servers: `TeleportOptions.VipServerId`. Roblox Plus includes only one free private server per game since 2026-09-24.
- https://create.roblox.com/docs/projects/teleport-private-servers · 2026-12-05 · MEASURED; weekly recap 2026-07-17 · MEASURED

11.3 Updates and soft shutdown: Creator Hub > Configurations > Server management > Restart Servers, with "Restart only servers with outdated versions" and "Delay server restart" (1-60 min bleed-off). Roblox stops matchmaking to old servers, then teleports each old server's players together to a new-version server. `DataModel.ServerRestartScheduled(restartTime, source, attributes)` fires (`Enum.CloseReason.DeveloperUpdate` or `RobloxMaintenance`). A custom soft-shutdown script is no longer needed.
- https://create.roblox.com/docs/projects/update-games · 2026-12-05 · MEASURED

## 12. Luau

12.1 New type solver: general release 2025-11-20 for nocheck/nonstrict scripts; strict-mode projects stay on the old solver unless `Workspace.UseNewLuauTypeSolver = Enabled`. `Workspace.LuauTypeCheckMode` sets the per-project default mode. Old solver kept "through 2026". Using `--!strict` with the new solver is opt-in and still being polished.
- https://devforum.roblox.com/t/general-release-luau-s-new-type-solver/4084991 · 2025-11-20 · MEASURED

12.2 Native codegen: `--!native` (script) or `@native` (function). Only runs natively on servers and on Android clients (not iOS, PC, console). Costs: compile time, memory, and a total native code cap per game. Use only on hot math code (vehicle math on server, crowd simulation).
- https://create.roblox.com/docs/luau/native-code-gen · 2026-12-05 · MEASURED

12.3 Parallel Luau: scripts under `Actor` instances; `task.desynchronize()` / `task.synchronize()`, `RBXScriptSignal:ConnectParallel()`, `SharedTable`. No instance writes in parallel phases; no `require()` while desynchronized. Stable.
- https://create.roblox.com/docs/scripting/multithreading · 2026-12-05 · MEASURED

12.4 Unsafe to rely on: strict mode under the new solver (still polishing); native codegen on iOS (not supported); anything tagged beta (UI particles). `NextGenerationReplication` means you cannot rely on the ordering of property replication vs remote events.
- Workspace reference · MEASURED

## 13. Security

13.1 Remotes: ~500 requests/s per client, shared across all RemoteEvents (and separately across all UnreliableRemoteEvents). `UnreliableRemoteEvent` payloads over 1000 bytes are dropped; unordered, not resent. Validate types, ranges, ownership and distance on every OnServerEvent; rate-limit per player per remote yourself.
- https://create.roblox.com/docs/reference/engine/classes/UnreliableRemoteEvent · 2026-12-05 · MEASURED

13.2 Server Authority (4.1) blocks speed and teleport hacks for characters and server-owned vehicles at the engine level. Without it, write server-side checks: compare each owned assembly's displacement per Heartbeat against the vehicle's max speed with tolerance, and rubber-band or reclaim ownership (`SetNetworkOwner(nil)`) on violation. (Pattern: STATED; ownership API: MEASURED.)
- https://create.roblox.com/docs/scripting/security/security-tactics · MEASURED

13.3 New Device Trust API: `IntegrityService.EvaluatePlayerDeviceTrust` callback and `Player.DeviceTrustLevel` (`Enum.PlayerDeviceTrustLevel`: Pending, Unknown, None, Standard, Full). Use to gate trading or heist payouts; Unknown ≠ untrusted.
- https://create.roblox.com/docs/scripting/security/device-trust · 2026-12-05 · MEASURED

13.4 `Workspace.RejectCharacterDeletions` exists (blocks client deletion of character parts replicating). Default: UNKNOWN.

## 14. EditableMesh, EditableImage, CSG

14.1 EditableMesh/EditableImage: create with `AssetService:CreateEditableMesh()` / `CreateEditableMeshAsync(content, {FixedSize=false})` and `CreateEditableImage` / `CreateEditableImageAsync`; display with `AssetService:CreateMeshPartAsync(Content.fromObject(em))` and `MeshPart:ApplyMesh()`. Published games need "Allow Mesh / Image APIs" turned on (Creator Dashboard settings or Studio Experience Settings > Security). Loading an existing asset requires it to be owned by or shared with the game owner, Studio user, the client player (client side) or an editable group. Strict client memory budgets; server/Studio/plugins unlimited. `AssetService:CreateDataModelContentAsync()` turns a finished mesh into ephemeral DataModel-scoped opaque content to save memory.
- https://create.roblox.com/docs/reference/engine/classes/EditableMesh · 2026-12-05 · MEASURED

14.2 Saving code-built meshes as normal assets: `AssetService:CreateAssetAsync(object, Enum.AssetType.Mesh, params)` with an EditableMesh uploads a real mesh asset, but only from locally loaded plugins (no prompt). Then reference the new mesh ID in an ordinary MeshPart. Whether a MeshPart linked to an in-memory EditableMesh saves into the place file directly: not documented; treat as NO and use CreateAssetAsync. UNKNOWN (direct save).
- AssetService reference · MEASURED (CreateAssetAsync); direct save UNKNOWN

14.3 Players saving creations: `AssetService:PromptCreatePlatformContentAsync()` (server) currently only supports images from EditableImage; packages from Instances are not supported.
- https://create.roblox.com/docs/projects/assets/in-experience-asset-creation · 2026-12-05 · MEASURED

14.4 CSG: `GeometryService:UnionAsync(part, others, options)`, `SubtractAsync`, `IntersectAsync`, plus `FragmentAsync`, `SplitApartAsync`, `SweepPartAsync` (beta "Solid Modeling On Meshes"), `CalculateConstraintsToPreserve`. Options: `CollisionFidelity`, `RenderFidelity`, `SplitApart` (default true). Returns unparented PartOperations or MeshParts in the main part's coordinate space. Results over 20,000 triangles are simplified to 20,000 (error if impossible). Client calls only work on client-created parts and do not replicate. Usable from plugins in Studio. Whether plugin-made results persist on save like Studio unions: not stated in docs. UNKNOWN (likely, verify).
- https://create.roblox.com/docs/parts/solid-modeling · 2026-12-05 · MEASURED

---

## Recommended settings table

Lighting (Studio Properties; LightingStyle and PrioritizeLightingQuality are not scriptable)
| Property | Value | Why |
|---|---|---|
| `Lighting.LightingStyle` | `Realistic` | top-tier look; scales down on phones |
| `Lighting.PrioritizeLightingQuality` | `true` for the hero look; switch to `false` if phone draw distance suffers in testing | city needs view distance; test both |
| `Lighting.GlobalShadows` | `true` | |
| `Lighting.ShadowSoftness` | `0.2`-`0.35` | Realistic only |
| `Lighting.EnvironmentDiffuseScale` | `1` | PBR ambient |
| `Lighting.EnvironmentSpecularScale` | `1` | PBR reflections |
| `Lighting.Brightness` / `ExposureCompensation` | `2` / `0` (tune) | |
| Children | `Atmosphere`, `Sky`, `Clouds` (under Terrain), `BloomEffect` (low Intensity), `ColorCorrectionEffect`, `ColorGradingEffect` (`TonemapperPreset = Default`), `SunRaysEffect` (subtle) | avoid `DepthOfFieldEffect` and `BlurEffect` except in menus |
| Local lights | `Shadows = false` on most street/interior lights; Range ≤ 120 (hard cap) | shadows die below quality 4 anyway |

Workspace
| Property | Value |
|---|---|
| `StreamingEnabled` | `true` |
| `StreamingMinRadius` | `64` |
| `StreamingTargetRadius` | `1024` |
| `StreamOutBehavior` | `Opportunistic` |
| `StreamingIntegrityMode` | `PauseOutsideLoadedArea` |
| `ModelStreamingBehavior` | `Improved` |
| `PredictiveStreamingMode` | `Enabled` (test; helps fast cars) |
| `EnableSLIMAvatars` | `Enabled` |
| `Model.LevelOfDetail` on static buildings/props/parked cars | `SLIM` |
| `MeshStreamingAndImprovedLods` | `Enabled` (watch the low-LOD bug) |
| `RenderingCacheOptimizations` | `Enabled` |
| `ClientAnimatorThrottling` | `Enabled` |
| `SignalBehavior` | `Deferred` |
| `AuthorityMode` | `Server` (decide at project start; auto-sets NextGenerationReplication, PlayerScriptsUseInputActionSystem, UseFixedSimulation, Deferred signals, streaming) |
| `PlayerScriptsUseInputActionSystem` | `Enabled` |
| `UseNewLuauTypeSolver` | `Enabled` only if the team writes `--!strict` and accepts rough edges; else `Default` |
| `LuauTypeCheckMode` | `Nonstrict` |

StarterPlayer
| Property | Value |
|---|---|
| `LuaCharacterController` | `LuaCharacterController` (momentum on moving vehicles) or `Legacy` if Humanoid-dependent libraries are used |
| `CreateDefaultPlayerModule` | `true` |
| `AvatarJointUpgrade` | `Enabled` (test with emotes and seats) |
| `EnableDynamicHeads` | `Enabled` |
| `LoadCharacterAppearance` | `true` |
| `UserEmotesEnabled` | `true` |
| `CameraMaxZoomDistance` | `40`-`60` (city) |
| `DevTouchMovementMode` / `DevComputerMovementMode` | `UserChoice` |
| `EnableMouseLockOption` | `true` (CCL turns shift-lock off by default) |

---

## Things the Builder must verify at build time
1. Server Authority decision: build a vehicle prototype under `AuthorityMode = Server` and measure mispredictions on a mid-range Android phone before committing; confirm the 8-track Animator and 64-attribute limits are still in the Known Issues list.
2. `ImprovedPhysicsReplication` becomes default-on 2027-01-11: test cars with it enabled now.
3. SLIM generation actually ran (place saved to Roblox, Team Create on, wait 1-2 min); check for z-fighting on flush parts.
4. `MeshStreamingAndImprovedLods` low-LOD bug on phones.
5. Every streamed-instance reference uses WaitForChild on atomic roots or tag signals; loading screen does not wait for map parts; homes preload with `RequestStreamAroundAsync`.
6. DataStore budgets in Data Stores Observability under 16-player servers; ProfileStore still 1.0.3 and still recommended.
7. Chat: no custom chat surfaces; phone or radio features go through TextChatService; house names, pet names and plates filtered with `GetNonChatStringForBroadcastAsync` and rate-limited to 1/min.
8. Receipts: choose `BindReceiptHandler` or `ProcessReceipt` and make it idempotent (ProfileStore `LastSavedData`).
9. IAS: driving context priority vs default player scripts; touch buttons don't overlap the moved default thumbstick and jump button.
10. Audio IDs pulled from the toolbox endpoint actually play in the published game (licensed Creator Store audio) and are not private uploads.
11. Font choices render on all platforms; rich text and emoji appearance on iOS, Android, PC.
12. EditableMesh-built assets: upload with a local plugin via `CreateAssetAsync`, then reference IDs; confirm plugin-made GeometryService unions persist after save and reopen.
13. Real-device frame time and memory on a 3-4 GB Android phone at quality levels 1-4 (shadows off below 4).
14. Quick Words migration for any preset phrase system before May 2027.
