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

var _layer: Control
var _detail: TextureRect
var _overview: Array[TextureRect] = []
var _tiles: Dictionary = {}  # Vector2i -> TextureRect, only those in view
var _overlay: Control
var _ids: Image
var _tile_ids: Dictionary = {}  # Vector2i -> Image, loaded when first tapped
var _colours: Image
var _colour_texture: ImageTexture
var _world: Dictionary = {}
var _origin := Vector2.ZERO  # map units of the world grid's top left
var _span := Vector2.ZERO  # size of the whole world in map units
var _fingers: Dictionary = {}
var _travel: float = 0.0
var _pinched := false

func setup(info: Dictionary) -> void:
	_world = info.world.duplicate()
	_world.unit = _world.unit_millionths / 1000000.0
	_origin = Vector2(_world.x, _world.y)
	_span = Vector2(_world.width, _world.height) * _world.unit

func _ready() -> void:
	clip_contents = true
	_colours = Image.create(2048, 1, false, Image.FORMAT_RGBA8)
	_colour_texture = ImageTexture.create_from_image(_colours)
	_layer = Control.new()
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_layer)
	var whole: Texture2D = load("res://map/world/overview.jpg")
	var whole_ids: Texture2D = load("res://map/world/overview_ids.png")
	for i in 3:
		var sprite := _sprite(whole, whole_ids, Vector2.ZERO)
		sprite.scale = Vector2.ONE * _world.unit * 4.0
		_overview.append(sprite)
	var id_texture: Texture2D = load("res://map/ids.png")
	_ids = id_texture.get_image()
	_detail = _sprite(load("res://map/terrain.jpg"), id_texture, Vector2.ZERO)
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.draw.connect(_draw_plates)
	add_child(_overlay)
	resized.connect(_apply)

func _sprite(texture: Texture2D, ids: Texture2D, pad: Vector2) -> TextureRect:
	var sprite := TextureRect.new()
	sprite.texture = texture
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = load("res://map/provinces.gdshader")
	look.set_shader_parameter("ids", ids)
	look.set_shader_parameter("colours", _colour_texture)
	look.set_shader_parameter("pad", pad)
	sprite.material = look
	_layer.add_child(sprite)
	return sprite

func _materials() -> Array:
	return _layer.get_children().map(func(c: CanvasItem) -> Material: return c.material)

func set_colours(by_province: Dictionary) -> void:
	_colours.fill(Color(0, 0, 0, 0))
	for id: int in by_province:
		_colours.set_pixel(id, 0, by_province[id])
	_colour_texture.update(_colours)
	_overlay.queue_redraw()

func queue_overlay() -> void:
	_overlay.queue_redraw()

var _selected := 0

func set_selected(id: int) -> void:
	_selected = id
	for look: ShaderMaterial in _materials():
		look.set_shader_parameter("selected", id)

func _centre_of(id: int) -> Vector2:
	var p: Dictionary = provinces[id - 1]
	return Vector2(p.x, p.y)

func focus(id: int, at_zoom: float = 0.0) -> void:
	if at_zoom > 0.0:
		zoom = at_zoom
	offset = size / 2.0 - _centre_of(id) * zoom
	_apply()

## Screen position of a map point, using whichever copy of the world is nearest the middle.
func _screen(at: Vector2) -> Vector2:
	var out := offset + at * zoom
	var around := _span.x * zoom
	out.x = size.x / 2.0 + wrapf(out.x - size.x / 2.0, -around / 2.0, around / 2.0)
	return out

func screen_of(id: int) -> Vector2:
	return _screen(_centre_of(id))

func to_map(at: Vector2) -> Vector2:
	var out := (at - offset) / zoom
	out.x = wrapf(out.x, _origin.x, _origin.x + _span.x)
	return out

