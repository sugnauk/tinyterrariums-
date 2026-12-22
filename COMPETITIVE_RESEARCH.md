# Gardening and living-collection benchmark
Research snapshot: 22 December 2026. Sources below are store/developer descriptions, plus selected public reviews. Ratings demonstrate reception, not causality or revenue. The goal is to derive transferable mechanics and an original implementation, not reproduce the references' assets or interfaces.

| Reference | What works | Our version |
|---|---|---|
| [Viridi](https://store.steampowered.com/app/375950/) | Real-time, forgiving succulent care; affection through individual plants; weekly free seedlings | Slow maturation, health warnings and recovery, named favorite specimens, rotating nursery freebie with no missed-day punishment |
| [Plant Tycoon](https://store.steampowered.com/app/16120/) | Breeding as an investigative economy: raise specimens, cross varieties, discover valuable species and fund supplies | Scientific field notes, pollen selection, inherited patterns, propagation and seed archives; never make rarity a real-money gamble |
| [Koi Farm](https://koifarmgame.com/presskit.html) | Procedural patterns, deliberate selection, collection book and shareable koi | Pixel-scale koi pattern genes, exact parent selection, lineages, specimen cards and local export/import |
| [Neko Atsume](https://play.google.com/store/apps/details?id=jp.co.hit_point.nekoatsume) | Specific habitats/items attract collectible visitors, rather than simply purchasing them | Habitat-qualified transient wildlife, real-time observation and per-jar sightings; five original habitat interactions implemented |
| [Garden Galaxy](https://store.steampowered.com/app/1970460/) | Unfolding decor collection, themed sets, flexible storage and idle visitors | Themed nursery categories and achievable decor sets; allow direct purchase instead of forcing random packs |
| [Window Garden](https://cloverfigames.com/presskit.html) | Indoor room expansion, wildlife collection, cozy sound and sleep timer | Walkable/furnished workshop as upgrade path, display shelves and optional low-power ambient/sleep mode |
| [Chillquarium](https://store.steampowered.com/app/2276930/) | Growth over real time, common through exceptional fish, keep/sell decision | Terrarium exhibition income, breeder/collector commission lines and rare phenotype premiums; retain favorite living exhibits |
| [Botany Manor](https://store.steampowered.com/app/1425350/) | Botanical puzzles where you infer the ideal environment using clues | Optional research orders and interpretable plant symptoms; conditions and remedies matter more than raw clicks |
| [Garden Life](https://store.steampowered.com/app/1915380/) | Real gardening-inspired actions, procedural plant growth, neighbor tasks | Meaningful pruning and branch architecture, local root and spacing feedback, commissioned miniature landscapes |
| [The Garden Path](https://store.steampowered.com/app/1638500/) | Short visits, real-world days and seasonal rhythm | Gentle calendar, rotating supplier stock, changing outside weather, visit brief; no streak penalties |
| [Tiny Garden](https://store.steampowered.com/app/2812450/) | Tangible pocket-sized object, thoughtful layout, plant-for-decoration exchange | Distinct jars and physical construction, exchange excess propagation stock for hand-made decor |
| [Rusty's Retirement](https://store.steampowered.com/app/2666510/) | Passive desktop companion without monopolizing attention | Low-power desktop/phone ambient mode; keep hands-on creation central, not fully automated |
| [Placid Plastic Duck Simulator](https://store.steampowered.com/app/1999360/) | People can enjoy simply watching emergent moments in a calm scene | Living miniature with occasional animal encounters, ripples, weather and time-lapse; no mandatory tasks in Watch mode |
| [Terrarium: Garden Idle](https://play.google.com/store/apps/details?id=sk.phx.terrarium) | Very accessible growing and expansion loop; Google Play 10M+ downloads | Clear, rewarding progression while avoiding click spam, obstructive ads and generic currency-only growth; individual reviews on its store page flag ad interruptions and offline income inconsistencies |
| [Terra Nil](https://store.steampowered.com/app/1593030/) | Transforming barren soil into real habitats that support wildlife | Empty jar as the actual starting point, layered substrate and biodiversity restoration rather than decorative prefab landscapes |

## Discovery backbone
The current game has physical construction, 109 types, slow growth, sales, commissions, six climates and basic genes. The weakness is the gaps between growth milestones. A new reason to return must not be a faster growth button or an ad. Keep our distinct central loop: construct terrain → establish plants → sustain habitat → encounter wildlife or discover traits → document → exhibit or commission → expand the workshop.

### Implemented initial milestone
1. Five transient wildlife visitors have unique mature-plant/habitat requirements: Ladybird (15 min); Bee (30 min); Butterfly (45 min); Dragonfly (60 min); Firefly (120 min).
2. Only exhibited, healthy jars qualify. Time is independent of plant boost. Each visitor has a 10-minute observation window and a 24-hour cooldown in that jar.
3. Guests animate using original in-game models without becoming owned residents, consuming inventory, changing economy or inflating health.
4. Field journal reports actual requirements, progress, recent sightings and observations made while away. Save persists per-jar history and global discovery flags.
5. Recent-return report records actual offline blooms, earnings and sightings when relevant. Offline ecology is coarse, so conditions must hold across each simulated interval; no claim of exact real-world biology.

### Next priorities (proposed, not implemented)
- **Onboarding:** End first visit with one sprout and a clear reason to return; optional free common seed. Tutorial speedup remains one-use. Avoid live sessions where nothing can be done.
- **Growing depth:** richer visual growth stages, targeted pruning, pollination pairing, grafts/seed lineage; phenotype patterns beyond generic tint.
- **Collecting:** exhibit albums, specimen cards with actual render, visitor silhouettes and field clues; rarity tied to environment/selection, not loot-box spending. Themed decoration collections with direct purchase.
- **Long-term:** different jar silhouettes and room shelves, nursery merchant with rotating inventory, seed/decor trading, optional commissions with environmental puzzles, conservation/biome objectives.
- **Ambient:** configurable day/night, weather sound layers, no UI in display mode, photo/time-lapse export, no mandatory action.
- **Quality:** stronger visual silhouettes, shader consistency and genuine mobile profiling before commercial launch. No forced ads, punitive streaks, surprise offline losses or pay-to-skip core care.

## Working title / differentiation
There is an existing unrelated [Steam game called Tiny Terrariums](https://store.steampowered.com/app/2363120/) by Argent Realms, released 14 November 2024; a [separate Android game with the same title](https://play.google.com/store/apps/details?id=com.reverencemedia.tinyterrariums) by ReverenceMedia is also listed. This is a naming/positioning risk, not a legal conclusion or proof of imitation by anyone. Treat the existing repository title as provisional until a distinct title is selected and cleared. Do not copy their artwork, game design particulars or branding. Our distinguishing direction is a live, HD pixel-rendered physical ecosystem simulator with genuine material placement, slow growth, genetics, and a collectible workshop.
