# Oathbound 1066 (working title): design

Status: **draft, awaiting approval**. Checked 31 December 2026.

## 1. Intent
An original dynasty grand-strategy game for one Android tablet, on a real world map with
real people, starting 6 January 1066. You play a dynasty, not a country. All names, art,
text, events, music, layout, data and code are our own or openly licensed.

Non-goals: multiplayer, online services, ads, analytics, store release (not ruled out later).
Anti-goals: copying any existing game; presenting guessed history as fact; numbers the
player cannot inspect.

Scope comes in two phases (see `PLAN.md`). Phase 1 is the brief plus a limit on land held
directly (without it there is little reason to have vassals) and a small council. Phase 2
adds lifestyles and coping, portraits, secrets and hooks, courtiers and knights, more troops
and war goals, faith and culture change, activities, artifacts, dynasty legacies, and the
rest of the world. All are our own designs, names and text.

Portraits are layered 2D art of our own, not 3D: 3D faces would cost far more work and
strain the 500 MB budget. Characters, saves and content files are built from Phase 1 so
that Phase 2 systems can be added by migration rather than rewrite.

## 2. Target device and workflow
| | |
|---|---|
| Tablet | Xiaomi Pad 7S Pro 12.5 (25053RP5CC), Android 17, 12 GB RAM, 225 GB free |
| Screen / GPU | 3200x2136 (3:2), Immortalis-G925 (from public spec sites; 144 Hz is single-sourced) |
| Computer | **Assumed none.** Everything is built in the cloud; you only install APKs |

You get each build as an APK file to sideload. Frame rate, memory and load time are read
from an in-game performance overlay that you screenshot; I cannot measure your tablet.

## 3. Toolchain
| Item | Choice |
|---|---|
| Engine | Godot 4.8 stable (10 December 2026), typed GDScript, Mobile renderer |
| Tests | GUT. Newest tagged release (9.7.1) targets Godot 4.7; none names 4.8 |
| Fallback | If GUT fails on 4.8 in Milestone 1, pin Godot 4.7.x instead |
| Java | OpenJDK 17 recommended, higher supported; this container has 21 |
| Android SDK | platform-tools, build-tools 36.1.0, platform 36, cmdline-tools (NDK 29.0.14206865 and CMake 3.22.1 only for Gradle or C++ builds) |
| Export | arm64-v8a only, landscape, app category "game", pre-built export template |
| Pipeline | Python 3 |

Android notes:
- Android ignores orientation locks on large screens for recent target SDKs unless the app
  is declared a game, so the category setting matters. To be confirmed on the tablet.
- The container can reach Godot's official download server and Google's SDK server
  (GitHub release pages are blocked). The export templates are a 1.35 GB download.
- Signing: the container is thrown away between sessions, so updates need a kept key.
  Proposal: commit a **debug** keystore to the repository. Anyone who can read the repo
  could sign an APK that installs over yours. A real release key would never be committed.
- Google's new developer-verification rules apply to certified devices. Your firmware
  looks like a China-market build and I have not confirmed how they treat it. If an
  install is blocked, we deal with it in Milestone 1, not Milestone 3.

## 4. Approaches considered
### Historical borders (the biggest data risk)
| Option | Trade-off |
|---|---|
| **A. Cliopatria for realm extents + our own county/duchy files (chosen)** | CC BY 4.0, attribution only. Coarse, so lower tiers are curated by us and marked `inferred` |
| B. historical-basemaps | GPL-3.0: derived map data would have to be shared under GPL. Rejected |
| C. Draw everything by hand | Full control, far too slow for a world map |

No open dataset I found gives 1066 county or duchy borders. Those will be generated from
historical centres and terrain, then hand-corrected. The game will say which are inferred.

### Character storage
| Option | Trade-off |
|---|---|
| **One RefCounted object per character, archive for the dead (chosen)** | Readable and testable; must be measured at 50,000 |
| Parallel packed arrays | Faster and smaller, much harder to work with. Fallback if profiling demands it |
| C++ GDExtension | Only for a proven hotspot |

