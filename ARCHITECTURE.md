# Architecture
Godot 4.8 GL Compatibility, single-threaded WebAssembly export, low-resolution 360×640 viewport with native-resolution HTML controls. `jar.gd` hosts the scene/state/commands, catalogue models and legacy ecology. `granular.gd` owns packed material occupancy, active cells, rock groups and dirty chunks. `terrain.gd` extracts exposed faces in 8×8-column chunks. `earth.gdshader` and `water.gdshader` provide stepped shading and animated water highlights. `glints.gd` handles glass reflections and package feedback. Browser inputs use the JavaScriptBridge. Save v3 preserves v2/v1 data and adds inventory, rock groups and springs; native file writes use a temporary file and backup; browser storage uses an atomic localStorage value with a backup and explicit backup export and restore. GitHub Actions runs headless simulation tests and browser screenshots before existing Pages deployment.

- `ecology.gd` owns the pure species/soil/ecological simulation; `jar.gd` presents individual organism health, growth meshes and inspect/seed interactions. Legacy item triples migrate lazily to a fourth metadata dictionary. Save format stays additive v3.

- `wildlife.gd` provides bounded voxel-connected aquatic routes, supported land routes and breeding rules. Actor models live separately from static terrain/vegetation; stable IDs preserve movement through visual rebuilds.

- `workshop.gd` defines unlock tiers, concrete exhibition goals, the health/diversity income formula and fractional credit. Additive save fields maintain progression and naming without discarding legacy saves.

- `commerce.gd` owns stage kits, prices, stock categories, condition-based commission timers and sale appraisal. Mutating transactions go through jar commands and persist stock, contracts, reputation and sold archive.

- `architecture.gd` defines size/footprint sampling and structural health from current material occupancy. Preview objects do not spend stock; lower validates foundation and records rotation, health and support height. Static batches transform detailed models to miniature scale.

- `climate.gd` owns profiles, automatic weather, configurable light cycle and bounded physical water/snow/ice phase changes; ecology uses the selected temperature/humidity targets.

Phase 12: `catalogue.gd` defines family entries and progression gates; `miniature_models.gd` makes original 3D geometry; `tools/render_catalogue.gd` generates the web atlas from that geometry; `tests/catalogue.gd` exercises model generation, material conservation and serialization.

Genetics: `genetics.gd` owns trait normalization, founder variation/crossing, labels, rarity and tint; per-specimen genes and per-species seed bank are saved, seed inventory included in undo snapshots, and `tests/genetics.gd` verifies inheritance and actual inventory conservation.
