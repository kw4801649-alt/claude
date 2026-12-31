class_name Pages
extends RefCounted
## The side panel's pages, the menu, the tutorial and the question card.

const NAMES: Array[String] = ["Person", "Realm", "War", "Court", "Others", "Plots", "Life", "Faith", "Ledger", "Decide", "Find"]
const CAPTIONS := {"Person": "Ruler", "Others": "People", "Decide": "Ambition"}
const TITLES := {"Realm": "Your realm", "War": "War", "Court": "Your court", "Others": "People", "Plots": "Plots",
	"Life": "Life and dynasty", "Faith": "Faith and culture", "Ledger": "Great realms", "Decide": "Ambitions", "Find": "Find"}

const LESSONS: Array = [
	["Welcome to Oathbound 1066", "You lead a family, not a country. Drag or flick to move the map, pinch or double-tap to zoom."],
	["Choosing a ruler", "Open a ruler and press Play as. William of Normandy is a good first choice: he has a claim on England."],
	["Time", "Nothing happens while paused. At the bottom right, Next month steps forward and the arrow lets time run. I to V at the top set the speed."],
	["The map", "Tap a county and what you can do there appears below it. Map colours, at the bottom left, changes what the colours mean."],
	["Money and war", "To march, raise your army, then tap a county and choose March here. The route and the days show on the map."],
	["People", "Marry well, fill your council on the Court page, and watch your vassals on the Others page. Unhappy vassals band together."],
	["The end", "When you die you carry on as your heir. If your family holds nothing, the game is over. Hold a finger on a number to see where it comes from."],
]

static func money(tenths: int) -> String:
	return "%.1f" % (tenths / 10.0)

static func tutorial(game: Control, step: int) -> void:
	var box := ConfirmationDialog.new()
	box.title = LESSONS[step][0]
	box.dialog_text = LESSONS[step][1]
	box.dialog_autowrap = true
	box.min_size = Vector2i(560, 220)
	box.ok_button_text = "Next" if step < LESSONS.size() - 1 else "Play"
	box.cancel_button_text = "Skip"
	for b: Button in [box.get_ok_button(), box.get_cancel_button()]:
		b.custom_minimum_size = Vector2(120, 48)
	box.confirmed.connect(func() -> void:
		box.queue_free()
		if step < LESSONS.size() - 1:
			tutorial(game, step + 1))
	box.canceled.connect(box.queue_free)
	game.add_child(box)
	box.popup_centered()

static func menu(game: Control) -> void:
	game.set_speed(0)
	game.page = "Menu"
	if not game.panel.visible:
		game.toggle_panel()
	game._mark_tab()
	game._clear_panel()
	game._head("Menu", 0)
	var box: Node = game.panel_box
	if FileAccess.file_exists(game.autosave_path):
		game._button(box, "Continue saved game", func() -> void: game.load_game())
	game._button(box, "New game", game.new_game)
	if game.world.player != 0:
		game._button(box, "Save now", func() -> void:
			game.save_game()
			game.message("Saved", "Your game is saved. It also saves each new year and when you leave the app."))
	game._button(box, "How to play", func() -> void: tutorial(game, 0))
	game._button(box, "Larger text", func() -> void:
		game.set_text_scale(game.text_scale + 0.1)
		menu(game))
	game._button(box, "Smaller text", func() -> void:
		game.set_text_scale(game.text_scale - 0.1)
		menu(game))
	game._label(box, "%d fps · %d MB · loaded in %.1f s" % [Engine.get_frames_per_second(),
		OS.get_static_memory_usage() / 1048576, game._load_ms / 1000.0], 12, "#8d8062")
	game._button(box, "Credits", func() -> void: game.message("Credits", """People and family links: Wikidata (CC0).
Coasts, rivers, lakes and places: Natural Earth (public domain).
Land colour: Natural Earth II (public domain).
Lettering: Alegreya and Cinzel (SIL Open Font Licence).
Town positions checked against Wikidata.
Elevation: Terrain Tiles on AWS, from Mapzen / Tilezen. Contains SRTM and GMTED2010
data courtesy of the U.S. Geological Survey, and ETOPO1 from NOAA.
Borders, town positions and starting ownership: drawn by us, approximate.
Made with Godot Engine (MIT licence), (c) 2014-present Godot Engine contributors,
(c) 2007-2014 Juan Linietsky, Ariel Manzur. https://godotengine.org/license"""))

