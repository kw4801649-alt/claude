extends GutTest
## People, food, order, buildings and money.

var w: World
var me: int
var home: Title

func before_each() -> void:
	w = Scenario.new_game(5, "res://data/scenario_1066.json")
	for t: Title in w.titles.values():
		if t.name == "County of Rouen":
			home = t
	me = home.holder

func _months(n: int) -> void:
	for i in n:
		w.today += 30
		Land.month(w)

func test_every_county_starts_peopled() -> void:
	assert_gt(home.people, 0)
	assert_eq(home.order, 70)

func test_harsh_taxes_pay_more_and_unsettle() -> void:
	var before: int = Economy.report(w, me).net
	var calm := Land.order_goal(w, home)
	assert_eq(w.apply(Act.SetTax.new(me, "harsh")), "")
	assert_gt(Economy.report(w, me).net, before)
	assert_eq(Land.order_goal(w, home), calm - 22)

func test_hunger_shrinks_the_people_and_the_levy() -> void:
	var people := home.people
	var men := Land.levy_men(w, home)
	home.food = 0
	home.damage = 60
	w.today = Calendar.day(1067, 1, 1)
	for i in 6:
		Land._month_of(w, home)
	assert_lt(home.people, people)
	assert_lt(Land.levy_men(w, home), men)
	assert_lt(home.order, 70)

func test_dead_soldiers_stay_dead_after_disbanding() -> void:
	var before: int = Economy.levies(w, me).total
	Land.lose_men(w, me, 600)
	assert_almost_eq(float(Economy.levies(w, me).total), float(before - 600), 100.0)

func test_a_rising_starves_income_until_an_army_crushes_it() -> void:
	w.store.risings[home.id] = {"men": 200, "months": 0}
	assert_eq(Land.yield_percent(w, home), 0)
	assert_eq(Land.levy_men(w, home), 0)
	var army := {"owner": me, "men": 1000}
	Land.crush(w, home, army)
	assert_false(w.store.risings.has(home.id))
	assert_lt(army.men, 1000)

func test_buildings_rise_in_levels_within_the_room() -> void:
	w.characters[me].gold = 1000000
	for i in 3:
		assert_eq(w.apply(Act.Build.new(me, home.id, "market")), "", "level %d" % (i + 1))
		w.today += 400
		Economy.finish_buildings(w)
	assert_eq(Land.level(home, "market"), 3)
	assert_eq(w.apply(Act.Build.new(me, home.id, "market")), "already as great as it can be")
	assert_gt(Land.trade(w, home), 0)

func test_war_cuts_trade() -> void:
	home.buildings = ["market", "market"]
	var peace := Land.trade(w, home)
	for n: int in w.provinces[home.province - 1].neighbours:
		w.store.occupied[n] = {}
	assert_lt(Land.trade(w, home), peace)

func test_a_loan_is_repaid() -> void:
	assert_eq(w.apply(Act.Borrow.new(me, 1000)), "")
	assert_eq(w.apply(Act.Borrow.new(me, 1000)), "you already owe a lender")
	_months(24)
	assert_false(w.store.loans.has(me))
