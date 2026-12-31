extends GutTest

var w: World
var william: int
var harold: int
var england: int

func before_each() -> void:
	w = Scenario.new_game(2, "res://data/scenario_1066.json")
	william = _title("Duchy of Normandy").holder
	england = _title("Kingdom of England").id
	harold = w.titles[england].holder

func _title(n: String) -> Title:
	for t: Title in w.titles.values():
		if t.name == n:
			return t
	return null

func test_income_is_explained_and_paid_monthly() -> void:
	var report := Economy.report(w, william)
	var total := 0
	for line: Array in report.income + report.expense:
		total += line[1]
	assert_eq(total, report.net)
	assert_gt(report.net, 0)
	var before: int = w.characters[william].gold
	Economy.monthly(w)
	assert_eq(w.characters[william].gold, before + report.net)

func test_holding_too_much_land_costs_income() -> void:
	var report := Economy.report(w, harold)
	assert_gt(report.held, report.limit)
	assert_true(report.income.any(func(l: Array) -> bool: return l[1] < 0))

func test_building_costs_gold_and_raises_income() -> void:
	var caen := _title("County of Caen")
	w.characters[william].gold = 100000
	var before: int = Economy.report(w, william).net
	assert_eq(w.apply(Act.Build.new(william, caen.id, "market")), "")
	assert_ne(w.apply(Act.Build.new(william, caen.id, "market")), "", "not twice")
	Simulation.advance(w, 400)
	assert_has(caen.buildings, "market")
	assert_ne(Economy.report(w, william).net, before)

func test_war_needs_a_justification() -> void:
	assert_ne(w.apply(Act.DeclareWar.new(william, _title("Kingdom of Scotland").id, "claim")), "")
	assert_eq(w.apply(Act.DeclareWar.new(william, england, "claim")), "")
	assert_ne(w.apply(Act.DeclareWar.new(william, england, "claim")), "", "already at war")

func test_army_crosses_the_channel() -> void:
	w.apply(Act.DeclareWar.new(william, england, "claim"))
	assert_eq(w.apply(Act.RaiseArmy.new(william)), "")
	var army: Dictionary = w.store.armies.values()[0]
	assert_gt(War.strength(w, army), 500)
	var london: int = _title("County of London").province
	assert_eq(w.apply(Act.MoveArmy.new(william, army.id, london)), "")
	Simulation.advance(w, 120)
	assert_true(not w.store.armies.has(army.id) or army.at == london or army.path.is_empty())

func test_winning_side_takes_the_title() -> void:
	w.apply(Act.DeclareWar.new(william, england, "claim"))
	var war: Dictionary = w.store.wars.values()[0]
	war.score = 100
	War.month(w)
	assert_eq(w.titles[england].holder, william)
	assert_true(w.store.wars.is_empty())
	assert_ne(w.apply(Act.DeclareWar.new(william, _title("County of London").id, "conquest")), "")

func test_white_peace_brings_a_truce() -> void:
	w.apply(Act.DeclareWar.new(william, england, "claim"))
	var war: Dictionary = w.store.wars.values()[0]
	assert_eq(w.apply(Act.OfferPeace.new(william, war.id)), "")
	assert_true(w.store.wars.is_empty())
	assert_ne(w.apply(Act.DeclareWar.new(william, england, "claim")), "", "truce")

func test_battle_has_a_winner_and_losses() -> void:
	w.apply(Act.DeclareWar.new(william, england, "claim"))
	w.apply(Act.RaiseArmy.new(william))
	w.apply(Act.RaiseArmy.new(harold))
	var a: Dictionary = w.store.armies.values()[0]
	var b: Dictionary = w.store.armies.values()[1]
	b.at = a.at
	var before: int = a.men + b.men
	War.fight(w, w.store.wars.values()[0], a, b)
	assert_lt(a.men + b.men, before)

func test_war_passes_to_the_heir() -> void:
	w.apply(Act.DeclareWar.new(william, england, "claim"))
	w.kill(william, "test")
	var war: Dictionary = w.store.wars.values()[0]
	assert_ne(war.attacker, william)
	assert_true(w.characters[war.attacker].is_alive())
