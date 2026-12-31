# Sources

Rebuild: `python3 pipeline/fetch_people.py && python3 pipeline/build.py` (raw files are cached in
`pipeline/cache/`, not committed).

| What | URL | Licence | Fetched |
|---|---|---|---|
| People, family links, dynasties, marriage dates | https://query.wikidata.org | CC0 | 2026-12-31 |
| Land, lakes, rivers (10m) | https://naciscdn.org/naturalearth/10m/physical/ | Public domain | 2026-12-31 |
| Elevation (terrarium tiles, zoom 7) | https://s3.amazonaws.com/elevation-tiles-prod/terrarium/ | Attribution to Tilezen and source agencies (credits screen); see https://github.com/tilezen/joerd/blob/master/docs/attribution.md | 2026-12-31 |
| GUT 9.7.1 (`addons/gut`, tests only, not in the APK) | https://github.com/bitwes/Gut (branch godot_4_7) | MIT (`addons/gut/LICENSE.md`) | 2026-12-31 |
| Godot 4.8 editor and Android templates | https://downloads.godotengine.org | MIT | 2026-12-31 |

Godot's MIT notice must appear on the in-app credits screen (M7). Names, houses, the test
realm and the icon are our own.
