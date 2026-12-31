class_name Beliefs
extends RefCounted
## Faiths built from neutral tenets, and cultures with innovations.

static func faith(w: World, name: String) -> Dictionary:
	return w.store.faiths.get(name, w.config.beliefs.faiths.get(name, {"head": "", "tenets": []}))

static func has_tenet(w: World, name: String, tenet: String) -> bool:
	return faith(w, name).tenets.has(tenet)

static func county_faith(w: World, province: int) -> String:
	return w.store.get("county_faith", {}).get(province, w.provinces[province - 1].faith)

static func county_culture(w: World, province: int) -> String:
	return w.store.get("county_culture", {}).get(province, w.provinces[province - 1].culture)

static func culture(w: World, name: String) -> Dictionary:
	if not w.store.cultures.has(name):
		w.store.cultures[name] = {"points": 0, "innovations": [], "parents": []}
	return w.store.cultures[name]

## Sum of one kind of innovation bonus.
static func bonus(w: World, culture_name: String, kind: String) -> int:
	var total := 0
	for id: String in w.store.cultures.get(culture_name, {}).get("innovations", []):
		total += w.config.beliefs.innovations[id].get(kind, 0)
	return total

static func monthly(w: World) -> void:
	var points: Dictionary = {}
	for t: Title in w.titles.values():
		if t.province != 0:
			var name := county_culture(w, t.province)
			points[name] = points.get(name, 0) + t.development
	var names: Array = points.keys()
	names.sort()
	for name: String in names:
		var record := culture(w, name)
		record.points += maxi(1, points[name] / 12)
		var ids: Array = w.config.beliefs.innovations.keys()
		for id: String in ids:
			if not record.innovations.has(id) and record.points >= w.config.beliefs.innovations[id].cost:
				record.points -= w.config.beliefs.innovations[id].cost
				record.innovations.append(id)
				w.note("The %s take up %s." % [name, w.config.beliefs.innovations[id].name.to_lower()])
				break
	# A religious counsellor slowly brings counties to their ruler's faith.
	for ruler in Realm.rulers(w):
		var priest := Court.seat(w, ruler, "chaplain")
		if priest == 0:
			continue
		var mine: String = w.characters[ruler].faith
		for t in Realm.domain(w, ruler):
			if county_faith(w, t.province) != mine:
				if w.rng.chance("faith", w.characters[priest].skills.learning, 600):
					w.store.county_faith[t.province] = mine
					w.note("%s now follows the %s faith." % [t.name, mine])
				break
