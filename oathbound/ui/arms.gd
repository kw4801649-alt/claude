class_name Arms
extends RefCounted
## Banners of our own devising for every title: a field, a division and a charge, fixed by its id.
## (Real heraldry hardly existed in 1066; these only help tell realms apart.)

const METALS: Array[String] = ["#e8c45c", "#e9e4d6"]
const TINCTURES: Array[String] = ["#a32b22", "#1f4a86", "#2f6b3f", "#2a2622", "#6b3a72", "#8a4b1f"]

const CHARGES: Array[String] = [
	"<path d='M32 14l5 12h13l-10 8 4 13-12-8-12 8 4-13-10-8h13z'/>",
	"<path d='M40 15a19 19 0 1 0 9 30 15 15 0 1 1-9-30z'/>",
	"<path d='M26 14h12v12h12v12H38v16H26V38H14V26h12z'/>",
	"<circle cx='32' cy='32' r='14'/>",
	"<path d='M32 10l16 22-16 22-16-22z'/>",
	"<path d='M32 9c6 7 7 14 3 21 6-7 13-6 14 1 0 6-6 8-10 4 2 6 1 8-1 10h4v5H22v-5h4c-2-2-3-4-1-10-4 4-10 2-10-4 1-7 8-8 14-1-4-7-3-14 3-21z'/>",
	"<path d='M12 20l12 8 8-16 8 16 12-8-5 30H17z'/>",
	"<path d='M32 12l4 14 16-10-6 18 8 4-16 4 4 14-10-9-10 9 4-14-16-4 8-4-6-18 16 10z'/>",
	"<path d='M14 46l18-34 18 34h-9l-9-18-9 18z'/>",
	"<path d='M18 14h8v8h12v-8h8v16h-4v24H22V30h-4z'/>",
]

static var cache: Dictionary = {}

static func of(title_id: int, colour: String = "") -> Texture2D:
	var key := "%d/%s" % [title_id, colour]
	if not cache.has(key):
		var image := Image.new()
		image.load_svg_from_string(svg(title_id, colour), 1.0)
		cache[key] = ImageTexture.create_from_image(image)
	return cache[key]

static func svg(title_id: int, colour: String) -> String:
	var seed := absi(hash(title_id * 2654435761))
	var field: String = TINCTURES[seed % TINCTURES.size()]
	if colour != "":
		field = "#" + Color(colour).darkened(0.18).to_html(false)
	var metal: String = METALS[(seed >> 5) % 2]
	var second: String = TINCTURES[(seed >> 8) % TINCTURES.size()]
	var division: String = ["", "<path d='M32 0h32v72H32z'/>", "<path d='M0 36h64v36H0z'/>",
		"<path d='M32 0h32v36H32z M0 36h32v36H0z'/>", "<path d='M0 0h18l46 54v18H46L0 18z'/>",
		"<path d='M0 60L32 32l32 28v12L32 46 0 72z'/>"][(seed >> 11) % 6]
	var shield := "M4 4h56v32c0 18-14 28-28 33C18 64 4 54 4 36z"
	return ("<svg xmlns='http://www.w3.org/2000/svg' width='64' height='72' viewBox='0 0 64 72'>"
		+ "<defs><clipPath id='s'><path d='%s'/></clipPath><linearGradient id='l' x1='0' y1='0' x2='1' y2='1'>" % shield
		+ "<stop offset='0' stop-color='#fff' stop-opacity='.28'/><stop offset='.5' stop-color='#fff' stop-opacity='0'/>"
		+ "<stop offset='1' stop-color='#000' stop-opacity='.35'/></linearGradient></defs>"
		+ "<g clip-path='url(#s)'><rect width='64' height='72' fill='%s'/><g fill='%s'>%s</g>" % [field, second, division]
		+ "<g fill='%s' stroke='#241a0c' stroke-width='1.6'>%s</g>" % [metal, CHARGES[(seed >> 15) % CHARGES.size()]]
		+ "<rect width='64' height='72' fill='url(#l)'/></g>"
		+ "<path d='%s' fill='none' stroke='#d9b96c' stroke-width='3'/></svg>" % shield)
