# Changelog

All notable changes to **Plumbob Engine** are documented in this file.

## [0.9.5] - 2026-12-06

- Added **Smooth Edges** and **FSR Upscaling** to **Options → Graphics**. When you zoom in, objects, walls, and floors get clean, smooth outlines instead of stair-stepped pixels. Both need Anti-alias turned on.
- Fences have softer edges, and the soft shading from **Enhanced Graphics** follows the edges of Sims and objects more closely.
- TV shows on cheap and expensive TVs now play their sound at the right pitch.
- Custom content: a loose object file now replaces the matching object from the game's archives, even when the names differ or an expansion pack has its own copy. Custom careers from a loose `work.iff` are loaded too.
- Costumes and outfits that include their own head no longer show a second head.
- Visitors created by objects no longer count as family friends.
- Every neighbor now shows up correctly in pie menus that list neighbors.
- Large objects that cover several tiles no longer block themselves when you place them.
- One broken object no longer stops a saved lot from loading.
- Pie menus open faster.

## [0.9.4] - 2026-12-04

- Refined **Enhanced Graphics** soft shading and sun shadows.

## [0.9.3] - 2026-12-04

- Fixed clicking Sim portraits in the Live Mode HUD (`LiveController.PointerAndScriptView`) dispatching `selectSim` to the simulation alongside updating active client selection and camera centering, and hardened neighborhood and saved-lot IFF loading (`Neighbors`, `NeighborhoodExport`, `SavedLotObjectLoader`, `SavedLotSerialization`, `World.LifecycleAndHazards`) against duplicate `FAMs` chunks, duplicate `NBRS` slot entries, and duplicate `OBJM` object IDs.
- Fixed multi-story wallpaper previews and cutaway targeting on upper stories (`SceneExporter.WallsAndGhosts`, `SceneExporter.CutawayAndAnimation`, `LiveController.KeyboardAndCamera`, `SimulationServer`), keeping cutaway rays scoped to the active floor and preserving lower-floor walls in place while painting upper floors.
- Accelerated Build-mode wall and wallpaper hover/drag previews (`SceneExporter.LotBuilder`, `LotScene`, `LotRenderer`, `InMemorySessionAssets`) by reusing retained terrain/static meshes, cached room lighting, already-uploaded GPU textures, and unchanged off-lot surroundings (`CanReuseSurroundings`) across preview frames instead of re-reading unchanged texture pixels or rebuilding surroundings.
- Added 6-slot cached **Object Ambient Occlusion** (`AoSlotKeys`) with camera-pan scrolling, incremental dirty-box scissoring, and footprint-isolated cache invalidation (`DirtyPrintMask`) in **Enhanced Graphics** (`LightingClientPlugin`), encoded full-height vs. cut-down wall flags in architectural G-buffer masks (`LotRenderer.EnvironmentPasses`) so cut-down stubs do not cast full-height occlusion or wall-snap artifacts, and tightened **Seasons** winter scissor regions and snow surface shading across synchronized Metal, Vulkan, and Direct3D 12 shaders.

## [0.9.2] - 2026-12-02

