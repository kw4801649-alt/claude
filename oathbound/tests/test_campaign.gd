extends GutTest
## Marching, supply, battles, sieges and terms.

var w: World
var william: int
var harold: int
var war: Dictionary

func _title(n: String) -> Title:
	for t: Title in w.titles.values():
		if t.name == n:
			return t
	return null

func before_each() -> void:
	w = Scenario.new_game(2, "res://data/scenario_1066.json")
	william = _title("Duchy of Normandy").holder
	harold = _title("Kingdom of England").holder
	w.apply(Act.DeclareWar.new(william, _title("Kingdom of England").id, "claim"))
	war = w.store.wars.values()[0]

func _army(of: int) -> Dictionary:
	w.apply(Act.RaiseArmy.new(of))
	return War.army_of(w, of)

func _join() -> Array:
	var a := _army(william)
	var b := _army(harold)
	a.at = b.at
	War.begin_battle(w, war, a, b)
	return [a, b]

func test_the_levy_gathers_over_days() -> void:
	var a := _army(william)
	var first: int = a.men
	assert_gt(a.coming, 0)
	for i in 10:
		War.day(w)
	assert_gt(a.men, first)

func test_a_battle_takes_days_and_someone_breaks() -> void:
	var both := _join()
	War.day(w)
	assert_eq(w.store.battles.size(), 1)
	assert_ne(w.apply(Act.MoveArmy.new(william, both[0].id, 5)), "", "locked in battle")
	var days := 1
	while not w.store.battles.is_empty() and days < 30:
		War.day(w)
		days += 1
	assert_between(days, 3, 20)
	assert_eq(both[0].battle, 0)

func test_one_may_flee_a_battle() -> void:
	var both := _join()
	War.day(w)
	assert_eq(w.apply(Campaign.Retreat.new(william, both[0].id)), "")
	assert_true(w.store.battles.is_empty())

func test_an_army_far_from_home_goes_hungry() -> void:
	var a := _army(william)
	a.at = _title("County of London").province
	a.coming = 0
	var men: int = a.men
	for i in 60:
		War._provision(w, a)
	assert_eq(a.supply, 0)
	assert_lt(a.men, men)

func test_hosts_split_and_merge() -> void:
	var a := _army(william)
	assert_eq(w.apply(Campaign.Split.new(william, a.id)), "")
	assert_eq(War.armies_of(w, william).size(), 2)
	assert_eq(w.apply(Campaign.Merge.new(william, a.id)), "")
	assert_eq(War.armies_of(w, william).size(), 1)

func test_storming_and_raiding_cost_the_county() -> void:
	var a := _army(william)
	var london := _title("County of London")
	a.at = london.province
	a.men = 20000
	assert_eq(w.apply(Campaign.Raid.new(william, a.id)), "")
	assert_gt(london.damage, 0)
	assert_eq(w.apply(Campaign.Storm.new(william, a.id)), "")
	assert_true(w.store.occupied.has(london.province))

func test_a_sellsword_company_joins_and_is_paid() -> void:
	w.characters[william].gold = 3000
	var a := _army(william)
	var men: int = a.men
	assert_eq(w.apply(Campaign.HireCompany.new(william)), "")
	assert_eq(a.men, men + 600)
	assert_true(Economy.report(w, william).expense.any(func(l: Array) -> bool: return l[1] == -60))

func test_terms_need_the_upper_hand() -> void:
	assert_ne(w.apply(Campaign.Terms.new(william, war.id, "gold")), "")
	war.score = 30
	var purse: int = w.characters[william].gold
	assert_eq(w.apply(Campaign.Terms.new(william, war.id, "gold")), "")
	assert_gt(w.characters[william].gold, purse)
	assert_true(w.store.wars.is_empty())

func test_a_captive_can_be_ransomed() -> void:
	w.store.captives[william] = {"by": harold, "since": w.today}
	w.characters[william].gold = 20000
	assert_eq(w.apply(Campaign.Ransom.new(william, william)), "")
	assert_false(w.store.captives.has(william))
