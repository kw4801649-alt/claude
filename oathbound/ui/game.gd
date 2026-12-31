extends Control
## The playable screen: map, character panel and clock.

const SCENARIO := "res://data/scenario_1066.json"
const PANEL_WIDTH := 450
const SPEEDS: Array[float] = [0.0, 2.0, 8.0, 30.0, 120.0, 365.0]  # days per second
const MODES: Array[String] = ["Realm", "Duchy", "Culture", "Faith", "Terrain"]
const CULTURE_COLOURS := {"English": "c9a23c", "Norman": "b23a30", "French": "3a57a8", "Occitan": "b06a32",
	"Breton": "d0ccc0", "Flemish": "c8bc44", "Scottish": "4d7fb0", "Welsh": "4e8f5a", "Irish": "3f7a46",
	"German": "6e6e78", "Norse": "8a5a4a", "Castilian": "9a7a3a", "Greek": "704070", "Turkish": "406060"}

var world: World
var agents: Array = [Matchmaker.new(), RulerAI.new()]
var selected: int = 0
var speed: int = 0
var mode: String = "Duchy"
var tapped_province: int = 0

var map: MapView
var panel: PanelContainer
var panel_box: VBoxContainer
var date_label: Label
var player_label: Label
var stats_label: Label
var speed_buttons: Array[Button] = []
var mode_buttons: Array[Button] = []
var popup: AcceptDialog
var page: String = "Person"
var tabs: Dictionary = {}
var alert_box: VBoxContainer
var card: PanelContainer
var moving_army: bool = false
var text_scale: float = 1.0
var autosave_path: String = "user://autosave.oath"
var _year: int = 0

var _days_owed: float = 0.0
var _load_ms: int = 0
var _last_player: int = 0

func _ready() -> void:
	var started := Time.get_ticks_msec()
	var window := get_window()
	window.content_scale_factor = maxf(1.0, window.size.y / 1000.0)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_load_settings()
	theme = _theme()
	world = Scenario.new_game(1, SCENARIO)
	var data := Content.load_json(SCENARIO)
	_build(data.map)
	map.provinces = data.provinces
	for t: Title in world.titles.values():
		if t.name == "Duchy of Normandy":
			selected = t.holder
	set_mode(mode)
	show_character(selected)
	_frame_normandy.call_deferred()
	_load_ms = Time.get_ticks_msec() - started
	_year = Calendar.ymd(world.today)[0]
	if get_tree().current_scene == self:
		if FileAccess.file_exists(autosave_path):
			_offer_continue.call_deferred()
		else:
			Pages.tutorial.call_deferred(self, 0)

func _frame_normandy() -> void:
	for t: Title in world.titles.values():
		if t.name == "County of Caen":
			map.focus(t.province, 0.55)

func _theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = int(16 * text_scale)
	for state in [["normal", "#3a2f22"], ["hover", "#4a3c2a"], ["pressed", "#80602a"], ["disabled", "#27211b"], ["focus", "#00000000"]]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(state[1])
		box.border_color = Color("#8a7345")
		box.set_border_width_all(1)
		box.set_corner_radius_all(6)
		box.set_content_margin_all(8)
		t.set_stylebox(state[0], "Button", box)
	var back := StyleBoxFlat.new()
	back.bg_color = Color("#1c1712f2")
	back.border_color = Color("#a98a48")
	back.set_border_width_all(2)
	back.set_content_margin_all(10)
	t.set_stylebox("panel", "PanelContainer", back)
	t.set_color("font_color", "Label", Color("#eadfc4"))
	return t

func _button(parent: Node, text: String, action: Callable, width: int = 48) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 48)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _label(parent: Node, text: String, font_size: int = 16, colour: String = "#eadfc4") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(font_size * text_scale))
	l.add_theme_color_override("font_color", Color(colour))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if parent is VBoxContainer else TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(l)
	return l

