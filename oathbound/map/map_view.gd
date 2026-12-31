class_name MapView
extends Control
## Drag, pinch and tap. Draws the terrain, the province colours and the town plates.

signal province_tapped(id: int)

const MAX_ZOOM := 2.0
const TAP_SLOP := 16.0

var zoom: float = 0.5
var offset := Vector2.ZERO  # screen position of the map's top left corner
var provinces: Array = []
var plates: Dictionary = {}  # id -> {"text", "colour", "rank"}
var realm_names: Array = []  # [text, map position, size]
var armies: Array = []  # [province, label, colour, mine]

var _sprite: TextureRect
var _overlay: Control
var _ids: Image
var _colours: Image
var _colour_texture: ImageTexture
var _fingers: Dictionary = {}
var _travel: float = 0.0
var _pinched := false
var _placed := false

func _ready() -> void:
	clip_contents = true
	var terrain: Texture2D = load("res://map/terrain.jpg")
	var id_texture: Texture2D = load("res://map/ids.png")
	_ids = id_texture.get_image()
	_colours = Image.create(512, 1, false, Image.FORMAT_RGBA8)
	_colour_texture = ImageTexture.create_from_image(_colours)
	_sprite = TextureRect.new()
	_sprite.texture = terrain
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material_ := ShaderMaterial.new()
	material_.shader = load("res://map/provinces.gdshader")
	material_.set_shader_parameter("ids", id_texture)
	material_.set_shader_parameter("colours", _colour_texture)
	_sprite.material = material_
	add_child(_sprite)
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.draw.connect(_draw_plates)
	add_child(_overlay)
	resized.connect(_apply)

func set_colours(by_province: Dictionary) -> void:
	_colours.fill(Color(0, 0, 0, 0))
	for id: int in by_province:
		_colours.set_pixel(id, 0, by_province[id])
	_colour_texture.update(_colours)
	_overlay.queue_redraw()

func queue_overlay() -> void:
	_overlay.queue_redraw()

func set_selected(id: int) -> void:
	_sprite.material.set_shader_parameter("selected", id)

func _centre_of(id: int) -> Vector2:
	var p: Dictionary = provinces[id - 1]
	return Vector2(p.x, p.y)

func focus(id: int, at_zoom: float = 0.0) -> void:
	if at_zoom > 0.0:
		zoom = at_zoom
	offset = size / 2.0 - _centre_of(id) * zoom
	_placed = true
	_apply()

func screen_of(id: int) -> Vector2:
	return offset + _centre_of(id) * zoom

func to_map(at: Vector2) -> Vector2:
	return (at - offset) / zoom

func province_at(at: Vector2) -> int:
	var p := Vector2i(to_map(at))
	if p.x < 0 or p.y < 0 or p.x >= _ids.get_width() or p.y >= _ids.get_height():
		return 0
	var c := _ids.get_pixelv(p)
	return c.r8 + 256 * c.g8

func zoom_at(at: Vector2, factor: float) -> void:
	var under := to_map(at)
	var least := maxf(size.x / _ids.get_width(), size.y / _ids.get_height())
	zoom = clampf(zoom * factor, least, MAX_ZOOM)
	offset = at - under * zoom
	_apply()

func pan(by: Vector2) -> void:
	offset += by
	_apply()

func tap(at: Vector2) -> void:
	var id := province_at(at)
	if id > 0:
		province_tapped.emit(id)

func _apply() -> void:
	if _ids == null:
		return
	var span := Vector2(_ids.get_size()) * zoom
	offset.x = clampf(offset.x, minf(0.0, size.x - span.x), 0.0)
	offset.y = clampf(offset.y, minf(0.0, size.y - span.y), 0.0)
	_sprite.position = offset
	_sprite.scale = Vector2(zoom, zoom)
	_sprite.material.set_shader_parameter("line_width", clampf(1.4 / zoom, 1.0, 4.0))
	_overlay.queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _fingers.is_empty():
				_travel = 0.0
				_pinched = false
			_fingers[event.index] = event.position
		else:
			_fingers.erase(event.index)
			if _fingers.is_empty() and not _pinched and _travel < TAP_SLOP:
				tap(event.position)
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		var before: Array = _fingers.values()
		_fingers[event.index] = event.position
		var after: Array = _fingers.values()
		if after.size() >= 2:
			_pinched = true
			var old_mid: Vector2 = (before[0] + before[1]) / 2.0
			var new_mid: Vector2 = (after[0] + after[1]) / 2.0
			var old_span: float = before[0].distance_to(before[1])
			pan(new_mid - old_mid)
			if old_span > 10.0:
				zoom_at(new_mid, after[0].distance_to(after[1]) / old_span)
		else:
			_travel += event.relative.length()
			pan(event.relative)
	elif event is InputEventMagnifyGesture:
		zoom_at(event.position, event.factor)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_at(event.position, 1.15)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_at(event.position, 1.0 / 1.15)

func _draw_plates() -> void:
	var font := ThemeDB.fallback_font
	var used: Array[Rect2] = []
	var view := Rect2(Vector2.ZERO, size)
	for entry: Array in realm_names:
		if zoom > 0.9:
			break
		var font_size := int(clampf(entry[2] * zoom * 2.0, 14, 44))
		var text: String = entry[0]
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var at: Vector2 = offset + entry[1] * zoom - Vector2(width / 2.0, 30)
		var box := Rect2(at - Vector2(0, font_size), Vector2(width, font_size * 1.3))
		if view.intersects(box) and not used.any(func(r: Rect2) -> bool: return r.intersects(box)):
			used.append(box)
			_overlay.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color(0, 0, 0, 0.75))
			_overlay.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#fff0cc"))
	var order: Array = plates.keys()
	order.sort_custom(func(a: int, b: int) -> bool:
		return plates[a].rank > plates[b].rank or (plates[a].rank == plates[b].rank and a < b))
	for id: int in order:
		var plate: Dictionary = plates[id]
		if plate.rank < 2 and zoom < 0.75:
			continue
		var centre := screen_of(id)
		if not view.has_point(centre):
			continue
		var width := font.get_string_size(plate.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 20
		var box := Rect2(centre - Vector2(width / 2.0, -4), Vector2(width, 22))
		if used.any(func(r: Rect2) -> bool: return r.intersects(box)):
			continue
		used.append(box)
		_overlay.draw_rect(box, Color("#222c42ee"))
		_overlay.draw_rect(box, Color("#c8a85c"), false, 1.0)
		var shield := PackedVector2Array([centre + Vector2(-9, -16), centre + Vector2(9, -16),
			centre + Vector2(9, -4), centre + Vector2(0, 4), centre + Vector2(-9, -4)])
		_overlay.draw_colored_polygon(shield, plate.colour)
		shield.append(shield[0])
		_overlay.draw_polyline(shield, Color("#d9bd72"), 2.0)
		_overlay.draw_string(font, box.position + Vector2(10, 16), plate.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#f3e8c8"))
	for army: Array in armies:
		var at := screen_of(army[0]) + Vector2(0, -34)
		if view.has_point(at):
			_overlay.draw_circle(at, 17, Color("#f0d070") if army[3] else Color("#201810"))
			_overlay.draw_circle(at, 14, army[2])
			_overlay.draw_string_outline(font, at + Vector2(-18, 32), army[1], HORIZONTAL_ALIGNMENT_CENTER, 36, 14, 6, Color.BLACK)
			_overlay.draw_string(font, at + Vector2(-18, 32), army[1], HORIZONTAL_ALIGNMENT_CENTER, 36, 14, Color.WHITE)
