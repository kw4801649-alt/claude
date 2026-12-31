# Oathbound 1066 (working title)

A dynasty grand-strategy game for Android tablets, starting in January 1066. Plan, design and
decisions are in `docs/`.

## Playing
Open a ruler and press **Play as**. Drag and pinch the map, tap a county to meet its holder, and
press 1 to 5 to let time pass. The pages at the top of the side panel cover your realm, war, court,
other rulers, plots, life and faith. Hold a finger on a number to see where it comes from.
**Menu** holds saves, the tutorial and text size.

## Building
    GODOT=/path/to/godot ./run_tests.sh
    godot --headless -s res://tools/long_run.gd -- 200        # computer-only stress run
    ANDROID_HOME=... JAVA_HOME=... ./build_apk.sh             # build/oathbound.apk

Data: `python3 pipeline/fetch_people.py && python3 pipeline/build.py && python3 pipeline/build_events.py`.

`android/debug.keystore` is a throwaway debug key (password `android`), committed on purpose so new
builds install over old ones. Never use it to publish a release.
