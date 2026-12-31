class_name Legacy
extends RefCounted
## Lifestyle perks, stress, artifacts and dynasty renown.

static func house(w: World, dynasty: int) -> Dictionary:
	if not w.store.houses.has(dynasty):
		w.store.houses[dynasty] = {"renown": 0, "legacies": []}
	return w.store.houses[dynasty]

static func has(w: World, dynasty: int, legacy: String) -> bool:
	return w.store.houses.get(dynasty, {}).get("legacies", []).has(legacy)

static func next_perk(w: World, c: Character) -> String:
	for level in [1, 2, 3]:
		var id := "%s_%d" % [c.focus, level]
		if w.config.legacy.perks.has(id) and not c.perks.has(id):
			return id
	return ""

static func perk_cost(w: World, c: Character) -> int:
	var id := next_perk(w, c)
	return w.config.legacy.perk_cost[int(id.right(1)) - 1] if id != "" else 0

static func add_stress(w: World, id: int, amount: int) -> void:
	var c: Character = w.characters[id]
	c.stress = clampi(c.stress + amount, 0, 400)
	if c.stress < 300:
		return
	var options: Array = w.config.legacy.coping.keys().filter(func(t: String) -> bool: return not c.traits.has(t))
	c.stress = 120
	if options.is_empty():
		c.health -= 100
		w.note("%s breaks under the strain." % w.full_name(id))
		return
	var habit: String = options[w.rng.below("stress", options.size())]
	c.traits.append(habit)
	if habit == "drinker":
		c.health -= 100
	w.note("%s breaks under the strain and becomes %s." % [w.full_name(id), "a " + habit if habit != "irritable" and habit != "devout" else habit])

static func add_artifact(w: World, owner: int) -> Dictionary:
	var pool: Array = w.config.legacy.artifacts
	var base: String = pool[w.rng.below("legacy", pool.size())]
	var a := {"id": w.new_id(), "name": "%s of %s" % [base, w.characters[owner].name], "owner": owner,
		"prestige": 2 + w.rng.below("legacy", 8), "made": w.today}
	w.store.artifacts[a.id] = a
	return a

static func artifacts_of(w: World, owner: int) -> Array:
	return w.store.artifacts.values().filter(func(a: Dictionary) -> bool: return a.owner == owner)

## The dead person's treasures pass on, or are lost.
static func inherit(w: World, dead: int, heir: int) -> void:
	for a: Dictionary in artifacts_of(w, dead):
		if heir != 0 and not w.rng.chance("legacy", 1, 20):
			a.owner = heir
		else:
			w.store.artifacts.erase(a.id)

static func monthly(w: World) -> void:
	for ruler in Realm.rulers(w):
		var c: Character = w.characters[ruler]
		if c.dynasty != 0:
			var record := house(w, c.dynasty)
			record.renown += Realm.primary(w, ruler).tier / 2 + (1 if Beliefs.has_tenet(w, c.faith, "kinship") else 0)
		for a: Dictionary in artifacts_of(w, ruler):
			c.prestige += a.prestige
		if c.focus == "":
			var best := "diplomacy"
			for skill in Character.SKILLS:
				if c.skills[skill] > c.skills[best]:
					best = skill
			c.focus = best
		var gain := 2
		if c.focus == "learning" and Beliefs.has_tenet(w, c.faith, "scholarship"):
			gain = 3
		c.xp += gain
		var fade: int = 6 if c.perks.has("learning_3") else 3
		c.stress = maxi(0, c.stress - fade + (4 if not War.of(w, ruler).is_empty() else 0) + (3 if c.gold < 0 else 0))
		if c.perks.has("learning_2"):
			c.piety += 3

static func take_perk(w: World, c: Character) -> void:
	var id := next_perk(w, c)
	c.xp -= perk_cost(w, c)
	c.perks.append(id)
	if id == "learning_1":
		c.health += 150
