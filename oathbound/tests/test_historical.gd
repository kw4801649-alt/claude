extends GutTest

var w: World

func before_each() -> void:
	w = Scenario.new_game(1, "res://data/scenario_1066.json")

func _holder(title_name: String) -> Character:
	for t: Title in w.titles.values():
		if t.name == title_name:
			return w.characters[t.holder]
	return null

func test_real_rulers_start_in_place() -> void:
	assert_eq(Calendar.text(w.today), "6 January 1066")
	assert_eq(_holder("Kingdom of England").name, "Harold Godwinson")
	assert_eq(_holder("Duchy of Normandy").name, "William")
	assert_eq(_holder("Kingdom of France").name, "Philip")
	var william := _holder("Duchy of Normandy")
	assert_eq(w.age(william), 37)
	assert_eq(w.characters[william.spouse].name, "Matilda")
	assert_gt(william.children.size(), 3)
	assert_eq(william.provenance, "historical")

func test_child_king_has_a_regent() -> void:
	for t: Title in w.titles.values():
		if t.name == "Kingdom of France":
			assert_ne(t.regent, 0)

func test_every_province_has_a_county_with_a_living_holder() -> void:
	var seen := {}
	for t: Title in w.titles.values():
		if t.province != 0:
			assert_true(w.characters[t.holder].is_alive())
			seen[t.province] = true
	assert_gt(seen.size(), 150)

func test_player_passes_to_dynasty_heir() -> void:
	var william := _holder("Duchy of Normandy")
	w.player = william.id
	w.kill(william.id, "test")
	assert_ne(w.player, william.id)
	assert_eq(w.characters[w.player].dynasty, william.dynasty)
	assert_false(w.game_over)

func test_game_over_without_an_heir_of_the_dynasty() -> void:
	var edwin := _holder("Earldom of Mercia")
	w.player = edwin.id
	for id: int in w.living.keys():
		if id != edwin.id and w.characters[id].dynasty == edwin.dynasty:
			w.kill(id, "test")
	w.kill(edwin.id, "test")
	assert_true(w.game_over)
	assert_eq(w.player, 0)

func test_matchmaker_leaves_the_player_single() -> void:
	var philip := _holder("Kingdom of France")
	w.player = philip.id
	Simulation.advance(w, 3652, [Matchmaker.new()])
	if w.player == philip.id:
		assert_eq(philip.spouse, 0)
	else:
		pass_test("the player died first")

func test_thirty_years_keep_every_title_held() -> void:
	Simulation.advance(w, 10957, [Matchmaker.new()])
	for t: Title in w.titles.values():
		assert_true(w.characters[t.holder].is_alive(), t.name)
	assert_between(w.living.size(), 100, 1600)
	gut.p("living %d after 30 years" % w.living.size())
