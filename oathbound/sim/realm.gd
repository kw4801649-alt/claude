class_name Realm
extends RefCounted
## Questions about who holds what under whom. Answers are cached until land changes.

static func primary(w: World, id: int) -> Title:
	var best: Title = null
	for t in w.titles_of(id):
		if best == null or t.tier > best.tier:
			best = t
	return best

static func chain(w: World, t: Title) -> Array[Title]:
	var out: Array[Title] = [t]
	while out.back().liege != 0 and out.size() < 8:
		out.append(w.titles[out.back().liege])
	return out

static func liege_of(w: World, id: int) -> int:
	var t := primary(w, id)
	if t == null or t.liege == 0:
		return 0
	var lord: int = w.titles[t.liege].holder
	return 0 if lord == id else lord

static func top_liege(w: World, id: int) -> int:
	var at := id
	for step in 8:
		var up := liege_of(w, at)
		if up == 0:
			break
		at = up
	return at

static func index(w: World) -> Dictionary:
	if not w.cache.is_empty():
		return w.cache
	var rulers: Array[int] = []
	for id: int in w.held:
		if not w.held[id].is_empty():
			rulers.append(id)
	rulers.sort()
	var counties: Dictionary = {}
	var by_province: Dictionary = {}
	var under: Dictionary = {}  # title id -> counties below it in law
	for t: Title in w.titles.values():
		if t.province == 0:
			continue
		by_province[t.province] = t
		var seen: Dictionary = {}
		for link in chain(w, t):
			if not under.has(link.id):
				under[link.id] = []
			under[link.id].append(t)
			if not seen.has(link.holder):
				seen[link.holder] = true
				if not counties.has(link.holder):
					counties[link.holder] = []
				counties[link.holder].append(t)
	var vassals: Dictionary = {}
	for id in rulers:
		var lord := liege_of(w, id)
		if lord != 0:
			if not vassals.has(lord):
				vassals[lord] = []
			vassals[lord].append(id)
	w.cache = {"rulers": rulers, "counties": counties, "vassals": vassals, "by_province": by_province, "under": under}
	return w.cache

static func county(w: World, province: int) -> Title:
	return index(w).by_province.get(province)

static func rulers(w: World) -> Array[int]:
	return index(w).rulers

static func domain(w: World, id: int) -> Array[Title]:
	var out: Array[Title] = []
	for t in w.titles_of(id):
		if t.province != 0:
			out.append(t)
	return out

static func vassals(w: World, id: int) -> Array:
	return index(w).vassals.get(id, [])

## Counties under this ruler, directly or through vassals.
static func counties(w: World, id: int) -> Array:
	return index(w).counties.get(id, [])

static func capital(w: World, id: int) -> Title:
	var best: Title = null
	for t in domain(w, id):
		if best == null or t.development > best.development:
			best = t
	if best != null:
		return best
	var all := counties(w, id)
	return all[0] if not all.is_empty() else null

static func domain_limit(w: World, id: int) -> int:
	var c: Character = w.characters[id]
	var t := primary(w, id)
	var limit: int = w.config.economy.domain_base + c.skills.stewardship / 3 + (t.tier * 2 if t != null else 0)
	return limit + (2 if c.perks.has("stewardship_3") else 0) + Beliefs.bonus(w, c.culture, "limit")

## Borders, or a short sea crossing, between the two realms.
static func touches(w: World, a: int, target: Array) -> bool:
	var mine: Dictionary = {}
	for t: Title in counties(w, a):
		mine[t.province] = true
	for t: Title in target:
		var p: Dictionary = w.provinces[t.province - 1]
		if p.neighbours.any(func(n: int) -> bool: return mine.has(n)) \
				or p.sea.any(func(s: Array) -> bool: return mine.has(int(s[0]))):
			return true
	return false
