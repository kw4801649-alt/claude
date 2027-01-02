extends GutTest
## Reputation, favours, ties, votes, markets and the preview.

var w: World
var me: int

func before_each() -> void:
	w = Scenario.new_game(5, "res://data/scenario_1066.json")
	# The Duke of Normandy, once his household has gathered.
	for c: Character in w.characters.values():
		if c.name == "William" and c.culture == "Norman":
			me = c.id
			break
	Court.monthly(w)
	w.player = me
	w.characters[me].gold = 50000

func test_a_deed_makes_a_name_and_the_name_colours_opinion() -> void:
	var v: int = Assembly.voters(w, me)[0]
	var before := Opinion.total(w, v, me)
	Repute.change(w, me, "honour", -80)
	assert_eq(Repute.epithet(w, me), "the Faithless")
	assert_lt(Opinion.total(w, v, me), before)
	for i in 80:
		Repute.fade(w)
	assert_eq(Repute.of(w, me, "honour"), 0, "time wears it away")

func test_relief_through_a_command_is_remembered_as_generosity() -> void:
	var home := Realm.capital(w, me)
	home.food = 1
	assert_eq(w.apply(Act.Relieve.new(me, home.id)), "")
	assert_gt(Repute.of(w, me, "generosity"), 0)

func test_breaking_an_oath_costs_honour() -> void:
	var other: int = Assembly.voters(w, me)[0]
	w.store.pacts[War.key(me, other)] = w.today + 900
	assert_eq(w.apply(Deal.BreakPact.new(me, other)), "")
	assert_lt(Repute.of(w, me, "honour"), -20)

func test_time_together_builds_friendship_and_favours() -> void:
	var other: int = Assembly.voters(w, me)[0]
	Opinion.modify(w, other, me, "Fond", 80, 9000)
	for i in 20:
		Ties.spend(w, me, other, "feast")
	assert_eq(Mind.bond(w, me, other), "friend")
	assert_gt(Ties.owed(w, other, me), 0)
	var gold: int = w.characters[me].gold
	w.characters[other].gold = 1000
	assert_eq(w.apply(Deal.CallFavour.new(me, other, "silver")), "")
	assert_gt(w.characters[me].gold, gold)

func test_time_together_must_wait() -> void:
	var other: int = Assembly.voters(w, me)[0]
	assert_eq(w.apply(Deal.Spend.new(me, other, "flatter")), "")
	assert_ne(w.apply(Deal.Spend.new(me, other, "flatter")), "")

func test_lobbying_moves_a_vote_and_a_motion_is_enacted() -> void:
	assert_true(Assembly.sits(w, me))
	var v: int = Assembly.voters(w, me)[0]
	var before := Assembly.lean(w, v, me, "aid")
	assert_eq(w.apply(Deal.Lobby.new(me, v, "promise")), "")
	assert_true(Assembly.lean(w, v, me, "aid") >= before + 26, "the promise and the warmth of it")
	assert_eq(Ties.owed(w, me, v), 1)
	for voter: int in Assembly.voters(w, me):
		Opinion.modify(w, voter, me, "Adoring", 100, 900)
	w.store.legitimacy[me] = 100
	var gold: int = w.characters[me].gold
	var propose := Deal.Propose.new(me, "aid")
	assert_true(Assembly.tally(w, me, "aid").passes)
	assert_eq(w.apply(propose), "")
	assert_gt(w.characters[me].gold, gold)
	assert_ne(w.apply(propose), "", "only once a year")

func test_ruin_makes_goods_dear_and_embargo_cuts_trade() -> void:
	Market.monthly(w)
	var home := Realm.capital(w, me)
	var good: String = Market.land_goods(w, home.province)[0]
	var before := Market.price(w, home.province, good)
	var region := Market.region_of(w, home.province)
	for t: Title in w.titles.values():
		if t.province != 0 and Market.region_of(w, t.province) == region:
			t.damage = 60
	for i in 12:
		Market.monthly(w)
	assert_gt(Market.price(w, home.province, good), before)
	home.damage = 0
	home.buildings.append("market")
	var open := Land.trade(w, home)
	for n: int in w.provinces[home.province - 1].neighbours:
		var other := Realm.county(w, n)
		if other != null and other.holder != me:
			w.store.embargoes[War.key(me, other.holder)] = me
	assert_true(Land.trade(w, home) <= open)

func test_foresee_tells_the_cost_without_changing_anything() -> void:
	var was := w.state_hash()
	var lines := Foresee.of(w, me, Act.SetTax.new(me, "harsh"))
	assert_eq(w.state_hash(), was, "the world is untouched")
	var text := "\n".join(lines.map(func(l: Array) -> String: return l[0]))
	assert_string_contains(text, "Income a month")
	assert_string_contains(text, "Order your counties head for")

func test_a_great_work_needs_a_rich_county() -> void:
	var home := Realm.capital(w, me)
	home.development = 5
	assert_ne(w.apply(Act.Build.new(me, home.id, "cathedral")), "")
	home.development = 12
	assert_eq(w.apply(Act.Build.new(me, home.id, "cathedral")), "")

func test_the_new_state_survives_saving() -> void:
	Simulation.advance(w, 150, [Matchmaker.new(), RulerAI.new()])
	var other := World.from_dict(w.to_dict(), w.scenario_path)
	Simulation.advance(w, 120, [Matchmaker.new(), RulerAI.new()])
	Simulation.advance(other, 120, [Matchmaker.new(), RulerAI.new()])
	assert_eq(other.state_hash(), w.state_hash())

func test_closed_markets_and_a_settled_law() -> void:
	var other: int = Assembly.voters(w, me)[0]
	Market.monthly(w)
	w.store.embargoes[War.key(me, other)] = me
	var seat := Realm.primary(w, me)
	var before := Market.price(w, Realm.counties(w, me)[0].province, "grain")
	for month in 6:
		Market.monthly(w)
	assert_true(Market.price(w, Realm.counties(w, me)[0].province, "grain") >= before)
	for v: int in Assembly.voters(w, me):
		Opinion.modify(w, v, me, "Adoring", 100, 900)
	w.store.legitimacy[me] = 100
	var laws: Array = w.laws.keys().filter(func(l: String) -> bool: return l != seat.law)
	var passing: Array = laws.filter(func(l: String) -> bool: return Assembly.tally(w, me, "law:" + l).passes)
	assert_false(passing.is_empty())
	assert_eq(w.apply(SetLawCommand.new(me, seat.id, passing[0])), "")
	assert_ne(w.apply(SetLawCommand.new(me, seat.id, laws[0] if laws[0] != passing[0] else laws[1])), "")