func province_at(at: Vector2) -> int:
	var u := to_map(at)
	var c: Color
	if Rect2(Vector2.ZERO, _ids.get_size()).has_point(u):
		c = _ids.get_pixelv(Vector2i(u.floor()))
	else:
		var local: Vector2 = (u - _origin) / _world.unit
		if local.y < 0 or local.y >= _world.height:
			return 0
		var tile := Vector2i((local / _world.tile).floor())
		if not _tile_ids.has(tile):
			var path := "res://map/world/i_%d_%d.png" % [tile.x, tile.y]
			_tile_ids[tile] = load(path).get_image() if ResourceLoader.exists(path) else null
		if _tile_ids[tile] == null:
			return 0
		c = _tile_ids[tile].get_pixelv(Vector2i((local - Vector2(tile) * _world.tile).floor()) + Vector2i(_world.pad, _world.pad))
	return c.r8 + 256 * c.g8

func least_zoom() -> float:
	return maxf(size.x / _span.x, size.y / _span.y)

func zoom_at(at: Vector2, factor: float) -> void:
	var under := (at - offset) / zoom
	zoom = clampf(zoom * factor, least_zoom(), MAX_ZOOM)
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
	if _ids == null or size.x < 1:
		return
	offset.x = wrapf(offset.x, -_span.x * zoom, 0.0)
	offset.y = clampf(offset.y, size.y - (_origin.y + _span.y) * zoom, -_origin.y * zoom)
	_layer.position = offset
	_layer.scale = Vector2(zoom, zoom)
	var view_left := -offset.x / zoom
	var view_right := view_left + size.x / zoom
	# The overview always lies underneath, in as many copies as the view needs.
	var first: float = floor((view_left - _origin.x) / _span.x)
	for i in 3:
		_overview[i].position = _origin + Vector2((first + i - 0.0) * _span.x, 0)
	_detail.position = Vector2(_wrapped(0.0, _ids.get_width(), view_left), 0)
	_update_tiles(view_left, view_right)
	for look: ShaderMaterial in _materials():
		look.set_shader_parameter("line_width", 1.0)
	_detail.material.set_shader_parameter("line_width", clampf(1.4 / zoom, 1.0, 4.0))
	_overlay.queue_redraw()

## The copy of a strip starting at left that can reach into the view.
func _wrapped(left: float, width: float, view_left: float) -> float:
	return left + ceil((view_left - left - width) / _span.x) * _span.x

func _update_tiles(view_left: float, view_right: float) -> void:
	var wanted: Dictionary = {}
	# Full tiles only once the overview would look soft.
	if zoom * _world.unit > 0.4:
		var side: float = _world.tile * _world.unit
		var top := -offset.y / zoom
		var bottom := top + size.y / zoom
		var rows := int(_world.height / _world.tile)
		for row in range(maxi(0, int((top - _origin.y) / side)), mini(rows, int((bottom - _origin.y) / side) + 1)):
			for col in int(_world.width / _world.tile):
				var x := _wrapped(_origin.x + col * side, side, view_left)
				if x < view_right:
					wanted[Vector2i(col, row)] = Vector2(x, _origin.y + row * side)
	for key: Vector2i in _tiles.keys():
		if not wanted.has(key):
			_tiles[key].queue_free()
			_layer.remove_child(_tiles[key])
			_tiles.erase(key)
	for key: Vector2i in wanted:
		if not _tiles.has(key):
			var ids_path := "res://map/world/i_%d_%d.png" % [key.x, key.y]
			var whole: float = _world.tile + 2 * _world.pad
			var sprite := _sprite(load("res://map/world/t_%d_%d.jpg" % [key.x, key.y]),
				load(ids_path) if ResourceLoader.exists(ids_path) else null,
				Vector2.ONE * (_world.pad / whole))
			sprite.scale = Vector2.ONE * _world.unit
			sprite.material.set_shader_parameter("selected", _selected)
			_layer.move_child(_detail, -1)
			_tiles[key] = sprite
		_tiles[key].position = wanted[key] - Vector2.ONE * _world.pad * _world.unit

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
		var at: Vector2 = _screen(entry[1]) - Vector2(width / 2.0, 30)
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
		if zoom < 0.16 or (plate.rank < 2 and zoom < 0.75):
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
