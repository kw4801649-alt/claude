class_name CountyBar
extends PanelContainer
## What you can do with the county under your finger: a short summary and a row of large buttons.

var game: Control
var _column: VBoxContainer

func _init(owner_: Control) -> void:
	game = owner_
	theme_type_variation = "Plaque"
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 6)
	add_child(_column)
	visible = false

func clear() -> void:
	for child in _column.get_children():
		_column.remove_child(child)
		child.queue_free()

## Shown while an army waits to be told where to go.
func show_march() -> void:
	clear()
	var row := _row()
	game._label(row, "Tap the county to march to", 20, "#f2e4bd")
	_button(row, "Cancel", game.cancel_march)
	visible = true

func show_county(id: int) -> void:
	clear()
	var w: World = game.world
	var title := Realm.county(w, id)
	if title == null:
		visible = false
		return
	var province: Dictionary = w.provinces[id - 1]
	var holder := title.holder
	var me := w.player

	var head := _row()
	var arms := TextureRect.new()
	var realm: Title = game._chain(title).back()
	arms.texture = Arms.of(realm.id, realm.colour)
	arms.custom_minimum_size = Vector2(38, 44)
	arms.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arms.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(arms)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	head.add_child(words)
	var name_: Label = game._label(words, title.name, 21, "#f2e4bd")
	var holding: String = "Held by %s" % w.full_name(holder) + ("" if realm == title else " · " + realm.name)
	var state := "order %d · bread %d · people %dk%s%s" % [title.order, title.food, title.people / 1000,
		" · damaged" if title.damage > 5 else "", " · IN REVOLT" if w.store.risings.has(title.id) else ""]
	var facts: Label = game._label(words, "%s · %s\n%s · %s · %s · wealth %d%s" % [holding, state, Beliefs.county_culture(w, id),
		Beliefs.county_faith(w, id), province.terrain.capitalize(), title.development,
		" · coast" if province.coastal else ""], 15, "#cdbf98")
	for line: Label in [name_, facts]:
		line.autowrap_mode = TextServer.AUTOWRAP_OFF
		line.clip_text = true
	game._icon_button(head, "close", game.deselect, "Tab", 48)

	var actions := _row()
	if me == 0:
		if title.playable or realm.playable:
			_button(actions, "Play as %s" % w.characters[holder].name, func() -> void:
				game.selected = holder
				game.play_selected())
		_button(actions, "About the ruler", game.open_ruler.bind(holder))
	else:
		var army := War.army_of(w, me)
		if not army.is_empty():
			_button(actions, "March here" if army.at != id else "Choose where to march",
				game.march_to.bind(id) if army.at != id else game.begin_march)
			if not army.path.is_empty():
				_button(actions, "Halt army", game.march_to.bind(army.at))
			if army.at == id:
				_button(actions, "Disband", game.order.bind(Act.Disband.new(me)))
		elif not War.of(w, me).is_empty():
			_button(actions, "Raise army", game.order.bind(Act.RaiseArmy.new(me)))
		if holder == me:
			_button(actions, "Build", game.open_about.bind("Realm", holder))
			_button(actions, "My court", game.open_about.bind("Court", holder))
		else:
			_button(actions, "Ruler", game.open_ruler.bind(holder))
			_button(actions, "Diplomacy", game.open_about.bind("Others", holder))
			_button(actions, "War", game.open_about.bind("War", holder))
			_button(actions, "Plot", game.open_about.bind("Plots", holder))
	visible = true

func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_column.add_child(row)
	return row

func _button(parent: Node, text: String, action: Callable) -> void:
	var b: Button = game._button(parent, text, action, 110)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 56
	b.focus_mode = Control.FOCUS_NONE
