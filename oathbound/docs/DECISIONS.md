# Decisions

| Date | Decision | Reason | Status |
|---|---|---|---|
| 2026-12-31 | Game lives in `oathbound/` | The repo already holds an unrelated river simulator | made |
| 2026-12-31 | Assume no computer; deliver APKs | Owner said they work on Android | assumed |
| 2026-12-31 | Godot 4.8, fall back to 4.7.x if GUT fails | Latest stable; GUT support unconfirmed | proposed |
| 2026-12-31 | Cliopatria, not historical-basemaps | CC BY 4.0 instead of GPL-3.0 | proposed |
| 2026-12-31 | Small log-viewer APK in M1 | No computer; test install early | proposed |
| 2026-12-31 | Commit a debug keystore | Updates must install over old builds | proposed |
| 2026-12-31 | Add a land limit (M4) and a council (M5) | Without them vassal politics is thin | approved by owner |
| 2026-12-31 | Two phases: the game, then depth and the world | Owner asked | made |
| 2026-12-31 | Phase 2 does depth before world expansion | New systems need data each region would otherwise be revisited for | proposed |
| 2026-12-31 | 2D portraits, not 3D | Effort and size budget | proposed |
| 2026-12-31 | Godot 4.8 with GUT 9.7.1 | Tests run on 4.8, so no fallback | made |
| 2026-12-31 | Marriage is man and woman, both 16+, no close kin | Period setting; revisit with faith rules at M6 | made |
| 2026-12-31 | A plain `Matchmaker` arranges marriages | Population needs it before the M5 AI | made |
| 2026-12-31 | Soft population cap in `content/life.json` | Keeps long runs bounded on a small test realm | made |
| 2026-12-31 | Command log, change records and tunable schema checks deferred | Nothing consumes them until saves and UI (M3/M4) | made |
| 2026-12-31 | Playable map screen built ahead of the rest of M2 | Owner found the text log disappointing | approved by owner |
| 2026-12-31 | Terrain Tiles for elevation instead of ETOPO 2022 | Already tiled and reachable; same kind of source | made |
| 2026-12-31 | Cliopatria not used yet; borders grown from our own town list | Needed county-level shapes it does not have | made |
| 2026-12-31 | Map covers western Europe only, no wrap yet | Whole world is still owed under M3 | made |
| 2026-12-31 | Unknown birth years are estimated and marked inferred | Needed for play | made |
| 2026-12-31 | Build M2 to M13 in one run, without stopping per milestone | Owner asked for everything | approved by owner |
| 2026-12-31 | All realms playable, not only Britain and France | M13 opens the world | made |
| 2026-12-31 | World map drawn at half the detail of western Europe, in tiles | Memory and download size | made |
| 2026-12-31 | Monthly systems run on different days | Keeps single days within the frame budget | made |
| 2026-12-31 | Hold a number to explain it; tap the Menu button for tutorial and saves | Touch has no hover | made |
| 2026-12-31 | 1,170 provinces; new county seats must be confirmed by Wikidata | Owner asked for smaller provinces with a real basis | made |
| 2026-12-31 | Map painted by us from public-domain land colour and height data, three detail levels | Owner asked for higher quality | made |
| 2026-12-31 | App size target about 100 MB | Owner | asked by owner |
| 2026-12-31 | Tax and levies per county lowered, land limit raised | More, smaller counties | made |
| 2026-12-31 | Historical events never act for the player | The player decides their own wars | made |
| 2026-12-31 | Controls are map-first: county bar, orders on the map, one time button, back closes one thing. Ideas taken from the Age of History games; no art, text or layout files copied | Owner found the controls awkward | made |
| 2027-01-01 | Choices grouped into six matters with headings that open on tap; learning (culture innovations) can be steered by a duke or king | Owner found the choices hard to find | made |
| 2027-01-02 | Version 2.0: linked land, economy, army, people and politics, as in docs/PLAN-2.0.md; no added art; saves from 1.x rejected | Owner asked for deeper mechanics and approved the plan | made |
