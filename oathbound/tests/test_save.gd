extends GutTest

const PATH := "user://test.save"
const SCENARIO := "res://data/scenario_1066.json"

func test_round_trip_keeps_state_and_future() -> void:
	var a := Scenario.new_game(3, SCENARIO)
	var agents: Array = [Matchmaker.new()]
	Simulation.advance(a, 800, agents)
	assert_eq(SaveGame.write(a, PATH), OK)
	var b := SaveGame.read(PATH)
	assert_eq(b.state_hash(), a.state_hash())
	Simulation.advance(a, 800, agents)
	Simulation.advance(b, 800, agents)
	assert_eq(b.state_hash(), a.state_hash())

func test_damaged_or_missing_file_is_refused() -> void:
	assert_null(SaveGame.read("user://nope.save"))
	SaveGame.write(Scenario.new_game(1, SCENARIO), PATH)
	var bytes := FileAccess.get_file_as_bytes(PATH)
	bytes[bytes.size() - 1] = bytes[bytes.size() - 1] ^ 255
	FileAccess.open(PATH, FileAccess.WRITE).store_buffer(bytes)
	assert_null(SaveGame.read(PATH))
