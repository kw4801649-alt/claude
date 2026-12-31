extends Control
## Milestone 1 test app: run a seed, read the log.

const MARGIN := 16
const PAGE_LINES := 300

var text_size: int = 16
var seed_box: SpinBox
var log_label: Label
var summary: Label
var run_buttons: Array[Button] = []
var worker: Thread
var scroll: ScrollContainer
var page_label: Label
var log_lines: PackedStringArray = []
var page: int = 0

func _ready() -> void:
	# One UI unit is one dp, so 48 means a 48 dp touch target.
	get_window().content_scale_factor = maxf(1.0, DisplayServer.screen_get_dpi() / 160.0)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, MARGIN)
	add_child(margin)
	var column := VBoxContainer.new()
	margin.add_child(column)
	var bar := HFlowContainer.new()
	column.add_child(bar)

	var caption := Label.new()
	caption.text = "Seed"
	bar.add_child(caption)
	seed_box = SpinBox.new()
	seed_box.min_value = 1
	seed_box.max_value = 999999
	seed_box.value = 1
	seed_box.custom_minimum_size = Vector2(140, 48)
	bar.add_child(seed_box)
	_button(bar, "Seed -", func() -> void: seed_box.value -= 1)
	_button(bar, "Seed +", func() -> void: seed_box.value += 1)
	for years in [25, 100, 200]:
		run_buttons.append(_button(bar, "Run %d years" % years, _start.bind(years)))
	_button(bar, "Text -", change_text_size.bind(-2))
	_button(bar, "Text +", change_text_size.bind(2))
	_button(bar, "Older", turn_page.bind(-1))
	_button(bar, "Newer", turn_page.bind(1))
	page_label = Label.new()
	bar.add_child(page_label)

	summary = Label.new()
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.text = "Choose a seed, then run."
	column.add_child(summary)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	log_label = Label.new()
	log_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_label.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(log_label)
	change_text_size(0)

func _button(parent: Control, label: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(88, 48)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func change_text_size(step: int) -> void:
	text_size = clampi(text_size + step, 12, 32)
	log_label.add_theme_font_size_override("font_size", text_size)
	summary.add_theme_font_size_override("font_size", text_size)

func set_log(text: String) -> void:
	log_lines = text.split("\n")
	page = 0
	_draw_page()

func turn_page(step: int) -> void:
	page = clampi(page + step, 0, maxi(0, (log_lines.size() - 1) / PAGE_LINES))
	_draw_page()

func _draw_page() -> void:
	log_label.text = "\n".join(log_lines.slice(page * PAGE_LINES, (page + 1) * PAGE_LINES))
	page_label.text = "Page %d of %d" % [page + 1, maxi(0, (log_lines.size() - 1) / PAGE_LINES) + 1]
	scroll.scroll_vertical = 0

func build_report(seed_number: int, years: int) -> Dictionary:
	var started := Time.get_ticks_msec()
	var world := Scenario.new_game(seed_number)
	Simulation.advance(world, years * 1461 / 4, [Matchmaker.new()])
	var seconds := (Time.get_ticks_msec() - started) / 1000.0
	return {
		"text": "\n".join(world.entries),
		"summary": "Seed %d, %d years in %.1f s. %d living of %d people. hash %s" % [
			seed_number, years, seconds, world.living.size(), world.characters.size(),
			world.state_hash().left(16)],
	}

func _start(years: int) -> void:
	for button in run_buttons:
		button.disabled = true
	summary.text = "Running %d years..." % years
	worker = Thread.new()
	worker.start(_work.bind(int(seed_box.value), years))

func _work(seed_number: int, years: int) -> void:
	_show.call_deferred(build_report(seed_number, years))

func _show(report: Dictionary) -> void:
	worker.wait_to_finish()
	worker = null
	summary.text = "%s\nMemory %d MB, %d frames per second" % [report.summary,
		OS.get_static_memory_usage() / 1048576, Engine.get_frames_per_second()]
	set_log(report.text)
	for button in run_buttons:
		button.disabled = false

func _exit_tree() -> void:
	if worker != null:
		worker.wait_to_finish()
