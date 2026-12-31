extends GutTest

var viewer: Control

func before_each() -> void:
	viewer = preload("res://ui/log_viewer.tscn").instantiate()
	add_child_autofree(viewer)

func test_touch_targets_are_at_least_48_units() -> void:
	var controls := viewer.find_children("*", "Button", true, false)
	assert_gt(controls.size(), 3)
	for button: Button in controls:
		var size := button.get_combined_minimum_size()
		assert_true(size.x >= 48 and size.y >= 48, "%s is %s" % [button.text, size])

func test_report_holds_log_hash_and_timing() -> void:
	var report: Dictionary = viewer.build_report(3, 5)
	assert_string_contains(report.text, "1066")
	assert_eq(report.summary.count("hash "), 1)
	assert_string_contains(report.summary, "living")

func test_same_seed_shows_same_hash() -> void:
	var a: String = viewer.build_report(4, 3).summary.get_slice("hash ", 1).left(16)
	var b: String = viewer.build_report(4, 3).summary.get_slice("hash ", 1).left(16)
	assert_eq(a, b)

func test_text_size_changes() -> void:
	var before: int = viewer.text_size
	viewer.change_text_size(2)
	assert_eq(viewer.text_size, before + 2)

func test_long_log_is_shown_in_pages() -> void:
	var lines: Array[String] = []
	for i in 750:
		lines.append("line %d" % i)
	viewer.set_log("\n".join(lines))
	assert_eq(viewer.log_label.text.split("\n").size(), 300)
	assert_string_contains(viewer.log_label.text, "line 0\n")
	viewer.turn_page(1)
	viewer.turn_page(1)
	viewer.turn_page(1)
	assert_eq(viewer.page, 2, "stops at the last page")
	assert_string_ends_with(viewer.log_label.text, "line 749")
	viewer.turn_page(-9)
	assert_eq(viewer.page, 0)
