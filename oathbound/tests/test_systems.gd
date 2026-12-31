extends GutTest

var w: World
var william: int
var philip: int

func before_each() -> void:
	w = Scenario.new_game(4, "res://data/scenario_1066.json")
	william = _title("Duchy of Normandy").holder
	philip = _title("Kingdom of France").holder

func _title(n: String) -> Title:
	for t: Title in w.titles.values():
		if t.name == n:
			return t
	return null

func test_opinion_is_a_sum_of_named_parts() -> void:
	var o := Opinion.of(w, william, philip)
	var total := 0
	for line: Array in o.lines:
		total += line[1]
	assert_eq(o.total, clampi(total, -100, 100))
	w.characters[william].gold = 1000
	assert_eq(w.apply(Deeds.Gift.new(william, philip)), "")
	assert_gt(Opinion.total(w, philip, william), o.total)

func test_council_seat_has_an_effect() -> void:
	var before: int = Economy.levies(w, william).total
	var man: int = Court.candidates(w, william)[0]
	w.characters[man].skills.war = 20
	assert_eq(w.apply(Deeds.Appoint.new(william, "marshal", man)), "")
	assert_gt(Economy.levies(w, william).total, before)

func test_ignored_vassals_form_a_faction_and_rise() -> void:
	var vassals: Array = Realm.vassals(w, philip)
	assert_gt(vassals.size(), 2)
	for v: int in vassals:
		Opinion.modify(w, v, philip, "Test", -90, 100000)
	w.player = philip
	for i in 12:
		Politics.monthly(w)
	assert_eq(w.store.pending.size(), 1, "an ultimatum arrives")
	w.apply(Deeds.Answer.new(philip, w.store.pending[0].id, 1))
	assert_false(War.of(w, philip).is_empty(), "a revolt has begun")

func test_scheme_finishes_and_leaves_a_secret() -> void:
	assert_eq(w.apply(Deeds.StartScheme.new(william, "murder", philip)), "")
	w.store.schemes[william].progress = 100000
	w.characters[william].skills.intrigue = 100
	for i in 30:
		if w.characters[philip].is_alive() and w.store.schemes.has(william):
			Intrigue.monthly(w)
	assert_false(w.characters[philip].is_alive())
	assert_true(w.store.secrets.values().any(func(s: Dictionary) -> bool: return s.owner == william))

func test_perks_cost_experience() -> void:
	w.apply(Deeds.SetFocus.new(william, "stewardship"))
	assert_ne(w.apply(Deeds.TakePerk.new(william)), "")
	w.characters[william].xp = 500
	assert_eq(w.apply(Deeds.TakePerk.new(william)), "")
	assert_has(w.characters[william].perks, "stewardship_1")

func test_stress_breaks_into_a_habit() -> void:
	var before: int = w.characters[william].traits.size()
	Legacy.add_stress(w, william, 350)
	assert_eq(w.characters[william].traits.size(), before + 1)
	assert_lt(w.characters[william].stress, 300)

func test_faith_can_be_founded_and_taken_up() -> void:
	w.characters[william].piety = 5000
	var tenets := ["scholarship", "charity", "tolerant"]
	assert_eq(w.apply(Deeds.FoundFaith.new(william, "Norman Rite", tenets)), "")
	assert_eq(w.characters[william].faith, "Norman Rite")
	assert_true(Beliefs.has_tenet(w, "Norman Rite", "charity"))

func test_every_event_option_applies() -> void:
	assert_eq(w.config.events.size(), 200)
	for e: Dictionary in w.config.events:
		for option: Dictionary in e.options:
			Events.apply(w, william, option.effects)
		Events.meets(w, william, e.when)
	assert_true(w.characters[william].is_alive())

func test_player_is_asked_and_answers() -> void:
	w.player = william
	Events.ask(w, william, {"kind": "event", "event": 0})
	assert_eq(w.store.pending.size(), 1)
	assert_eq(w.apply(Deeds.Answer.new(william, w.store.pending[0].id, 0)), "")
	assert_eq(w.store.pending.size(), 0)

func test_thirty_years_of_computer_rule() -> void:
	var agents: Array = [Matchmaker.new(), RulerAI.new()]
	var began := Time.get_ticks_msec()
	var wars := 0
	var seen: Dictionary = {}
	for year in 30:
		Simulation.advance(w, 365, agents)
		for id: int in w.store.wars:
			seen[id] = true
		for t: Title in w.titles.values():
			assert_true(t.holder != 0 and w.characters[t.holder].is_alive(), t.name)
			if not w.characters[t.holder].is_alive():
				return
	gut.p("30 years in %d ms, at least %d wars, %d living, %d secrets" % [Time.get_ticks_msec() - began, seen.size(),
		w.living.size(), w.store.secrets.size()])
	assert_gt(seen.size(), 0)
	assert_lt(w.living.size(), 2500)

func test_a_victim_who_was_also_plotting() -> void:
	w.apply(Deeds.StartScheme.new(william, "sway", philip))
	# Listed after the murderer's, so the month reaches it once its owner is dead.
	w.store.schemes[philip] = {"owner": philip, "kind": "sway", "target": william, "title": 0, "progress": 0, "agents": []}
	w.store.schemes[william].kind = "murder"
	w.store.schemes[william].progress = 100000
	w.characters[william].skills.intrigue = 100
	for i in 30:
		if w.characters[philip].is_alive():
			Intrigue.monthly(w)
	assert_false(w.characters[philip].is_alive())
	assert_false(w.store.schemes.has(philip))

func test_ultimatum_to_someone_who_lost_their_titles() -> void:
	var members: Array = Realm.vassals(w, philip).duplicate()
	for t in w.titles_of(philip):
		w.set_holder(t, william)
	Politics.answer(w, philip, {"members": members, "claimant": 0}, false)
	Politics.monthly(w)
	pass_test("no crash")
