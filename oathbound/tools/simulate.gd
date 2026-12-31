extends SceneTree
## godot --headless -s res://tools/simulate.gd -- --seed=1 --years=100 [--log]

func _init() -> void:
	var options := {"seed": 1, "years": 50}
	var show_log := false
	for arg in OS.get_cmdline_user_args():
		if arg == "--log":
			show_log = true
		elif arg.begins_with("--") and arg.contains("="):
			options[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1).to_int()
	var world := Scenario.new_game(options.seed)
	var started := Time.get_ticks_msec()
	Simulation.advance(world, options.years * 1461 / 4, [Matchmaker.new()])
	if show_log:
		for line in world.entries:
			print(line)
	print("living %d of %d" % [world.living.size(), world.characters.size()])
	print("hash " + world.state_hash())
	print("took %d ms" % (Time.get_ticks_msec() - started))
	quit()