static func alerts(w: World) -> Array:
	var out: Array = []
	var me := w.player
	if me == 0:
		return out
	var c: Character = w.characters[me]
	if not War.of(w, me).is_empty():
		out.append(["At war", "War"])
		if War.army_of(w, me).is_empty():
			out.append(["Your army is not raised", "War"])
	if c.spouse == 0 and w.age(c) >= w.config.adult_age:
		out.append(["You are unmarried", "Person"])
	if c.gold < 0:
		out.append(["In debt", "Realm"])
	if w.store.factions.has(me) and Politics.strength_percent(w, w.store.factions[me]) >= 60:
		out.append(["Your vassals are plotting", "Others"])
	if Legacy.next_perk(w, c) != "" and c.xp >= Legacy.perk_cost(w, c):
		out.append(["A new perk is ready", "Life"])
	if not Realm.vassals(w, me).is_empty() and w.store.council.get(me, {}).size() < 3:
		out.append(["Empty council seats", "Court"])
	return out.slice(0, 5)

## A heading inside a page.
static func _head(game: Control, text: String) -> void:
	game._label(game.panel_box, text, 22, "#f2e4bd")

static func _sub(game: Control, text: String) -> void:
	var l: Label = game._label(game.panel_box, text, 17, "#d9b96c")
	l.add_theme_font_override("font", Style.font(true))

static func _text(game: Control, text: String, colour: String = "#eadfc4") -> Label:
	return game._label(game.panel_box, text, 15, colour)

static func _act(game: Control, text: String, command: Command) -> Button:
	var b: Button = game._button(game.panel_box, text, func() -> void: game.do(command))
	var reason: String = command.validate(game.world)
	if reason != "":
		b.text = "%s  (%s)" % [text, reason]
		b.disabled = true
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	return b

static func _person(game: Control, id: int, extra: String = "") -> void:
	var w: World = game.world
	var row := HBoxContainer.new()
	game.panel_box.add_child(row)
	game._picture(row, id, Vector2(48, 58))
	var b: Button = game._button(row, "%s, %d%s" % [w.full_name(id), w.age(w.characters[id]), extra], game.show_character.bind(id))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.clip_text = true

## The person the Others, Plots and War pages are about: whoever was last opened.
static func _subject(game: Control) -> int:
	return game.selected if game.selected != game.world.player else 0

static func build(game: Control, page: String) -> void:
	var w: World = game.world
	if page == "Menu":
		menu(game)
		return
	if page == "Find":
		_find(game)
		return
	if page == "Ledger":
		_ledger(game)
		return
	if w.player == 0:
		_text(game, "Choose a ruler on the Ruler page and press Play as.")
		return
	match page:
		"Decide": _decide(game)
		"Realm": _realm(game)
		"War": _war(game)
		"Court": _court(game)
		"Others": _others(game)
		"Plots": _plots(game)
		"Life": _life(game)
		"Faith": _faith(game)

