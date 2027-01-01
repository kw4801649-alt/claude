class_name Drawer
extends Container
## Holds a section's contents and rolls it open.

var body := VBoxContainer.new()
var amount := 1.0:
	set(value):
		amount = value
		update_minimum_size()

func _init() -> void:
	clip_contents = true
	body.add_theme_constant_override("separation", 7)
	add_child(body)
	body.minimum_size_changed.connect(update_minimum_size)

func roll_open() -> void:
	amount = 0.0
	modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "amount", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.22)

func _get_minimum_size() -> Vector2:
	var wanted := body.get_combined_minimum_size()
	return Vector2(wanted.x, wanted.y * amount)

func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		fit_child_in_rect(body, Rect2(Vector2.ZERO, Vector2(size.x, body.get_combined_minimum_size().y)))
