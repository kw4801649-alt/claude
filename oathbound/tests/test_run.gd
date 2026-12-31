extends GutTest

func _check_world(w: World) -> void:
	for t: Title in w.titles.values():
		assert_true(w.characters[t.holder].is_alive(), "%s has a living holder" % t.name)
		var seen := {t.id: true}
		var up := t.liege
		while up != 0:
			assert_false(seen.has(up), "no liege cycle at " + t.name)
			if seen.has(up):
				break
			seen[up] = true
			up = w.titles[up].liege
		if w.age(w.characters[t.holder]) < 16:
			assert_ne(t.regent, 0, "child ruler has a regent")

func test_two_hundred_years() -> void:
	var w := Scenario.new_game(1)
	var agents: Array = [Matchmaker.new()]
	var low := 100000
	var high := 0
	for decade in 20:
		Simulation.advance(w, 3652, agents)
		low = mini(low, w.living.size())
		high = maxi(high, w.living.size())
		_check_world(w)
	gut.p("living population stayed within %d..%d, %d people in all" % [low, high, w.characters.size()])
	assert_between(low, 20, 900)
	assert_between(high, 20, 900)

func test_same_seed_same_hash_and_different_seed_differs() -> void:
	var hashes: Array[String] = []
	for seed in [5, 5, 6]:
		var w := Scenario.new_game(seed)
		Simulation.advance(w, 3652, [Matchmaker.new()])
		hashes.append(w.state_hash())
	assert_eq(hashes[0], hashes[1])
	assert_ne(hashes[0], hashes[2])

func _run_tool() -> String:
	var output: Array = []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"-s", "res://tools/simulate.gd", "--", "--seed=9", "--years=20"], output)
	for line: String in output[0].split("\n"):
		if line.begins_with("hash "):
			return line
	return ""

func test_hash_matches_across_processes() -> void:
	var first := _run_tool()
	assert_ne(first, "")
	assert_eq(_run_tool(), first)

func test_sim_and_ai_use_no_nodes_or_ui() -> void:
	var banned := ["extends Node", "extends Control", "get_tree(", "res://ui", "res://map",
		"extends CanvasItem", "extends Node2D"]
	var files: Array[String] = []
	for folder in ["res://sim", "res://sim/commands", "res://ai"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".gd"):
				files.append(folder + "/" + file)
	assert_gt(files.size(), 10)
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		assert_string_contains(text, "extends ", path)
		for word in banned:
			assert_false(text.contains(word), "%s contains %s" % [path, word])
