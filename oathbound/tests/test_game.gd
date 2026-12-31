extends GutTest

var game: Control

func before_each() -> void:
	game = preload("res://ui/game.tscn").instantiate()
	add_child_autofree(game)
	game.size = Vector2(1500, 1000)
	await wait_process_frames(2)

func test_opens_on_william_paused() -> void:
	assert_eq(game.world.characters[game.selected].name, "William")
	assert_eq(game.speed, 0)
	assert_eq(game.world.player, 0)

func test_touch_targets_are_at_least_48_units() -> void:
	var buttons := game.find_children("*", "BaseButton", true, false)
	assert_gt(buttons.size(), 12)
	for b: BaseButton in buttons:
		var s := b.get_combined_minimum_size()
		assert_true(s.x >= 48 and s.y >= 48, "%s %s" % [b.name, s])

func test_tapping_a_province_selects_its_holder() -> void:
	var rouen := 0
	for t: Title in game.world.titles.values():
		if t.name == "County of Paris":
			rouen = t.province
	game.map.focus(rouen, 1.0)
	var at: Vector2 = game.map.screen_of(rouen)
	assert_eq(game.map.province_at(at), rouen)
	game.map.tap(at)
	assert_eq(game.world.characters[game.selected].name, "Philip")

func test_zoom_keeps_the_point_under_the_fingers() -> void:
	var at := Vector2(300, 200)
	var before: Vector2 = game.map.to_map(at)
	game.map.zoom_at(at, 1.5)
	assert_almost_eq(game.map.to_map(at), before, Vector2(1, 1))

func test_play_as_then_time_passes() -> void:
	game.play_selected()
	assert_eq(game.world.player, game.selected)
	var start: int = game.world.today
	game.set_speed(3)
	await wait_seconds(0.6)
	assert_gt(game.world.today, start)
	game.set_speed(0)

func test_marriage_candidates_can_all_be_married() -> void:
	game.play_selected()
	var william: Character = game.world.characters[game.selected]
	var son := 0
	for id: int in william.children:
		var c: Character = game.world.characters[id]
		if c.sex == "m" and c.is_alive() and game.world.age(c) >= 16:
			son = id
	if son == 0:
		var robert: Character = game.world.characters[william.children[0]]
		son = robert.id
		robert.birth = game.world.today - 20 * 366
		robert.sex = "m"
	var options: Array = game.candidates(son)
	assert_gt(options.size(), 0)
	for id: int in options:
		assert_eq(MarryCommand.new(son, id).validate(game.world), "")

func test_every_map_mode_colours_the_map() -> void:
	for mode: String in game.MODES:
		game.set_mode(mode)
		assert_eq(game.mode, mode)

func test_portraits_render() -> void:
	var texture: Texture2D = Portrait.of(game.world, game.selected)
	assert_gt(texture.get_width(), 100)
	assert_gt(texture.get_image().get_pixel(texture.get_width() / 2, texture.get_height() / 2).a, 0.5)
