class_name Pages
extends RefCounted
## The side panel's pages, the menu, the tutorial and the question card.

## The rail: a few broad matters, each opening onto its own headings.
const NAMES: Array[String] = ["Army", "Realm", "Politics", "Family", "Faith", "Learning", "Find"]
const CAPTIONS := {}
const TITLES := {"Army": "Army and war", "Realm": "Your realm", "Politics": "Politics", "Family": "Family",
	"Faith": "Faith and culture", "Learning": "Learning", "Find": "Find"}
const HUBS := {
	"Army": [["war", "Wars and marching"], ["hosts", "Your hosts"], ["declare", "Declare war"], ["arms", "Men-at-arms"], ["captives", "Prisoners"]],
	"Realm": [["county", "This county"], ["money", "Taxes and loans"], ["market", "Goods and prices"], ["holdings", "All your lands"], ["ledger", "The great realms"]],
	"Politics": [["council", "Council and court"], ["powers", "The three powers"], ["assembly", "The assembly"], ["name", "Your reputation"], ["diplomacy", "Diplomacy"], ["vassals", "Vassals and factions"], ["plots", "Plots and secrets"]],
	"Family": [["marriage", "Marriage and children"], ["heirs", "Heirs and wards"], ["circle", "Friends and rivals"], ["favours", "Favours owed"], ["lifestyle", "Your life"], ["treasures", "Treasures"], ["dynasty", "Dynasty"], ["ambitions", "Ambitions"]],
	"Faith": [["faith", "Your faith"], ["church", "Church and standing"], ["reform", "Convert or reform"], ["culture", "Your people"]],
	"Learning": [["pursuit", "What to learn next"], ["known", "Already learned"]],
}
## Where a shortcut leads: which matter, and which heading to open.
const OPEN := {"War": ["Army", "war"], "Declare": ["Army", "declare"], "Court": ["Politics", "council"],
	"Others": ["Politics", "diplomacy"], "Vassals": ["Politics", "vassals"], "Plots": ["Politics", "plots"],
	"Marriage": ["Family", "marriage"], "Life": ["Family", "lifestyle"], "Decide": ["Family", "ambitions"],
	"Ledger": ["Realm", "ledger"], "Realm": ["Realm", "county"], "Money": ["Realm", "money"],
	"Powers": ["Politics", "powers"], "Market": ["Realm", "market"], "Assembly": ["Politics", "assembly"], "Hosts": ["Army", "hosts"], "Church": ["Faith", "church"], "Faith": ["Faith", "faith"]}

const LESSONS: Array = [
	["Welcome to Oathbound 1066", "You lead a family, not a country. Drag or flick to move the map, pinch or double-tap to zoom."],
	["Choosing a ruler", "Open a ruler and press Play as. William of Normandy is a good first choice: he has a claim on England."],
	["Time", "Nothing happens while paused. At the bottom right, Next month steps forward and the arrow lets time run. I to V at the top set the speed."],
	["The map", "Tap a county and what you can do there appears below it. Map colours, at the bottom left, changes what the colours mean."],
	["Money and war", "To march, raise your army, then tap a county and choose March here. The route and the days show on the map."],
	["What you can do", "The round buttons are matters: army, realm, politics, family, faith and learning. Each opens to a few headings; tap one to see its choices. A red dot means something wants you."],
	["The end", "When you die you carry on as your heir. If your family holds nothing, the game is over. Hold a finger on a number to see where it comes from."],
]

static func money(tenths: int) -> String:
	return "%.1f" % (tenths / 10.0)

