class_name RulePages
extends RefCounted
## The headings that show how land, armies, powers and people stand.

static func _why(game: Control, label: Label, title: String, lines: Array, tenths: bool = false) -> void:
	game.explain(label, title, "\n".join(lines.map(func(l: Array) -> String:
		return "%s: %+.1f" % [l[0], l[1] / 10.0] if tenths else "%s: %+d" % [l[0], l[1]])))

static func _meter(game: Control, value: int, most: int, colour: String) -> void:
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 12
	bar.max_value = most
	bar.value = clampi(value, 0, most)
	bar.show_percentage = false
	bar.modulate = Color(colour)
	game.panel_box.add_child(bar)

## The county tapped on the map, or else the seat.
static func county_shown(game: Control) -> Title:
	var w: World = game.world
	for t: Title in Realm.domain(w, w.player):
		if t.province == game.tapped_province:
			return t
	return Realm.capital(w, w.player)

static func county(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var t := county_shown(game)
	if t == null or t.holder != me:
		Pages._text(game, "You hold no county of your own.", "#a9a08a")
		return
	Pages._sub(game, t.name)
	Pages._text(game, "People %d of %d fed in comfort\nBread for %d months\nMen to raise %d" % [t.people, Land.room(w, t), t.food, Land.levy_men(w, t)])
	var order := Pages._text(game, "Order %d, heading for %d  (hold to see why)" % [t.order, Land.order_goal(w, t)],
		"#d08070" if t.order < 45 else "#eadfc4")
	_why(game, order, "Order in %s" % t.name, Land.order_lines(w, t))
	_meter(game, t.order, 100, "#d06050" if t.order < 45 else "#90c080")
	Pages._text(game, "Wealth %d    Tax %+.1f    Trade %+.1f a month" % [t.development, Economy.county_tax(w, t) / 10.0, Land.trade(w, t) / 10.0])
	if t.damage > 0:
		Pages._text(game, "War damage %d%%" % t.damage, "#d08070")
	if t.plague > 0:
		Pages._text(game, "Pestilence is abroad here.", "#d08070")
	if w.store.risings.has(t.id):
		Pages._text(game, "In revolt: %d rebels. March an army here, or wait." % w.store.risings[t.id].men, "#e07060")
	var relief := Act.Relieve.new(me, t.id)
	Pages._act(game, "Send bread, %s gold" % Pages.money(relief.price(w)), relief)
	if t.damage >= 5:
		var mend := Act.Repair.new(me, t.id)
		Pages._act(game, "Mend the damage, %s gold" % Pages.money(mend.price(w)), mend)
	var fair := Act.Fair.new(me, t.id)
	Pages._act(game, "Hold a fair, %s gold" % Pages.money(fair.price(w)), fair)
	if w.store.settling.has(t.province):
		Pages._text(game, "%s settlers take root by %s." % [w.store.settling[t.province].culture, Calendar.text(w.store.settling[t.province].done)], "#a99a78")
	elif Beliefs.county_culture(w, t.province) != w.characters[me].culture:
		var settle := Act.Settle.new(me, t.id)
		Pages._act(game, "Settle your own people, %s gold" % Pages.money(settle.price(w)), settle)
	var queued: Array = w.store.building.filter(func(j: Dictionary) -> bool: return j.title == t.id)
	Pages._sub(game, "Buildings: %d of %d places used" % [t.buildings.size() + queued.size(), Land.slots(t)])
	for job: Dictionary in queued:
		Pages._text(game, "Building %s, ready %s" % [w.config.economy.buildings[job.what].name.to_lower(), Calendar.text(job.done)], "#a99a78")
	var province: Dictionary = w.provinces[t.province - 1]
	for kind: String in w.config.economy.buildings:
		var spec: Dictionary = w.config.economy.buildings[kind]
		if (spec.has("terrain") and not spec.terrain.has(province.terrain)) or (spec.get("coast", false) and not province.coastal):
			continue
		var level := Land.level(t, kind)
		var great: bool = spec.get("great", false)
		if great and level == 0 and t.development < 8:
			continue
		if level >= (1 if great else int(w.config.economy.building_levels)):
			Pages._text(game, "%s, %s" % [spec.name, "a great work that stands" if great else "at its greatest"], "#8fbf8a")
			continue
		var work := Act.Build.new(me, t.id, kind)
		var label: String = "Great work: %s" % spec.name if great else "%s %s" % [spec.name, ["I", "II", "III"][level]]
		Pages._act(game, "%s, %s gold" % [label, Pages.money(work._cost(w))], work)
		var gives := _gives(spec)
		if great:
			gives += ". %d years to raise, and a name for generosity." % roundi(spec.days / 365.0)
		Pages._text(game, gives, "#a99a78")
	if t.development < 8:
		Pages._text(game, "A county of wealth 8 or more can raise a great work.", "#a99a78")

static func _gives(spec: Dictionary) -> String:
	var words := {"food": "+%d%% food", "tax": "+%d tax", "trade": "+%d trade", "levies": "+%d men", "defence": "+%d%% walls",
		"piety": "+%d piety", "order": "+%d order", "store": "+%d months stored", "charge": "+%d%% fighting here", "cheaper": "%d%% cheaper works"}
	var out: Array[String] = []
	for key: String in words:
		if spec.has(key):
			out.append(words[key] % (spec[key] / 10.0 if false else spec[key]))
	return ", ".join(out)

static func money_page(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var report := Economy.report(w, me)
	var label := Pages._text(game, "Each month %+.1f gold  (hold to see why)" % (report.net / 10.0))
	_why(game, label, "Monthly income", report.income + report.expense, true)
	Pages._sub(game, "Taxes")
	for key: String in w.config.economy.tax_policy:
		var policy: Dictionary = w.config.economy.tax_policy[key]
		var b := Pages._act(game, "%s: %d%% of the usual tax, order %+d" % [policy.name, policy.tax, policy.order], Act.SetTax.new(me, key))
		if Land.policy(w, me) == key:
			b.text = "%s taxes are in force" % policy.name
	Pages._sub(game, "Lenders")
	if w.store.loans.has(me):
		Pages._text(game, "You repay %s a month for %d more months." % [Pages.money(w.store.loans[me].monthly), w.store.loans[me].left])
	for sum: int in [1000, 3000]:
		Pages._act(game, "Borrow %s gold, repay over two years" % Pages.money(sum), Act.Borrow.new(me, sum))

static func hosts(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var armies := War.armies_of(w, me)
	if armies.is_empty():
		Pages._text(game, "No host is in the field. Raise one under Wars and marching once you are at war.", "#a9a08a")
	var number := 1
	for army: Dictionary in armies:
		var id: int = army.id
		var leader := War.commander(w, army)
		Pages._sub(game, "Host %d at %s" % [number, w.provinces[army.at - 1].name])
		number += 1
		Pages._text(game, "%d men%s, led by %s (war %d)" % [army.men, " and %d still coming" % army.coming if army.get("coming", 0) > 0 else "",
			w.characters[leader].name, w.characters[leader].skills.war])
		Pages._text(game, "Spirit %d" % army.morale, "#cdbf98")
		_meter(game, army.morale, 100, "#d9b96c")
		Pages._text(game, "Bread for %d days%s" % [army.supply, ", starving" if army.supply == 0 else ""], "#d08070" if army.supply < 8 else "#cdbf98")
		_meter(game, army.supply, 45, "#90c080")
		if army.battle != 0:
			Pages._text(game, "In battle, day %d" % w.store.battles[army.battle].days, "#e07060")
			Pages._act(game, "Flee the field", Campaign.Retreat.new(me, id))
		var pick: Button = game._button(game.panel_box, "March this host on the map", func() -> void:
			game.picked_army = id
			game.toggle_panel()
			game.begin_march())
		pick.mouse_filter = Control.MOUSE_FILTER_PASS
		Pages._act(game, "Storm the walls", Campaign.Storm.new(me, id))
		Pages._act(game, "Plunder the county", Campaign.Raid.new(me, id))
		Pages._act(game, "Divide the host", Campaign.Split.new(me, id))
		Pages._act(game, "Join the hosts here", Campaign.Merge.new(me, id))
		var best := War.best_commander(w, me, [leader])
		if best != me or leader != me:
			Pages._act(game, "Give command to %s (war %d)" % [w.characters[best].name, w.characters[best].skills.war],
				Campaign.Lead.new(me, id, best))
	forecasts(game)
	Pages._sub(game, "Sellswords")
	if w.store.companies.has(me):
		var company: Dictionary = w.store.companies[me]
		Pages._text(game, "%s: %d men for %s a month" % [company.name.capitalize(), company.men, Pages.money(company.wage)])
		Pages._act(game, "Dismiss them", Campaign.DismissCompany.new(me))
	else:
		Pages._act(game, "Hire a company, 150 gold and 6 a month", Campaign.HireCompany.new(me))

## How each of your hosts would fare attacking each enemy host, where that host stands.
static func forecasts(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var shown := 0
	for mine: Dictionary in War.armies_of(w, me):
		for foe: Dictionary in w.store.armies.values():
			if shown >= 6 or War.between(w, me, foe.owner).is_empty():
				continue
			if shown == 0:
				Pages._sub(game, "Before you give battle")
			shown += 1
			var share := Field.odds(w, mine, foe)
			var verdict := "you should win" if share >= 58 else "you should lose" if share <= 42 else "it could go either way"
			var standing := mine.merged({"at": foe.at}, true)
			var label := Pages._text(game, "%d of yours against %d at %s: %s, %d to %d  (hold to see why)" % [mine.men, foe.men,
				w.provinces[foe.at - 1].name, verdict, share, 100 - share],
				"#90c080" if share >= 58 else "#d08070" if share <= 42 else "#eadfc4")
			game.explain(label, "Battle at %s" % w.provinces[foe.at - 1].name, "Yours\n%s\n\nTheirs\n%s" % [
				Field.explain(w, standing, false), Field.explain(w, foe, true)])
	for mine: Dictionary in War.armies_of(w, me):
		if mine.get("cut", 0) > 0:
			Pages._text(game, "The host at %s is cut off: %d days, strength down %d%%." % [w.provinces[mine.at - 1].name, mine.cut, Field.hunger_penalty(mine)], "#d08070")

static func terms(game: Control, war: Dictionary) -> void:
	var me: int = game.world.player
	if me != war.attacker and me != war.defender:
		return
	for key: String in Campaign.Terms.NEEDS:
		Pages._act(game, Campaign.Terms.NAMES[key], Campaign.Terms.new(me, war.id, key))
	Pages._act(game, "Have the war blessed, 10 piety", Rule.Bless.new(me, war.id))

static func captives(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var any := false
	for person: int in w.store.captives:
		var held: Dictionary = w.store.captives[person]
		if held.by == me:
			any = true
			Pages._person(game, person, "  · your prisoner")
			Pages._act(game, "Set them free", Rule.Release.new(me, person))
		elif person == me or w.characters[me].children.has(person) or w.characters[me].spouse == person \
				or Court.courtiers(w, me).has(person) or Realm.liege_of(w, person) == me:
			any = true
			var buy := Campaign.Ransom.new(me, person)
			Pages._person(game, person, "  · held by %s" % w.characters[held.by].name)
			Pages._act(game, "Pay %s ransom" % Pages.money(buy.price(w)), buy)
	if not any:
		Pages._text(game, "Nobody of yours is held, and you hold nobody.", "#a9a08a")

static func powers(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var right := Pages._text(game, "Your right to rule %d of 100  (hold to see why)" % Standing.legitimacy(w, me))
	_why(game, right, "Right to rule", Standing.lines(w, me))
	_meter(game, Standing.legitimacy(w, me), 100, "#d9b96c")
	var effects := {"nobles": "Below 30 vassals resent you; above 70 they send more men.",
		"church": "Below 30 piety halves and you risk being cast out.",
		"towns": "Below 30 trade halves; above 70 they pay more."}
	for estate: String in Estates.NAMES:
		var favour := Estates.favour(w, me, estate)
		var label := Pages._text(game, "%s: %d  (hold to see why)" % [Estates.NAMES[estate], favour], "#d08070" if favour < 30 else "#eadfc4")
		_why(game, label, Estates.NAMES[estate], Estates.lines(w, me, estate))
		_meter(game, favour, 100, "#d06050" if favour < 30 else "#90c080")
		Pages._text(game, effects[estate], "#a99a78")
	Pages._sub(game, "Privileges")
	for key: String in Estates.PRIVILEGES:
		var spec: Dictionary = Estates.PRIVILEGES[key]
		if Estates.holds(w, me, key):
			Pages._act(game, "Take back: %s" % spec.name, Rule.Revoke.new(me, key))
		else:
			Pages._act(game, "Grant: %s" % spec.name, Rule.Grant.new(me, key))
		Pages._text(game, spec.does, "#a99a78")

## Further dealings with whoever was last opened.
static func dealings(game: Control, who: int) -> void:
	var w: World = game.world
	var me := w.player
	if w.store.wants.has(who):
		Pages._text(game, "They seek %s." % Mind.describe_want(w, w.store.wants[who]), "#cdbf98")
	Pages._act(game, "Swear peace for five years", Rule.Pact.new(me, who))
	var ask := Rule.DemandTribute.new(me, who)
	var tribute := Pages._act(game, "Demand tribute", ask)
	if not tribute.disabled:
		tribute.text = "Demand tribute (%s)" % ("they would pay" if ask.willing(w) else "they would refuse")
	Pages._act(game, "Denounce to the church, 30 piety", Rule.Denounce.new(me, who))
	if Realm.liege_of(w, who) == me or Court.courtiers(w, me).has(who):
		Pages._act(game, "Seize and imprison", Rule.Arrest.new(me, who))
	if Court.courtiers(w, me).has(who):
		Pages._act(game, "Banish from court", Rule.Exile.new(me, who))

static func circle(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var ties := Mind.bonds_of(w, me)
	if ties.is_empty():
		Pages._text(game, "No fast friends and no rivals yet. Both come from how you treat those around you.", "#a9a08a")
	for pair: Array in ties:
		Pages._person(game, pair[0], "  · %s" % pair[1])
	Pages._sub(game, "What your people seek")
	var near: Array = Realm.vassals(w, me).duplicate()
	if Realm.liege_of(w, me) != 0:
		near.append(Realm.liege_of(w, me))
	for id: int in near.slice(0, 10):
		if w.store.wants.has(id):
			Pages._person(game, id)
			Pages._text(game, "Seeks %s." % Mind.describe_want(w, w.store.wants[id]), "#a99a78")

static func heirs(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var c: Character = w.characters[me]
	var title := Realm.primary(w, me)
	var line := Succession.order(w, me, title.law) if title != null else [] as Array[int]
	Pages._text(game, "Next in line: %s" % (w.full_name(line[0]) if not line.is_empty() else "nobody of your blood"))
	var teacher := War.best_commander(w, me)
	var scholar := 0
	for other: int in Court.candidates(w, me):
		if scholar == 0 or w.characters[other].skills.stewardship + w.characters[other].skills.learning \
				> w.characters[scholar].skills.stewardship + w.characters[scholar].skills.learning:
			scholar = other
	for child: int in c.children:
		var person: Character = w.characters[child]
		if not person.is_alive():
			continue
		Pages._person(game, child, "  · cut off" if w.store.disinherited.has(child) else "")
		if w.age(person) < w.config.adult_age:
			if w.store.guardians.has(child):
				Pages._text(game, "Raised by %s." % w.full_name(w.store.guardians[child]), "#a99a78")
			for tutor: int in [teacher, scholar]:
				if tutor != 0 and tutor != child:
					Pages._act(game, "Give to %s to raise" % w.characters[tutor].name, Rule.Guardian.new(me, child, tutor))
		Pages._act(game, "Disinherit, 30 prestige", Rule.Disinherit.new(me, child))

static func church(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var favour := Estates.favour(w, me, "church")
	Pages._text(game, "The clergy's favour: %d" % favour, "#d08070" if favour < 30 else "#eadfc4")
	if Estates.excommunicated(w, me):
		Pages._text(game, "You are cast out of the faith. Your own believers shun you.", "#e07060")
	else:
		Pages._text(game, "You are in good standing.", "#a9a08a")
	Pages._act(game, "Seek pardon, 20 piety or 200 gold", Rule.SeekPardon.new(me))
