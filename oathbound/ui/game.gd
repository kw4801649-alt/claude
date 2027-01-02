extends Control
## The playable screen: map, character panel and clock.

const SCENARIO := "res://data/scenario_1066.json"
const PANEL_WIDTH := 460
const HUD_HEIGHT := 94
const SPEEDS: Array[float] = [0.0, 2.0, 8.0, 30.0, 120.0, 365.0]  # days per second
const MODES: Array[String] = ["Realm", "Duchy", "Culture", "Faith", "Opinion", "Diplomacy", "Wealth", "Order", "Food", "Terrain"]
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
var medallion: Button
var hud_arms: TextureRect
var resources: Dictionary = {}
var panel_title: Label
var panel_arms: TextureRect
var panel_scroll: ScrollContainer
var rail: VBoxContainer
var news_card: PanelContainer
var _news_seen: int = 0
var speed_buttons: Array[Button] = []
var mode_buttons: Array[Button] = []
var popup: AcceptDialog
var page: String = "Person"
var section: String = ""
var just_opened: bool = false
var dots: Dictionary = {}
var tabs: Dictionary = {}
var alert_box: VBoxContainer
var card: PanelContainer
var moving_army: bool = false
var picked_army: int = 0  # a host chosen to march, else the largest
var bar: CountyBar
var mode_plaque: Control
var play_button: Button
var month_button: Button
var _last_speed: int = 2
var _one_month: bool = false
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
	theme = Style.theme(text_scale)
	world = Scenario.new_game(1, SCENARIO)
	var data := Content.load_json(SCENARIO)
	_build(data.map)
	map.provinces = data.provinces
	for t: Title in world.titles.values():
		if t.name == "Duchy of Normandy":
			selected = t.holder
	set_mode(mode)
	show_character(selected)
	_update_alerts()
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

func _button(parent: Node, text: String, action: Callable, width: int = 48) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 48)
	b.pressed.connect(action)
	parent.add_child(b)
	Anim.press(b)
	return b

## A button that is mostly a picture, with its name underneath.
func _icon_button(parent: Node, name: String, action: Callable, variant: String = "Rail", size_: int = 62, caption: String = "") -> Button:
	var b := Button.new()
	b.theme_type_variation = variant
	b.custom_minimum_size = Vector2(size_, size_)
	b.pressed.connect(action)
	b.focus_mode = Control.FOCUS_NONE
	parent.add_child(b)
	Anim.press(b)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	var picture := TextureRect.new()
	picture.texture = Style.icon(name, 26 if caption != "" else 30)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(picture)
	if caption != "":
		var l := _label(box, caption, 11, "#d8ccaa")
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

func _label(parent: Node, text: String, font_size: int = 17, colour: String = "#ece0c2") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(font_size * text_scale))
	l.add_theme_color_override("font_color", Color(colour))
	if font_size >= 20:
		l.add_theme_font_override("font", Style.font(false, true))
		l.add_theme_font_size_override("font_size", int((font_size - 2) * text_scale))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if parent is VBoxContainer else TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(l)
	return l

func _plaque(at: Vector2, grow_left: bool = false, grow_up: bool = false) -> HBoxContainer:
	var holder := PanelContainer.new()
	holder.theme_type_variation = "Plaque"
	add_child(holder)
	holder.anchor_left = 1.0 if grow_left else 0.0
	holder.anchor_right = holder.anchor_left
	holder.anchor_top = 1.0 if grow_up else 0.0
	holder.anchor_bottom = holder.anchor_top
	holder.grow_horizontal = Control.GROW_DIRECTION_BEGIN if grow_left else Control.GROW_DIRECTION_END
	holder.grow_vertical = Control.GROW_DIRECTION_BEGIN if grow_up else Control.GROW_DIRECTION_END
	holder.offset_left = at.x
	holder.offset_right = at.x
	holder.offset_top = at.y
	holder.offset_bottom = at.y
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	holder.add_child(row)
	return row