static func tutorial(game: Control, step: int) -> void:
	var box := ConfirmationDialog.new()
	box.transparent = true
	box.transparent_bg = true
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
Produced using Copernicus data and information funded by the European Union - EU-DEM layers.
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
		out.append(["You are unmarried", "Marriage"])
	if c.gold < 0:
		out.append(["In debt", "Money"])
	var lands := Realm.domain(w, me)
	if lands.any(func(t: Title) -> bool: return w.store.risings.has(t.id)):
		out.append(["Your people are in revolt", "Realm"])
	elif lands.any(func(t: Title) -> bool: return t.food < 3):
		out.append(["Hunger in your lands", "Realm"])
	if Estates.excommunicated(w, me):
		out.append(["You are cast out", "Church"])
	if War.armies_of(w, me).any(func(a: Dictionary) -> bool: return a.supply == 0):
		out.append(["Your army starves", "Hosts"])
	if w.store.factions.has(me) and Politics.strength_percent(w, w.store.factions[me]) >= 60:
		out.append(["Your vassals are plotting", "Vassals"])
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
	var row := HBoxContainer.new()
	game.panel_box.add_child(row)
	var b: Button = game._button(row, text, func() -> void: game.do(command))
	var reason: String = command.validate(game.world)
	if reason != "":
		b.text = "%s  (%s)" % [text, reason]
		b.disabled = true
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	if reason == "":
		# What would follow, tried out on a copy of the world.
		var ask: Button = game._button(row, "?", func() -> void: game.foresee(text, command))
		ask.custom_minimum_size = Vector2(56, 48)
		ask.mouse_filter = Control.MOUSE_FILTER_PASS
		ask.tooltip_text = "What would this do?"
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
	for entry: Array in HUBS.get(page, []):
		var id: String = entry[0]
		if w.player == 0 and id != "ledger":
			continue
		_section(game, id, entry[1])
	if w.player == 0:
		_text(game, "Choose a ruler on the map and press Play as.", "#a9a08a")

## One heading with a line of news under it. Tapping rolls it open and closes the others.
static func _section(game: Control, id: String, title: String) -> void:
	var open: bool = game.section == id
	var news := _summary(game.world, id)
	var head := Button.new()
	head.theme_type_variation = "Tab"
	head.custom_minimum_size = Vector2(48, 66)
	head.focus_mode = Control.FOCUS_NONE
	head.mouse_filter = Control.MOUSE_FILTER_PASS
	head.name = "Section_" + id
	head.pressed.connect(game.open_section.bind(id))
	Anim.press(head)
	game.panel_box.add_child(head)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	var name_: Label = game._label(words, title, 20, "#f2e4bd")
	var line: Label = game._label(words, news[0], 14, "#f0a070" if news[1] else "#b9ab86")
	for l: Label in [name_, line]:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.clip_text = true
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mark: Label = game._label(row, "–" if open else "+", 28, "#d9b96c")
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not open:
		return
	var drawer := Drawer.new()
	game.panel_box.add_child(drawer)
	var whole: VBoxContainer = game.panel_box
	game.panel_box = drawer.body
	match id:
		"war": _war(game)
		"declare": _declare(game)
		"arms": _arms(game)
		"holdings": _realm(game)
		"county": RulePages.county(game)
		"money": RulePages.money_page(game)
		"hosts": RulePages.hosts(game)
		"captives": RulePages.captives(game)
		"powers": RulePages.powers(game)
		"market": DealPages.market(game)
		"assembly": DealPages.assembly(game)
		"name": DealPages.reputation(game)
		"favours": DealPages.favours(game)
		"circle": RulePages.circle(game)
		"heirs": RulePages.heirs(game)
		"church": RulePages.church(game)
		"ledger": _ledger(game)
		"council": _court(game)
		"diplomacy": _others(game)
		"vassals": _vassals(game)
		"plots": _plots(game)
		"marriage": _marriage(game)
		"lifestyle": _life(game)
		"treasures": _treasures(game)
		"dynasty": _dynasty(game)
		"ambitions": _decide(game)
		"faith": _faith(game)
		"reform": _reform(game)
		"culture": _culture(game)
		"pursuit": _pursuit(game)
		"known": _known(game)
	game.panel_box = whole
	if game.just_opened:
		drawer.roll_open()
		Anim.cascade(drawer.body)

