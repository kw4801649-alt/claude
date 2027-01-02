class_name MapView
extends Control
## Drag, pinch and tap. Draws the terrain, the province colours and the town plates.

signal province_tapped(id: int)

const MAX_ZOOM := 5.0
const TAP_SLOP := 16.0

var zoom: float = 0.5
var offset := Vector2.ZERO  # screen position of the map's top left corner
var provinces: Array = []
var plates: Dictionary = {}  # id -> {"text", "colour", "rank"}
var realm_names: Array = []  # [text, map position, size]
var armies: Array = []  # [province, label, colour, mine, next province, part of the way there, besieging]
var routes: Array = []  # [[province ids from the army to its goal], days, mine]

var _layer: Control
var _detail: TextureRect
var _overview: Array[TextureRect] = []
var _levels: Array[Dictionary] = []  # sharper pictures, loaded only where in view
var _overlay: Control
var _moving: Control  # armies and routes, redrawn every frame
var _time := 0.0
var _flight: Tween
var _zoom_to := 0.0  # a zoom being eased towards, or 0
var _zoom_point := Vector2.ZERO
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
var _fling := Vector2.ZERO  # screen pixels a second, after a flick
var _trail: Array = []  # [msec, position] of the finger over the last tenth of a second
var _last_tap := 0
var _last_tap_at := Vector2.ZERO
var _europe: Dictionary = {}
var _waiting := false  # a tile is still being read

func setup(info: Dictionary) -> void:
	_world = info.world.duplicate()
	_world.unit = _world.unit_millionths / 1000000.0
	_europe = info.europe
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
		var sprite := _sprite(_layer, whole, whole_ids)
		sprite.scale = Vector2.ONE * _world.unit * 4.0
		_overview.append(sprite)
	var side: int = _world.tile
	var cols: int = _world.width / side
	var rows: int = _world.height / side
	# Coarse to sharp, so each draws over the last. Europe's own pictures go over the world's.
	_add_level("res://map/world/t_%d_%d.jpg", _world.unit, _origin, cols, rows, true)
	_add_level("res://map/hi/%d_%d.jpg", _world.unit / 2.0, _origin, cols * 2, rows * 2, true)
	var id_texture: Texture2D = load("res://map/ids.png")
	_ids = id_texture.get_image()
	var terrain: Texture2D = load("res://map/terrain.jpg")
	_detail = _sprite(_layer, terrain, id_texture)
	_add_level("res://map/europe/%d_%d.jpg", 0.5, Vector2.ZERO, _europe.cols, _europe.rows, false)
	# The closest level, with fields and towns: twice as fine again.
	_add_level("res://map/fine/%d_%d.jpg", 0.25, Vector2.ZERO, _europe.cols * 2, _europe.rows * 2, false)
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.draw.connect(_draw_plates)
	add_child(_overlay)
	_moving = Control.new()
	_moving.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_moving.set_anchors_preset(Control.PRESET_FULL_RECT)
	_moving.draw.connect(_draw_moving)
	add_child(_moving)
	resized.connect(_apply)

func _add_level(path: String, unit: float, origin: Vector2, cols: int, rows: int, wraps: bool) -> void:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(holder)
	_levels.append({"path": path, "unit": unit, "origin": origin, "cols": cols, "rows": rows, "wraps": wraps,
		"holder": holder, "tiles": {}, "ready": {}})

func _sprite(parent: Node, texture: Texture2D, ids: Texture2D) -> TextureRect:
	var sprite := TextureRect.new()
	sprite.texture = texture
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = load("res://map/provinces.gdshader")
	look.set_shader_parameter("ids", ids)
	look.set_shader_parameter("colours", _colour_texture)
	look.set_shader_parameter("selected", _selected)
	sprite.material = look
	parent.add_child(sprite)
	return sprite

func _materials() -> Array:
	return _layer.find_children("*", "TextureRect", true, false).map(
		func(c: CanvasItem) -> Material: return c.material)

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