func _build(map_info: Dictionary) -> void:
	map = MapView.new()
	map.setup(map_info)
	map.set_anchors_preset(Control.PRESET_FULL_RECT)
	map.offset_left = PANEL_WIDTH
	map.province_tapped.connect(_on_province)
	add_child(map)
	_build_panel()
	_build_hud()
	_build_rail()

	bar = CountyBar.new(self)
	add_child(bar)
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_bottom = -92
	bar.offset_top = -92
	bar.offset_right = -96

	var modes := _plaque(Vector2(PANEL_WIDTH + 8, -92), false, true)
	mode_plaque = modes.get_parent()
	mode_plaque.visible = false
	for m in MODES:
		mode_buttons.append(_icon_button(modes, m, _pick_mode.bind(m), "Tab", 68, m))

	# Time under the right thumb, the map's own tools under the left.
	var tools := _plaque(Vector2(PANEL_WIDTH + 8, -8), false, true)
	tools.get_parent().name = "Tools"
	_button(tools, "Map colours", _toggle_modes, 130).custom_minimum_size.y = 66
	_button(tools, "My realm", _show_player, 120).custom_minimum_size.y = 66

	var time := _plaque(Vector2(-96, -8), true, true)
	month_button = _button(time, "Next month", next_month, 130)
	month_button.custom_minimum_size.y = 66
	play_button = _icon_button(time, "play", toggle_play, "Tab", 90)
	play_button.custom_minimum_size.y = 66

	alert_box = VBoxContainer.new()
	alert_box.position = Vector2(PANEL_WIDTH + 8, HUD_HEIGHT + 4)
	add_child(alert_box)

	popup = AcceptDialog.new()
	popup.transparent = true
	popup.transparent_bg = true
	popup.min_size = Vector2i(620, 220)
	popup.ok_button_text = "Close"
	popup.get_ok_button().custom_minimum_size = Vector2(140, 48)
	add_child(popup)
	set_speed(0)

func _build_panel() -> void:
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	panel.offset_top = HUD_HEIGHT
	panel.offset_right = PANEL_WIDTH
	add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	panel_arms = TextureRect.new()
	panel_arms.custom_minimum_size = Vector2(34, 40)
	panel_arms.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel_arms.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(panel_arms)
	panel_title = _label(head, "", 24, "#d9b96c")
	panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_title.clip_text = true
	_icon_button(head, "close", toggle_panel, "Tab", 48)
	var rule := ColorRect.new()
	rule.color = Color("#8a6f3a")
	rule.custom_minimum_size.y = 2
	column.add_child(rule)
	panel_scroll = ScrollContainer.new()
	panel_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(panel_scroll)
	panel_box = VBoxContainer.new()
	panel_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_box.add_theme_constant_override("separation", 7)
	panel_scroll.add_child(panel_box)

func _build_hud() -> void:
	var left := _plaque(Vector2(6, 6))
	medallion = _icon_button(left, "Person", _show_player, "Rail", 70)
	hud_arms = TextureRect.new()
	hud_arms.custom_minimum_size = Vector2(46, 54)
	hud_arms.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hud_arms.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	left.add_child(hud_arms)
	var words := VBoxContainer.new()
	words.custom_minimum_size.x = 430
	left.add_child(words)
	player_label = _label(words, "", 21, "#f2e4bd")
	player_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	words.add_child(row)
	for key: String in ["gold", "prestige", "piety", "levies", "land"]:
		var picture := TextureRect.new()
		picture.texture = Style.icon(key, 20)
		picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		row.add_child(picture)
		var value := _label(row, "", 17)
		value.custom_minimum_size.x = 56
		resources[key] = value
	explain(resources.gold, "Gold", "Your treasury, and what it gains or loses each month.")
	explain(resources.prestige, "Prestige", "The name your deeds have earned. Wars of conquest and some ambitions need it.")
	explain(resources.piety, "Piety", "Standing with your faith. Holy wars and reforms need it.")
	explain(resources.levies, "Levies", "Men you can call to arms.")
	explain(resources.land, "Land", "Counties you hold yourself, against the most you can govern well.")

	var clock := _plaque(Vector2(-6, 6), true)
	date_label = _label(clock, "", 21, "#f2e4bd")
	date_label.custom_minimum_size.x = 190
	date_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in SPEEDS.size():
		if i == 0:
			speed_buttons.append(_icon_button(clock, "pause", set_speed.bind(0), "Tab", 50))
		else:
			var b := _button(clock, "I".repeat(i) if i < 4 else ["IV", "V"][i - 4], set_speed.bind(i), 50)
			b.theme_type_variation = "Tab"
			b.add_theme_font_override("font", Style.font(false, true))
			speed_buttons.append(b)
	_icon_button(clock, "Chronicle", _show_chronicle, "Tab", 50)