- Added **Select a Neighborhood** (`OriginalSavesOverlay`, `SaveManager`) from a new top-banner **Choose Neighborhood** medallion, discovering all installed base neighborhoods (`Neighborhood 1` through `Neighborhood 8`, including `Neighborhood 2` with the Mashugas and Livin' Large Sim Lane houses) alongside custom towns with zoomed district previews, Sim portrait strips, resident family lists, inline rename, one-click `Copy`, sub-second `Reset` (`With Sims` / `Empty`) with automatic rolling safety backups, and per-profile `Delete`.
- Added sandboxed lot-session staging and crash-safe journaled commits (`AtomicSaveCommitter`) across home lots and away trips so exiting without saving reverts all mid-lot neighborhood, character, house, and plugin changes, and defaulted `ExportHTML` off (migrating legacy `options.json` once) for sub-second in-lot saves.
- Split **Seasons** into dedicated modular passes (`seasonAutumn`, `seasonWinter`, `snowField`, `seasonWinterResolve`) with vanilla night-tint support when **Enhanced Graphics** is off, and upgraded **Enhanced Graphics** with dedicated object ambient occlusion (`objectAo`, `objectAoFilter`), filtered sun shadows (`sunFilter`), and refined `ambient` / `radiance` passes across synchronized Metal, Vulkan, and Direct3D 12 shaders.
- Added GPU-rendered, disk-cached neighborhood lot thumbnails (`LotThumbnailGenerator`) with baked thumbnail AO, aspect-fitted 4K neighborhood backdrops with classic outer fill and native top-banner medallion spacing, sequential startup intro dialog audio playback, residential community-trolley pruning, and multi-tile `ObjectCatalog` discovery when graphics reside on sub-tiles.

## [0.9.1] - 2026-11-29

- Fixed standalone release bundles stamping `SimsPluginApi.dll` with `0.x.y.0` instead of `1.0.0.0` and hardened `PluginHost` / `ClientPluginHost` assembly resolution so bundled **Enhanced Graphics**, **Seasons**, **Smart Free Will**, and **Custom Content Browser** plugins load, render dynamic lighting/shadows and the HUD weather indicator, and respond to Options menu clicks across macOS, Windows, and Linux.
- Fixed extended lot street reconstruction (`LotSurroundings`) on corner, T-intersection, half-street, and boulevard lots (including 7 Sim Lane, Downtown, Old Town, and Studio Town): centerline-split border streets now mirror their outer lanes, grass verge, and sidewalk across corners, outgoing roads skip intersection boxes and crosswalks when sampling repeating road patterns, short road stubs synthesize full 3-tile yellow centerline dashes, and non-road perimeter sidewalks/driveway aprons no longer extrude off-lot.

## [0.9.0] - 2026-11-27

- Added multi-story architecture up to 16 floors with progressive Build-mode floor unlocking and empty-story collapse, full `Arry` save/reload persistence, multi-floor stair routing and direct upper-staircase interaction, an animated HUD story-stack selector (preserving classic 2-story controls), and two-band overhead/voxel exports.
- Added seamless extended lot surroundings (`LotSurroundings`, `SceneExporter.Scenery`) with terrain/hill boundary easing, mirrored and continued roads, and biome-matched off-lot flora integrated with **Enhanced Graphics** and **Seasons**, alongside smooth off-screen vehicle, pedestrian, and stray transit (`OffLotTransit`).
- Added in-app GitHub update checks and self-updating (`ClientUpdater`) with ETag caching, SHA-256 and archive verification, neighborhood update and progress dialogs, and atomic bundle/directory swap-and-relaunch across macOS, Windows, and Linux.
- Upgraded **Enhanced Graphics** with dedicated sun-shadow (`sunShadow`) and indirect-radiance (`radiance`) passes and static-frame convergence, expanded **Seasons** with surrounding-scenery autumn leaf rings, falling-leaf atmosphere particles, and Play Options **Season Length** and **Climate** steppers, and added native Options subpages and `About` popups across **Enhanced Graphics**, **Seasons**, and **Smart Free Will**.
- Added automatic and manual **UI Scale** controls, sharp vector Options/UI controls and icons, streaming `.far` and lazy `Downloads/` `.iff` loading, case-insensitive Linux/macOS archive and audio discovery, nested custom skin/wallpaper/floor catalog loading, saved-lot `OBJM` multi-tile and mid-interaction `PendingActionRequests` recovery, and pet animation, menu-token, and short-step routing fixes.

## [0.8.7] - 2026-11-25

- Fixed classic room and outdoor lot lighting multipliers converting sRGB tints into linear space (`LotRenderer`), preventing washed-out lighting when **Enhanced Graphics** is disabled.

## [0.8.6] - 2026-11-25

- Refined **Seasons** autumn flora classification, expanded per-lot flora stamp capacity, and added deciduous shrub leaf-drop rings with synchronized Metal, Vulkan, and Direct3D 12 trail shaders.
- Added live multi-slot GPU video and synchronized audio capture (`LiveVideoRecorder`) with optional cursor compositing, `--mute-capture`, and smooth scripted camera/clock choreography.

## [0.8.5] - 2026-11-25

- Added the dual-side Simulation and Client Plugin SDK (`ISimsPlugin` + `ISimsClientPlugin` / `ClientPluginHost`) with managed GPU render passes, audio filtering, 2D HUD widgets and toasts, declarative Options pages, declarative pack cheats, and SimAntics global hooks.
- Unified **Enhanced Graphics** and **Seasons** plugin sources under `native/Plugins/` in `PlumbobEngine.sln` with built-in SPIR-V shader reflection, `SimsSDL --build-pack` sealing, and separated core/pack Metal, Vulkan, and Direct3D 12 shaders.
- Added real-time dynamic vehicle shadows and live voxel-map updates for arriving and departing vehicles (School Bus, Carpool, and service cars), along with neighbor menu name and vector UI scroll-arrow polish.

## [0.8.0] - 2026-11-24

- Added multi-stage seasonal deciduous foliage synthesis (autumn leaf drop to winter bare branches), multi-batch snow footprint trails, and updated **Seasons** and **Enhanced Graphics** Metal, Vulkan, and Direct3D 12 shaders.
- Added zero-copy direct pack overlays (`DirectPackOverlay`) to skip filesystem content mounts when only plugin/shader packs are active, along with full stale-session directory cleanup.
- Upgraded base-game roaches stomp/spray BHAV chaining, tightened autonomy candidate filtering, ensured opt-in packs (**Smart Free Will** and **CC Folder Browser**) stay off by default across both standalone bundles and `--packs` multi-pack roots, and added `--record-manifest` video rendering.

## [0.7.1] - 2026-11-23

- Fixed active per-Sim motive deltas (such as bed comfort/energy recovery and work/school shifts) persisting across save/load, with automatic recovery for older mid-sleep and mid-shift saves.
- Enabled editing unoccupied residential lots directly in Simless Buy/Build mode from the neighborhood screen (including vacant lots with stray animals) and excluded Magic Town residential lots from standard Simoleon starter-home highlights.

## [0.7.0] - 2026-11-23

- Added the optional **Smart Free Will** pack (Plugin API v6) with full-lot Sim awareness, personality-driven autonomy, social chain reactions, wordless overhead thought bubbles, and in-game switching between Smart, Mastermind, and Classic Free Will.
- Upgraded **Enhanced Graphics** and **Seasons** with voxel-hull orthographic depth maps, contact and ambient occlusion refinements, and synchronized Metal, Vulkan, and Direct3D 12 shaders.
- Improved SimAntics interaction parity, stair/portal routing, Buy/Build placement ghosts, `Alt+Enter` fullscreen toggling, and live shader hot-reloading (`--hot-reload-shaders`).

## [0.6.1] - 2026-11-22

- Modularized engine, simulation server, scene exporter, lot renderer, and live UI controller assemblies under `PlumbobEngine.sln`, removed external MonoGame framework dependency, hardened shader/bundle verification across macOS (Metal), Windows (Direct3D 12 & Vulkan), and Linux (Vulkan), and bundled **Enhanced Graphics**, **Seasons**, and optional **CC Folder Browser** packs.