func _bar(preset: Control.LayoutPreset) -> HBoxContainer:
	var holder := PanelContainer.new()
	add_child(holder)
	holder.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, 8)
	holder.grow_horizontal = Control.GROW_DIRECTION_BEGIN if preset in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT] else Control.GROW_DIRECTION_END
	holder.grow_vertical = Control.GROW_DIRECTION_BEGIN if preset in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT] else Control.GROW_DIRECTION_END
	var row := HBoxContainer.new()
	holder.add_child(row)
	return row

func _build(map_info: Dictionary) -> void:
	map = MapView.new()
	map.setup(map_info)
	map.set_anchors_preset(Control.PRESET_FULL_RECT)
	map.offset_left = PANEL_WIDTH
	map.province_tapped.connect(_on_province)
	add_child(map)
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	panel.offset_right = PANEL_WIDTH
	add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var flow := HFlowContainer.new()
	column.add_child(flow)
	for name: String in Pages.NAMES:
		tabs[name] = _button(flow, name, open_page.bind(name), 80)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	panel_box = VBoxContainer.new()
	panel_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(panel_box)

	var top := _bar(Control.PRESET_TOP_RIGHT)
	player_label = _label(top, "")
	date_label = _label(top, "", 19)
	for i in SPEEDS.size():
		speed_buttons.append(_button(top, "❚❚" if i == 0 else str(i), set_speed.bind(i)))

	var bottom := _bar(Control.PRESET_BOTTOM_RIGHT)
	_button(bottom, "Menu", func() -> void: Pages.menu(self), 70)
	_button(bottom, "Panel", toggle_panel, 70)
	_button(bottom, "My ruler", _show_player, 90)
	_button(bottom, "Chronicle", _show_chronicle, 100)
	stats_label = _label(bottom, "", 12, "#a99a78")

	var modes := _bar(Control.PRESET_BOTTOM_LEFT)
	modes.get_parent().offset_left = PANEL_WIDTH + 8
	for m in MODES:
		mode_buttons.append(_button(modes, m, set_mode.bind(m), 72))

	alert_box = VBoxContainer.new()
	alert_box.position = Vector2(PANEL_WIDTH + 8, 8)
	add_child(alert_box)

	popup = AcceptDialog.new()
	popup.min_size = Vector2i(620, 200)
	popup.ok_button_text = "Close"
	popup.get_ok_button().custom_minimum_size = Vector2(120, 48)
	add_child(popup)
	set_speed(0)

func toggle_panel() -> void:
	panel.visible = not panel.visible
	map.offset_left = PANEL_WIDTH if panel.visible else 0
	mode_buttons[0].get_parent().get_parent().offset_left = (PANEL_WIDTH if panel.visible else 0) + 8

func open_page(name: String) -> void:
	page = name
	if not panel.visible:
		toggle_panel()
	refresh_page()

func refresh_page() -> void:
	for name: String in tabs:
		tabs[name].disabled = name == page
	if page == "Person":
		show_character(selected)
	else:
		_clear_panel()
		Pages.build(self, page)

func _clear_panel() -> void:
	for child in panel_box.get_children():
		panel_box.remove_child(child)
		child.queue_free()

## Runs a command, says why if refused, and redraws.
func do(command: Command) -> bool:
	var reason := world.apply(command)
	if reason != "":
		message("Not possible", reason.capitalize())
		return false
	_refresh_map()
	refresh_page()
	_update_alerts()
	return true

func message(title: String, text: String) -> void:
	popup.title = title
	popup.dialog_text = text
	popup.popup_centered()

## Holding a finger on a number explains it.
func explain(control: Control, title: String, text: String) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_STOP
	var press := [0]
	control.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			press[0] += 1
			if event.pressed:
				var mine: int = press[0]
				get_tree().create_timer(0.4).timeout.connect(func() -> void:
					if press[0] == mine and is_instance_valid(control):
						message(title, text)))

func save_game() -> void:
	SaveGame.write(world, autosave_path)

