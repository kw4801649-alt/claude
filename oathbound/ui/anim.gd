class_name Anim
extends RefCounted
## The small movements of the interface, kept in one place.

## A button gives under the finger and springs back.
static func press(b: BaseButton) -> void:
	b.button_down.connect(func() -> void:
		b.pivot_offset = b.size / 2.0
		if b.is_inside_tree():
			b.create_tween().tween_property(b, "scale", Vector2(0.93, 0.93), 0.06))
	b.button_up.connect(func() -> void:
		if b.is_inside_tree():
			b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))

## A card grows out of its middle.
static func pop(c: Control) -> void:
	if not c.is_inside_tree():
		return
	c.modulate.a = 0.0
	await c.get_tree().process_frame
	if not is_instance_valid(c):
		return
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2(0.86, 0.86)
	var tween := c.create_tween().set_parallel()
	tween.tween_property(c, "modulate:a", 1.0, 0.18)
	tween.tween_property(c, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Slides in from where `shift` says, by moving both pairs of offsets together.
static func slide(c: Control, shift: Vector2) -> void:
	if not c.is_inside_tree():
		return
	settle(c)
	var rest: Array = [c.offset_left, c.offset_top, c.offset_right, c.offset_bottom]
	c.offset_left = rest[0] + shift.x
	c.offset_right = rest[2] + shift.x
	c.offset_top = rest[1] + shift.y
	c.offset_bottom = rest[3] + shift.y
	c.modulate.a = 0.0
	var tween := c.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for pair: Array in [["offset_left", rest[0]], ["offset_top", rest[1]], ["offset_right", rest[2]], ["offset_bottom", rest[3]]]:
		tween.tween_property(c, pair[0], pair[1], 0.24)
	tween.tween_property(c, "modulate:a", 1.0, 0.18)
	c.set_meta("slide", [tween, rest])

## Finishes a slide at once, before anything else moves the control or starts another.
static func settle(c: Control) -> void:
	if not c.has_meta("slide"):
		return
	var running: Array = c.get_meta("slide")
	running[0].kill()
	c.offset_left = running[1][0]
	c.offset_top = running[1][1]
	c.offset_right = running[1][2]
	c.offset_bottom = running[1][3]
	c.modulate.a = 1.0
	c.remove_meta("slide")

## The rows of a list arrive one after another.
static func cascade(box: Node) -> void:
	if not box.is_inside_tree():
		return
	var i := 0
	for child in box.get_children():
		if child is Control:
			child.modulate.a = 0.0
			child.create_tween().tween_property(child, "modulate:a", 1.0, 0.16).set_delay(minf(i * 0.035, 0.4))
			i += 1
