# Sources

Rebuild: `python3 pipeline/fetch_people.py && python3 pipeline/build.py && python3 pipeline/build_events.py` (raw files are cached in
`pipeline/cache/`, not committed).

| What | URL | Licence | Fetched |
|---|---|---|---|
| People, family links, dynasties, marriage dates | https://query.wikidata.org | CC0 | 2026-12-31 |
| Land, lakes, rivers (10m) | https://naciscdn.org/naturalearth/10m/physical/ | Public domain | 2026-12-31 |
| Elevation (terrarium tiles: zoom 8 western Europe, zoom 7 world painting; zoom 6 and 7 for terrain types; zoom 9 for the closest western level, 3.0) | https://s3.amazonaws.com/elevation-tiles-prod/terrarium/ | Attribution to Tilezen and source agencies (credits screen); see https://github.com/tilezen/joerd/blob/master/docs/attribution.md | 2026-12-31; zoom 9 for 3.0 |
| Land colour (Natural Earth II, 10m, `NE2_HR_LC_SR_W`) | https://naciscdn.org/naturalearth/10m/raster/ | Public domain | 2026-12-31 |
| Town positions for `pipeline/towns.tsv` (candidates are ours, `find_towns.py` keeps those Wikidata knows nearby) | https://query.wikidata.org | CC0 | 2026-12-31 |
| Fonts Alegreya and Cinzel (`ui/fonts/`, with their licences) | npm `@fontsource/alegreya`, `@fontsource/cinzel` | SIL OFL 1.1 | 2026-12-31 |
| GUT 9.7.1 (`addons/gut`, tests only, not in the APK) | https://github.com/bitwes/Gut (branch godot_4_7) | MIT (`addons/gut/LICENSE.md`) | 2026-12-31 |
| Godot 4.8 editor and Android templates | https://downloads.godotengine.org | MIT | 2026-12-31 |

The credits screen (Menu) carries the Godot notice and the data attributions.

The closest map level (`pipeline/fine.py`, output `map/fine/`) reuses the elevation, land, water and
land colour sources above, plus town position, development and coast from the game's scenario data
to place its drawings. Its fields and houses are decoration, not source data. `pipeline/paint.py`
smooths a step in the zoom 9 elevation at longitude 0.

The imagery-source headers of the cached zoom 9 tiles name EU-DEM, SRTM, GMTED2010 and ETOPO1.
EU-DEM asks for this notice: "Produced using Copernicus data and information funded by the European
Union - EU-DEM layers." The credits screen carries it.

Written for this game, not taken from any source: `pipeline/provinces.tsv` and `pipeline/world.tsv`
(town positions, which realm holds them, cultures and faiths as of 1066, all approximate),
`pipeline/events.txt` (200 events), the content files, name lists, portraits and icon.
Rulers Wikidata could not supply are flagged: "inferred" where we name a real person with estimated
dates, "generated" where the person is invented.
