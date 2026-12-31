class_name Scenario
extends RefCounted
## Builds a starting world from a scenario file.

static func new_game(seed: int, path: String = "res://content/scenarios/test_realm.json") -> World:
	var data := Content.load_json(path)
	var world := World.new(seed)
	world.load_content()
	world.today = Calendar.day(data.start[0], data.start[1], data.start[2])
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