## [text, needs attention]
static func _summary(w: World, id: String) -> Array:
	var me := w.player
	if id == "ledger":
		return ["Who is strongest", false]
	var c: Character = w.characters[me]
	match id:
		"county":
			var t := Realm.capital(w, me)
			var bad: Array = Realm.domain(w, me).filter(func(x: Title) -> bool:
				return w.store.risings.has(x.id) or x.food < 3 or x.order < 40)
			if t == null:
				return ["You hold no county", false]
			if bad.is_empty():
				return ["Your lands are quiet", false]
			return ["%d in trouble, such as %s" % [bad.size(), bad[0].name.trim_prefix("County of ")], true]
		"money":
			return ["%s taxes%s" % [Land.policy(w, me).capitalize(), " · in debt" if c.gold < 0 else ""], c.gold < 0]
		"hosts":
			var armies := War.armies_of(w, me)
			var hungry := armies.any(func(a: Dictionary) -> bool: return a.supply == 0 or a.battle != 0)
			return ["%d in the field" % armies.size(), hungry]
		"captives":
			var mine: int = w.store.captives.values().filter(func(h: Dictionary) -> bool: return h.by == me).size()
			return ["Holding %d%s" % [mine, " · you are a prisoner" if w.store.captives.has(me) else ""], w.store.captives.has(me)]
		"powers":
			var low := Estates.NAMES.keys().filter(func(e: String) -> bool: return Estates.favour(w, me, e) < 30)
			return ["%s discontented" % Estates.NAMES[low[0]] if not low.is_empty() else "Right to rule %d" % Standing.legitimacy(w, me), not low.is_empty()]
		"market":
			var seat := Realm.capital(w, me)
			if seat == null:
				return ["", false]
			return ["%s in your capital" % Market.SEASONS[Market.season(w, seat.province)][0].capitalize(), Market.season(w, seat.province) in ["drought", "wet"]]
		"assembly":
			var heard := Assembly.voters(w, me).size()
			return ["%d %s to be heard" % [heard, "voice" if heard == 1 else "voices"] if heard > 0 else "Nobody to call", false]
		"name":
			var by := Repute.epithet(w, me)
			return ["Called %s" % by if by != "" else "Nothing much is said", false]
		"favours":
			var due := 0
			var debt := 0
			for key: String in w.store.favours:
				var pair := key.split(":")
				due += w.store.favours[key] if int(pair[1]) == me else 0
				debt += w.store.favours[key] if int(pair[0]) == me else 0
			return ["%d owed to you, %d by you" % [due, debt], false]
		"circle":
			return ["%d ties" % Mind.bonds_of(w, me).size(), false]
		"heirs":
			return ["Your line", false]
		"church":
			return ["Cast out" if Estates.excommunicated(w, me) else "In good standing", Estates.excommunicated(w, me)]
		"war":
			var wars := War.of(w, me).size()
			if wars == 0:
				return ["At peace", false]
			var army := War.army_of(w, me)
			return ["At war · army not raised", true] if army.is_empty() else ["At war · %d men in the field" % army.men, false]
		"declare":
			var n := c.claims.size()
			return ["No claims yet" if n == 0 else "%d claim%s to press" % [n, "" if n == 1 else "s"], false]
		"arms":
			var companies := 0
			for kind: String in w.store.arms.get(me, {}):
				companies += w.store.arms[me][kind]
			return ["%d companies hired" % companies, false]
		"holdings":
			var report := Economy.report(w, me)
			return ["%+.1f gold a month · land %d of %d" % [report.net / 10.0, report.held, report.limit],
				report.net < 0 or report.held > report.limit]
		"council":
			var empty: int = 3 - w.store.council.get(me, {}).size()
			return ["All seats filled" if empty <= 0 else "%d seats empty" % empty, empty > 0 and not Realm.vassals(w, me).is_empty()]
		"diplomacy":
			var allies := 0
			for key: String in w.store.allies:
				var pair: PackedStringArray = key.split(":")
				allies += 1 if int(pair[0]) == me or int(pair[1]) == me else 0
			return ["%d all%s" % [allies, "y" if allies == 1 else "ies"], false]
		"vassals":
			var n := Realm.vassals(w, me).size()
			var plotting: bool = w.store.factions.has(me)
			return ["%d vassals%s" % [n, " · a faction is gathering" if plotting else ""], plotting]
		"plots":
			var s := Intrigue.scheme_of(w, me)
			if s.is_empty():
				return ["No plot under way", false]
			return ["%s: %s" % [w.config.intrigue.schemes[s.kind].name, w.characters[s.target].name], false]
		"marriage":
			if c.spouse == 0:
				return ["You are unmarried", w.age(c) >= w.config.adult_age]
			return ["Married to %s · %d children" % [w.characters[c.spouse].name, c.children.size()], false]
		"lifestyle":
			var ready: bool = Legacy.next_perk(w, c) != "" and c.xp >= Legacy.perk_cost(w, c)
			return ["A new perk is ready" if ready else "Stress %d of 300" % c.stress, ready or c.stress > 200]
		"treasures":
			return ["%d kept" % Legacy.artifacts_of(w, me).size(), false]
		"dynasty":
			return ["Renown %d" % Legacy.house(w, c.dynasty).renown if c.dynasty != 0 else "No dynasty", false]
		"ambitions":
			return ["Great deeds to claim", false]
		"faith":
			return ["%s · piety %s" % [c.faith, money(c.piety)], false]
		"reform":
			return ["Needs 50 or 150 piety", false]
		"culture":
			return [c.culture, false]
		"pursuit":
			var record := Beliefs.culture(w, c.culture)
			var aim := Beliefs.aim(w, c.culture)
			if aim == "":
				return ["Everything is learned", false]
			var spec: Dictionary = w.config.beliefs.innovations[aim]
			return ["%s · %d%%" % [spec.name, mini(100, record.points * 100 / spec.cost)], false]
		"known":
			return ["%d of %d" % [Beliefs.culture(w, c.culture).innovations.size(), w.config.beliefs.innovations.size()], false]
	return ["", false]

