extends GutTest
## Playing from the map: the county bar, marching, stepping time and the back button.

var game: Control

func before_each() -> void:
	game = preload("res://ui/game.tscn").instantiate()
	game.autosave_path = "user://controls_scratch.oath"
	add_child_autofree(game)
	game.size = Vector2(1500, 1000)

func _county(name: String) -> int:
	for t: Title in game.world.titles.values():
		if t.name == "County of " + name:
			return t.province
	return 0

func _texts() -> Array:
	return game.bar.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)

func test_tapping_shows_the_bar_and_leaves_the_panel_closed() -> void:
	game.play_selected()
	assert_false(game.panel.visible, "playing gives the screen to the map")
	game._on_province(_county("Paris"))
	assert_true(game.bar.visible)
	assert_has(_texts(), "Diplomacy")
	assert_false(game.panel.visible)
	game._on_province(_county("Rouen"))
	assert_has(_texts(), "Build")

func test_marching_is_done_on_the_map() -> void:
	game.play_selected()
	var me: int = game.world.player
	var claim: int = game.world.characters[me].claims[0] if not game.world.characters[me].claims.is_empty() else 0
	if claim == 0:
		for t: Title in game.world.titles.values():
			if t.name == "Kingdom of England":
				claim = t.id
		game.world.characters[me].claims.append(claim)
	game.do(Act.DeclareWar.new(me, claim, "claim"))
	game._on_province(_county("Caen"))
	assert_has(_texts(), "Raise army")
	game.order(Act.RaiseArmy.new(me))
	game._on_province(_county("Paris"))
	assert_has(_texts(), "March here")
	game.march_to(_county("Paris"))
	assert_false(War.army_of(game.world, me).path.is_empty())
	assert_eq(game.map.routes.size(), 1)
	game._on_province(_county("Paris"))
	assert_has(_texts(), "Halt army")
	game.march_to(War.army_of(game.world, me).at)
	assert_true(War.army_of(game.world, me).path.is_empty(), "halted")

func test_next_month_stops_on_the_first() -> void:
	game.play_selected()
	game.next_month()
	for i in 400:
		if game.speed == 0:
			# A question stops the clock too: answer it and carry on.
			if game.world.store.pending.is_empty():
				break
			game.answer(game.world.store.pending[0].id, 0)
			if Calendar.ymd(game.world.today)[1] == 1:
				game.next_month()
		game._process(0.05)
	assert_eq(game.speed, 0)
	assert_eq(Calendar.ymd(game.world.today).slice(1), [2, 1])

func test_back_closes_one_thing_at_a_time() -> void:
	game.play_selected()
	game._on_province(_county("Paris"))
	game.open_page("War")
	game.back()
	assert_false(game.bar.visible)
	assert_true(game.panel.visible)
	game.back()
	assert_false(game.panel.visible)
	game.back()
	assert_eq(game.page, "Menu")
	assert_true(game.panel.visible)

func _touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = down
	game.map._gui_input(e)

func test_a_flick_coasts_and_a_tap_does_not() -> void:
	_touch(Vector2(500, 300), true)
	for i in 5:
		OS.delay_msec(16)
		var d := InputEventScreenDrag.new()
		d.position = Vector2(500 - 40 * (i + 1), 300)
		d.relative = Vector2(-40, 0)
		game.map._gui_input(d)
	_touch(Vector2(300, 300), false)
	var released: float = game.map.offset.x
	game.map._process(0.05)
	assert_lt(game.map.offset.x, released, "the map carries on")
	_touch(Vector2(400, 300), true)
	_touch(Vector2(400, 300), false)
	var stopped: float = game.map.offset.x
	game.map._process(0.05)
	assert_eq(game.map.offset.x, stopped, "a touch stops it")
