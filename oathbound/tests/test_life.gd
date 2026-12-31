extends GutTest

const H := preload("res://tests/helpers.gd")
var w: World

func before_each() -> void:
	w = H.world()
	w.config.mortality_yearly_per_100k = [[0, 0]]
	w.config.illness_monthly_per_100k = 0
	w.config.injury_monthly_per_100k = 0
	w.config.maternal_death_per_1000 = 0

func _couple() -> Array:
	var a := H.person(w, "m", 25, 0, 0, H.dynasty(w))
	var b := H.person(w, "f", 22)
	w.apply(MarryCommand.new(a.id, b.id))
	return [a, b]

func test_pregnancy_leads_to_a_birth_with_both_parents() -> void:
	w.config.conception_monthly_per_1000 = 1000
	var pair := _couple()
	Simulation.advance(w, 340)
	assert_gt(pair[1].children.size(), 0)
	var baby: Character = w.characters[pair[1].children[0]]
	assert_eq(baby.father, pair[0].id)
	assert_eq(baby.dynasty, pair[0].dynasty)
	assert_eq(pair[0].children, pair[1].children)

func test_no_birth_without_marriage_or_when_too_old() -> void:
	w.config.conception_monthly_per_1000 = 1000
	var single := H.person(w, "f", 22)
	var old := H.person(w, "f", 50)
	w.apply(MarryCommand.new(H.person(w, "m", 50).id, old.id))
	Simulation.advance(w, 340)
	assert_eq(single.children.size() + old.children.size(), 0)

func test_certain_mortality_kills_within_a_month() -> void:
	w.config.mortality_yearly_per_100k = [[0, 1200000]]
	var c := H.person(w, "m", 30)
	Simulation.advance(w, 31)
	assert_false(c.is_alive())
	assert_false(w.living.has(c.id))

func test_inherited_traits_and_opposites() -> void:
	w.traits.hardy.inherit = 1000
	w.traits.frail.inherit = 1000
	for id: String in w.traits:
		w.traits[id].erase("mutate")
	var pair := _couple()
	pair[0].traits = ["hardy"]
	pair[1].traits = ["frail"]
	var baby := Life.birth(w, pair[1].id, pair[0].id)
	assert_eq(baby.traits.size(), 1, "opposites never both pass on")
	assert_has(["hardy", "frail"], baby.traits[0])
	assert_ne(baby.health, 1000)

func test_adulthood_gives_one_education() -> void:
	var c := H.person(w, "m", 15)
	Simulation.advance(w, 500)
	assert_true(c.adult)
	var schooled: Array = c.traits.filter(
		func(t: String) -> bool: return w.traits[t].kind == "education")
	assert_eq(schooled.size(), 1)

func test_illness_and_injury() -> void:
	w.config.illness_monthly_per_100k = 100000
	w.config.recovery_monthly_per_1000 = 0
	w.config.injury_monthly_per_100k = 100000
	var c := H.person(w, "m", 30)
	Simulation.advance(w, 31)
	assert_true(c.ill)
	assert_lt(c.health, 1000)
