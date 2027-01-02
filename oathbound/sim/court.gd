class_name Court
extends RefCounted
## Council seats, court positions, courtiers and knights.

static func seat(w: World, ruler: int, name: String) -> int:
	var id: int = w.store.council.get(ruler, {}).get(name, 0)
	return id if id != 0 and w.characters[id].is_alive() else 0

static func has_seat(w: World, ruler: int, person: int) -> bool:
	return w.store.council.get(ruler, {}).values().has(person)

## The three strongest vassals expect to sit on the council.
static func expects_seat(w: World, ruler: int, vassal: int) -> bool:
	var list: Array = Realm.vassals(w, ruler).duplicate()
	list.sort_custom(func(a: int, b: int) -> bool:
		var x := Realm.counties(w, a).size()
		var y := Realm.counties(w, b).size()
		return x > y or (x == y and a < b))
	return list.find(vassal) >= 0 and list.find(vassal) < 3 and Realm.counties(w, vassal).size() >= 2

## Adults who can be given a seat or a post: courtiers, vassals and close kin.
static func candidates(w: World, ruler: int) -> Array:
	var out: Dictionary = {}
	for id: int in w.store.get("court", {}).get(ruler, []):
		out[id] = true
	for id: int in Realm.vassals(w, ruler):
		out[id] = true
	var c: Character = w.characters[ruler]
	for id: int in c.children:
		out[id] = true
	if c.spouse != 0:
		out[c.spouse] = true
	var list: Array = out.keys().filter(func(id: int) -> bool:
		return id != ruler and w.characters[id].is_alive() and w.age(w.characters[id]) >= w.config.adult_age \
			and not w.store.captives.has(id))
	list.sort()
	return list

static func position(w: World, ruler: int, name: String) -> int:
	var id: int = w.store.get("positions", {}).get(ruler, {}).get(name, 0)
	return id if id != 0 and w.characters[id].is_alive() else 0

static func knights(w: World, ruler: int) -> Array:
	var list := candidates(w, ruler).filter(func(id: int) -> bool:
		var c: Character = w.characters[id]
		return c.sex == "m" and w.age(c) <= 55 and c.skills.war >= 7)
	list.sort_custom(func(a: int, b: int) -> bool:
		var x: int = w.characters[a].skills.war
		var y: int = w.characters[b].skills.war
		return x > y or (x == y and a < b))
	var champion := position(w, ruler, "champion")
	if champion != 0:
		list.erase(champion)
		list.push_front(champion)
	return list.slice(0, w.config.court.knights)

static func battle_toll(w: World, winner: int, loser: int) -> void:
	for pair: Array in [[winner, 3], [loser, 9]]:
		for id: int in knights(w, pair[0]):
			if w.rng.chance("war", pair[1], 100):
				w.kill(id, "wounds taken in battle")
			else:
				w.characters[id].renown += 5

static func courtiers(w: World, ruler: int) -> Array:
	return w.store.get("court", {}).get(ruler, []).filter(func(id: int) -> bool:
		return w.characters[id].is_alive())

static func monthly(w: World) -> void:
	for ruler in Realm.rulers(w):
		var list := courtiers(w, ruler)
		for id: int in list.duplicate():
			var c: Character = w.characters[id]
			if c.landed or (not has_seat(w, ruler, id) and Opinion.total(w, id, ruler) < -30 and w.rng.chance("court", 1, 6)):
				list.erase(id)
				c.court = 0
		if list.size() < w.config.court.courtiers_wanted and w.living.size() < w.config.population_cap \
				and w.rng.chance("court", 1, 8):
			var lord: Character = w.characters[ruler]
			var c := Life.newcomer(w, "m" if w.rng.chance("court", 3, 4) else "f", 18 + w.rng.below("court", 25), 0, lord.culture, lord.faith)
			c.court = ruler
			list.append(c.id)
		w.store.court[ruler] = list
		var doctor := position(w, ruler, "physician")
		if doctor != 0:
			var c: Character = w.characters[ruler]
			if c.ill and w.rng.chance("court", w.characters[doctor].skills.learning * 3, 100):
				c.ill = false
		var tutor := position(w, ruler, "tutor")
		if tutor != 0 and Calendar.ymd(w.today)[1] == 1:
			for id: int in w.characters[ruler].children:
				var child: Character = w.characters[id]
				if child.is_alive() and w.age(child) >= 6 and w.age(child) < 16 \
						and w.rng.chance("court", w.characters[tutor].skills.learning * 3, 100):
					var skill: String = Character.SKILLS[w.rng.below("court", 5)]
					child.skills[skill] += 1
