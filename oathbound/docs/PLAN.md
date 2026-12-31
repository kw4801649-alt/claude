# Oathbound 1066: plan

Status: **draft, awaiting approval**. One milestone at a time. Each ends with: tests run,
commit, push, "how to try it", stop. A milestone is done only when every box is true and
I have shown the output. Boxes marked (tablet) need your report.

## M1. Headless characters, births, deaths, succession
Builds: toolchain, GUT, World/RNG/scheduler/Command core, characters, dynasties, titles,
mortality, pregnancy, inheritance of traits, succession, text log, small test APK.

- [ ] Godot and GUT versions pinned; one command runs all tests headless.
- [ ] Tests cover primogeniture, partition, elective, male preference and the other gender
      rules, grandchildren by a dead heir, siblings, wider kin, child heir with regency,
      claimants, and no heir.
- [ ] Invalid commands are rejected with a reason and leave the state hash unchanged.
- [ ] Same seed and commands give the same hash in two separate processes.
- [ ] A 200-year run on an invented test dynasty set has no crash, no holderless title and
      a population that stays within a stated band.
- [ ] `sim/` imports no Node or UI class (tested).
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
- [ ] Army and war screens; save format v1 with a round-trip test.
- [ ] (tablet) You can declare, fight and end a war.

## M5. Opinion, vassals, factions, AI
- [ ] Opinion is a sum of named modifiers, clamped to -100..100, inspectable in the UI.
- [ ] Obligations, factions, ultimatums, revolts; risk follows opinion and strength.
- [ ] AI uses only Commands, is spread over days within a frame budget, and has a debug
      view showing each score's parts.
- [ ] 200-year AI-only run: no crash, orphan title or runaway population.
- [ ] (tablet) Simulation work stays under 16 ms per frame.

## M6. Marriage, schemes, events, faith
- [ ] Marriage, alliances, truces, gifts, hostages; schemes with agents, secrecy,
      discovery and consequences; piety, religious heads, holy war, conversion.
- [ ] Safe event interpreter; bad content fails validation; at least 40 original events
      here and 80 by release.
- [ ] Game over when the dynasty has no playable heir.

## M7. UI polish, saves, tutorial, performance
- [ ] Character screen with family tree; title, realm, war and diplomacy screens; event
      popups, alerts, search, long-press explanations, tutorial, text size.
- [ ] Autosave, atomic writes, migrations tested from every earlier format.
- [ ] (tablet) One game year under 30 s at top speed; APK plus data under 500 MB;
      all other budgets met.

## M8. Expand region by region
Each region is its own mini-milestone: curated data, validator clean, AI-only run clean,
credits updated, tablet budgets still met. Order to be chosen when we get there.
