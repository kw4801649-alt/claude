extends GutTest

var w: World

func before_each() -> void:
	w = Scenario.new_game(4, "res://data/scenario_1066.json")

func _title(n: String) -> Title:
	for t: Title in w.titles.values():
		if t.name == n:
			return t
	return null

func _attackers(on: String) -> Array:
	return w.store.wars.values().filter(func(war: Dictionary) -> bool:
		return w.titles[war.title].name == on).map(func(war: Dictionary) -> int: return war.attacker)

func test_the_two_invasions_of_1066_happen() -> void:
	var norway := _title("Kingdom of Norway").holder
	Simulation.advance(w, 290)  # into late October
	var normandy := _title("Duchy of Normandy").holder  # an heir, if William did not live to sail
	assert_has(_attackers("Kingdom of England"), norway)
	assert_has(_attackers("Kingdom of England"), normandy)
	assert_gt(w.store.news.size(), 1)

func test_history_never_moves_the_player() -> void:
	w.player = _title("Duchy of Normandy").holder
	Simulation.advance(w, 290)
	assert_does_not_have(_attackers("Kingdom of England"), w.player)
	assert_true(w.characters[w.player].claims.has(_title("Kingdom of England").id))

func test_history_is_the_same_after_saving() -> void:
	Simulation.advance(w, 100)
	var other := World.from_dict(w.to_dict(), w.scenario_path)
	Simulation.advance(w, 200)
	Simulation.advance(other, 200)
	assert_eq(other.state_hash(), w.state_hash())

func test_an_ambition_needs_its_land_and_works_once() -> void:
	var william := _title("Duchy of Normandy").holder
	w.player = william
	var before: int = w.characters[william].prestige
	assert_ne(w.apply(Deeds.Decide.new(william, "england")), "")
	for t: Title in Realm.index(w).under[_title("Kingdom of England").id].duplicate():
		w.set_holder(t, william)
	assert_eq(w.apply(Deeds.Decide.new(william, "england")), "")
	assert_gt(w.characters[william].prestige, before)
	assert_ne(w.apply(Deeds.Decide.new(william, "england")), "")

func test_every_ambition_names_real_places() -> void:
	for decision: Dictionary in w.config.decisions:
		for n: String in decision.get("hold", []):
			assert_not_null(_title("County of " + n), "%s: %s" % [decision.id, n])
		if decision.has("realm"):
			assert_not_null(_title(decision.realm), decision.id)
	for entry: Dictionary in w.config.history:
		for field in ["attacker", "target"]:
			if entry.has(field):
				assert_not_null(_title(entry[field]), "%s %s" % [entry.title, entry[field]])
