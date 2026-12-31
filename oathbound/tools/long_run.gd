extends SceneTree
## 200 years with only the computer playing, checking the world stays whole. Run:
## godot --headless -s res://tools/long_run.gd -- [years] [seed]

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var years := int(args[0]) if args.size() > 0 else 200
	var world := Scenario.new_game(int(args[1]) if args.size() > 1 else 7, "res://data/scenario_1066.json")
	var agents: Array = [Matchmaker.new(), RulerAI.new()]
	var began := Time.get_ticks_msec()
	var worst := 0
	var slow_days := 0
	var days := 0
	var problems: Array[String] = []
	for year in years:
		for day in 365:
			var t := Time.get_ticks_usec()
			Simulation.advance(world, 1, agents)
			var spent := Time.get_ticks_usec() - t
			worst = maxi(worst, spent)
			slow_days += 1 if spent > 16000 else 0
			days += 1
		for title: Title in world.titles.values():
			if title.holder == 0 or not world.characters[title.holder].is_alive():
				problems.append("year %d: %s has no living holder" % [year, title.name])
			var seen := {}
			var at := title
			while at.liege != 0:
				if seen.has(at.id):
					problems.append("year %d: liege loop at %s" % [year, title.name])
					break
				seen[at.id] = true
				at = world.titles[at.liege]
		if year % 25 == 24 or not problems.is_empty():
			print("year %d: living %d, people %d, rulers %d, wars %d, %.0f s" % [1066 + year + 1, world.living.size(),
				world.characters.size(), Realm.rulers(world).size(), world.store.wars.size(), (Time.get_ticks_msec() - began) / 1000.0])
		if not problems.is_empty():
			break
	var t := Time.get_ticks_msec()
	SaveGame.write(world, "user://long.oath")
	var saved := Time.get_ticks_msec() - t
	t = Time.get_ticks_msec()
	var loaded := SaveGame.read("user://long.oath")
	print("save %d ms, load %d ms, size %.1f MB, same state: %s" % [saved, Time.get_ticks_msec() - t,
		FileAccess.get_file_as_bytes("user://long.oath").size() / 1048576.0, loaded.state_hash() == world.state_hash()])
	print("worst day %d ms, days over 16 ms: %d of %d" % [worst / 1000, slow_days, days])
	print("problems: %s" % ("none" if problems.is_empty() else "\n".join(problems.slice(0, 5))))
	quit()
