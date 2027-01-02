class_name Style
extends RefCounted
## The look: colours, fonts, carved frames and our own icons.

const INK := Color("#141a26")
const VELLUM := Color("#ece0c2")
const FADED := Color("#a9a08a")
const GILT := Color("#d9b96c")
const RUBRIC := Color("#c4563f")
const LEAF := Color("#8fbf8a")

## Line drawings on a 32 x 32 grid.
const ICONS := {
	"Person": "<circle cx='16' cy='10' r='6'/><path d='M5 29c1-9 6-11 11-11s10 2 11 11z'/>",
	"Realm": "<path d='M4 28V12h4v3h3v-7h3v3h4V8h3v7h3v-3h4v16z M13 28v-7h6v7'/>",
	"War": "<path d='M6 4l3 0 16 18-3 3L6 7z M26 4l-3 0L7 22l3 3L26 7z M5 24l6 5 M27 24l-6 5'/>",
	"Court": "<path d='M5 24l-1-15 7 6 5-10 5 10 7-6-1 15z M6 28h20'/>",
	"Others": "<circle cx='10' cy='11' r='5'/><circle cx='23' cy='12' r='4'/><path d='M2 28c1-8 4-10 8-10s7 2 8 10z M18 19c6-2 11 1 12 8h-10'/>",
	"Plots": "<path d='M16 3l4 6-1 13h-6L12 9z M8 22h16 M16 22v7'/>",
	"Life": "<path d='M16 29V17 M16 3a9 9 0 0 0-8 12 7 7 0 0 0 8 8 7 7 0 0 0 8-8 9 9 0 0 0-8-12z M16 17l-4-4 M16 14l4-4'/>",
	"Faith": "<path d='M16 3c2 6 9 9 9 17a9 9 0 0 1-18 0c0-5 3-7 4-10 2 2 2 4 2 5 3-3 4-7 3-12z'/>",
	"Ledger": "<path d='M16 8C12 5 7 5 3 6v20c4-1 9-1 13 2 4-3 9-3 13-2V6c-4-1-9-1-13 2z M16 8v20'/>",
	"Decide": "<path d='M9 4h17v19a5 5 0 0 1-5 5H8a4 4 0 0 0 3-4V8a4 4 0 0 0-6-2 M15 11h7 M15 16h7'/>",
	"Find": "<circle cx='13' cy='13' r='9'/><path d='M20 20l9 9'/>",
	"Menu": "<circle cx='16' cy='16' r='5'/><path d='M16 2v6 M16 24v6 M2 16h6 M24 16h6 M6 6l4 4 M22 22l4 4 M26 6l-4 4 M10 22l-4 4'/>",
	"Chronicle": "<path d='M27 4C17 6 9 13 8 24l-3 5 M8 24c9 1 15-6 19-20 M13 19h8'/>",
	"close": "<path d='M8 8l16 16 M24 8L8 24'/>",
	"pause": "<path d='M11 6v20 M21 6v20'/>",
	"gold": "<ellipse cx='16' cy='9' rx='10' ry='4'/><path d='M6 9v7c0 5 20 5 20 0V9 M6 16v7c0 5 20 5 20 0v-7'/>",
	"prestige": "<path d='M16 29C6 26 3 16 6 5 M16 29c10-3 13-13 10-24 M7 11l5 3 M7 18l6 2 M25 11l-5 3 M25 18l-6 2'/>",
	"piety": "<path d='M16 3v26 M8 11h16 M10 29h12'/><circle cx='16' cy='11' r='6'/>",
	"play": "<path d='M9 5l18 11-18 11z'/>",
	"Army": "<path d='M6 4l18 18 M26 4L8 22 M5 20l7 7 M27 20l-7 7 M8 24l-4 4 M24 24l4 4'/>",
	"Politics": "<path d='M16 4v24 M8 28h16 M4 8h24 M4 8l-2 9c2 3 6 3 8 0l-2-9 M28 8l-2 9c-2 0-2 0 0 0l2 0 M24 8l-2 9c2 3 6 3 8 0l-2-9'/>",
	"Family": "<circle cx='10' cy='9' r='4'/><circle cx='22' cy='9' r='4'/><circle cx='16' cy='20' r='3'/><path d='M3 22c0-9 14-9 13 0 M16 22c0-9 13-9 13 0 M10 30c0-8 12-8 12 0'/>",
	"Learning": "<path d='M16 8C12 4 6 4 3 6v20c3-2 9-2 13 2 4-4 10-4 13-2V6c-3-2-9-2-13 2z M16 8v20'/>",
	"Order": "<path d='M16 4l10 4v8c0 7-5 10-10 12-5-2-10-5-10-12V8z M11 16l4 4 7-8'/>",
	"Food": "<path d='M16 29V10 M16 12c-5 0-7-3-7-7 5 0 7 3 7 7z M16 12c5 0 7-3 7-7-5 0-7 3-7 7z M16 20c-5 0-7-3-7-7 5 0 7 3 7 7z M16 20c5 0 7-3 7-7-5 0-7 3-7 7z'/>",
	"levies": "<path d='M16 2l5 8-5 5-5-5z M16 15v15 M8 30h16'/>",
	"land": "<path d='M5 29V4 M5 5h21l-5 6 5 6H5'/>",
	"Duchy": "<path d='M8 3h16v18l-8 8-8-8z M8 11h16'/>",
	"Culture": "<path d='M5 6c7 3 15 3 22 0 0 14-4 22-11 22S5 20 5 6z M10 13h4 M18 13h4 M11 20c3 3 7 3 10 0'/>",
	"Terrain": "<path d='M2 27l10-18 6 10 4-6 8 14z'/>",
	"Diplomacy": "<path d='M4 6h10v14l-5 6-5-6zM18 6h10v14l-5 6-5-6z'/>",
	"Opinion": "<path d='M16 28C4 20 2 13 5 8s9-4 11 2c2-6 8-7 11-2s1 12-11 20z'/>",
	"Wealth": "<path d='M4 28h24 M6 28V18h5v10 M14 28V11h5v17 M22 28V5h5v23'/>",
}

