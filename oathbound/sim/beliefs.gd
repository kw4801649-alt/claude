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

## What a people is working towards: the chosen thing, or else the first still unknown.
static func aim(w: World, name: String) -> String:
	var record := culture(w, name)
	var chosen: String = record.get("focus", "")
	if chosen != "" and not record.innovations.has(chosen):
		return chosen
	var best := ""
	for id: String in w.config.beliefs.innovations:
		if not record.innovations.has(id) and ready(w, name, id) \
				and (best == "" or w.config.beliefs.innovations[id].cost < w.config.beliefs.innovations[best].cost):
			best = id
	return best

## True when what it builds upon is already known.
static func ready(w: World, name: String, innovation: String) -> bool:
	var needs: String = w.config.beliefs.innovations[innovation].get("needs", "")
	return needs == "" or culture(w, name).innovations.has(needs)

## Dukes and greater have the ear of their people.
static func can_steer(w: World, id: int) -> bool:
	var t := Realm.primary(w, id)
	return t != null and t.tier > Title.COUNTY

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
		# The chosen aim is saved up for; otherwise the cheapest thing within reach.
		var id := aim(w, name)
		if id != "" and record.points >= w.config.beliefs.innovations[id].cost:
			record.points -= w.config.beliefs.innovations[id].cost
			record.innovations.append(id)
			w.note("The %s take up %s." % [name, w.config.beliefs.innovations[id].name.to_lower()])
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