func _build_rail() -> void:
	var holder := PanelContainer.new()
	holder.theme_type_variation = "Plaque"
	add_child(holder)
	holder.anchor_left = 1.0
	holder.anchor_right = 1.0
	holder.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	holder.offset_left = -6
	holder.offset_right = -6
	holder.offset_top = 82
	rail = VBoxContainer.new()
	rail.add_theme_constant_override("separation", 3)
	holder.add_child(rail)
	for name: String in Pages.NAMES:
		tabs[name] = _icon_button(rail, name, _tap_tab.bind(name), "Rail", 86, Pages.CAPTIONS.get(name, name))
		tabs[name].toggle_mode = true
		var dot := Panel.new()
		var red := StyleBoxFlat.new()
		red.bg_color = Color("#e0503a")
		red.set_corner_radius_all(8)
		red.border_color = Color("#2a0c06")
		red.set_border_width_all(2)
		dot.add_theme_stylebox_override("panel", red)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.position = Vector2(62, 6)
		dot.size = Vector2(16, 16)
		dot.visible = false
		tabs[name].add_child(dot)
		dots[name] = dot
	_icon_button(rail, "Menu", func() -> void: Pages.menu(self), "Rail", 86, "Menu")

func toggle_panel() -> void:
	for moving: Control in [panel, bar, mode_plaque]:
		Anim.settle(moving)
	panel.visible = not panel.visible
	var left := PANEL_WIDTH if panel.visible else 0
	map.offset_left = left
	bar.offset_left = left + 8
	mode_plaque.offset_left = left + 8
	mode_plaque.offset_right = left + 8
	var tools: Control = get_node_or_null("Tools")
	if tools != null:
		tools.offset_left = left + 8
		tools.offset_right = left + 8
	_mark_tab()
	_update_alerts()
	if panel.visible:
		Anim.slide(panel, Vector2(-PANEL_WIDTH * 0.6, 0))

## A rail button opens its page, and closes the panel if that page is already showing.
func _tap_tab(name: String) -> void:
	if panel.visible and page == name:
		toggle_panel()
	else:
		open_hub(name)

## A matter from the rail, with all its headings closed.
func open_hub(name: String) -> void:
	page = name
	section = ""
	if not panel.visible:
		toggle_panel()
	refresh_page()
	panel_scroll.scroll_vertical = 0
	Anim.cascade(panel_box)

## A shortcut straight to one heading, or a whole page such as Find.
func open_page(name: String) -> void:
	if Pages.OPEN.has(name):
		page = Pages.OPEN[name][0]
		section = Pages.OPEN[name][1]
	else:
		page = name
		section = ""
	if not panel.visible:
		toggle_panel()
	just_opened = true
	refresh_page()
	just_opened = false

func open_section(id: String) -> void:
	section = "" if section == id else id
	just_opened = true
	refresh_page()
	just_opened = false

func refresh_page() -> void:
	_mark_tab()
	if page == "Person":
		show_character(selected)
	else:
		_clear_panel()
		_head(Pages.TITLES.get(page, page), world.player)
		Pages.build(self, page)

func _mark_tab() -> void:
	var wanting := Pages.wanting(world)
	for name: String in tabs:
		tabs[name].set_pressed_no_signal(panel.visible and name == page)
		dots[name].visible = wanting.has(name)

## The panel's heading, with the arms of whoever it concerns.
func _head(text: String, who: int) -> void:
	panel_title.text = text
	var title: Title = null
	if who != 0 and world.characters.has(who):
		title = Realm.primary(world, who)
	panel_arms.visible = title != null
	if title != null:
		panel_arms.texture = Arms.of(title.id, title.colour)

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

## Shows what an action would change, without doing it.
func foresee(title: String, command: Command) -> void:
	set_speed(0)
	var lines: Array = Foresee.of(world, world.player, command)
	message("If you %s" % (title.left(1).to_lower() + title.substr(1)), "\n".join(lines.map(
		func(l: Array) -> String: return ("+  " if l[1] else "-  ") + l[0])))

func message(title: String, text: String) -> void:
	popup.title = title
	popup.dialog_text = text
	popup.dialog_autowrap = true
	popup.reset_size()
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
		message("Could not load", "There is no readable save. Saves made before version 2.0 cannot be opened.")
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
	_news_seen = world.store.get("news", []).size()
	deselect()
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
	theme = Style.theme(text_scale)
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
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and world != null:
		back()