static var _cache: Dictionary = {}

static func icon(name: String, size: int = 28, colour: Color = GILT) -> Texture2D:
	var key := "%s/%d/%s" % [name, size, colour.to_html(false)]
	if not _cache.has(key):
		var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='32' height='32' viewBox='0 0 32 32' fill='none' stroke='#%s' stroke-width='2.2' stroke-linecap='round' stroke-linejoin='round'>%s</svg>" % [
			colour.to_html(false), ICONS[name]]
		var image := Image.new()
		image.load_svg_from_string(svg, size / 32.0 * 2.0)
		var texture := ImageTexture.create_from_image(image)
		texture.set_size_override(Vector2i(size, size))
		_cache[key] = texture
	return _cache[key]

static func font(bold: bool = false, display: bool = false) -> Font:
	var key := "font %s %s" % [bold, display]
	if not _cache.has(key):
		var family := "cinzel" if display else "alegreya"
		var weight := 700 if display or bold else 400
		var face := FontVariation.new()
		face.base_font = load("res://ui/fonts/%s-latin-%d-normal.woff2" % [family, weight])
		face.fallbacks = [load("res://ui/fonts/%s-latin-ext-%d-normal.woff2" % [family, weight]), ThemeDB.fallback_font]
		# Lining figures, so columns of numbers sit level.
		face.opentype_features = {"lnum": 1}
		_cache[key] = face
	return _cache[key]

static func box(name: String, margin: int = 12, rim: int = 12) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://ui/art/%s.png" % name)
	s.set_texture_margin_all(rim)
	s.set_content_margin_all(margin)
	return s

static func theme(scale: float) -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = int(17 * scale)
	for state: Array in [["normal", "button"], ["hover", "button"], ["pressed", "button_down"], ["disabled", "button_off"]]:
		for type in ["Button", "OptionButton", "CheckBox"]:
			t.set_stylebox(state[0], type, box(state[1], 9, 9))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", VELLUM)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("#8f8774"))
	t.set_color("font_color", "Label", VELLUM)
	t.set_stylebox("panel", "PanelContainer", box("panel", 14, 16))
	t.set_stylebox("normal", "LineEdit", box("field", 10, 8))
	t.set_stylebox("focus", "LineEdit", StyleBoxEmpty.new())
	t.set_color("font_color", "LineEdit", VELLUM)
	# Rail, speed and map-mode buttons: the disabled one is the chosen one, so it glows.
	for variant: Array in [["Rail", "round", "round_on"], ["Tab", "button", "button_down"]]:
		t.set_type_variation(variant[0], "Button")
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			t.set_stylebox(state, variant[0], box(variant[1] if state in ["normal", "hover"] else variant[2], 6,
				24 if variant[0] == "Rail" else 9))
		t.set_color("font_disabled_color", variant[0], Color("#fff3cf"))
	for part: Array in [["background", "#0d111c"], ["fill", "#c9a23c"]]:
		var strip := StyleBoxFlat.new()
		strip.bg_color = Color(part[1])
		strip.set_corner_radius_all(5)
		if part[0] == "background":
			strip.border_color = Color("#8a6f3a")
			strip.set_border_width_all(1)
		t.set_stylebox(part[0], "ProgressBar", strip)
	t.set_type_variation("Plaque", "PanelContainer")
	t.set_stylebox("panel", "Plaque", box("plaque", 10, 11))
	t.set_type_variation("Parchment", "PanelContainer")
	t.set_stylebox("panel", "Parchment", box("parchment", 26, 16))
	for type in ["AcceptDialog", "ConfirmationDialog"]:
		var inside := StyleBoxEmpty.new()
		inside.set_content_margin_all(18)
		t.set_stylebox("panel", type, inside)
	var frame := box("panel", 0, 16)
	frame.set_expand_margin_all(8)
	frame.expand_margin_top = 44
	t.set_stylebox("embedded_border", "Window", frame)
	t.set_stylebox("embedded_unfocused_border", "Window", frame)
	t.set_font("title_font", "Window", font(false, true))
	t.set_font_size("title_font_size", "Window", int(20 * scale))
	t.set_color("title_color", "Window", GILT)
	t.set_constant("title_height", "Window", 40)
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color("#8a7040")
	grab.set_corner_radius_all(4)
	grab.content_margin_left = 4
	grab.content_margin_right = 4
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", grab)
	t.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	return t