## 5. Architecture
```
oathbound/
  sim/ ai/ content/ data/ pipeline/ ui/ map/ save/ tests/ docs/
```
- `sim` is pure `RefCounted`: no Node or UI imports. A test scans for violations.
- All changes go through `Command.validate(world)` / `execute(world)`. UI and AI share them.
  Rejected commands return a reason the UI can show. Applied commands are logged.
- `World` owns every entity table, the date, the RNG and the scheduler.
- **Determinism:** our own integer PRNG (so an engine update cannot change results), named
  streams saved with the world, integers only in stored state (ratios in thousandths),
  iteration over sorted IDs, no wall-clock or thread-order input. State hash is computed
  over a canonical serialisation.
- **Time:** dates are an integer day count, shown in the Julian calendar (in use in 1066).
  A scheduler (priority queue by date, then insertion order) holds future events.
  Monthly character updates are spread by ID over the month.
- **Signals:** the sim queues plain change records; the main thread turns them into signals.
- **Threading:** ticks run on one worker thread; UI reads only between tick batches.
- **Events:** JSON conditions and effects form a small tree of whitelisted operators. No `eval`.
- **Tunables:** JSON, loaded once, checked against a schema, part of the save's version.

## 6. World data
| Use | Source | Licence | State |
|---|---|---|---|
| Coasts, rivers, lakes | Natural Earth 10m | Public domain | reachable |
| Height and terrain | ETOPO 2022 (NOAA) | CC0 | licence checked |
| Climate | Beck et al. Koppen-Geiger maps | CC BY 4.0 | **licence still to verify** |
| People, family | Wikidata | CC0 | reachable, rate limited |
| Realm extents | Cliopatria (Seshat) | CC BY 4.0 | licence checked |

Obligations: CC BY sources need credit, a licence link and a note of changes, shown on an
in-app credits screen and in `SOURCES.md`.

- The pipeline caches raw downloads with checksums, then validates and exports `data/`.
  Hand corrections live in `pipeline/overrides/`, each with a source or `inferred`.
- **Provinces:** seeds at historical centres, grown over a raster where rivers, mountains
  and coasts cost more. About 1,500 land provinces worldwide plus sea zones, denser in the
  playable area. A province is county-sized; baronies are holdings inside it.
- Wikidata dates carry precision; uncertain ones are kept as uncertain and marked
  `inferred`. Generated characters are marked `generated`.
- Harald Hardrada, Henry IV, Constantine X and Alp Arslan lie outside the playable area:
  Milestone 2 carries them as a small curated list of outside rulers and their kin.
- Real faiths are described neutrally; no faith gets a "better" or "worse" flavour.

## 7. Map and UI
- Cylindrical (Miller) projection for horizontal wrap; polar extremes cropped.
- Province IDs as 16-bit values packed in tiled textures; a lookup texture gives colours,
  so changing map mode rewrites only that small texture. Higher detail where zoomed.
- Sizes are computed from the screen's real density so touch targets are at least 48 dp.
  Text size is adjustable. Long-press any number to see what makes it up.
- Placeholder art is our own flat shapes; any font is OFL-licensed and listed in SOURCES.

## 8. Saves
Header (magic, format version, content version) + Zstandard-compressed state, with a
checksum. Written to a temporary file, then renamed. One migration per version step.
Rotating autosaves.

## 9. Performance
Budgets as in your brief. A year in 30 s allows about 80 ms per simulated day. A headless
benchmark runs from Milestone 1; only the tablet's own numbers count for the budgets.

## 10. Main risks
1. 1066 lower-tier borders must be curated (slow, and partly inferred).
2. Wikidata family links are uneven before 1066; gaps get generated or left unknown.
3. GDScript speed at 50,000 characters is unproven until measured.
4. No device access from the cloud: tablet-only bugs depend on your reports.
