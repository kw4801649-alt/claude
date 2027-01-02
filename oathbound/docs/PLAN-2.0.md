# Oathbound 1066: plan for version 2.0

One release. No sound or music. The aim is that choices have consequences that
spread: land feeds people, people feed money and armies, and those shape politics.

## What is shallow today (checked in the code)

- A county's wealth is set when the game starts and never changes.
- Soldiers lost in battle are forgotten: disband, raise again, and the levy is full.
- Four buildings, one level each, each a flat bonus.
- A battle is decided in one instant roll.
- Computer rulers pick buildings and soldiers at random.
- Vassals have one kind of faction, driven almost only by opinion.

## 1. People and land

Each county gains: **people**, **food**, **prosperity** (replaces fixed wealth),
**order** (0 to 100) and **damage**.

- Harvest each autumn: terrain, weather, farms, and how many men were away at war.
- Food decides growth. Hunger lowers order and raises sickness. Plague spreads
  along borders and trade routes.
- Prosperity rises slowly with peace and buildings, falls with war and hunger.
- Low order cuts tax and levies and can become a peasant rising.

## 2. Economy

- Income: land tax, town dues, trade, tolls, tribute.
- Trade runs between towns along coasts, rivers and roads. War, sieges and hostile
  neighbours cut it.
- Tax setting (light, fair, harsh) per realm: money against order and opinion.
- Costs: court, army wages, building upkeep, interest.
- Debt: borrow from lenders; unpaid mercenaries desert, then turn to plunder.

## 3. Building

- About 14 buildings with 3 levels: farms, mills, pasture, quarry, market, port,
  road, granary, barracks, stables, walls, keep, church, monastery.
- Terrain and coast limit what can be built. Limited slots, so counties specialise.
- Buildings need upkeep, can be damaged in sieges, and must be repaired.
- Large works (cathedral, great keep, harbour) take years and bring renown.

## 4. Army and war

- Levies come from each county's people and muster over days. The dead stay dead
  until the population recovers.
- Several armies, each with a commander whose skill and traits matter.
- Supply, morale and attrition by season, terrain and distance from home.
- Battles last several days: missiles, melee, pursuit. Terrain, rivers, surprise
  and counters matter. Nobles can be captured and ransomed.
- Sieges: garrison, food inside, starve, storm or bribe.
- Ships for sea crossings; mercenary companies; raiding and burning.
- Peace is negotiated: choose land, gold, tribute, hostage or claim renounced,
  limited by war score.

## 5. People

- **Memories:** characters remember what was done to them (help, insult, betrayal,
  a killed father). Memories fade at different speeds and children inherit some.
- **Relationships:** friends, rivals, lovers, mentors, sworn enemies.
- **Wants:** each important person pursues a goal (a title, a council seat, revenge,
  wealth, a marriage, safety) and acts on it.
- **Temperament:** honour, greed, boldness and loyalty, from traits, steer every
  computer decision.
- Captivity, exile, guardianship of children, regency for child rulers.

## 6. Politics

- **Legitimacy** of each ruler, from descent, victories, faith and conduct.
- **Three powers** in each realm: nobles, church and townspeople, each with
  favour, demands and help to give.
- Factions with different demands: independence, lower dues, a claimant, a change
  of law, removal of a favourite.
- The council votes on war, law and tax when royal authority is low.
- Church: blessings for war, disputes over bishops, excommunication.
- Diplomacy: pacts, tribute, calls to arms that can be refused at a price,
  bribes, mediation, betrayal that others remember.

## 7. New actions (about 30), in the six existing matters

- Army: appoint commander, split, merge, raid, ransom, hire company, offer terms.
- Realm: set taxes, repair, grant town charter, open trade, relieve famine, borrow.
- Politics: summon council, grant or revoke privilege, arrest, exile, pardon,
  demand tribute, call allies.
- Family: choose guardian, legitimise, disinherit, send to another court.
- Faith: endow monastery, seek blessing, appoint bishop, denounce.
- Learning: a tree of about 30 advances in farming, trade, building, war and law.

## 8. Making it visible

- Every number opens a "why" list of its causes.
- News says what caused it ("Rising in Kent: two bad harvests and harsh taxes").
- A county view showing people, food, order and buildings at a glance.
- Map colours for food, order, prosperity and supply.

## 9. Computer rulers and events

- Rulers plan over years: build for a need, raise the army the enemy calls for,
  make allies before a war, avoid wars they cannot pay for.
- Everything they do goes through the same commands as the player.
- Events from about 200 to about 350, many triggered by the new conditions and
  continuing in chains.

## Order of work and proof

1. People and land. 2. Economy and building. 3. Army and war. 4. People.
5. Politics and diplomacy. 6. Computer rulers, events, screens, balance.

Each stage ends with tests. Before release: computer-only runs of 200 years,
checking that population neither collapses nor explodes, no realm swallows the
map, debts and revolts stay plausible, and saving and loading gives the same
game. Speed targets stay: under 16 ms of simulation per frame, a game year under
30 s.

## Size, risks, limits

- The app is 109 MiB (about 114 MB) now. These mechanics are code and text and
  should add only a few MB. 200 MB is a ceiling, not something to fill.
- Optional use of the spare room: event pictures (about 25 MB), more portraits
  (about 20 MB), more map detail outside Europe (about 30 MB). Rough estimates.
- Saves from 1.3.0 will not carry over.
- Balance is the main risk: linked systems can spiral. The long runs are for that;
  playing on the tablet is still needed, and only you can do it.
