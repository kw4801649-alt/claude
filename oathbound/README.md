# Oathbound 1066 (working title)

Plan and design: `docs/`. Current state: **Milestone 1**, a headless dynasty simulation
with a small app that shows its log.

    GODOT=/path/to/godot ./run_tests.sh
    godot --headless -s res://tools/simulate.gd -- --seed=1 --years=200 --log
    ANDROID_HOME=... JAVA_HOME=... ./build_apk.sh      # build/oathbound.apk

`android/debug.keystore` is a throwaway debug key (password `android`), committed on
purpose so new builds install over old ones. Never use it to publish a release.