# --- alerts and questions ---------------------------------------------------

func _update_alerts() -> void:
	for child in alert_box.get_children():
		alert_box.remove_child(child)
		child.queue_free()
	alert_box.position.x = (PANEL_WIDTH if panel.visible else 0) + 8
	_update_hud()
	_mark_tab()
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
			Anim.pop(card)
			return

## Great events pause the game so they are not missed.
func _show_news() -> void:
	var news: Array = world.store.get("news", [])
	if news.size() <= _news_seen or news_card != null:
		return
	var item: Dictionary = news[_news_seen]
	_news_seen += 1
	set_speed(0)
	news_card = Pages.parchment(self, item.title, "%s\n\n%s" % [Calendar.text(item.date), item.text])
	Anim.pop(news_card)
	_button(news_card.get_child(0), "Continue", func() -> void:
		news_card.queue_free()
		news_card = null
		_show_news.call_deferred(), 160)

func _update_hud() -> void:
	if date_label == null:
		return
	var id := world.player
	var shown := id if id != 0 else selected
	var picture := (medallion.get_child(0).get_child(0) as TextureRect)
	if shown != 0 and world.characters.has(shown):
		picture.texture = Portrait.of(world, shown)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(52, 60)
	var title: Title = Realm.primary(world, shown) if shown != 0 else null
	hud_arms.visible = title != null
	if title != null:
		hud_arms.texture = Arms.of(title.id, title.colour)
	if id == 0:
		for key: String in resources:
			resources[key].text = "-"
		return
	var c: Character = world.characters[id]
	var report := Economy.report(world, id)
	_count(resources.gold, c.gold / 10, " %+d" % (report.net / 10))
	_count(resources.prestige, c.prestige / 10)
	_count(resources.piety, c.piety / 10)
	_count(resources.levies, Economy.levies(world, id).total)
	resources.land.text = "%d/%d" % [report.held, report.limit]
	resources.land.add_theme_color_override("font_color", Style.RUBRIC if report.held > report.limit else Style.VELLUM)

## A number that changes rolls to its new value, green for a rise and red for a fall.
func _count(label: Label, to: int, tail: String = "") -> void:
	var from: int = label.get_meta("value", to)
	label.set_meta("value", to)
	if from == to or not label.is_inside_tree():
		label.text = str(to) + tail
		return
	label.modulate = Color("#9dff9d") if to > from else Color("#ff9080")
	var tween := label.create_tween().set_parallel()
	tween.tween_method(func(v: float) -> void: label.text = str(roundi(v)) + tail, float(from), float(to), 0.5)
	tween.tween_property(label, "modulate", Color.WHITE, 0.9)

func answer(question: int, choice: int) -> void:
	do(Deeds.Answer.new(world.player, question, choice))
	_show_question()

func set_speed(value: int) -> void:
	speed = 0 if world.game_over else value
	_one_month = false
	if speed > 0:
		_last_speed = mini(speed, 4)
	if play_button != null:
		(play_button.get_child(0).get_child(0) as TextureRect).texture = Style.icon("pause" if speed > 0 else "play", 30)
	for i in speed_buttons.size():
		speed_buttons[i].disabled = i == speed
	_update_top()

func set_mode(value: String) -> void:
	mode = value
	for i in MODES.size():
		mode_buttons[i].disabled = MODES[i] == mode
	_refresh_map()

func _process(delta: float) -> void:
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
			if _one_month:
				set_speed(0)
		if world.player != _last_player:
			_on_succession()
		if not world.store.pending.is_empty() and card == null:
			_show_question()
		if world.store.get("news", []).size() > _news_seen:
			_show_news()
	_update_top()
	_update_armies()
	if new_month:
		_update_hud()
		_refresh_map()
		_update_alerts()
		_refresh_bar()
		if speed <= 2:
			refresh_page()
		var year: int = Calendar.ymd(world.today)[0]
		if year != _year and world.player != 0:
			_year = year
			save_game()

# --- the map's bar, marching and time ---------------------------------------

func open_ruler(id: int) -> void:
	if not panel.visible:
		toggle_panel()
	show_character(id)

## Opens a page about a particular person.
func open_about(name: String, who: int) -> void:
	selected = who
	open_page(name)

func deselect() -> void:
	moving_army = false
	tapped_province = 0
	map.set_selected(0)
	bar.visible = false

