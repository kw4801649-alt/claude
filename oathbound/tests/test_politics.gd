extends GutTest
## Memory, temperament, estates, justice and diplomacy.

var w: World
var william: int
var harold: int

func _title(n: String) -> Title:
	for t: Title in w.titles.values():
		if t.name == n:
			return t
	return null

func before_each() -> void:
	w = Scenario.new_game(4, "res://data/scenario_1066.json")
	william = _title("Duchy of Normandy").holder
	harold = _title("Kingdom of England").holder

func test_a_memory_fades() -> void:
	var before := Opinion.total(w, harold, william)
	Mind.remember(w, harold, william, "Insulted me", -40, 10)
	var fresh := Opinion.total(w, harold, william)
	w.today += 365 * 5
	var later := Opinion.total(w, harold, william)
	assert_lt(fresh, before)
	assert_gt(later, fresh)

func test_an_heir_keeps_the_grudge() -> void:
	Mind.remember(w, harold, william, "Burned my land", -60, 20)
	var heir: int = Succession.order(w, harold, _title("Kingdom of England").law)[0]
	w.kill(harold, "test")
	var king: int = _title("Kingdom of England").holder
	assert_true(w.store.modifiers.any(func(m: Dictionary) -> bool:
		return m.from == king and m.to == william and m.name == "My house remembers"), "heir %d" % heir)

func test_harsh_taxes_sour_the_towns() -> void:
	w.apply(Act.SetTax.new(william, "harsh"))
	for i in 12:
		Estates.monthly(w)
	assert_lt(Estates.favour(w, william, "towns"), 40)
	assert_eq(w.apply(Rule.Grant.new(william, "town_charters")), "")
	for i in 12:
		Estates.monthly(w)
	assert_gt(Estates.favour(w, william, "towns"), 40)

func test_a_sworn_peace_forbids_war() -> void:
	Mind.remember(w, harold, william, "Charmed", 80, 5)
	Mind.remember(w, harold, william, "Charmed again", 80, 5)
	assert_eq(w.apply(Rule.Pact.new(william, harold)), "")
	assert_eq(w.apply(Act.DeclareWar.new(william, _title("Kingdom of England").id, "claim")), "you have sworn peace with them")

func test_excommunication_and_pardon() -> void:
	Estates.excommunicate(w, william, "the Pope")
	assert_eq(w.apply(Rule.SeekPardon.new(william)), "needs 20 piety or 200 gold")
	w.characters[william].piety = 500
	assert_eq(w.apply(Rule.SeekPardon.new(william)), "")
	assert_false(Estates.excommunicated(w, william))

func test_a_disinherited_child_is_passed_over() -> void:
	var law := _title("Duchy of Normandy").law
	var first: int = Succession.order(w, william, law)[0]
	w.characters[william].prestige = 1000
	assert_eq(w.apply(Rule.Disinherit.new(william, first)), "")
	assert_ne(Succession.order(w, william, law)[0], first)

func test_learning_builds_on_learning() -> void:
	assert_eq(w.apply(Deeds.Pursue.new(william, "exchequer")), "first learn seals and charters")

func test_everyone_wants_something() -> void:
	for i in 6:
		w.today += 31
		Mind.monthly(w)
	assert_gt(w.store.wants.size(), 100)
	for id: int in w.store.wants:
		assert_ne(Mind.describe_want(w, w.store.wants[id]), "")