func load_game() -> bool:
	var loaded := SaveGame.read(autosave_path)
	if loaded == null:
		message("Could not load", "There is no readable save.")
		return false
	_adopt(loaded)
	return true

func new_game() -> void:
	_adopt(Scenario.new_game(int(Time.get_unix_time_from_system()) % 100000, SCENARIO))

func _adopt(other: World) -> void:
	world = other
	_last_player = world.player
	_year = Calendar.ymd(world.today)[0]
	Portrait.cache.clear()
	tapped_province = 0
	moving_army = false
	if world.player != 0:
		selected = world.player
	elif not world.characters.has(selected):
		selected = Realm.rulers(world)[0]
	set_speed(0)
	_refresh_map()
	open_page("Person")
	_update_alerts()
	_show_question()

func _offer_continue() -> void:
	Pages.menu(self)

func set_text_scale(value: float) -> void:
	text_scale = clampf(value, 0.85, 1.4)
	theme = _theme()
	var file := ConfigFile.new()
	file.set_value("ui", "text_scale", text_scale)
	file.save("user://settings.cfg")
	refresh_page()

func _load_settings() -> void:
	var file := ConfigFile.new()
	if file.load("user://settings.cfg") == OK:
		text_scale = file.get_value("ui", "text_scale", 1.0)

func _notification(what: int) -> void:
	if world != null and world.player != 0 and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST,
			NOTIFICATION_WM_GO_BACK_REQUEST]:
		save_game()

# --- alerts and questions ---------------------------------------------------

func _update_alerts() -> void:
	for child in alert_box.get_children():
		alert_box.remove_child(child)
		child.queue_free()
	alert_box.position.x = (PANEL_WIDTH if panel.visible else 0) + 8
	for alert: Array in Pages.alerts(world):
		_button(alert_box, alert[0], open_page.bind(alert[1]), 220)

func _show_question() -> void:
	if card != null:
		card.queue_free()
		card = null
	for q: Dictionary in world.store.pending:
		if q.ruler == world.player:
			set_speed(0)
			card = Pages.question(self, q)
			return

func answer(question: int, choice: int) -> void:
	do(Deeds.Answer.new(world.player, question, choice))
	_show_question()

func set_speed(value: int) -> void:
	speed = 0 if world.game_over else value
	for i in speed_buttons.size():
		speed_buttons[i].disabled = i == speed
	_update_top()

func set_mode(value: String) -> void:
	mode = value
	for i in MODES.size():
		mode_buttons[i].disabled = MODES[i] == mode
	_refresh_map()

func _process(delta: float) -> void:
	stats_label.text = "%d fps\n%d MB\nload %.1f s" % [Engine.get_frames_per_second(),
		OS.get_static_memory_usage() / 1048576, _load_ms / 1000.0]
	if speed == 0:
		return
	_days_owed = minf(_days_owed + delta * SPEEDS[speed], 60.0)
	var began := Time.get_ticks_usec()
	var new_month := false
	while _days_owed >= 1.0 and speed != 0 and Time.get_ticks_usec() - began < 10000:
		_days_owed -= 1.0
		Simulation.advance(world, 1, agents)
		if Calendar.ymd(world.today)[2] == 1:
			new_month = true
		if world.player != _last_player:
			_on_succession()
		if not world.store.pending.is_empty() and card == null:
			_show_question()
	_update_top()
	if new_month:
		_refresh_map()
		_update_alerts()
		if speed <= 2:
			refresh_page()
		var year: int = Calendar.ymd(world.today)[0]
		if year != _year and world.player != 0:
			_year = year
			save_game()

func _on_succession() -> void:
	_last_player = world.player
	set_speed(0)
	popup.title = "The line has ended" if world.game_over else "Succession"
	popup.dialog_text = "\n".join(world.entries.slice(maxi(0, world.entries.size() - 6)))
	popup.popup_centered()
	if world.player != 0:
		show_character(world.player)
	_refresh_map()