func begin_march() -> void:
	moving_army = true
	mode_plaque.visible = false
	bar.show_march()

func cancel_march() -> void:
	moving_army = false
	_refresh_bar()

func march_to(id: int) -> void:
	moving_army = false
	var army := War.army_of(world, world.player)
	if world.store.armies.has(picked_army) and world.store.armies[picked_army].owner == world.player:
		army = world.store.armies[picked_army]
	picked_army = 0
	if not army.is_empty():
		order(Act.MoveArmy.new(world.player, army.id, id))
	_refresh_bar()

## A command given from the map.
func order(command: Command) -> void:
	do(command)
	_update_armies()
	_refresh_bar()

func _refresh_bar() -> void:
	if moving_army:
		bar.show_march()
	elif tapped_province > 0 and not mode_plaque.visible:
		bar.show_county(tapped_province)
	else:
		bar.visible = false

func _toggle_modes() -> void:
	mode_plaque.visible = not mode_plaque.visible
	if mode_plaque.visible:
		Anim.slide(mode_plaque, Vector2(0, 40))
	moving_army = false
	_refresh_bar()

func _pick_mode(m: String) -> void:
	set_mode(m)
	_toggle_modes()

func toggle_play() -> void:
	set_speed(0 if speed > 0 else _last_speed)

## Runs to the first of next month and stops.
func next_month() -> void:
	set_speed(4)
	_one_month = speed > 0

## The back button closes one thing at a time.
func back() -> void:
	if popup.visible:
		popup.hide()
	elif moving_army:
		cancel_march()
	elif mode_plaque.visible:
		_toggle_modes()
	elif bar.visible:
		deselect()
	elif panel.visible and page != "Menu":
		toggle_panel()
	elif page != "Menu" or not panel.visible:
		Pages.menu(self)
	else:
		get_tree().quit()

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
	date_label.text = Calendar.text(world.today)
	player_label.text = "Choose your ruler" if world.player == 0 else world.full_name(world.player)

# --- map -------------------------------------------------------------------

func _chain(title: Title) -> Array[Title]:
	var out: Array[Title] = [title]
	while out.back().liege != 0 and out.size() < 8:
		out.append(world.titles[out.back().liege])
	return out

