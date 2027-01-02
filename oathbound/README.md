# Oathbound 1066 (working title)

A dynasty grand-strategy game for Android tablets, starting in January 1066. Plan, design and
decisions are in `docs/`.

## Playing
Open a ruler and press **Play as**. Drag and pinch the map, tap a county to meet its holder, and
tap **Next month** or the play button at the bottom right to let time pass (I to V at the top set the
speed). Tap a county and what you can do there appears along the bottom. To march, raise your army,
tap a county and choose **March here**. The round buttons down the right are matters: army, realm, politics, family, faith and learning.
Each opens to a few headings with a line of news; tap one to see its choices. A red dot marks a matter
that wants you.
Drag or flick to move, pinch or double-tap to zoom. Android's back button closes one thing at a time.

## How the world works (2.0)

- Every county has people, bread, order and war damage. Harvests feed people; people give taxes and soldiers.
- Harsh taxes, hunger and foreign rule lower order, and low order can become a rising.
- Soldiers who die are gone until the population recovers. Armies need bread, can be led, split and merged, and fight over several days.
- The nobles, clergy and townspeople judge you, people remember what you do to them, and each ruler pursues a goal of their own.

Hold a number marked "hold to see why" to see what causes it.

## What is new in 3.1

- **Know the odds.** With an enemy host in the field, **Army > Your hosts** shows how a battle would likely go; hold the line to see each bonus. After a battle you fought, a report says what told for each side.
- **Supply lines.** A host deep in enemy country, with no road home through land you have taken and no friendly port in reach, loses bread and strength (up to 30%).
- **Conquest is uneasy.** A newly taken county resents you for three years. Your own soldiers standing in a county keep order there. Counties in enemy hands raise no men and pay you only a quarter.
- **Distance costs.** Counties far from your seat lose up to 30% of their tax on the way.
- **Fairs and settlers.** In **Realm > This county** you can hold a fair once a year, or settle your own people so that a county follows your ways after five years.
- **Reparations.** At a war score of 45 you can make the loser pay for five years.
- **Diplomacy map colours** (gold yours, red at war, green allies, blue pact or truce) and **history graphs** under **Realm > The great realms**.

## What is new in 3.0

- **Goods and prices.** Counties make grain, wool, timber, iron, salt, wine, fish or cloth, and prices differ from region to region. Each spring the weather is dealt. Dear grain lowers order, dear salt hurts the harvest stores, and dear timber makes building cost more. See **Realm > Goods and prices**.
- **Great works.** A county of wealth 8 or more can raise a Cathedral, a Great harbour (on a coast) or a Citadel. See **Realm > This county**.
- **Reputation.** Your deeds earn you a name for good faith, mercy and an open hand, which others judge you by. It fades with time. See **Politics > Your reputation**.
- **Time with people.** Share a feast, praise, ask counsel, confide, court, learn from or insult someone. This can make friends, rivals, lovers or a teacher, and an affair can come out. Open the person, then **Politics > Diplomacy**, under "Time together".
- **Favours.** A new friend, or a promise made before a vote, leaves a favour owed. Call one in for silver, for help in a war, or for a sworn friend. See **Family > Favours owed**.
- **Markets and oaths.** Close your markets to a ruler (their towns and yours stop trading) or break a sworn peace, at a cost to your name. **Politics > Diplomacy**, under "Trade and oaths".
- **The assembly.** Your council and great vassals vote on a war aid, a great muster, harsh taxes or a new succession law. You can win voters over first. See **Politics > The assembly**. The succession law choice on your own page also needs their consent.
- **The "?" button.** Beside a choice in these menus, it shows what the choice would change right away, without doing it. For time with someone it shows the chance of success. It does not foretell luck or what follows later.
- **Portraits** are redrawn. Faces take features from parents, and dress follows people, faith and rank. The dress is illustration, not researched costume history.
- **A closer map.** Zoom further in over the western map (Europe and its surroundings) to see fields and drawn towns. The towns stand at the game's town positions, but the fields and houses are decoration, not historical data.
- A treasury above 2,000 gold now costs money each month ("A splendid court").

## Building
    GODOT=/path/to/godot ./run_tests.sh
    godot --headless -s res://tools/long_run.gd -- 200        # computer-only stress run
    ANDROID_HOME=... JAVA_HOME=... ./build_apk.sh             # build/oathbound.apk

Data: `python3 pipeline/fetch_people.py && python3 pipeline/build.py && python3 pipeline/build_events.py`.
Then `python3 pipeline/fine.py` paints the closest map level (run it after `build.py`; it downloads more height tiles).
The map painting also needs `NE2_HR_LC_SR_W.tif` (see `docs/SOURCES.md`) unzipped into
`pipeline/cache/`, about 1 GB of height tiles that it downloads itself, and some 15 minutes.
The interface textures come from `python3 pipeline/ui_art.py`.

`android/debug.keystore` is a throwaway debug key (password `android`), committed on purpose so new
builds install over old ones. Never use it to publish a release.
