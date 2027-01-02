extends GutTest

var w: World
var william: int

func before_each() -> void:
	w = Scenario.new_game(2, "res://data/scenario_1066.json")
	william = _title("Duchy of Normandy").holder

func _title(n: String) -> Title:
	for t: Title in w.titles.values():
		if t.name == n:
			return t
	return null

func _war() -> Dictionary:
	assert_eq(w.apply(Act.DeclareWar.new(william, _title("Kingdom of England").id, "claim")), "")
	return War.of(w, william)[0]

func _host(owner: int, county: String) -> Dictionary:
	assert_eq(w.apply(Act.RaiseArmy.new(owner)), "")
	var army := War.army_of(w, owner)
	army.at = _title(county).province
	return army

func test_a_host_deep_in_enemy_land_is_cut_off_but_not_on_the_coast() -> void:
	_war()
	var army := _host(william, "County of Caen")
	assert_false(Field.cut_off(w, army), "at home")
	var inland := _title("County of Derby")
	army.at = inland.province
	assert_true(Field.cut_off(w, army), "surrounded by unbeaten castles")
	var war: Dictionary = War.of(w, william)[0]
	for t: Title in Realm.counties(w, war.defender):
		w.store.occupied[t.province] = {war.id: "att"}
	assert_false(Field.cut_off(w, army), "the road home is taken")

func test_modifiers_explain_the_strength() -> void:
	_war()
	var army := _host(william, "County of Caen")
	army.cut = 10
	var lines := Field.modifiers(w, army, false)
	assert_true(lines.any(func(l: Array) -> bool: return l[0] == "Cut off from home" and l[1] == -10))
	var cut := Field.weight(w, army, army, false)
	army.cut = 0
	assert_gt(Field.weight(w, army, army, false), cut)
	assert_between(Field.odds(w, army, army), 20, 80)

func test_reparations_are_paid_over_five_years() -> void:
	var war := _war()
	war.score = 50
	var harold: int = war.defender
	assert_eq(w.apply(Campaign.Terms.new(william, war.id, "reparations")), "")
	assert_eq(w.store.tributes[harold].left, 60)
	assert_eq(w.store.tributes[harold].to, william)

func test_a_fair_raises_order_once_a_year() -> void:
	var caen := _title("County of Caen")
	w.characters[william].gold = 100000
	caen.order = 40
	assert_eq(w.apply(Act.Fair.new(william, caen.id)), "")
	assert_eq(caen.order, 52)
	assert_ne(w.apply(Act.Fair.new(william, caen.id)), "")

func test_settlers_change_a_countys_ways_in_five_years() -> void:
	var caen := _title("County of Caen")
	w.characters[william].gold = 100000
	w.store.county_culture[caen.province] = "Breton"
	assert_eq(w.apply(Act.Settle.new(william, caen.id)), "")
	w.today += 1825
	Land._settle(w, caen)
	assert_eq(Beliefs.county_culture(w, caen.province), w.characters[william].culture)

func test_conquest_resentment_fades_and_soldiers_keep_order() -> void:
	var caen := _title("County of Caen")
	Land.conquered(w, caen)
	assert_eq(Land.conquest_unrest(w, caen), 18)
	w.today += 1095
	assert_eq(Land.conquest_unrest(w, caen), 0)
	_war()
	_host(william, "County of Caen")
	assert_gt(Land.garrison(w, caen), 0)

func test_enemy_held_counties_pay_less_and_send_no_men() -> void:
	var war := _war()
	var caen := _title("County of Caen")
	var before: int = Economy.report(w, william).net
	w.store.occupied[caen.province] = {war.id: "def"}
	assert_lt(Economy.report(w, william).net, before)
	assert_eq(Land.levy_men(w, caen), 0)

func test_the_years_are_recorded() -> void:
	w.player = william
	History.record(w)
	assert_eq(w.store.record.size(), 1)