## How a county stands towards you: yours or your vassals', at war, allied, bound by
## pact or truce, or neither. The chain runs from the county up to the highest liege.
func _stance(chain: Array) -> String:
	var me := world.player if world.player != 0 else selected
	if me == 0:
		return "#6f685a"
	if chain.any(func(link: Title) -> bool: return link.holder == me):
		return "#d9b96c"
	if chain.any(func(link: Title) -> bool: return not War.between(world, me, link.holder).is_empty()):
		return "#b03a2a"
	var pair := War.key(me, chain.back().holder)
	if world.store.allies.has(pair):
		return "#3f8a52"
	if world.store.pacts.has(pair) or world.store.truces.get(pair, 0) > world.today:
		return "#4a6a9a"
	return "#6f685a"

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
		elif mode == "Opinion":
			var viewer := world.player if world.player != 0 else selected
			var other: int = chain.back().holder
			var value := 100 if other == viewer else Opinion.total(world, other, viewer)
			colour = Color("#8f3a2c").lerp(Color("#b9a35a"), clampf((value + 60) / 60.0, 0, 1)).lerp(
				Color("#3f8a52"), clampf(value / 60.0, 0, 1))
			alpha = 0.62
		elif mode == "Diplomacy":
			colour = Color(_stance(chain))
			alpha = 0.68
		elif mode == "Wealth":
			colour = Color("#3b3550").lerp(Color("#e8c04a"), clampf(t.development / 12.0, 0, 1))
			alpha = 0.66
		elif mode == "Order":
			colour = Color("#a03426").lerp(Color("#d6b84c"), clampf(t.order / 55.0, 0, 1)).lerp(
				Color("#3f8a52"), clampf((t.order - 55) / 35.0, 0, 1))
			alpha = 0.68
		elif mode == "Food":
			colour = Color("#8f3a2c").lerp(Color("#d9c066"), clampf(t.food / 7.0, 0, 1)).lerp(
				Color("#4f8a3a"), clampf((t.food - 7) / 8.0, 0, 1))
			alpha = 0.68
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
		var banner: Title = chain.back()
		plates[t.province] = {"text": p.name, "arms": Arms.of(banner.id, banner.colour),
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
		var next := 0
		var done := 0.0
		if not army.path.is_empty():
			next = army.path[0]
			done = clampf(1.0 - float(army.left) / maxi(1, War.days_to(world, army.at, next)), 0.0, 1.0)
		out.append([army.at, "%d" % army.men, colour, army.owner == world.player, next, done, army.siege > 0])
	map.armies = out
	var routes: Array = []
	for army: Dictionary in world.store.armies.values():
		var mine: bool = army.owner == world.player
		if army.path.is_empty() or not (mine or not War.between(world, world.player, army.owner).is_empty()):
			continue
		var days: int = army.left
		for i in range(1, army.path.size()):
			days += War.days_to(world, army.path[i - 1], army.path[i])
		routes.append([[army.at] + army.path, days, mine])
	map.routes = routes
	map.queue_overlay()

func _rank_of(id: int) -> int:
	var best := 0
	for t in world.titles_of(id):
		best = maxi(best, t.tier)
	return best

func _on_province(id: int) -> void:
	if moving_army:
		march_to(id)
		return
	var t := Realm.county(world, id)
	if t == null:
		deselect()
		return
	tapped_province = id
	map.set_selected(id)
	selected = t.holder
	mode_plaque.visible = false
	var fresh := not bar.visible
	bar.show_county(id)
	if fresh:
		Anim.slide(bar, Vector2(0, 90))
	else:
		Anim.cascade(bar.get_child(0))
	# An open panel follows the map.
	if panel.visible:
		if page == "Menu":
			page = "Person"
		refresh_page()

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
	_mark_tab()
	_clear_panel()
	_head(world.full_name(id), id)
	panel_scroll.scroll_vertical = 0
	var c: Character = world.characters[id]
	var head := HBoxContainer.new()
	panel_box.add_child(head)
	_picture(head, id, Vector2(200, 240))
	if c.spouse != 0:
		_person_card(head, c.spouse, "spouse")
	var held := world.titles_of(id)
	held.sort_custom(func(a: Title, b: Title) -> bool: return a.tier > b.tier or (a.tier == b.tier and a.id < b.id))
	if not held.is_empty():
		_label(panel_box, held[0].name, 22, "#f2e4bd")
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
		var short := _label(box, skill.capitalize(), 11, "#a99a78")
		var value := _label(box, str(c.skills[skill]), 20)
		explain(value, skill.capitalize(), "Base ability plus traits, on a scale where 8 is ordinary.\n\n" + "\n".join(c.traits.filter(
			func(t: String) -> bool: return world.traits[t].get("skills", {}).has(skill)).map(
			func(t: String) -> String: return "%s: %+d" % [t.capitalize(), world.traits[t].skills[skill]])))
		for l: Label in [short, value]:
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if c.is_alive():
		var notes: Array[String] = []
		if world.store.wants.has(id):
			notes.append("Seeks %s." % Mind.describe_want(world, world.store.wants[id]))
		if world.store.captives.has(id):
			notes.append("Held prisoner by %s." % world.full_name(world.store.captives[id].by))
		if world.store.excommunicated.has(id):
			notes.append("Cast out of the faith.")
		for pair: Array in Mind.bonds_of(world, id).slice(0, 4):
			notes.append("%s: %s." % [pair[1].capitalize(), world.full_name(pair[0])])
		for line: String in notes:
			_label(panel_box, line, 14, "#cdbf98")
		if not held.is_empty():
			explain(_label(panel_box, "Right to rule %d of 100  (hold to see why)" % Standing.legitimacy(world, id), 15),
				"Right to rule", "\n".join(Standing.lines(world, id).map(func(l: Array) -> String: return "%s: %+d" % [l[0], l[1]])))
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
		choice.item_selected.connect(func(i: int) -> void: do(SetLawCommand.new(world.player, title.id, ids[i])))
		_label(panel_box, "Succession law of %s" % title.name, 13, "#c3a866")
		panel_box.add_child(choice)

func play_selected() -> void:
	world.player = selected
	_last_player = selected
	_update_top()
	_update_alerts()
	save_game()
	show_character(selected)
	# The game is played on the map: the panel comes back when asked for.
	if panel.visible:
		toggle_panel()
	deselect()

func _show_player() -> void:
	if world.player != 0:
		selected = world.player
	for t in world.titles_of(selected):
		if t.province != 0:
			map.fly_to(t.province)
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