## Which matters on the rail want attention.
static func wanting(w: World) -> Dictionary:
	var out: Dictionary = {}
	if w.player == 0:
		return out
	for hub: String in HUBS:
		for entry: Array in HUBS[hub]:
			if _summary(w, entry[0])[1]:
				out[hub] = true
	return out

static func _marriage(game: Control) -> void:
	var w: World = game.world
	var c: Character = w.characters[w.player]
	var family: Array = [w.player]
	family.append_array(c.children)
	for id: int in family:
		var person: Character = w.characters[id]
		if not person.is_alive():
			continue
		_person(game, id, "" if person.spouse == 0 else "  · married")
		if person.spouse == 0 and w.age(person) >= w.config.adult_age:
			game._button(game.panel_box, "Arrange a marriage for %s" % person.name, game._show_candidates.bind(id))

static func _treasures(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	for a: Dictionary in Legacy.artifacts_of(w, me):
		_text(game, "%s  (prestige %s a month)" % [a.name, money(a.prestige)])
	_act(game, "Have a treasure made, %s gold" % money(Deeds.Commission.PRICE), Deeds.Commission.new(me))

static func _dynasty(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var c: Character = w.characters[me]
	if c.dynasty == 0:
		return
	var record := Legacy.house(w, c.dynasty)
	for key: String in w.config.legacy.legacies:
		var spec: Dictionary = w.config.legacy.legacies[key]
		if record.legacies.has(key):
			_text(game, "%s: %s" % [spec.name, spec.does])
		else:
			_act(game, "%s (%d renown)" % [spec.name, spec.cost], Deeds.BuyLegacy.new(me, key)).tooltip_text = spec.does
			_text(game, spec.does, "#a99a78")

static func _vassals(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	if w.store.factions.has(me):
		var f: Dictionary = w.store.factions[me]
		_sub(game, "A faction against you")
		_text(game, "Their strength is %d%% of yours." % Politics.strength_percent(w, f), "#d08070")
		for id: int in f.members:
			_person(game, id, "  %+d" % Opinion.total(w, id, me))
	_sub(game, "Your vassals")
	for id: int in Realm.vassals(w, me):
		_person(game, id, "  %+d" % Opinion.total(w, id, me))
	if Realm.vassals(w, me).is_empty():
		_text(game, "Nobody holds land under you.", "#a9a08a")
	_text(game, "Open a vassal, then Diplomacy, to set their dues or take a hostage.", "#a9a08a")

static func _reform(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var c: Character = w.characters[me]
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

static func _culture(game: Control) -> void:
	var w: World = game.world
	var c: Character = w.characters[w.player]
	_text(game, "You are %s, of the %s faith." % [c.culture, c.faith])
	_act(game, "Blend with your subjects' ways (100 prestige)", Deeds.Hybridise.new(w.player))

static func _effect(spec: Dictionary) -> String:
	var words := {"tax_percent": "%d%% more tax", "levy_percent": "%d%% more levies", "siege_percent": "sieges %d%% harder against you",
		"limit": "hold %d more county", "food_percent": "%d%% more food", "trade_percent": "%d%% more trade", "order": "+%d order",
		"build_percent": "building %d%% cheaper", "breach_percent": "your sieges %d%% faster", "attack_percent": "%d%% stronger in battle",
		"supply": "+%d days of supply"}
	var out: Array[String] = []
	for key: String in words:
		if spec.has(key):
			out.append(words[key] % spec[key])
	var text := ", ".join(out)
	return text.left(1).to_upper() + text.substr(1)

static func _pursuit(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var culture: String = w.characters[me].culture
	var record := Beliefs.culture(w, culture)
	var aim := Beliefs.aim(w, culture)
	if not Beliefs.can_steer(w, me):
		_text(game, "Only a duke or king can set this. You can watch.", "#a9a08a")
	var branch := ""
	var ids: Array = w.config.beliefs.innovations.keys()
	for id: String in ids:
		if record.innovations.has(id) or not Beliefs.ready(w, culture, id):
			continue
		var spec: Dictionary = w.config.beliefs.innovations[id]
		if spec.branch != branch:
			branch = spec.branch
			_sub(game, branch)
		var b := _act(game, ("Learning: %s" if id == aim else "Learn %s next") % spec.name, Deeds.Pursue.new(me, id))
		if id == aim:
			b.text = "Learning: %s" % spec.name
			b.disabled = true
		_text(game, _effect(spec), "#8fbf8a")
		var bar := ProgressBar.new()
		bar.custom_minimum_size.y = 12
		bar.max_value = spec.cost
		bar.value = mini(record.points, spec.cost)
		bar.show_percentage = false
		game.panel_box.add_child(bar)

static func _known(game: Control) -> void:
	var w: World = game.world
	var record := Beliefs.culture(w, w.characters[w.player].culture)
	if record.innovations.is_empty():
		_text(game, "Nothing yet. Knowledge grows with the wealth of your people's land.", "#a9a08a")
	for id: String in record.innovations:
		var spec: Dictionary = w.config.beliefs.innovations[id]
		_text(game, "%s: %s" % [spec.name, _effect(spec)])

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
	_sub(game, "Your counties")
	for t: Title in Realm.domain(w, me):
		var id := t.province
		var b: Button = game._button(game.panel_box, "%s: order %d, bread %d%s" % [t.name.trim_prefix("County of "), t.order, t.food,
			", in revolt" if w.store.risings.has(t.id) else ""], func() -> void:
				game.tapped_province = id
				game.map.fly_to(id)
				game.map.set_selected(id)
				game.open_page("Realm"))
		b.mouse_filter = Control.MOUSE_FILTER_PASS

static func _war(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	for war: Dictionary in War.of(w, me):
		var score: int = war.score if War.side(war, me) == "att" else -war.score
		_sub(game, "War for %s" % w.titles[war.title].name)
		_text(game, "%s against %s\nWar score %+d of 100" % [w.full_name(war.attacker), w.full_name(war.defender), score])
		_act(game, "Offer a peace with no gains", Act.OfferPeace.new(me, war.id))
		RulePages.terms(game, war)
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
			_text(game, "Spirit, bread and commanders are under Your hosts.", "#a9a08a")
	else:
		_text(game, "No war. Declare one under the next heading.", "#a9a08a")

static func _declare(game: Control) -> void:
	var w: World = game.world
	var me := w.player
	var who := _subject(game)
	if who == 0 or Realm.primary(w, who) == null:
		var claims: Array = w.characters[me].claims
		_text(game, "Tap a foreign county on the map to fight its holder." if claims.is_empty() else "Your claims:")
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
			_text(game, "You have no reason for war they would accept. Forge a claim under Politics, Plots.", "#c09070")

static func _arms(game: Control) -> void:
	var w: World = game.world
	var me := w.player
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
		RulePages.dealings(game, who)
		DealPages.together(game, who)
	else:
		_text(game, "Open someone on the map or in a list to deal with them.")
	_sub(game, "Allies")
	for key: String in w.store.allies:
		var pair: PackedStringArray = key.split(":")
		if int(pair[0]) == me or int(pair[1]) == me:
			_person(game, int(pair[1]) if int(pair[0]) == me else int(pair[0]))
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

static func _faith(game: Control) -> void:
	var w: World = game.world
	var c: Character = w.characters[w.player]
	var faith := Beliefs.faith(w, c.faith)
	_text(game, "You follow the %s faith. Piety %s." % [c.faith, money(c.piety)])
	if faith.head != "":
		_text(game, "Led by %s." % faith.head, "#a99a78")
	for t: String in faith.tenets:
		_text(game, "%s: %s" % [w.config.beliefs.tenets[t].name, w.config.beliefs.tenets[t].does])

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
					game.map.fly_to(hit[2], 0.9)
					game.map.set_selected(hit[2])
				game.show_character(hit[1]))
			b.clip_text = true)

## The largest independent realms, so you know who to fear.
static func _ledger(game: Control) -> void:
	var w: World = game.world
	if w.store.record.size() > 1:
		var years := "%d to %d" % [w.store.record[0][0], w.store.record.back()[0]]
		for graph: Array in [["Counties", 1, "#d9b96c"], ["Men you could raise", 2, "#c06a50"], ["Monthly surplus", 3, "#7ab070"]]:
			var values: Array = w.store.record.map(func(r: Array) -> int: return r[graph[1]])
			_text(game, "%s, %s (now %s)" % [graph[0], years, money(values.back()) if graph[1] == 3 else str(values.back())], "#cdbf98")
			var chart := Chart.new()
			chart.values = values
			chart.colour = Color(graph[2])
			game.panel_box.add_child(chart)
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
			q.members.size(), q.power, Politics.describe(w, q.get("demand", {}))]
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
		"renown": "renown", "opinion_vassals": "vassals", "opinion_spouse": "spouse", "opinion_court": "court",
		"order": "order", "food": "bread", "legitimacy": "right to rule", "nobles": "nobles", "church": "clergy", "towns": "towns"}
	match effect[0]:
		"skill": return "may improve %s" % effect[1]
		"secret": return "a secret"
		"artifact": return "a treasure"
		"courtier": return "a new courtier"
		"next": return "more may follow"
	var value: float = effect[1] / 10.0 if effect[0] in ["gold", "prestige", "piety"] else float(effect[1])
	if value == 0:
		return "no %s change" % names[effect[0]]
	return "%s %s%s" % [names[effect[0]], "+" if value > 0 else "", String.num(value, 1).trim_suffix(".0")]
