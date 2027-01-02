class_name Scenario
extends RefCounted
## Builds a starting world from a scenario file.

static func new_game(seed: int, path: String = "res://content/scenarios/test_realm.json") -> World:
	var data := Content.load_json(path)
	var world := World.new(seed)
	world.scenario_path = path
	world.load_content()
	world.today = Calendar.day(data.start[0], data.start[1], data.start[2])
	world.config.merge(data.get("config", {}), true)
	if data.has("provinces"):
		_historical(world, data)
		return world
	var ids: Dictionary = {}
	var houses: Dictionary = {}
	for p: Dictionary in data.people:
		var dynasty := 0
		if p.has("father"):
			dynasty = world.characters[ids[p.father]].dynasty
		elif p.has("dynasty"):
			if not houses.has(p.dynasty):
				houses[p.dynasty] = world.add_dynasty(p.dynasty)
			dynasty = houses[p.dynasty]
		var c := Life.newcomer(world, p.sex, p.age, dynasty)
		c.name = p.name
		c.provenance = data.provenance
		c.adult = p.age >= world.config.adult_age
		if p.has("father"):
			world.set_parents(c.id, ids[p.father], ids[p.mother])
		if p.has("spouse"):
			world.apply(MarryCommand.new(ids[p.spouse], c.id))
		ids[p.key] = c.id
	for entry: Dictionary in data.titles:
		var t := Title.new()
		t.name = entry.name
		t.tier = entry.tier
		t.holder = ids[entry.holder]
		t.law = entry.law
		t.liege = ids.get(entry.get("liege", ""), 0)
		ids[entry.key] = world.add_title(t).id
	return world

## Real people with recorded dates; skills and traits are rolled for play.
static func _historical(world: World, data: Dictionary) -> void:
	var ids: Dictionary = {}
	var houses: Dictionary = {}
	for p: Dictionary in data.people:
		var c := Character.new()
		for field in ["name", "sex", "birth", "death", "culture", "faith", "provenance"]:
			c.set(field, p[field])
		if p.dynasty != "":
			if not houses.has(p.dynasty):
				houses[p.dynasty] = world.add_dynasty(p.dynasty)
			c.dynasty = houses[p.dynasty]
		Life._roll_skills(world, c)
		world.add_character(c)
		ids[p.key] = c.id
	for p: Dictionary in data.people:
		world.set_parents(ids[p.key], ids.get(p.get("father", ""), 0), ids.get(p.get("mother", ""), 0))
		var c: Character = world.characters[ids[p.key]]
		var partner: int = ids.get(p.get("spouse", ""), 0)
		if partner != 0:
			c.spouse = partner
		if world.age(c) >= world.config.adult_age:
			Life._come_of_age(world, c)
	var made: Dictionary = {}
	for entry: Dictionary in data.titles:
		var t := Title.new()
		t.name = entry.name
		t.tier = entry.tier
		t.law = entry.law
		t.holder = ids[entry.holder]
		t.liege = made.get(entry.get("liege", ""), 0)
		t.province = entry.get("province", 0)
		t.colour = entry.get("colour", "")
		t.playable = entry.get("playable", false)
		made[entry.key] = world.add_title(t).id
	for p: Dictionary in data.people:
		for key: String in p.get("claims", []):
			world.characters[ids[p.key]].claims.append(made[key])
	world.provinces = data.provinces
	for t: Title in world.titles.values():
		if t.province != 0:
			t.development = data.provinces[t.province - 1].development
	Land.settle(world)
	for t: Title in world.titles.values():
		if world.age(world.characters[t.holder]) < world.config.adult_age:
			Succession.appoint_regent(world, t)