## Glides across to a county instead of jumping there.
func fly_to(id: int, at_zoom: float = 0.0) -> void:
	var goal_zoom := at_zoom if at_zoom > 0.0 else zoom
	var goal := _centre_of(id)
	var start := (size / 2.0 - offset) / zoom
	start.x = goal.x + wrapf(start.x - goal.x, -_span.x / 2.0, _span.x / 2.0)  # the short way round
	var start_zoom := zoom
	if _flight != null:
		_flight.kill()
	if not is_inside_tree():
		focus(id, at_zoom)
		return
	_fling = Vector2.ZERO
	_flight = create_tween()
	_flight.tween_method(func(t: float) -> void:
		zoom = start_zoom * pow(goal_zoom / start_zoom, t)
		offset = size / 2.0 - start.lerp(goal, t) * zoom
		_apply(), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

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
	# An army's marker floats above its county, so it is looked for first.
	var id := 0
	for army: Array in armies:
		if at.distance_to(_army_spot(army)) < 28.0:
			id = army[0]
	if id == 0:
		id = province_at(at)
	if id > 0:
		province_tapped.emit(id)

## A tap, or the second of two quick ones, which zooms in instead.
func _finger_tap(at: Vector2) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_tap < 300 and at.distance_to(_last_tap_at) < 40.0:
		_last_tap = 0
		_zoom_to = clampf(zoom * 1.8, least_zoom(), MAX_ZOOM)
		_zoom_point = at
		return
	_last_tap = now
	_last_tap_at = at
	tap(at)

## How fast the finger was going as it left, or nothing if it had stopped first.
func _flick_speed() -> Vector2:
	if _trail.size() < 2 or Time.get_ticks_msec() - _trail[-1][0] > 80:
		return Vector2.ZERO
	var seconds: float = maxf(0.016, (_trail[-1][0] - _trail[0][0]) / 1000.0)
	return ((_trail[-1][1] - _trail[0][1]) / seconds).limit_length(5000.0)

## The map coasts on after a flick and settles.
func _process(delta: float) -> void:
	if _waiting:
		_waiting = false
		_apply()
	_time += delta
	if not armies.is_empty() or not routes.is_empty():
		_moving.queue_redraw()
	if _zoom_to > 0.0:
		var next := lerpf(zoom, _zoom_to, 1.0 - exp(-14.0 * delta))
		if absf(next - _zoom_to) < 0.005:
			next = _zoom_to
			_zoom_to = 0.0
		zoom_at(_zoom_point, next / zoom)
	if _fling == Vector2.ZERO or not _fingers.is_empty():
		return
	pan(_fling * delta)
	_fling *= exp(-5.0 * delta)
	if _fling.length() < 25.0:
		_fling = Vector2.ZERO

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
		_overview[i].position = _origin + Vector2((first + i) * _span.x, 0)
	_detail.position = Vector2(_wrapped(0.0, _ids.get_width(), view_left), 0)
	for level: Dictionary in _levels:
		_update_level(level, view_left, view_right)
	_overlay.queue_redraw()

## The copy of a strip starting at left that can reach into the view.
func _wrapped(left: float, width: float, view_left: float) -> float:
	return left + ceil((view_left - left - width) / _span.x) * _span.x

func _update_level(level: Dictionary, view_left: float, view_right: float) -> void:
	var wanted: Dictionary = {}
	# A level is only worth loading once the one below it would look soft.
	if zoom * level.unit > 0.55:
		var side: float = _world.tile * level.unit
		var origin: Vector2 = level.origin
		var top := -offset.y / zoom
		var bottom := top + size.y / zoom
		for row in range(maxi(0, int((top - origin.y) / side)), mini(level.rows, int((bottom - origin.y) / side) + 1)):
			for col: int in level.cols:
				var x := origin.x + col * side
				if level.wraps:
					x = _wrapped(x, side, view_left)
				else:
					x = _wrapped(0.0, _ids.get_width(), view_left) + col * side
				if x < view_right and x + side > view_left:
					wanted[Vector2i(col, row)] = Vector2(x, origin.y + row * side)
	var tiles: Dictionary = level.tiles
	for key: Vector2i in tiles.keys():
		if not wanted.has(key):
			tiles[key].queue_free()
			level.holder.remove_child(tiles[key])
			tiles.erase(key)
	for key: Vector2i in wanted:
		if not tiles.has(key):
			var sprite := _tile(level, key)
			if sprite == null:
				continue  # open sea: the level below shows through
			tiles[key] = sprite
		tiles[key].position = wanted[key] - Vector2.ONE * _world.pad * level.unit

func _tile(level: Dictionary, key: Vector2i) -> TextureRect:
	var path: String = level.path % [key.x, key.y]
	if not ResourceLoader.exists(path):
		return null
	# The finest pictures are read in the background so that panning does not stutter.
	if level.unit < 0.3:
		match ResourceLoader.load_threaded_get_status(path):
			ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				if not ResourceLoader.has_cached(path):
					ResourceLoader.load_threaded_request(path)
					_waiting = true
					return null
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				_waiting = true
				return null
			ResourceLoader.THREAD_LOAD_LOADED:
				level.ready[path] = ResourceLoader.load_threaded_get(path)
	var side: float = _world.tile
	var pad: float = _world.pad
	var whole := side + 2 * pad
	var ids: Texture2D
	var rect := Vector4(0, 0, 1, 1)
	if level.path.begins_with("res://map/europe") or level.path.begins_with("res://map/fine"):
		ids = load("res://map/ids.png")
		var full := Vector2(_ids.get_size())
		var unit: float = level.unit
		var corner := (Vector2(key) * side - Vector2.ONE * pad) * unit
		rect = Vector4(corner.x / full.x, corner.y / full.y, whole * unit / full.x, whole * unit / full.y)
	else:
		# World levels keep ids at the middle level; a sharp tile is a quarter of a middle one.
		var sharp: bool = level.path.begins_with("res://map/hi")
		var parent := key / 2 if sharp else key
		var ids_path := "res://map/world/i_%d_%d.png" % [parent.x, parent.y]
		ids = load(ids_path) if ResourceLoader.exists(ids_path) else null
		if sharp:
			var quarter := key - parent * 2
			var from := (Vector2.ONE * pad + Vector2(quarter) * side / 2.0 - Vector2.ONE * pad / 2.0) / whole
			rect = Vector4(from.x, from.y, 0.5, 0.5)
	var sprite := _sprite(level.holder, level.ready.get(path, null) if level.ready.has(path) else load(path), ids)
	level.ready.erase(path)
	sprite.scale = Vector2.ONE * level.unit
	sprite.material.set_shader_parameter("pad", Vector2.ONE * (pad / whole))
	sprite.material.set_shader_parameter("ids_rect", rect)
	return sprite

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _flight != null:
				_flight.kill()
			_zoom_to = 0.0
			if _fingers.is_empty():
				_travel = 0.0
				_pinched = false
				# A touch on a coasting map only stops it.
				if _fling.length() > 80.0:
					_travel = TAP_SLOP
				_fling = Vector2.ZERO
				_trail = [[Time.get_ticks_msec(), event.position]]
			_fingers[event.index] = event.position
		else:
			_fingers.erase(event.index)
			if _fingers.is_empty():
				_fling = Vector2.ZERO if _pinched or _travel < TAP_SLOP else _flick_speed()
				if not _pinched and _travel < TAP_SLOP:
					_finger_tap(event.position)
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
			_trail.append([Time.get_ticks_msec(), event.position])
			while _trail.size() > 2 and _trail[-1][0] - _trail[1][0] > 100:
				_trail.pop_front()
	elif event is InputEventMagnifyGesture:
		zoom_at(event.position, event.factor)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_at(event.position, 1.15)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_at(event.position, 1.0 / 1.15)

func _draw_route(route: Array, font: Font) -> void:
	var colour := Color("#ffd860") if route[2] else Color("#c8402c")
	var around := _span.x * zoom
	var from := screen_of(route[0][0])
	var offset_ := fmod(_time * 32.0, 24.0)  # dashes that walk towards the goal
	for i in range(1, route[0].size()):
		var to := screen_of(route[0][i])
		if absf(to.x - from.x) < around / 2.0:  # not the long way round the world
			_moving.draw_line(from, to, Color(0.08, 0.05, 0.02, 0.75), 7.0, true)
			var length := from.distance_to(to)
			var along := (to - from) / maxf(length, 0.001)
			var d := offset_ - 24.0
			while d < length:
				if d + 14.0 > 0.0:
					_moving.draw_line(from + along * maxf(d, 0.0), from + along * minf(d + 14.0, length), colour, 3.5, true)
				d += 24.0
		from = to
	_moving.draw_circle(from, 7 + 2.0 * sin(_time * 5.0), Color("#140d04"))
	_moving.draw_circle(from, 4.5 + 2.0 * sin(_time * 5.0), colour)
	if route[2]:
		var text := "%d days" % route[1]
		_moving.draw_string_outline(font, from + Vector2(-40, 36), text, HORIZONTAL_ALIGNMENT_CENTER, 80, 16, 6, Color.BLACK)
		_moving.draw_string(font, from + Vector2(-40, 36), text, HORIZONTAL_ALIGNMENT_CENTER, 80, 16, Color("#ffe8a0"))

## Where an army's marker is now: part of the way to the next county if it is marching.
func _army_spot(army: Array) -> Vector2:
	var at := screen_of(army[0])
	if army.size() > 4 and army[4] > 0:
		var to := screen_of(army[4])
		if absf(to.x - at.x) < _span.x * zoom / 2.0:
			at = at.lerp(to, army[5])
	return at + Vector2(0, -34)

func _draw_moving() -> void:
	var font := Style.font(true)
	var view := Rect2(Vector2(-60, -60), size + Vector2(120, 120))
	for route: Array in routes:
		_draw_route(route, font)
	for army: Array in armies:
		var at := _army_spot(army)
		if not view.has_point(at):
			continue
		var marching: bool = army.size() > 4 and army[4] > 0
		var lift := absf(sin(_time * 7.0)) * -5.0 if marching else sin(_time * 2.0 + army[0]) * 1.5
		_moving.draw_circle(at + Vector2(0, 15), 10, Color(0, 0, 0, 0.35))
		if army.size() > 6 and army[6]:
			# Rings spreading from a siege.
			for k in 2:
				var ring := fmod(_time * 0.8 + k * 0.5, 1.0)
				_moving.draw_arc(at, 18 + ring * 22, 0, TAU, 32, Color(1.0, 0.45, 0.2, 1.0 - ring), 3.0, true)
		var body := at + Vector2(0, lift)
		_moving.draw_circle(body, 17, Color("#f0d070") if army[3] else Color("#201810"))
		_moving.draw_circle(body, 14, army[2])
		# A pennant that stirs in the wind.
		var tip := body + Vector2(22 + sin(_time * 6.0 + army[0]) * 3.0, -24 + sin(_time * 4.0) * 2.0)
		_moving.draw_line(body + Vector2(0, -12), body + Vector2(0, -34), Color("#2a1f10"), 2.5, true)
		_moving.draw_colored_polygon(PackedVector2Array([body + Vector2(0, -34), tip, body + Vector2(0, -20)]), army[2].lightened(0.25))
		_moving.draw_string_outline(font, at + Vector2(-18, 32), army[1], HORIZONTAL_ALIGNMENT_CENTER, 36, 14, 6, Color.BLACK)
		_moving.draw_string(font, at + Vector2(-18, 32), army[1], HORIZONTAL_ALIGNMENT_CENTER, 36, 14, Color.WHITE)

func _draw_keep(at: Vector2, scale_: float) -> void:
	var wall := PackedVector2Array()
	for p: Vector2 in [Vector2(-8, 5), Vector2(-8, -6), Vector2(-5, -6), Vector2(-5, -3), Vector2(-2, -3), Vector2(-2, -9),
			Vector2(2, -9), Vector2(2, -3), Vector2(5, -3), Vector2(5, -6), Vector2(8, -6), Vector2(8, 5)]:
		wall.append(at + p * scale_)
	_overlay.draw_colored_polygon(wall, Color("#d8cba6"))
	wall.append(wall[0])
	_overlay.draw_polyline(wall, Color("#2a1f10"), 1.5, true)
	_overlay.draw_rect(Rect2(at + Vector2(-2, 0) * scale_, Vector2(4, 5) * scale_), Color("#2a1f10"))

func _draw_plates() -> void:
	var font := Style.font(true)
	var display := Style.font(false, true)
	var used: Array[Rect2] = []
	var view := Rect2(Vector2.ZERO, size)
	for entry: Array in realm_names:
		if zoom > 0.9:
			break
		var font_size := int(clampf(entry[2] * zoom * 2.0, 14, 40))
		var text: String = entry[0]
		var width := display.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var at: Vector2 = _screen(entry[1]) - Vector2(width / 2.0, 30)
		var box := Rect2(at - Vector2(0, font_size), Vector2(width, font_size * 1.3))
		if view.intersects(box) and not used.any(func(r: Rect2) -> bool: return r.intersects(box)):
			used.append(box)
			_overlay.draw_string_outline(display, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 7, Color(0.08, 0.05, 0.02, 0.85))
			_overlay.draw_string(display, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#f6e6b8"))
	var order: Array = plates.keys()
	order.sort_custom(func(a: int, b: int) -> bool:
		return plates[a].rank > plates[b].rank or (plates[a].rank == plates[b].rank and a < b))
	for id: int in order:
		if zoom < 0.16:
			break
		var plate: Dictionary = plates[id]
		var centre := screen_of(id)
		if not view.has_point(centre):
			continue
		var named: bool = plate.rank >= 2 or zoom >= 0.7
		if named:
			var width := font.get_string_size(plate.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 18
			var box := Rect2(centre - Vector2(width / 2.0, -5), Vector2(width, 22))
			if not used.any(func(r: Rect2) -> bool: return r.intersects(box)):
				used.append(box)
				_overlay.draw_rect(box, Color("#161b28e6"))
				_overlay.draw_rect(box, Color("#b99a55"), false, 1.0)
				_overlay.draw_string(font, box.position + Vector2(9, 16), plate.text,
					HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#f0e4c2"))
				_overlay.draw_texture_rect(plate.arms, Rect2(centre + Vector2(-12, -23), Vector2(24, 27)), false)
				continue
		if zoom >= 0.55:
			_draw_keep(centre, clampf(zoom * 0.7, 0.6, 1.1))
