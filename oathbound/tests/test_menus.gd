extends GutTest
## The grouped matters: headings stay closed until tapped, and learning can be steered.

var game: Control

func before_each() -> void:
	game = preload("res://ui/game.tscn").instantiate()
	game.autosave_path = "user://menus_scratch.oath"
	add_child_autofree(game)
	game.size = Vector2(1500, 1000)
	game.play_selected()

func _drawers() -> int:
	return game.panel_box.find_children("*", "Drawer", false, false).size()

func test_a_matter_opens_closed_and_one_heading_at_a_time() -> void:
	game.open_hub("Politics")
	assert_eq(_drawers(), 0)
	game.open_section("council")
	assert_eq(_drawers(), 1)
	game.open_section("plots")
	assert_eq(_drawers(), 1)
	assert_eq(game.section, "plots")
	game.open_section("plots")
	assert_eq(_drawers(), 0)

func test_every_heading_builds_with_touch_sized_buttons() -> void:
	for hub: String in Pages.HUBS:
		for entry: Array in Pages.HUBS[hub]:
			game.open_hub(hub)
			game.open_section(entry[0])
			var drawer: Drawer = game.panel_box.find_children("*", "Drawer", false, false)[0]
			assert_gt(drawer.body.get_child_count(), 0, entry[0])
			for b: BaseButton in drawer.body.find_children("*", "BaseButton", true, false):
				assert_true(b.get_combined_minimum_size().y >= 48, "%s %s" % [entry[0], b.get("text")])

func test_a_great_lord_chooses_what_is_learned() -> void:
	var me: int = game.world.player
	var culture: String = game.world.characters[me].culture
	assert_eq(game.world.apply(Deeds.Pursue.new(me, "law_codes")), "")
	var record := Beliefs.culture(game.world, culture)
	record.points = 900
	Beliefs.monthly(game.world)
	assert_eq(record.innovations, [], "saved up for the chosen thing")
	record.points = 1200
	Beliefs.monthly(game.world)
	assert_has(record.innovations, "law_codes")

func test_opening_the_panel_mid_slide_keeps_the_bar_clear_of_it() -> void:
	game.toggle_panel() if game.panel.visible else null
	for t: Title in game.world.titles.values():
		if t.name == "County of Paris":
			game._on_province(t.province)
	await wait_seconds(0.05)  # the bar is still on its way in
	game.open_hub("Army")
	await wait_seconds(0.5)
	assert_eq(game.bar.offset_left, game.PANEL_WIDTH + 8.0)
	assert_eq(game.bar.offset_bottom, -92.0)
	assert_eq(game.panel.offset_left, 0.0)
	game.toggle_panel()
	game.open_hub("Army")
	game.toggle_panel()
	game.open_hub("Army")
	await wait_seconds(0.5)
	assert_eq(game.panel.offset_left, 0.0, "quick toggling must not make it drift")
	assert_eq(game.panel.offset_right, float(game.PANEL_WIDTH))

func test_the_new_headings_work_in_the_thick_of_it() -> void:
	var w: World = game.world
	Court.monthly(w)
	var me: int = w.player
	for t: Title in w.titles.values():
		if t.name == "Kingdom of England":
			game.do(Act.DeclareWar.new(me, t.id, "claim"))
	game.do(Act.RaiseArmy.new(me))
	w.characters[me].gold = 100000
	game.do(Campaign.HireCompany.new(me))
	w.store.captives[w.characters[me].children[0]] = {"by": Realm.liege_of(w, me) if Realm.liege_of(w, me) != 0 else w.characters[me].spouse, "since": w.today}
	var home: Title = Realm.capital(w, me)
	home.damage = 20
	w.store.risings[home.id] = {"men": 100, "months": 0}
	for page: String in ["War", "Hosts", "Realm", "Money", "Powers", "Church", "Market", "Assembly"]:
		game.open_page(page)
		assert_gt(game.panel_box.get_child_count(), 2, page)
	game.open_hub("Army")
	game.open_section("captives")
	game.set_mode("Order")
	game.set_mode("Food")
	game.show_character(me)
	assert_true(game.panel_box.get_child_count() > 5)

func test_the_deal_screens_and_the_preview() -> void:
	var w: World = game.world
	Court.monthly(w)
	var me: int = w.player
	Ties.owe(w, Assembly.voters(w, me)[0], me)
	for section: String in ["name", "favours"]:
		game.open_hub("Politics" if section == "name" else "Family")
		game.open_section(section)
		assert_gt(game.panel_box.get_child_count(), 2, section)
	game.selected = Assembly.voters(w, me)[0]
	game.open_hub("Politics")
	game.open_section("diplomacy")
	w.characters[me].gold = 5000
	game.foresee("Send a gift", Deeds.Gift.new(me, game.selected))
	assert_string_contains(game.popup.dialog_text, "Gold")
