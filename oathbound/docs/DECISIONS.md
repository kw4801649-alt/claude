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
| 2027-01-02 | 3.0: prices are kept per square region of the map (1500 by 1500 map units), and a county's goods come from its terrain, coast, position and a fixed pattern | Regional differences without a price for every county | made |
| 2027-01-02 | 3.0: weighty choices go to an assembly of councillors and great vassals; a tie passes; one motion of each kind a year | Succession law and war money should need consent | made |
| 2027-01-02 | 3.0: the "?" preview runs the command on a copy of the world with its dice reseeded | Shows real effects without a second set of rules, and without revealing what chance will bring | made |
| 2027-01-02 | 3.0: great works are one-level buildings, limited to counties of wealth 8 or more | A long, costly goal for rich rulers | made |
| 2027-01-02 | 3.0: portraits stay our own drawings, made as SVG; features are inherited, dress follows culture group, faith and rank | Family likeness at no asset cost. Dress is illustrative, not researched | made |
| 2027-01-02 | 3.0: a fourth, closer level for the western map, from zoom 9 elevation, with fields and towns drawn on | Richer close view. Fields and houses are decoration, not data | made |
| 2027-01-02 | 3.0: a narrow band at longitude 0 is smoothed in zoom 9 elevation | Source tiles step there, and shading showed a ruled line | made |

## Known limits of 3.0
- Nothing has been tested on a physical tablet.
- Goods are invented from terrain and position; they are not historical production data.
- The "?" preview shows only immediate changes to a fixed set of measures. Where chance is involved (other than time with someone, which shows the odds) it is one possible result.
- The assembly page shows each voter's leaning on the war aid only.
- The closest map level covers the western map only, and adds about 45 MB of pictures. The 3.0 APK is about 158 MB.

## 3.1

- The user asked for the ideas found while studying another grand-strategy game to be brought in. Only
  rules and ideas were taken. All code, numbers and wording here are new; no code, art, map, music or
  text from that game is in this project.
- A failed attack does not wipe out the attacker, and dice were not added: our battles already last
  several days with fortune in each day.
- Inflation on hoarded gold was not added: "A splendid court" already does that job.
- Supply over sea needs a friendly port, so that an inland host cannot be fed from any neutral coast.
- Computer rulers hold fairs, send settlers and demand reparations. They do not yet weigh supply lines
  when they choose where to march.