static func _realm(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var c: Character = w.characters[me]
	var report := Economy.report(w, me)
	var levies := Economy.levies(w, me)
	_text(game, "Treasury %s    Each month %+.1f\nLevies %d    Prestige %s    Piety %s" % [money(c.gold), report.net / 10.0,
		levies.total, money(c.prestige), money(c.piety)])
	game.explain(_text(game, "Land held %d of %d  (hold for income)" % [report.held, report.limit],
		"#d08070" if report.held > report.limit else "#eadfc4"), "Monthly income",
		"\n".join((report.income + report.expense).map(func(l: Array) -> String: return "%s: %+.1f" % [l[0], l[1] / 10.0])))
	game.explain(_text(game, "Levies  (hold to see why)"), "Levies",
		"\n".join(levies.lines.map(func(l: Array) -> String: return "%s: %+d" % [l[0], l[1]])))
	for job: Dictionary in w.store.building:
		if w.titles[job.title].holder == me:
			_text(game, "Building %s in %s, ready %s" % [w.config.economy.buildings[job.what].name.to_lower(),
				w.titles[job.title].name, Calendar.text(job.done)], "#a99a78")
	var county: Title = null
	for t in Realm.domain(w, me):
		if t.province == game.tapped_province:
			county = t
	if county == null:
		county = Realm.capital(w, me)
	if county != null and county.holder == me:
		_sub(game, "Build in %s (tap another of your counties to change)" % county.name)
		if not county.buildings.is_empty():
			_text(game, "Has: " + ", ".join(county.buildings.map(func(b: String) -> String: return w.config.economy.buildings[b].name)))
		for kind: String in w.config.economy.buildings:
			var spec: Dictionary = w.config.economy.buildings[kind]
			if not county.buildings.has(kind):
				_act(game, "%s, %s gold" % [spec.name, money(spec.cost)], Act.Build.new(me, county.id, kind))
	_sub(game, "Your counties")
	_text(game, ", ".join(Realm.domain(w, me).map(func(t: Title) -> String: return t.name.trim_prefix("County of "))))

static func _war(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	for war: Dictionary in War.of(w, me):
		var score: int = war.score if War.side(war, me) == "att" else -war.score
		_sub(game, "War for %s" % w.titles[war.title].name)
		_text(game, "%s against %s\nWar score %+d of 100" % [w.full_name(war.attacker), w.full_name(war.defender), score])
		_act(game, "Offer a peace with no gains", Act.OfferPeace.new(me, war.id))
	var army := War.army_of(w, me)
	if not War.of(w, me).is_empty():
		if army.is_empty():
			_act(game, "Raise your army", Act.RaiseArmy.new(me))
		else:
			_text(game, "Your army: %d men at %s%s" % [army.men, w.provinces[army.at - 1].name,
				", marching to %s" % w.provinces[army.path.back() - 1].name if not army.path.is_empty() else ""])
			var b: Button = game._button(game.panel_box, "Move army on the map", func() -> void:
				game.toggle_panel()
				game.begin_march())
			b.mouse_filter = Control.MOUSE_FILTER_PASS
			_act(game, "Send the army home", Act.Disband.new(me))
	var who := _subject(game)
	_sub(game, "Declare war")
	if who == 0 or Realm.primary(w, who) == null:
		var claims: Array = w.characters[me].claims
		_text(game, "Tap a county on the map, then come back here." if claims.is_empty() else "Your claims:")
		for claim: int in claims:
			_act(game, "Fight for %s" % w.titles[claim].name, Act.DeclareWar.new(me, claim, "claim"))
	else:
		_text(game, "Against %s" % w.full_name(who))
		var offered := 0
		for claim: int in w.characters[me].claims:
			if War.defender_for(w, me, w.titles[claim]) == who or w.titles[claim].holder == who:
				_act(game, "Claim: %s" % w.titles[claim].name, Act.DeclareWar.new(me, claim, "claim"))
				offered += 1
		for t in Realm.domain(w, who):
			if offered >= 6:
				break
			for cb: String in ["conquest", "holy"]:
				if War.objection(w, me, t, cb) == "":
					_act(game, "%s: %s" % ["Holy war" if cb == "holy" else "Conquest", t.name], Act.DeclareWar.new(me, t.id, cb))
					offered += 1
		if Realm.liege_of(w, me) == who:
			_act(game, "War of independence", Act.DeclareWar.new(me, Realm.primary(w, who).id, "independence"))
		elif offered == 0:
			_text(game, "You have no reason for war they would accept. Forge a claim on the Plots page.", "#c09070")
	_sub(game, "Men-at-arms")
	var arms: Dictionary = w.store.arms.get(me, {})
	for kind: String in w.config.economy.units:
		var unit: Dictionary = w.config.economy.units[kind]
		_act(game, "Hire %s (%d) for %s gold, %s a month" % [unit.name.to_lower(), arms.get(kind, 0), money(unit.cost), money(unit.upkeep)],
			Act.Hire.new(me, kind))

static func _court(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var people := Court.candidates(w, me)
	for table: Array in [[w.config.court.seats, false], [w.config.court.positions, true]]:
		_sub(game, "Court posts" if table[1] else "Council")
		for key: String in table[0]:
			var post: bool = table[1]
			var skill: String = table[0][key].skill if post else table[0][key]
			var label: String = table[0][key].name if post else w.config.court.seat_names[key]
			var holder := Court.position(w, me, key) if post else Court.seat(w, me, key)
			_text(game, "%s (%s)" % [label, skill])
			var choice := OptionButton.new()
			choice.custom_minimum_size = Vector2(48, 48)
			choice.clip_text = true
			choice.add_item("Nobody", 0)
			var sorted := people.duplicate()
			sorted.sort_custom(func(a: int, b: int) -> bool: return w.characters[a].skills[skill] > w.characters[b].skills[skill])
			for id: int in sorted.slice(0, 15):
				choice.add_item("%s  %d" % [w.full_name(id), w.characters[id].skills[skill]], id)
			if holder != 0 and choice.get_item_index(holder) < 0:
				choice.add_item(w.full_name(holder), holder)
			choice.select(choice.get_item_index(holder))
			choice.item_selected.connect(func(i: int) -> void:
				game.do(Deeds.Appoint.new(me, key, choice.get_item_id(i), post)))
			game.panel_box.add_child(choice)
	_sub(game, "Knights")
	for id: int in Court.knights(w, me):
		_person(game, id, "  war %d" % w.characters[id].skills.war)
	_sub(game, "Courtiers")
	for id: int in Court.courtiers(w, me):
		_person(game, id)

static func _others(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var who := _subject(game)
	if who != 0 and w.characters[who].is_alive():
		_sub(game, "With %s" % w.full_name(who))
		_text(game, "They think of you: %+d" % Opinion.total(w, who, me))
		_act(game, "Send a gift of %s" % money(Deeds.Gift.PRICE), Deeds.Gift.new(me, who))
		_act(game, "Propose an alliance", Deeds.Alliance.new(me, who))
		if Intrigue.has_hook(w, me, who):
			_act(game, "Use your hold to take their silver", Deeds.CallInHook.new(me, who))
		if Realm.vassals(w, me).has(who):
			_act(game, "Demand a child as hostage", Deeds.TakeHostage.new(me, who))
			for level: String in ["light", "normal", "heavy"]:
				_act(game, "%s dues" % level.capitalize(), Deeds.SetObligation.new(me, who, level)).disabled = \
					w.store.obligations.get(who, "normal") == level
	else:
		_text(game, "Open someone on the map or in a list to deal with them.")
	if w.store.factions.has(me):
		var f: Dictionary = w.store.factions[me]
		_sub(game, "A faction against you")
		_text(game, "Their strength is %d%% of yours." % Politics.strength_percent(w, f), "#d08070")
		for id: int in f.members:
			_person(game, id, "  %+d" % Opinion.total(w, id, me))
	_sub(game, "Allies")
	for key: String in w.store.allies:
		var pair: PackedStringArray = key.split(":")
		if int(pair[0]) == me or int(pair[1]) == me:
			_person(game, int(pair[1]) if int(pair[0]) == me else int(pair[0]))
	_sub(game, "Your vassals")
	for id: int in Realm.vassals(w, me):
		_person(game, id, "  %+d" % Opinion.total(w, id, me))
	if Realm.liege_of(w, me) != 0:
		_sub(game, "Your liege")
		_person(game, Realm.liege_of(w, me))

static func _plots(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var s := Intrigue.scheme_of(w, me)
	if not s.is_empty():
		var odds := Intrigue.odds(w, s)
		_sub(game, "Your plot")
		_text(game, "%s: %s\nProgress %d of %d, about %d months.\nRisk of discovery %d%% a month. Helpers: %d." % [
			w.config.intrigue.schemes[s.kind].name, w.full_name(s.target), s.progress, odds.need,
			maxi(1, (odds.need - s.progress) / maxi(1, odds.speed)), odds.risk, s.agents.size()])
		_act(game, "Give it up", Deeds.StopScheme.new(me))
	var who := _subject(game)
	if who != 0 and w.characters[who].is_alive() and s.is_empty():
		_sub(game, "Against or towards %s" % w.full_name(who))
		for kind: String in w.config.intrigue.schemes:
			var spec: Dictionary = w.config.intrigue.schemes[kind]
			if kind == "fabricate":
				for t in Realm.domain(w, who).slice(0, 4):
					_act(game, "Forge a claim on %s" % t.name, Deeds.StartScheme.new(me, kind, who, t.id))
			else:
				_act(game, spec.name, Deeds.StartScheme.new(me, kind, who))
				_text(game, spec.does, "#a99a78")
	elif who == 0 and s.is_empty():
		_text(game, "Open a person first, then come back to plot.")
	_sub(game, "Secrets you know")
	for secret: Dictionary in Intrigue.known_by(w, me):
		if secret.owner == me:
			continue
		_text(game, "%s: %s" % [w.full_name(secret.owner), w.config.intrigue.secrets[secret.kind].name])
		_act(game, "Blackmail", Deeds.Blackmail.new(me, secret.id))
		_act(game, "Tell the world", Deeds.Expose.new(me, secret.id))

static func _life(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var c: Character = w.characters[me]
	_text(game, "Stress %d of 300    Experience %d" % [c.stress, c.xp])
	_sub(game, "Lifestyle")
	for skill in Character.SKILLS:
		_act(game, skill.capitalize(), Deeds.SetFocus.new(me, skill)).disabled = c.focus == skill
	var next := Legacy.next_perk(w, c)
	if next != "":
		var perk: Array = w.config.legacy.perks[next]
		_act(game, "Learn %s (%d experience)" % [perk[0], Legacy.perk_cost(w, c)], Deeds.TakePerk.new(me))
		_text(game, perk[1], "#a99a78")
	for id: String in c.perks:
		_text(game, "%s: %s" % [w.config.legacy.perks[id][0], w.config.legacy.perks[id][1]])
	_sub(game, "Pastimes")
	for kind: String in w.config.legacy.activities:
		var spec: Dictionary = w.config.legacy.activities[kind]
		_act(game, "%s, %s gold" % [spec.name, money(spec.cost)], Deeds.Activity.new(me, kind))
	_sub(game, "Treasures")
	for a: Dictionary in Legacy.artifacts_of(w, me):
		_text(game, "%s  (prestige %s a month)" % [a.name, money(a.prestige)])
	_act(game, "Have a treasure made, %s gold" % money(Deeds.Commission.PRICE), Deeds.Commission.new(me))
	if c.dynasty != 0:
		var record := Legacy.house(w, c.dynasty)
		_sub(game, "Dynasty: renown %d" % record.renown)
		for key: String in w.config.legacy.legacies:
			var spec: Dictionary = w.config.legacy.legacies[key]
			if record.legacies.has(key):
				_text(game, "%s: %s" % [spec.name, spec.does])
			else:
				_act(game, "%s (%d renown)" % [spec.name, spec.cost], Deeds.BuyLegacy.new(me, key)).tooltip_text = spec.does
				_text(game, spec.does, "#a99a78")

static func _faith(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var c: Character = w.characters[me]
	var faith := Beliefs.faith(w, c.faith)
	_text(game, "You follow the %s faith. Piety %s." % [c.faith, money(c.piety)])
	if faith.head != "":
		_text(game, "Led by %s." % faith.head, "#a99a78")
	for t: String in faith.tenets:
		_text(game, "%s: %s" % [w.config.beliefs.tenets[t].name, w.config.beliefs.tenets[t].does])
	_sub(game, "Turn to another faith (50 piety)")
	for name: String in w.config.beliefs.faiths.keys() + w.store.faiths.keys():
		if name != c.faith:
			_act(game, name, Deeds.Convert.new(me, name))
	_sub(game, "Lead a reform (150 piety)")
	var picks: Array = []
	var name_box := LineEdit.new()
	name_box.placeholder_text = "Name of the new faith"
	name_box.custom_minimum_size = Vector2(48, 48)
	game.panel_box.add_child(name_box)
	for t: String in w.config.beliefs.tenets:
		var check := CheckBox.new()
		check.text = w.config.beliefs.tenets[t].name
		check.custom_minimum_size = Vector2(48, 48)
		check.mouse_filter = Control.MOUSE_FILTER_PASS
		check.toggled.connect(func(on: bool) -> void:
			if on:
				picks.append(t)
			else:
				picks.erase(t))
		game.panel_box.add_child(check)
	game._button(game.panel_box, "Proclaim it", func() -> void:
		game.do(Deeds.FoundFaith.new(me, name_box.text.strip_edges(), picks)))
	var record := Beliefs.culture(w, c.culture)
	_sub(game, "Your people: %s" % c.culture)
	_text(game, "Knowledge %d" % record.points)
	for id: String in w.config.beliefs.innovations:
		var spec: Dictionary = w.config.beliefs.innovations[id]
		_text(game, "%s  %s" % ["✔" if record.innovations.has(id) else "·", spec.name], "#eadfc4" if record.innovations.has(id) else "#8d8062")
	_act(game, "Blend with your subjects' ways (100 prestige)", Deeds.Hybridise.new(me))

static func _find(game: Control) -> void:
	var w: World = game.world
	var box := LineEdit.new()
	box.placeholder_text = "Type a person or a place"
	box.custom_minimum_size = Vector2(48, 48)
	game.panel_box.add_child(box)
	var results := VBoxContainer.new()
	game.panel_box.add_child(results)
	box.text_changed.connect(func(text: String) -> void:
		for child in results.get_children():
			results.remove_child(child)
			child.queue_free()
		for hit: Array in search(w, text):
			var b: Button = game._button(results, hit[0], func() -> void:
				if hit[2] != 0:
					game.map.focus(hit[2], 0.9)
					game.map.set_selected(hit[2])
				game.show_character(hit[1]))
			b.clip_text = true)

## The largest independent realms, so you know who to fear.
static func _ledger(game: Control) -> void:
	var w: World = game.world
	var realms: Array = []
	for id: int in Realm.rulers(w):
		if Realm.liege_of(w, id) == 0 and not Realm.counties(w, id).is_empty():
			realms.append([Realm.counties(w, id).size(), id])
	realms.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	var rank := 0
	for entry: Array in realms:
		rank += 1
		if rank > 20 and entry[1] != w.player:
			continue
		var id: int = entry[1]
		var title := Realm.primary(w, id)
		var row := HBoxContainer.new()
		game.panel_box.add_child(row)
		var arms := TextureRect.new()
		arms.texture = Arms.of(title.id, title.colour)
		arms.custom_minimum_size = Vector2(36, 44)
		arms.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		arms.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(arms)
		var b: Button = game._button(row, "%d. %s\n%d counties · %d men · %s" % [rank, title.name, entry[0],
			Economy.levies(w, id).total, w.full_name(id)], func() -> void:
				var seat := Realm.capital(w, id)
				if seat != null:
					game.map.focus(seat.province, 0.45)
				game.show_character(id))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.clip_text = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if id == w.player:
			b.add_theme_color_override("font_color", Style.LEAF)

static func _decide(game: Control) -> void:
	var w: World = game.world
	_text(game, "Great deeds your house can claim, each once.", "#a9a08a")
	for d: Dictionary in w.config.decisions:
		var gains: Array[String] = []
		for key: String in ["gold", "prestige", "piety", "renown"]:
			if d.has(key):
				gains.append("%d %s" % [d[key] / 10 if key != "renown" else d[key], key])
		_sub(game, d.name)
		_text(game, d.text)
		_text(game, "Brings " + ", ".join(gains), "#8fbf8a")
		_act(game, "Claim it" if not d.has("cost") else "Do it for %s gold" % money(d.cost), Deeds.Decide.new(w.player, d.id))

## A vellum card in the middle of the screen.
static func parchment(game: Control, title: String, text: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.theme_type_variation = "Parchment"
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.custom_minimum_size = Vector2(560, 0)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	game.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	var head: Label = game._label(box, title, 26, "#6e1f16")
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var body: Label = game._label(box, text, 19, "#2b2012")
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return card

## [label, person, province] for names that contain the text.
static func search(w: World, text: String) -> Array:
	var out: Array = []
	var needle := text.strip_edges().to_lower()
	if needle.length() < 2:
		return out
	for t: Title in w.titles.values():
		if t.name.to_lower().contains(needle) and out.size() < 6:
			out.append([t.name, t.holder, t.province])
	for id: int in w.living:
		if w.full_name(id).to_lower().contains(needle) and out.size() < 14:
			var seat := Realm.capital(w, id)
			out.append(["%s, %d" % [w.full_name(id), w.age(w.characters[id])], id, seat.province if seat != null else 0])
	return out

## A card in the middle of the map with two choices.
static func question(game: Control, q: Dictionary) -> PanelContainer:
	var w: World = game.world
	var title: String
	var text: String
	var choices: Array
	if q.kind == "ultimatum":
		title = "An ultimatum"
		text = "%d of your vassals, with %d%% of your strength, demand %s. Refuse and they will take up arms." % [
			q.members.size(), q.power, "that you yield your crown to %s" % w.full_name(q.claimant) if q.claimant != 0 else "lighter dues"]
		choices = ["Give way", "Refuse them"]
	else:
		var e: Dictionary = w.config.events[q.event]
		title = e.title
		text = e.text
		choices = e.options.map(func(o: Dictionary) -> String: return o.label)
	var card := parchment(game, title, text)
	var box: Node = card.get_child(0)
	for i in 2:
		var hint := ""
		if q.kind == "event":
			hint = "  (" + ", ".join(w.config.events[q.event].options[i].effects.map(describe)) + ")"
		var b: Button = game._button(box, choices[i] + hint, game.answer.bind(q.id, i))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return card

static func describe(effect: Array) -> String:
	var names := {"gold": "gold", "prestige": "prestige", "piety": "piety", "stress": "stress", "health": "health",
		"renown": "renown", "opinion_vassals": "vassals", "opinion_spouse": "spouse", "opinion_court": "court"}
	match effect[0]:
		"skill": return "may improve %s" % effect[1]
		"secret": return "a secret"
		"artifact": return "a treasure"
		"courtier": return "a new courtier"
	var value: float = effect[1] / 10.0 if effect[0] in ["gold", "prestige", "piety"] else float(effect[1])
	if value == 0:
		return "no %s change" % names[effect[0]]
	return "%s %s%s" % [names[effect[0]], "+" if value > 0 else "", String.num(value, 1).trim_suffix(".0")]
