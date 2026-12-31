# Oathbound 1066: plan

Status: **approved; all milestones have a first version** (31 December 2026). The owner asked for
everything after M2 to be built in one run. The boxes below are the original criteria; what is still
short of them is listed here, and nothing marked (tablet) has been checked.

Short of the criteria:
- About 690 provinces, not 1,500. Borders are grown from town points, not traced.
- No separate sea zones; sea crossings are links between coasts. No hand-correction of borders.
- Development map mode is missing; "Duchy" stands in for de jure.
- Depth is thin in places: schemes have automatic agents, courtiers have few behaviours, hostages
  and positions are simple, faith and culture changes have few consequences.
- No long-press on the map; no screen for the AI debug scores (they are kept in the save).
- Portraits are simple drawings and family likeness is not inherited.
- Skills and traits of real people are random.

| Phase | Milestones | What you have at the end |
|---|---|---|
| **1. The game** | M1 to M7 | A complete, saveable game, playable in the British Isles and France |
| **2. Depth and the world** | M8 to M13 | Richer characters, court, faith and dynasty play, then the rest of the world |

Phase 2 starts only after you have played Phase 1 and said go. Its criteria are outlines
and will be sharpened, and approved by you, before each milestone starts.

# Phase 1: the game

## M1. Headless characters, births, deaths, succession
Builds: toolchain, GUT, World/RNG/scheduler/Command core, characters, dynasties, titles,
mortality, pregnancy, inheritance of traits, succession, text log, small test APK.

- [x] Godot and GUT versions pinned; one command runs all tests headless.
- [x] Tests cover primogeniture, partition, elective, male preference and the other gender
      rules, grandchildren by a dead heir, siblings, wider kin, child heir with regency,
      claimants, and no heir.
- [x] Invalid commands are rejected with a reason and leave the state hash unchanged.
- [x] Same seed and commands give the same hash in two separate processes.
- [x] A 200-year run on an invented test dynasty set has no crash, no holderless title and
      a population that stays within a stated band (20 to 900 living).
- [x] `sim/` imports no Node or UI class (tested).
- [ ] (tablet) A minimal APK installs, runs a chosen seed and shows the log in landscape.

The APK is an addition to your brief (first APK was at M3): with no computer it is how you
try M1, and it finds signing and install problems early.

## M2. Data pipeline and validator, British Isles and France
- [ ] `pipeline` rebuilds `data/` from cached sources with one command, same output twice.
- [ ] Validator fails, with a test each, on: child born before parent; parent too young or
      dead too long before the birth; title without holder; liege cycle; isolated land
      province without sea link; duplicate person.
- [ ] Harold Godwinson, William of Normandy, Philip I, Harald Hardrada, Henry IV,
      Constantine X and Alp Arslan are present; dates, titles and relations cite sources.
- [ ] Every person and title is marked historical, inferred or generated.
- [ ] `SOURCES.md` lists every dataset with URL, licence and fetch date.
- [ ] A province preview image and a report of inferred and generated counts for review.

## M3. Tablet map with picking
- [ ] Whole world visible; only British Isles and France selectable for play.
- [ ] Tap picks the right province (automated test on sample points, including wrap).
- [ ] Pinch zoom, pan, horizontal wrap, level of detail.
- [ ] Map modes: realm, de jure, culture, faith, terrain, development (opinion at M5).
- [ ] Touch targets at least 48 dp; performance overlay.
- [ ] (tablet) 60 fps panning; load under 15 s; memory under 1.5 GB.

## M4. Economy, levies, war and peace
- [ ] Monthly income from holdings, development, stewardship; buildings; debt.
- [ ] War needs a justification; levies and men-at-arms; pathfinding with supply and
      attrition; battles (numbers, quality, commander, terrain, seeded variance); sieges;
      war score; peace terms. Each has tests.
- [ ] A limit on land held directly, set by stewardship, title rank and laws; going over it
      costs income and levies, and the screen shows why. AI and player obey the same rule.
- [ ] Army and war screens; save format v1 with a round-trip test.
- [ ] (tablet) You can declare, fight and end a war.

## M5. Opinion, vassals, factions, AI
- [ ] Opinion is a sum of named modifiers, clamped to -100..100, inspectable in the UI.
- [ ] Obligations, factions, ultimatums, revolts; risk follows opinion and strength.
- [ ] A council of five seats (envoy, war leader, treasurer, spymaster, religious
      counsellor): skill sets each effect, powerful vassals expect a seat and resent being
      left out; exceeding the land limit also costs vassal opinion.
- [ ] AI uses only Commands, is spread over days within a frame budget, and has a debug
      view showing each score's parts.
- [ ] 200-year AI-only run: no crash, orphan title or runaway population.
- [ ] (tablet) Simulation work stays under 16 ms per frame.

## M6. Marriage, schemes, events, faith
- [ ] Marriage, alliances, truces, gifts, hostages; schemes with agents, secrecy,
      discovery and consequences; piety, religious heads, holy war, conversion.
- [ ] Safe event interpreter; bad content fails validation; at least 40 original events.
- [ ] Game over when the dynasty has no playable heir.

## M7. UI polish, saves, tutorial, performance
- [ ] Character screen with family tree; title, realm, war and diplomacy screens; event
      popups, alerts, search, long-press explanations, tutorial, text size.
- [ ] At least 80 original events in total.
- [ ] Autosave, atomic writes, migrations tested from every earlier format.
- [ ] (tablet) One game year under 30 s at top speed; APK plus data under 500 MB;
      all other budgets met.

# Phase 2: depth and the world

Every milestone here also keeps the earlier tests green, loads Phase 1 saves through a
migration, keeps the AI using the new features, and stays within the tablet budgets.

## M8. Character depth
- [ ] Lifestyle paths with unlockable perks, one path family per skill.
- [ ] Stress thresholds that trigger breakdowns and lasting coping habits.
- [ ] Original layered 2D portraits that show age, family likeness and rank.

## M9. Secrets and hooks
- [ ] Secrets arise from play, can be discovered, exposed or kept.
- [ ] Hooks bind a character to a favour, with expiry and limits; schemes use them.

## M10. Court and war
- [ ] Courtiers who arrive, serve, plot and leave; court positions.
- [ ] Knights who fight, win renown and die.
- [ ] More troop types with counters, and more justifications and war goals.

## M11. Faith and culture
- [ ] Reforming or founding a faith, built from neutral, inspectable tenets.
- [ ] Cultural innovations, and cultures that split or merge.

## M12. Life and legacy
- [ ] Feasts, hunts and pilgrimages with their own events, costs and risks.
- [ ] Artifacts that are made, inherited, stolen and lost.
- [ ] Dynasty renown and permanent legacies.
- [ ] At least 200 original events in total.

## M13. The world, region by region
Each region is its own step: curated data, a finer province pass, validator clean, AI-only
run clean, credits updated, tablet budgets met. Order chosen when we get there.