func _update_top() -> void:
	if date_label == null:
		return
	date_label.text = "  %s  " % Calendar.text(world.today)
	player_label.text = "Watching" if world.player == 0 else "You: " + world.full_name(world.player)

# --- map -------------------------------------------------------------------

func _chain(title: Title) -> Array[Title]:
	var out: Array[Title] = [title]
	while out.back().liege != 0 and out.size() < 8:
		out.append(world.titles[out.back().liege])
	return out

func _refresh_map() -> void:
	_update_armies()
	var colours: Dictionary = {}
	var plates: Dictionary = {}
	var realms: Dictionary = {}  # title id -> [sum of positions, count]
	for t: Title in world.titles.values():
		if t.province == 0:
			continue
		var chain := _chain(t)
		var shown: Title = chain.back()
		if mode == "Duchy":
			for link in chain:
				if link.tier == Title.DUCHY:
					shown = link
		var holder: Character = world.characters[t.holder]
		var colour := Color(shown.colour) if shown.colour != "" else Color.GRAY
		var alpha := 0.46
		if mode == "Culture":
			var culture_name := Beliefs.county_culture(world, t.province)
			colour = Color(CULTURE_COLOURS.get(culture_name, Color.from_hsv(absi(hash(culture_name)) % 100 / 100.0, 0.5, 0.6).to_html(false)))
		elif mode == "Faith":
			var faith_name := Beliefs.county_faith(world, t.province)
			colour = Color({"Catholic": "c2a24a", "Orthodox": "8a4a8a", "Sunni": "3a8a5a", "Shia": "2a7a7a",
				"Jewish": "4a6ad0", "Hindu": "d07a3a", "Buddhist": "c0503a", "Old ways": "7a6a5a"}.get(faith_name, "d040a0"))
		elif mode == "Terrain":
			alpha = 0.0
		colour.a = alpha
		colours[t.province] = colour
		if not realms.has(shown.id):
			realms[shown.id] = [Vector2.ZERO, 0]
		var p: Dictionary = map.provinces[t.province - 1]
		realms[shown.id][0] += Vector2(p.x, p.y)
		realms[shown.id][1] += 1
		var rank := 1
		for held in world.titles_of(t.holder):
			# A ruler's first county is their seat and is labelled from further out.
			if held.province != 0:
				rank = 2 if held.id == t.id and _rank_of(t.holder) >= Title.DUCHY else 1
				break
		plates[t.province] = {"text": p.name, "colour": Color(shown.colour) if shown.colour != "" else Color.GRAY,
			"rank": rank if holder.is_alive() else 1}
	map.plates = plates
	map.realm_names = []
	for id: int in realms:
		var title: Title = world.titles[id]
		var label := title.name.get_slice(" of ", 1) if title.name.contains(" of ") else title.name
		map.realm_names.append([label.to_upper(), realms[id][0] / realms[id][1], 10 + mini(realms[id][1], 20)])
	map.realm_names.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	map.set_colours(colours)

func _update_armies() -> void:
	var out: Array = []
	for army: Dictionary in world.store.armies.values():
		var colour := Color("#888888")
		var title := Realm.primary(world, army.owner)
		if title != null and title.colour != "":
			colour = Color(title.colour)
		out.append([army.at, "%d" % army.men, colour, army.owner == world.player])
	map.armies = out
	map.queue_overlay()

func _rank_of(id: int) -> int:
	var best := 0
	for t in world.titles_of(id):
		best = maxi(best, t.tier)
	return best

func _on_province(id: int) -> void:
	if moving_army:
		moving_army = false
		var army := War.army_of(world, world.player)
		if not army.is_empty():
			do(Act.MoveArmy.new(world.player, army.id, id))
		return
	tapped_province = id
	map.set_selected(id)
	for t: Title in world.titles.values():
		if t.province == id:
			selected = t.holder
			page = "Person" if page != "Realm" else "Realm"
			open_page(page)
			return

# --- character panel -------------------------------------------------------

