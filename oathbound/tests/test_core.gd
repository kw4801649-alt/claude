extends GutTest

func test_julian_calendar_round_trip_and_known_day() -> void:
	# 6 January 1066 (Julian) is JDN 2110420.
	assert_eq(Calendar.day(1066, 1, 6), 2110420)
	for offset in range(0, 1500, 7):
		var p := Calendar.ymd(2110420 + offset)
		assert_eq(Calendar.day(p[0], p[1], p[2]), 2110420 + offset)

func test_age_counts_whole_years() -> void:
	var birth := Calendar.day(1050, 3, 10)
	assert_eq(Calendar.age(birth, Calendar.day(1066, 3, 9)), 15)
	assert_eq(Calendar.age(birth, Calendar.day(1066, 3, 10)), 16)

func test_rng_repeats_for_same_seed_and_streams_are_independent() -> void:
	var a := Rng.new(7)
	var b := Rng.new(7)
	b.below("other", 10)
	for i in 100:
		var x := a.below("life", 1000)
		assert_eq(x, b.below("life", 1000))
		assert_between(x, 0, 999)
	assert_ne(Rng.new(1).below("life", 1000000), Rng.new(2).below("life", 1000000))

func test_rng_chance_edges() -> void:
	var r := Rng.new(3)
	for i in 50:
		assert_false(r.chance("x", 0, 10))
		assert_true(r.chance("x", 10, 10))

func test_scheduler_pops_by_date_then_insertion() -> void:
	var s := Scheduler.new()
	s.push(5, "b", {})
	s.push(3, "a", {})
	s.push(5, "c", {})
	s.push(9, "d", {})
	var kinds: Array = s.pop_due(5).map(func(e: Array) -> String: return e[2])
	assert_eq(kinds, ["a", "b", "c"])
	assert_eq(s.pop_due(5), [])
	assert_eq(s.pop_due(9).size(), 1)
