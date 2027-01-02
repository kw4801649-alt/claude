extends SceneTree
## Decades of computer play, reporting how the linked systems behave. Run:
## godot --headless -s res://tools/balance.gd -- [years] [seed]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var years := int(args[0]) if args.size() > 0 else 30
	var w := Scenario.new_game(int(args[1]) if args.size() > 1 else 7, "res://data/scenario_1066.json")
	var agents: Array = [Matchmaker.new(), RulerAI.new()]
	var began := Time.get_ticks_msec()
	var worst := 0
	var slow := 0
	for year in years + 1:
		if year % 5 == 0:
			_report(w, year, began)
		if year == years:
			break
		for day in 365:
			var t := Time.get_ticks_usec()
			Simulation.advance(w, 1, agents)
			var spent := Time.get_ticks_usec() - t
			worst = maxi(worst, spent)
			slow += 1 if spent > 16000 else 0
	print("worst day %d ms, days over 16 ms: %d" % [worst / 1000, slow])
	quit()

func _report(w: World, year: int, began: int) -> void:
	var people := 0
	var order := 0
	var food := 0
	var wealth := 0
	var counties := 0
	var buildings := 0
	for t: Title in w.titles.values():
		if t.province != 0:
			counties += 1
			people += t.people
			order += t.order
			food += t.food
			wealth += t.development
			buildings += t.buildings.size()
	var gold: Array = []
	var biggest := 0
	var harsh := 0
	for id in Realm.rulers(w):
		gold.append(w.characters[id].gold)
		if Realm.liege_of(w, id) == 0:
			biggest = maxi(biggest, Realm.counties(w, id).size())
		harsh += 1 if Land.policy(w, id) == "harsh" else 0
	gold.sort()
	var ties := {}
	for kind: String in w.store.bonds.values():
		ties[kind] = ties.get(kind, 0) + 1
	print("y%d people %.2fM order %d food %.1f wealth %.2f bld %d | rulers %d biggest %d gold %d/%d/%d harsh %d | wars %d risings %d loans %d excom %d captives %d %s tributes %d pacts %d | %.0fs" % [
		1066 + year, people / 1e6, order / counties, float(food) / counties, float(wealth) / counties, buildings,
		gold.size(), biggest, gold[gold.size() / 10], gold[gold.size() / 2], gold[gold.size() * 9 / 10], harsh,
		w.store.wars.size(), w.store.risings.size(), w.store.loans.size(), w.store.excommunicated.size(),
		w.store.captives.size(), str(ties), w.store.tributes.size(), w.store.pacts.size(), (Time.get_ticks_msec() - began) / 1000.0])
	var spread := {}
	for list: Dictionary in w.store.prices.values():
		for good: String in list:
			var range: Array = spread.get(good, [999, 0])
			spread[good] = [mini(range[0], list[good]), maxi(range[1], list[good])]
	var named := 0
	for id in Realm.rulers(w):
		named += 1 if not Repute.epithet(w, id).is_empty() else 0
	var great := 0
	for t: Title in w.titles.values():
		for kind: String in ["cathedral", "grand_harbour", "citadel"]:
			great += 1 if kind in t.buildings else 0
	print("  prices %s | named %d embargoes %d favours %d musters %d great works %d" % [str(spread), named,
		w.store.embargoes.size(), w.store.favours.size(), w.store.muster.size(), great])