func _picture(parent: Node, id: int, size_: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = Portrait.of(world, id)
	r.custom_minimum_size = size_
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(r)
	return r

func _person_card(parent: Node, id: int, note: String) -> void:
	var c: Character = world.characters[id]
	var card := Button.new()
	card.custom_minimum_size = Vector2(102, 150)
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.pressed.connect(show_character.bind(id))
	parent.add_child(card)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	_picture(box, id, Vector2(84, 96)).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for text in [c.name, note if note != "" else ("aged %d" % world.age(c) if c.is_alive() else "dead")]:
		var l := _label(box, text, 13 if text.length() <= 12 else 10)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.clip_text = true
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _family(heading: String, ids: Array) -> void:
	if ids.is_empty():
		return
	_label(panel_box, heading, 13, "#c3a866")
	var flow := HFlowContainer.new()
	panel_box.add_child(flow)
	for id: int in ids.slice(0, 12):
		_person_card(flow, id, "")

func show_character(id: int) -> void:
	selected = id
	page = "Person"
	for name: String in tabs:
		tabs[name].disabled = name == page
	_clear_panel()
	var c: Character = world.characters[id]
	var head := HBoxContainer.new()
	panel_box.add_child(head)
	_picture(head, id, Vector2(200, 240))
	if c.spouse != 0:
		_person_card(head, c.spouse, "spouse")
	var held := world.titles_of(id)
	held.sort_custom(func(a: Title, b: Title) -> bool: return a.tier > b.tier or (a.tier == b.tier and a.id < b.id))
	_label(panel_box, ("%s  (%s)" % [c.name, held[0].name]) if not held.is_empty() else c.name, 22, "#f4e6c0")
	var facts: Array[String] = ["aged %d" % world.age(c) if c.is_alive() else "died %s" % Calendar.text(c.death)]
	if c.dynasty != 0:
		facts.append(world.dynasties[c.dynasty])
	for extra in [c.culture, c.faith]:
		if extra != "":
			facts.append(extra)
	_label(panel_box, "  ·  ".join(facts), 15, "#bfae88")
	if c.provenance != "generated":
		_label(panel_box, "Real person (%s dates). Skills and traits are invented for play." % ("recorded" if c.provenance == "historical" else "partly estimated"), 12, "#8d8062")
	else:
		_label(panel_box, "Invented by the game.", 12, "#8d8062")
	if not c.traits.is_empty():
		_label(panel_box, "  ·  ".join(c.traits.map(func(t: String) -> String: return t.capitalize())), 14)
	var skills := HBoxContainer.new()
	panel_box.add_child(skills)
	for skill in Character.SKILLS:
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		skills.add_child(box)
		var short := _label(box, skill.left(5).capitalize(), 11, "#a99a78")
		var value := _label(box, str(c.skills[skill]), 20)
		explain(value, skill.capitalize(), "Base ability plus traits, on a scale where 8 is ordinary.\n\n" + "\n".join(c.traits.filter(
			func(t: String) -> bool: return world.traits[t].get("skills", {}).has(skill)).map(
			func(t: String) -> String: return "%s: %+d" % [t.capitalize(), world.traits[t].skills[skill]])))
		for l: Label in [short, value]:
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_actions(c, held)
	if world.player != 0 and c.id != world.player:
		var opinion := Opinion.of(world, c.id, world.player)
		var parts: Array = opinion.lines.map(func(l: Array) -> String: return "%s %+d" % [l[0], l[1]])
		explain(_label(panel_box, "Opinion of you: %+d  (hold to see why)" % opinion.total, 16,
			"#90c080" if opinion.total >= 0 else "#d08070"), "Opinion", "\n".join(parts) if parts else "No strong feelings.")
	if not held.is_empty():
		_label(panel_box, "TITLES", 13, "#c3a866")
		var names: Array = held.slice(0, 8).map(func(t: Title) -> String: return t.name)
		if held.size() > 8:
			names.append("and %d more" % (held.size() - 8))
		_label(panel_box, ", ".join(names), 14)
		if held[0].regent != 0:
			_person_card(panel_box, held[0].regent, "regent")
	_family("PARENTS", [c.father, c.mother].filter(func(p: int) -> bool: return p != 0))
	_family("CHILDREN", c.children)
	var siblings: Array = []
	for parent in [c.father, c.mother]:
		if parent != 0:
			for other: int in world.characters[parent].children:
				if other != id and not siblings.has(other):
					siblings.append(other)
	_family("SIBLINGS", siblings)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 90
	panel_box.add_child(spacer)

func _actions(c: Character, held: Array[Title]) -> void:
	var playable := held.any(func(t: Title) -> bool: return t.playable or (t.province != 0 and _chain(t).back().playable))
	if world.player == 0:
		if playable:
			_button(panel_box, "Play as %s" % c.name, play_selected)
		elif not held.is_empty():
			_label(panel_box, "Not playable yet: only the British Isles and France are.", 13, "#c09070")
		return
	var mine := c.id == world.player
	var my_child: bool = world.characters[world.player].children.has(c.id)
	if (mine or my_child) and c.spouse == 0 and c.is_alive() and world.age(c) >= world.config.adult_age:
		_button(panel_box, "Arrange a marriage", _show_candidates.bind(c.id))
	if mine and not held.is_empty():
		var title: Title = held[0]
		var choice := OptionButton.new()
		choice.custom_minimum_size = Vector2(48, 48)
		var ids: Array = world.laws.keys()
		for law: String in ids:
			choice.add_item(law.capitalize())
		choice.select(ids.find(title.law))
		choice.item_selected.connect(func(i: int) -> void: world.apply(SetLawCommand.new(world.player, title.id, ids[i])))
		_label(panel_box, "Succession law of %s" % title.name, 13, "#c3a866")
		panel_box.add_child(choice)

func play_selected() -> void:
	world.player = selected
	_last_player = selected
	_update_top()
	_update_alerts()
	save_game()
	show_character(selected)

func _show_player() -> void:
	if world.player != 0:
		show_character(world.player)
	for t in world.titles_of(selected):
		if t.province != 0:
			map.focus(t.province)
			map.set_selected(t.province)
			return

## Possible partners, those with the most to offer first.
func candidates(id: int) -> Array:
	var out: Array = []
	for other: int in world.living:
		if other != id and other != world.player and MarryCommand.new(id, other).validate(world) == "":
			if world.age(world.characters[other]) <= 45:
				out.append(other)
	var worth := func(a: int) -> int:
		var c: Character = world.characters[a]
		return _rank_of(a) * 100 + (_rank_of(c.father) * 60 if c.father != 0 else 0) + c.skills.stewardship
	out.sort_custom(func(a: int, b: int) -> bool:
		return worth.call(a) > worth.call(b) or (worth.call(a) == worth.call(b) and a < b))
	return out.slice(0, 16)

func _show_candidates(id: int) -> void:
	show_character(id)
	_clear_panel()
	_label(panel_box, "Choose a partner for %s" % world.characters[id].name, 20)
	_button(panel_box, "Back", show_character.bind(id))
	for other: int in candidates(id):
		var c: Character = world.characters[other]
		var row := HBoxContainer.new()
		panel_box.add_child(row)
		_picture(row, other, Vector2(70, 84))
		var b := _button(row, "%s, %d\n%s" % [world.full_name(other), world.age(c),
			"  ".join(Character.SKILLS.map(func(s: String) -> String: return "%s %d" % [s.left(3), c.skills[s]]))], _wed.bind(id, other))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.clip_text = true

func _wed(a: int, b: int) -> void:
	world.apply(MarryCommand.new(a, b))
	show_character(a)

func _show_chronicle() -> void:
	set_speed(0)
	popup.title = "Chronicle"
	popup.dialog_text = "\n".join(world.entries.slice(maxi(0, world.entries.size() - 22))) if not world.entries.is_empty() else "Nothing has happened yet."
	popup.popup_centered()
