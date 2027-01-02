class_name Chart
extends Control
## A small line of one number over the years.

var values: Array = []
var colour := Color.WHITE

func _init() -> void:
	custom_minimum_size = Vector2(0, 70)
	mouse_filter = Control.MOUSE_FILTER_PASS

func _draw() -> void:
	if values.size() < 2:
		return
	var low: int = mini(0, values.min())
	var high: int = maxi(low + 1, values.max())
	var points := PackedVector2Array()
	for i in values.size():
		points.append(Vector2(size.x * i / (values.size() - 1), size.y - 3 - (size.y - 6) * float(values[i] - low) / (high - low)))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.25))
	draw_polyline(points, colour, 2.5, true)
