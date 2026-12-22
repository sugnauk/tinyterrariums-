# Construction milestone
- v2 deployed baseline: empty jar, 46 miniatures, slow growth, basic shelf and ambient view.
- v3: replaced height-column settling with granular occupancy. Kept backward-compatible column serialization and the original art models.
- Automated headless checks (including v2 save migration): gravity, sand/water conservation, cavity collapse, rock displacement, spring recirculation, communicating reservoirs, material inventory and undo/redo, save roundtrip.
- Performance: CPU benchmark `tests/benchmark.gd` stress run (2424 cells) measured physics p95 12.1ms and mesh p95 16.8ms on the development executor. These are separate CPU measurements, not phone FPS. Time budgets reduce spikes but larger scenes need further profiling. Chunk meshes, adaptive active-cell and mesh budgets, runtime telemetry in shelf panel.
- Manual Godot screenshots captured of blank jar, a manually prepared pond and pouring. Browser workflow captures actual touch playtest and gates publishing.

## Living garden
- Phase 5–6 first pass: real-time species timings, seed packets, growth stages, individual health, substrate-connected roots, pruning, light and local inspection, offline health protection and persistent environmental data.
- Headless ecology regression tests: normal growth, connected roots, tutorial acceleration, stress/recovery, online death, offline protection, stocking and save migration.

- Phase 5–6 deployed successfully as b46ef09 (Actions 50859241919); browser smoke tested actual mobile seed placement and plant diagnostics.
- Phase 7 wildlife first pass: connected-water navigation and land movement, persistent actors, articulated tails/wings, feeding, conditional breeding and species journal. Headless tests verify isolated ponds, paths, autonomous position changes, actor identity through rebuild, feeding and reproduction.

- Phase 8 first loop: new saves restrict access to basic starter content, staged exhibition goals, naming, concrete jar purchases, gradual unlocks and passive income from displayed ecosystems. Existing advanced saves keep access. Headless tests verify all progression, rewards cannot be claimed twice and inactive exhibition income is retained.

- Phase 9 commerce first pass: shared finite miniature/seed inventory, purchases and stage kits, renewable seed harvesting, named timed health commissions, reputation, irreversible sales with archived photograph, replacement containers and shelf capacity expansions. Native transaction tests pass. Phase 8 browser test surfaced an unsuccessful stone drop; physics spawn now clears the entire rock footprint and nearby placement retries.

- Phase 10 architecture first pass: dry-footprint or waterfront bank validation, miniature crane preview with rotation and lowering, structural damage after excavating support, visible collapsed ruins; four newly modelled architectural props. Headless tests verify unsupported placement rejection, correct bank selection, stock use, rotation and structural failure. Shop playtest reached real first exhibition and purchase; the browser failure was in a test re-opening an already opened bag, now fixed.

- Phase 11 incubator first pass: six profiles, adjustable temperature/humidity, weather mode and light cycle; physical surface freezing, snow accumulation and thaw. Climate regression verifies conversion mass and save. Architecture browser run passed actual starter, first bloom, exhibit, purchase, shop, water, undo/redo, and backup restoration; wildlife fixture had been overwritten by the outgoing game's autosave. Browser fixtures now inject at document initialization.

## Phase 12 — collection expansion (first substantial content pass)
- 58 additional original miniatures across 10 trees, 16 plants, 12 animals, 8 geology types and 12 architecture/decoration types, for 109 placeables total. A dedicated decor category and cross-category name search keep the larger collection navigable.
- Species have defined growth conditions and durations; new stones have real conserved material identifiers and varied solid shapes; new architecture participates in footing checks, crane placement and finite inventory. New animal species join their appropriate movement families.
- The thumbnail sheet is rendered from game meshes (and real lattice stone geometry) by `tools/render_catalogue.gd`.
- Nine native suites pass, including a catalogue regression exercising each new geometry generator, pricing/gating and all eight new rock types with conservation/save checks. Web smoke now checks expanded tree collection and cross-category search.

## Phase 13 — genetic lineages (first pass)
- Added bounded fictional inheritable traits for colour variant, size, growth rate, moisture and temperature preference, and generation.
- Mature healthy plants can contribute inherited seed packets to a selectable seed bank; choosing a packet consumes that exact genotype, not anonymous stock.
- Select fish for breeding; chosen mature healthy compatible parents must remain in the same connected pond. Offspring receive inherited traits with bounded mutation.
- Visual colour variants, size and ecological effects are applied to actual specimens; rarity and generation are visible in inspection and variant discoveries are kept in the journal.
- All ten native test suites pass. Genetics regression covers inheritance, mutation, seed selection, undo, save, tint, discoveries and selected breeding.

## Habitat discovery research follow-up
- Benchmarked 15 garden/idle/collection games using official developer/store descriptions. Working title has unrelated games using the same name; do not rename without a title decision.
- Five habitat visitor rules and actual temporary animated models, persisted sighting/cooldown and recent offline changes; ordinary live residents and economy remain independent.
- All eleven headless suites passed locally. Browser fixture verifies the visitor appears in the journal and save, does not enter purchased/resident inventory.
