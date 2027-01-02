class_name Portrait
extends RefCounted
## Original drawn faces, built as SVG. Features pass from parents to children; dress follows
## people, faith and rank; years, strain and war leave their marks. Dress is illustrative.

## Which manner of looks and dress each culture takes. Anything unlisted is "west".
const GROUPS := {
	"Norse": "north", "Castilian": "south", "Italian": "south", "Basque": "south", "Occitan": "south",
	"Greek": "greek", "Armenian": "greek", "Georgian": "greek", "Serbian": "greek", "Bulghar": "greek",
	"Rus": "rus", "Cuman": "steppe", "Khitan": "steppe", "Turkish": "steppe",
	"Arabic": "islam", "Persian": "islam", "Berber": "islam", "Andalusi": "islam", "Kurdish": "islam",
	"Soninke": "africa", "Nubian": "africa", "Ethiopian": "africa", "Kanuri": "africa", "Yoruba": "africa",
	"Swahili": "africa", "Shona": "africa",
	"Rajput": "india", "Bengali": "india", "Kashmiri": "india", "Gujarati": "india", "Hindustani": "india",
	"Kannada": "india", "Odia": "india", "Tamil": "india", "Sinhala": "india",
	"Han": "east", "Korean": "east", "Japanese": "east", "Tangut": "east", "Tibetan": "east", "Uyghur": "east",
	"Bai": "east", "Viet": "east",
	"Burmese": "sea", "Khmer": "sea", "Cham": "sea", "Malay": "sea", "Javanese": "sea",
	"Toltec": "americas", "Maya": "americas", "Mississippian": "americas", "Puebloan": "americas",
	"Chimu": "americas", "Aymara": "americas", "Muisca": "americas",
}
const SKIN := {
	"west": ["#eec1a0", "#e6b491", "#f0c9a8", "#dfa983"], "north": ["#f2cbad", "#edc0a0", "#f4d2b6"],
	"south": ["#d9a57c", "#cf9970", "#e0ae86"], "greek": ["#dcaa82", "#d2a078", "#e4b38e"],
	"rus": ["#eec3a3", "#e4b290", "#f1cdb0"], "steppe": ["#d6a478", "#cb9a6e", "#ddb08a"],
	"islam": ["#c99468", "#bd865c", "#d4a076", "#a8754f"], "africa": ["#6f452c", "#5b3621", "#805236", "#4a2c1b"],
	"india": ["#ad7650", "#9b6742", "#bc845c", "#86593a"], "east": ["#e2b58c", "#d9a97e", "#e9c09a"],
	"sea": ["#bf8a60", "#b07c53", "#c9946a"], "americas": ["#b57a54", "#a66c48", "#c08660"],
}
const FAIR_HAIR: Array[String] = ["#3a2416", "#5a3a20", "#7a5028", "#9a6a30", "#b5572a", "#d0aa62", "#e0c68a", "#2a1c12"]
const DARK_HAIR: Array[String] = ["#16100c", "#221812", "#2e2018", "#1a1210", "#3a281c"]
const CLOTH: Array[String] = ["#8c2a26", "#27497a", "#34583a", "#5e3568", "#7a551c", "#2f5a66", "#55525c", "#7c3a24", "#1f3f52", "#6a1f3a"]
const EYES: Array[String] = ["#3d5f82", "#5b7f8a", "#4f6a3a", "#5a3a22", "#3a2416"]
const SCALE := 1.6
const KEPT := 160

static var cache: Dictionary = {}

static func of(world: World, id: int) -> Texture2D:
	var c: Character = world.characters[id]
	var years := world.age(c)
	var rank := 0
	for t in world.titles_of(id):
		rank = maxi(rank, t.tier)
	var key := "%d/%d/%d/%d/%d" % [id, years / 4, rank, c.death, c.stress / 100]
	if not cache.has(key):
		if cache.size() >= KEPT:
			cache.erase(cache.keys()[0])
		var image := Image.new()
		image.load_svg_from_string(svg(world, c, years, rank), SCALE)
		if not c.is_alive():
			image.convert(Image.FORMAT_LA8)
		cache[key] = ImageTexture.create_from_image(image)
	return cache[key]

## One inherited feature: usually a parent's, otherwise their own.
static func gene(world: World, id: int, slot: int, depth: int = 0) -> int:
	var c: Character = world.characters[id]
	var roll := absi(hash("%d:%d" % [id, slot]))
	if depth < 3 and roll % 8 != 0:
		var parent: int = c.father if (roll >> 5) % 2 == 0 else c.mother
		if parent != 0 and world.characters.has(parent):
			return gene(world, parent, slot, depth + 1)
	return absi(hash("%d:%d:own" % [id, slot]))

static func _tone(hex: String, factor: float) -> String:
	var c := Color(hex)
	return "#" + Color(minf(c.r * factor, 1), minf(c.g * factor, 1), minf(c.b * factor, 1)).to_html(false)

static func _mix(a: String, b: String, t: float) -> String:
	return "#" + Color(a).lerp(Color(b), t).to_html(false)

## A closed outline: a start point, then three points for each curve.
static func _shape(points: Array) -> String:
	var out := "M%.1f %.1f" % [points[0], points[1]]
	for i in range(2, points.size(), 6):
		out += " C%.1f %.1f %.1f %.1f %.1f %.1f" % points.slice(i, i + 6)
	return out + " Z"

static func _path(o: PackedStringArray, d: String, fill: String, extra: String = "") -> void:
	o.append('<path d="%s" fill="%s" %s/>' % [d, fill, extra])

static func _line(o: PackedStringArray, d: String, colour: String, width: float, opacity: float = 1.0) -> void:
	o.append('<path d="%s" stroke="%s" stroke-width="%.2f" stroke-opacity="%.2f" fill="none" stroke-linecap="round" stroke-linejoin="round"/>' % [d, colour, width, opacity])

static func _dot(o: PackedStringArray, x: float, y: float, r: float, fill: String, opacity: float = 1.0) -> void:
	o.append('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s" fill-opacity="%.2f"/>' % [x, y, r, fill, opacity])

static func svg(world: World, c: Character, years: int, rank: int) -> String:
	var g := func(slot: int) -> int: return gene(world, c.id, slot)
	var group: String = GROUPS.get(c.culture, "west")
	var own := absi(hash("%d:dress" % c.id))
	var fem := c.sex == "f"
	var child := years < 13
	var young := years < 22
	var old := years > 52
	var muslim := c.faith in ["Sunni", "Shia"]
	var skin: String = SKIN[group][g.call(1) % SKIN[group].size()]
	var fair := group in ["west", "north", "rus"]
	var hair: String = FAIR_HAIR[g.call(2) % FAIR_HAIR.size()] if fair else DARK_HAIR[g.call(2) % DARK_HAIR.size()]
	var greying := clampf((years - 38) / 28.0, 0.0, 1.0)
	hair = _mix(hair, "#c9c5bc", greying)
	var eye: String = EYES[g.call(3) % EYES.size()] if fair else EYES[3 + g.call(3) % 2]
	var cloth: String = CLOTH[own % CLOTH.size()]
	var trim: String = "#d9b55a" if rank >= Title.DUCHY else "#b8925a" if rank == Title.COUNTY else _tone(cloth, 1.7)

	# The shape of the head.
	var shape: int = g.call(4) % 4
	var hw: float = 45.0 + (g.call(5) % 7) - 3 - (3 if fem else 0) - (4 if child else 0)
	var long: float = [60.0, 58.0, 65.0, 55.0][shape] - (5 if fem else 0) - (10 if child else 0)
	var jaw_w: float = hw * [0.52, 0.72, 0.50, 0.66][shape] * (0.85 if fem else 1.0)
	var cx := 100.0
	var cy: float = 112.0 if child else 106.0
	var top := cy - 60.0 + (6 if child else 0)
	var chin := cy + long

	var o := PackedStringArray()
	o.append('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 240" width="200" height="240">')
	var ground: String = _mix(cloth, "#2a2118", 0.78)
	o.append('<defs>')
	o.append('<radialGradient id="bg" cx=".42" cy=".34" r=".85"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="#17110c"/></radialGradient>' % _tone(ground, 2.1))
	o.append('<radialGradient id="sk" cx=".40" cy=".36" r=".72"><stop offset="0" stop-color="%s"/><stop offset=".55" stop-color="%s"/><stop offset="1" stop-color="%s"/></radialGradient>' % [_tone(skin, 1.08), skin, _tone(skin, .70)])
	o.append('<linearGradient id="cl" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="%s"/><stop offset=".5" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % [_tone(cloth, 1.35), cloth, _tone(cloth, .42)])
	o.append('<linearGradient id="hr" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % [_tone(hair, 1.25), _tone(hair, .68)])
	o.append('<linearGradient id="gd" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#f7e3a0"/><stop offset=".5" stop-color="#d4ab4c"/><stop offset="1" stop-color="#8a6421"/></linearGradient>')
	o.append('</defs>')
	o.append('<rect width="200" height="240" fill="url(#bg)"/>')
	# A woven hanging behind.
	for row in 9:
		for col in 7:
			var x := col * 32 + (16 if row % 2 == 1 else 0)
			var y := row * 30
			if group in ["islam", "greek"]:
				_path(o, "M%d %d l6 6 -6 6 -6 -6z M%d %d h12 M%d %d v12" % [x, y, x - 6, y + 6, x, y], "none", 'stroke="#d9b96c" stroke-opacity=".10" stroke-width="1.2"')
			else:
				_path(o, "M%d %d c5 6 5 10 0 16 c-5 -6 -5 -10 0 -16z" % [x, y], "#d9b96c", 'fill-opacity=".09"')

	var covered := fem and years >= 15 and group in ["west", "south", "rus", "greek", "islam"]
	var long_hair: bool = fem or (group in ["west", "north", "rus"] and g.call(6) % 3 == 0) or (group in ["east", "sea", "americas"])
	# Hair falling behind the shoulders.
	if long_hair and not (group == "islam" and fem):
		var fall := chin + (52 if fem else 22)
		_path(o, "M100 %.0f C%.0f %.0f %.0f %.0f %.0f %.0f L%.0f %.0f C%.0f %.0f %.0f %.0f 100 %.0f Z" % [
			top - 12, cx - hw - 26, top - 4, cx - hw - 10, cy + 30, cx - hw - 20, fall,
			cx + hw + 20, fall, cx + hw + 10, cy + 30, cx + hw + 26, top - 4, top - 12], _tone(hair, .72))
		for i in 7:
			var side := -1 if i % 2 == 0 else 1
			var at := cx + side * (hw + 4 + i * 2)
			_line(o, "M%.0f %.0f q%d 30 %d 62" % [at, cy - 6, side * 7, -side * 2], _tone(hair, 1.1), 1.1, 0.5)

	# Shoulders and garment.
	var sh := 16.0 if child else 8.0 if fem else 0.0
	_path(o, "M%.0f 240 C%.0f 200 %.0f 182 %.0f %.0f L%.0f %.0f C%.0f 182 %.0f 200 %.0f 240 Z" % [
		12 + sh, 18 + sh, 46 + sh, 78.0, chin - 2, 122.0, chin - 2, 154 - sh, 182 - sh, 188 - sh], "url(#cl)")
	for fold: Array in [[34, 58, 0.55], [52, 72, 0.4], [148, 128, 0.55], [166, 142, 0.4], [78, 88, 0.3]]:
		_line(o, "M%d 240 C%d 220 %d 205 %d %.0f" % [fold[0], fold[0] + 4, fold[1] - 4, fold[1], chin + 20], _tone(cloth, .38), 3.4, fold[2])
		_line(o, "M%d 240 C%d 222 %d 208 %d %.0f" % [fold[0] + 5, fold[0] + 9, fold[1] + 1, fold[1] + 4, chin + 24], _tone(cloth, 1.6), 1.2, 0.35)

	var neck := 17.0 if fem or child else 22.0
	_path(o, "M%.0f %.0f C%.0f %.0f %.0f %.0f %.0f %.0f C%.0f %.0f %.0f %.0f %.0f %.0f Z" % [
		cx - neck, cy + 24, cx - neck, cy + 52, cx - neck - 2, chin + 6, cx - neck - 7, chin + 14,
		cx - 8, chin + 30, cx + 8, chin + 30, cx + neck + 7, chin + 14], _tone(skin, .80))
	_path(o, "M%.0f %.0f C%.0f %.0f %.0f %.0f %.0f %.0f L%.0f %.0f Z" % [cx + neck + 2, chin + 6, cx + neck, cy + 52,
		cx + neck, cy + 30, cx + neck, cy + 20, cx - neck, cy + 24], _tone(skin, .80))
	_path(o, "M%.0f %.0f Q100 %.0f %.0f %.0f Q100 %.0f %.0f %.0f Z" % [cx - neck, chin - 12, chin + 14, cx + neck, chin - 12, chin - 2, cx - neck, chin - 12], _tone(skin, .58), 'fill-opacity=".55"')

	# Neckline by manner.
	var nl := chin + 12
	match group:
		"greek", "islam", "east", "steppe":
			# A crossed or banded robe.
			_path(o, "M%.0f %.0f L100 %.0f L%.0f %.0f L%.0f %.0f L100 %.0f L%.0f %.0f Z" % [cx - neck - 12, nl, nl + 40,
				cx + neck + 12, nl, cx + neck + 24, nl + 4, nl + 58, cx - neck - 24, nl + 4], trim)
			for i in 6:
				var t := i / 6.0
				_dot(o, cx - neck - 14 + t * (neck + 14), nl + 5 + t * 41, 2.2, _tone(cloth, .6))
				_dot(o, cx + neck + 14 - t * (neck + 14), nl + 5 + t * 41, 2.2, _tone(cloth, .6))
		_:
			# A round neck with a stitched band.
			_line(o, "M%.0f %.0f Q100 %.0f %.0f %.0f" % [cx - neck - 10, nl - 2, nl + 34, cx + neck + 10, nl - 2], trim, 9.0)
			_line(o, "M%.0f %.0f Q100 %.0f %.0f %.0f" % [cx - neck - 10, nl - 2, nl + 34, cx + neck + 10, nl - 2], _tone(cloth, .55), 1.4, 0.9)
			for i in 9:
				var t := (i + 0.5) / 9.0
				var x := cx - neck - 10 + t * (2 * neck + 20)
				var y := nl - 2 + 4 * t * (1 - t) * 18
				_dot(o, x, y, 1.6, "#f1e2b0" if i % 2 == 0 else "#8c2a26")
	var armoured: bool = not fem and not child and c.skills.war >= 13 and group not in ["east", "sea", "americas"]
	if armoured:
		# A mail collar under the tunic's neck.
		var mail := "M%.0f %.0f C%.0f %.0f %.0f %.0f 100 %.0f C%.0f %.0f %.0f %.0f %.0f %.0f L%.0f %.0f Q100 %.0f %.0f %.0f Z" % [
			cx - neck - 22, chin + 14, cx - neck - 10, chin + 40, cx - 16, chin + 52, chin + 52,
			cx + 16, chin + 52, cx + neck + 10, chin + 40, cx + neck + 22, chin + 14, cx + neck + 4, chin + 2, chin + 24, cx - neck - 4, chin + 2]
		_path(o, mail, "#5d6066")
		for row in 7:
			var half := neck + 18 - row * 3.5
			for i in int(half / 2.6):
				var x := cx - half + i * 5.4 + (2.7 if row % 2 == 1 else 0.0)
				var t := (x - cx) / (neck + 22)
				o.append('<circle cx="%.1f" cy="%.1f" r="2.4" fill="none" stroke="#c3c7ce" stroke-width=".8" stroke-opacity=".8"/>' % [x, chin + 12 + row * 5.6 + (1 - t * t) * 8])
	if rank >= Title.KINGDOM and group in ["west", "north", "south", "rus"]:
		# Ermine: white fur with black tails.
		_path(o, "M%.0f 240 C%.0f 205 %.0f 190 %.0f %.0f L%.0f %.0f C%.0f 206 %.0f 214 %.0f 240 Z" % [16 + sh, 30 + sh, 50.0, 70.0, chin + 8, 82.0, chin + 16, 72.0, 58.0, 54 + sh], "#ece7d8")
		_path(o, "M%.0f 240 C%.0f 205 %.0f 190 %.0f %.0f L%.0f %.0f C%.0f 206 %.0f 214 %.0f 240 Z" % [184 - sh, 170 - sh, 150.0, 130.0, chin + 8, 118.0, chin + 16, 128.0, 142.0, 146 - sh], "#e2ddce")
		for tail: Array in [[46, 206], [58, 222], [38, 228], [66, 196], [154, 206], [142, 222], [162, 228], [134, 196]]:
			_path(o, "M%d %d l3 10 -3 -3 -3 3z" % [tail[0], tail[1]], "#241d16")
	elif rank >= Title.COUNTY and group in ["west", "north", "south", "rus"]:
		# A cloak over one shoulder, pinned with a brooch.
		var mantle: String = CLOTH[(own / 7) % CLOTH.size()]
		_path(o, "M%.0f 240 C%.0f 200 %.0f 184 %.0f %.0f L%.0f %.0f C%.0f 204 %.0f 214 %.0f 240 Z" % [12 + sh, 20 + sh, 48.0, 76.0, chin + 4, 86.0, chin + 18, 72.0, 66.0, 70.0], mantle)
		_line(o, "M76 %.0f C66 200 60 216 60 240" % (chin + 8), _tone(mantle, 1.5), 2.0, 0.7)
		_dot(o, 80, chin + 18, 7.5, "url(#gd)")
		_dot(o, 80, chin + 18, 3.6, "#7c2430")
		_dot(o, 78.6, chin + 16.6, 1.2, "#ffffff", 0.8)
	if rank >= Title.DUCHY or (rank >= Title.COUNTY and fem):
		var drop := chin + 34
		_line(o, "M%.0f %.0f Q100 %.0f %.0f %.0f" % [cx - neck - 6, chin + 8, drop + 18, cx + neck + 6, chin + 8], "#e6c366", 2.4)
		for i in 11:
			var t := (i + 0.5) / 11.0
			_dot(o, cx - neck - 6 + t * (2 * neck + 12), chin + 8 + 4 * t * (1 - t) * (drop + 10 - chin), 1.7, "#f4dc8c")
		_path(o, "M100 %.0f l6 8 -6 10 -6 -10z" % (drop - 2), "#2f5d8a" if own % 2 == 0 else "#7c2430", 'stroke="#e6c366" stroke-width="1.8"')

	# Ears, then the face over their inner edges.
	for side in [-1, 1]:
		var ex: float = cx + side * (hw + 1)
		_path(o, "M%.1f %.1f C%.1f %.1f %.1f %.1f %.1f %.1f Z" % [ex - side * 4, cy - 8, ex + side * 11, cy - 14, ex + side * 9, cy + 16, ex - side * 3, cy + 16], _tone(skin, .90))
		_line(o, "M%.1f %.1f q%d -2 %d 10" % [ex, cy - 3, side * 5, side * 1], _tone(skin, .55), 1.3, 0.8)
		if fem and rank >= Title.COUNTY and not covered:
			_dot(o, ex + side * 2, cy + 20, 3.4, "url(#gd)")
	var face := "M%.1f %.1f C%.1f %.1f %.1f %.1f 100 %.1f C%.1f %.1f %.1f %.1f %.1f %.1f C%.1f %.1f %.1f %.1f %.1f %.1f C%.1f %.1f %.1f %.1f 100 %.1f C%.1f %.1f %.1f %.1f %.1f %.1f C%.1f %.1f %.1f %.1f %.1f %.1f Z" % [
		cx - hw, cy - 8, cx - hw, top + 6, cx - hw * .62, top, top,
		cx + hw * .62, top, cx + hw, top + 6, cx + hw, cy - 8,
		cx + hw, cy + 18, cx + hw * .90, cy + 32, cx + jaw_w, cy + long * .78,
		cx + jaw_w * .62, chin - 3, cx + 13, chin + 2, chin + 2,
		cx - 13, chin + 2, cx - jaw_w * .62, chin - 3, cx - jaw_w, cy + long * .78,
		cx - hw * .90, cy + 32, cx - hw, cy + 18, cx - hw, cy - 8]
	_path(o, face, "url(#sk)")
	# Modelling: temple and jaw in shade, cheek and brow in light.
	_path(o, "M%.1f %.1f C%.1f %.1f %.1f %.1f %.1f %.1f C%.1f %.1f %.1f %.1f 100 %.1f C%.1f %.1f %.1f %.1f %.1f %.1f Z" % [
		cx + hw - 1, cy - 14, cx + hw - 2, cy + 22, cx + hw * .86, cy + 34, cx + jaw_w - 1, cy + long * .78,
		cx + jaw_w * .6, chin - 3, cx + 12, chin + 1, chin + 1,
		cx + 22, chin - 14, cx + hw * .72, cy + 20, cx + hw - 1, cy - 14], _tone(skin, .62), 'fill-opacity=".30"')
	for side in [-1, 1]:
		var chx: float = cx + side * hw * .52
		o.append('<ellipse cx="%.1f" cy="%.1f" rx="12" ry="8" fill="#c4554a" fill-opacity="%.2f"/>' % [chx, cy + 20, 0.10 if old else 0.17 if fem or child else 0.11])
		_dot(o, chx - 2, cy + 13, 6, _tone(skin, 1.2), 0.22)
	o.append('<ellipse cx="%.1f" cy="%.1f" rx="16" ry="9" fill="%s" fill-opacity=".20"/>' % [cx - 10, cy - 30, _tone(skin, 1.25)])
	if g.call(20) % 5 == 0 and fair:
		for i in 22:
			var h := absi(hash("%d:f%d" % [c.id, i]))
			_dot(o, cx - 26 + h % 53, cy + 8 + (h >> 7) % 12, 0.8, _tone(skin, .62), 0.6)

	# Eyes and brows.
	var eye_shape: int = g.call(7) % 3
	var gap: float = 19.0 + (g.call(8) % 5) - 2
	var ey := cy - 2.0
	var ew := 10.5 + (1.0 if child or fem else 0.0)
	var eh: float = [5.4, 4.6, 6.0][eye_shape] + (1.4 if child else 0.0) - (1.0 if old else 0.0)
	if group in ["east", "steppe", "sea"]:
		eh *= 0.78
	var wrath := c.traits.has("wrathful") or c.traits.has("cruel") or c.traits.has("ambitious")
	var soft := c.traits.has("kind") or c.traits.has("content") or c.traits.has("patient")
	var brow_w: float = (2.2 if fem or child else 3.6 + (g.call(9) % 3) * 0.7)
	var arch: float = 3.0 + (g.call(10) % 4)
	for side in [-1, 1]:
		var x: float = cx + side * gap
		_path(o, "M%.1f %.1f Q%.1f %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f Z" % [x - ew - 2, ey, x, ey - eh - 7, x + ew + 2, ey, x, ey - eh - 1, x - ew - 2, ey], _tone(skin, .66), 'fill-opacity=".38"')
		_path(o, "M%.1f %.1f Q%.1f %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f Z" % [x - ew, ey, x, ey - eh * 1.7, x + ew, ey, x, ey + eh * 1.35, x - ew, ey], "#f3ece2")
		var ir := minf(eh * 0.98, 4.9)
		_dot(o, x, ey - 0.4, ir, eye)
		_dot(o, x, ey - 0.4, ir * 0.48, "#100b08")
		_dot(o, x - ir * .34, ey - ir * .40, ir * 0.24, "#ffffff", 0.9)
		# Lids.
		_line(o, "M%.1f %.1f Q%.1f %.1f %.1f %.1f" % [x - ew - .5, ey + .4, x, ey - eh * 1.85, x + ew + .5, ey + .4], _tone(skin, .36), 2.4 if fem else 1.9)
		_line(o, "M%.1f %.1f Q%.1f %.1f %.1f %.1f" % [x - ew + 1, ey + 1, x, ey + eh * 1.55, x + ew - 1, ey + 1], _tone(skin, .55), 1.0, 0.8)
		_line(o, "M%.1f %.1f Q%.1f %.1f %.1f %.1f" % [x - ew + 1, ey - eh * 1.2, x, ey - eh * 2.5, x + ew - 1, ey - eh * 1.2], _tone(skin, .60), 1.1, 0.7)
		if fem and not old:
			for k in 3:
				_line(o, "M%.1f %.1f l%.1f -3" % [x + side * (ew - 1 - k * 2.4), ey - 2.0 - k * 1.5, side * 3.0], _tone(hair, .4), 1.0)
		var inner: float = x - side * (ew + 1)
		var outer: float = x + side * (ew + 2)
		var lift := -3.0 if wrath else 2.0 if soft else 0.0
		var by := ey - eh * 2.0 - 5
		_line(o, "M%.1f %.1f Q%.1f %.1f %.1f %.1f" % [inner, by - lift, x, by - arch, outer, by + 2], _mix(hair, "#3a2a1c", .25), brow_w, 0.92)
		if old:
			_line(o, "M%.1f %.1f q%d 2 %d 7" % [x + side * (ew + 2), ey + 1, side * 5, side * 6], _tone(skin, .58), 0.9, 0.8)
			_line(o, "M%.1f %.1f q%d 2 %d 1" % [x + side * (ew + 2), ey - 2, side * 5, side * 8], _tone(skin, .58), 0.9, 0.8)
		if years > 42 or c.stress >= 150:
			_line(o, "M%.1f %.1f Q%.1f %.1f %.1f %.1f" % [x - ew + 1, ey + eh + 3, x, ey + eh + 7, x + ew - 1, ey + eh + 3], _tone(skin, .60), 1.1, 0.5 + (0.3 if c.stress >= 150 else 0.0))

	# Nose.
	var nose: int = g.call(11) % 5
	var nl_len: float = [24.0, 28.0, 22.0, 30.0, 26.0][nose] * (0.7 if child else 0.9 if fem else 1.0)
	var nw: float = [8.0, 9.0, 10.5, 7.5, 9.5][nose] * (0.8 if fem or child else 1.0) * (1.25 if group == "africa" else 1.0)
	var ny := ey + nl_len
	var hook := 4.5 if nose == 3 else 2.0
	_line(o, "M%.1f %.1f C%.1f %.1f %.1f %.1f %.1f %.1f" % [cx + 3.5, ey - 2, cx + 3, ey + 8, cx + 4 + hook, ny - 10, cx + 5, ny - 3], _tone(skin, .58), 1.7, 0.65)
	_line(o, "M%.1f %.1f L%.1f %.1f" % [cx - 2.5, ey + 2, cx - 2, ny - 7], _tone(skin, 1.22), 3.0, 0.40)
	_path(o, "M%.1f %.1f Q%.1f %.1f %.1f %.1f Q100 %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f Z" % [
		cx - nw, ny - 2, cx - nw * .5, ny + 5, cx - 3, ny + 2, ny + 6, cx + 3, ny + 2, cx + nw * .5, ny + 5, cx + nw, ny - 2], _tone(skin, .66), 'fill-opacity=".55"')
	for side in [-1, 1]:
		_line(o, "M%.1f %.1f q%.1f -5 %.1f 1" % [cx + side * nw, ny, side * 1.5, -side * nw * .45], _tone(skin, .48), 1.5, 0.85)

	# Mouth.
	var my: float = ny + 14 - (3 if child else 0)
	var mw: float = 13.0 + (g.call(12) % 6) - (3 if child else 0)
	var full: float = 3.0 + (g.call(13) % 4) + (1.5 if fem else 0.0) + (1.5 if group == "africa" else 0.0) - (1.5 if old else 0.0)
	var curve := 3.0 if c.traits.has("gregarious") or soft else -2.5 if wrath or c.stress >= 150 else 0.6
	var lip: String = _mix(skin, "#a8403c", 0.52 if fem else 0.34)
	_path(o, "M%.1f %.1f Q%.1f %.1f %.1f %.1f Q100 %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f Q100 %.1f %.1f %.1f Z" % [
		cx - mw, my - curve, cx - mw * .45, my - full, cx - 3, my - full * .8, my - full * .3, cx + 3, my - full * .8,
		cx + mw * .45, my - full, cx + mw, my - curve, my + curve * .5 + 1, cx - mw, my - curve], _tone(lip, .82))
	_path(o, "M%.1f %.1f Q100 %.1f %.1f %.1f Q100 %.1f %.1f %.1f Z" % [cx - mw + 1.5, my - curve + .5, my + curve * .6 + 1, cx + mw - 1.5, my - curve + .5,
		my + full * 2.0 + curve * .3, cx - mw + 1.5, my - curve + .5], lip)
	_line(o, "M%.1f %.1f Q100 %.1f %.1f %.1f" % [cx - mw, my - curve, my + curve * .8 + 1.5, cx + mw, my - curve], _tone(skin, .34), 1.5)
	_line(o, "M%.1f %.1f q%.1f 3 %.1f 0" % [cx - 5, my + full + 1, 5.0, 10.0], _tone(lip, 1.3), 1.4, 0.6)
	_line(o, "M%.1f %.1f q%.1f 2.5 %.1f 0" % [cx - 8, my + full + 7, 8.0, 16.0], _tone(skin, .60), 1.6, 0.45)
	if g.call(21) % 4 == 0 and not fem:
		_line(o, "M100 %.1f v6" % (chin - 11), _tone(skin, .58), 1.4, 0.7)

	# Age lines.
	if years > 42:
		var deep := clampf((years - 42) / 25.0, 0.2, 0.85)
		for side in [-1, 1]:
			_line(o, "M%.1f %.1f q%d 12 %d 20" % [cx + side * (nw + 3), ny - 3, side * 7, side * 5], _tone(skin, .55), 1.3, deep)
		for i in 3:
			_line(o, "M%.1f %.1f q%.1f -4 %.1f 0" % [cx - 22 + i * 2, cy - 36 + i * 7, 22.0 - i * 2, 44.0 - i * 4], _tone(skin, .62), 1.0, deep * .8)
	# A soldier's scar.
	if not child and (c.skills.war >= 15 or (not fem and c.skills.war >= 9 and c.traits.has("bold"))):
		var sx := cx + (16 if own % 2 == 0 else -28)
		_line(o, "M%.0f %.0f l11 19" % [sx, cy + 6], _tone(skin, 1.28), 2.2, 0.9)
		_line(o, "M%.0f %.0f l11 19" % [sx + 1.5, cy + 6], _tone(skin, .55), 0.9, 0.9)

	# Beard.
	if not fem and years >= 18:
		var manner: int = g.call(14) % 6
		if group in ["islam", "rus", "steppe", "greek", "north"] and manner < 2:
			manner += 2
		if group in ["east", "sea", "americas"] and manner > 1:
			manner = 5 if manner == 5 else 0
		if group == "west" and c.culture in ["Norman", "French"] and manner > 2:
			manner = 1
		if years < 24:
			manner = mini(manner, 1)
		var drop: float = [0.0, 0.0, 12.0, 30.0, 0.0, 22.0][manner]
		if manner == 1:
			# Stubble: a scatter of short hairs along the jaw and lip.
			for i in 110:
				# Evenly spread, so no rows or streaks form.
				var t := fmod(i * 0.6180339 + c.id * 0.137, 1.0) * 2.0 - 1.0
				var low := chin - 2 - t * t * (long * 0.38)
				var high := my + 6 - absf(t) * 22
				var y := high + fmod(i * 0.7548777 + sin(i * 12.9) * 0.2 + 1.0, 1.0) * maxf(2.0, low - high)
				_dot(o, cx + t * (jaw_w + 4), y, 0.75, _tone(hair, .8), 0.55)
			for i in 14:
				_dot(o, cx - mw + i * (mw * 2) / 13.0, my - full - 3 - absi(i % 3), 0.75, _tone(hair, .8), 0.55)
		elif manner >= 2 and manner != 4:
			var bottom := chin + drop
			var beard := _shape([cx - hw + 1, cy + 8,
				cx - hw + 2, cy + long * .8, cx - jaw_w - 2, chin, cx - jaw_w * .6, chin + drop * .6,
				cx - 18, bottom, cx - 10, bottom + 4, cx, bottom + 4,
				cx + 10, bottom + 4, cx + 18, bottom, cx + jaw_w * .6, chin + drop * .6,
				cx + jaw_w + 2, chin, cx + hw - 2, cy + long * .8, cx + hw - 1, cy + 8,
				cx + hw - 9, cy + 24, cx + 26, my - 8, cx + mw + 4, my,
				cx + mw, my + 12, cx + 8, my + 10, cx, my + 9,
				cx - 8, my + 10, cx - mw, my + 12, cx - mw - 4, my,
				cx - 26, my - 8, cx - hw + 9, cy + 24, cx - hw + 1, cy + 8])
			if manner == 5:
				beard = "M%.1f %.1f C%.1f %.1f %.1f %.1f 82 %.1f L94 %.1f L100 %.1f L106 %.1f L118 %.1f C%.1f %.1f %.1f %.1f %.1f %.1f C%.1f %.1f %.1f %.1f 100 %.1f C%.1f %.1f %.1f %.1f %.1f %.1f Z" % [
					cx - jaw_w, my + 4, cx - jaw_w, chin, cx - 22, bottom - 4, bottom + 6, bottom - 8, bottom - 16, bottom - 8, bottom + 6,
					cx + 22, bottom - 4, cx + jaw_w, chin, cx + jaw_w, my + 4,
					cx + mw, my + 14, cx + 6, my + 10, my + 10, cx - 6, my + 10, cx - mw, my + 14, cx - jaw_w, my + 4]
			_path(o, beard, "url(#hr)")
			for i in 26:
				var h := absi(hash("%d:b%d" % [c.id, i]))
				var x := cx - jaw_w + h % int(jaw_w * 2)
				var y := my + 10 + (h >> 8) % maxi(6, int(chin + drop - my - 14))
				_line(o, "M%.0f %.0f q%d 5 %d 11" % [x, y, h % 5 - 2, h % 7 - 3], _tone(hair, 1.45 if i % 3 == 0 else .7), 0.9, 0.7)
		if manner >= 2:
			var droop := 16.0 if manner == 4 else 7.0
			_path(o, "M%.1f %.1f C%.1f %.1f %.1f %.1f 100 %.1f C%.1f %.1f %.1f %.1f %.1f %.1f C%.1f %.1f %.1f %.1f 100 %.1f C%.1f %.1f %.1f %.1f %.1f %.1f Z" % [
				cx - mw - 7, my + droop, cx - mw - 4, my - 10, cx - 8, my - 9, my - 5,
				cx + 8, my - 9, cx + mw + 4, my - 10, cx + mw + 7, my + droop,
				cx + mw - 2, my - 1, cx + 8, my - 2, my - 1, cx - 8, my - 2, cx - mw + 2, my - 1, cx - mw - 7, my + droop], _tone(hair, .9))

	# Hair over the brow.
	var bald: bool = not fem and years > 36 and g.call(15) % 4 == 0
	var style: int = g.call(16) % 4
	if group == "west" and c.culture == "Norman" and not fem:
		style = 3  # cropped short and shaved high at the back
	if bald:
		for side in [-1, 1]:
			_path(o, "M%.1f %.1f C%.1f %.1f %.1f %.1f %.1f %.1f C%.1f %.1f %.1f %.1f %.1f %.1f Z" % [
				cx + side * (hw + 2), cy + 2, cx + side * (hw + 9), cy - 30, cx + side * (hw - 2), top + 8, cx + side * hw * .6, top + 4,
				cx + side * (hw - 10), top + 16, cx + side * (hw - 8), cy - 12, cx + side * (hw - 2), cy - 2], "url(#hr)")
		o.append('<ellipse cx="%.1f" cy="%.1f" rx="14" ry="7" fill="#ffffff" fill-opacity=".14"/>' % [cx - 12, top + 12])
	else:
		var fringe: float = top + [20.0, 14.0, 26.0, 17.0][style] + (6 if child else 0)
		var puff: float = [9.0, 7.0, 11.0, 4.0][style]
		var side_len: float = [26.0, 2.0, 40.0, -6.0][style] + (20.0 if fem else 0.0)
		var crown := "M%.1f %.1f C%.1f %.1f %.1f %.1f 100 %.1f C%.1f %.1f %.1f %.1f %.1f %.1f L%.1f %.1f C%.1f %.1f %.1f %.1f %.1f %.1f C%.1f %.1f %.1f %.1f %.1f %.1f L%.1f %.1f Z" % [
			cx - hw - puff * .7, cy + side_len, cx - hw - puff * 1.6, top - puff, cx - hw * .6, top - puff - 4, top - puff - 2,
			cx + hw * .6, top - puff - 4, cx + hw + puff * 1.6, top - puff, cx + hw + puff * .7, cy + side_len,
			cx + hw - 4, cy + side_len - 4, cx + hw - 1, cy - 20, cx + hw * .72, fringe, cx + hw * .34, fringe - (6 if style == 1 else 1),
			cx + hw * .05, fringe + (7 if style == 0 else 0), cx - hw * .5, fringe - 5, cx - hw * .88, fringe + 10, cx - hw + 4, cy + side_len - 4]
		_path(o, crown, "url(#hr)")
		for i in 22:
			var t := i / 21.0
			var x := cx - hw + 2 + t * (hw * 2 - 4)
			var lean := (x - cx) / hw
			_line(o, "M%.1f %.1f Q%.1f %.1f %.1f %.1f" % [cx + lean * 8, top - puff + 3, x + lean * 7, top + 2, x + lean * 3, fringe - 3 + absf(lean) * 8],
				_tone(hair, 1.5 if i % 3 == 0 else .62), 1.1, 0.55)
		if fem and years >= 10 and not covered:
			for side in [-1, 1]:
				for i in 6:
					_dot(o, cx + side * (hw + 6), cy + 20 + i * 12, 8.0 - i * 0.6, "url(#hr)")
					_line(o, "M%.0f %.0f l%d 6" % [cx + side * (hw + 6) - side * 5, cy + 18 + i * 12, side * 10], _tone(hair, .5), 1.2, 0.8)

	# Veils and wimples.
	if covered:
		var veil: String = "#e4dcc4" if group != "islam" else _mix(cloth, "#e8e0cc", 0.35)
		if group in ["greek", "rus"]:
			veil = _mix(CLOTH[(own / 11) % CLOTH.size()], "#e8e0cc", 0.25)
		_path(o, _shape([cx - hw - 24, chin + 40,
			cx - hw - 22, cy - 20, cx - hw - 12, top - 18, cx, top - 18,
			cx + hw + 12, top - 18, cx + hw + 22, cy - 20, cx + hw + 24, chin + 40,
			cx + hw + 6, chin + 30, cx + hw + 2, cy + 20, cx + hw - 3, cy - 10,
			cx + hw - 6, top + 22, cx + hw * .5, top + 10, cx, top + 10,
			cx - hw * .5, top + 10, cx - hw + 6, top + 22, cx - hw + 3, cy - 10,
			cx - hw - 2, cy + 20, cx - hw - 6, chin + 30, cx - hw - 24, chin + 40]), veil)
		for side in [-1, 1]:
			_line(o, "M%.0f %.0f C%.0f %.0f %.0f %.0f %.0f %.0f" % [cx + side * (hw + 8), cy - 24, cx + side * (hw + 16), cy + 10, cx + side * (hw + 8), cy + 40, cx + side * (hw + 18), chin + 34], _tone(veil, .70), 2.2, 0.7)
			_line(o, "M%.0f %.0f Q%.0f %.0f %.0f %.0f" % [cx + side * 10, top - 8, cx + side * (hw + 2), top, cx + side * (hw + 10), cy - 20], _tone(veil, .74), 1.6, 0.6)
		_line(o, "M%.1f %.1f C%.1f %.1f %.1f %.1f %.1f %.1f" % [cx - hw + 3, cy - 10, cx - hw + 8, top + 8, cx + hw - 8, top + 8, cx + hw - 3, cy - 10], _tone(veil, .82), 3.0)
		if group == "west" and years > 30 and own % 2 == 0:
			_path(o, "M%.1f %.1f C%.1f %.1f %.1f %.1f 100 %.1f C%.1f %.1f %.1f %.1f %.1f %.1f L%.1f %.1f Q100 %.1f %.1f %.1f Z" % [
				cx - hw - 2, cy + 22, cx - hw + 4, chin + 8, cx - 16, chin + 8, chin + 10, cx + 16, chin + 8, cx + hw - 4, chin + 8, cx + hw + 2, cy + 22,
				cx + hw + 8, chin + 30, chin + 52, cx - hw - 8, chin + 30], _tone(veil, .94))

	_headgear(o, group, rank, fem, child, muslim, own, cx, cy, top, hw, cloth, covered)
	o.append('<rect x="1.5" y="1.5" width="197" height="237" fill="none" stroke="#000000" stroke-opacity=".35" stroke-width="3"/>')
	o.append('</svg>')
	return "".join(o)

## Crowns, coronets, turbans and caps.
static func _headgear(o: PackedStringArray, group: String, rank: int, fem: bool, child: bool, muslim: bool, own: int,
		cx: float, cy: float, top: float, hw: float, cloth: String, covered: bool) -> void:
	var y := top + (14.0 if covered else 12.0)
	var jewel := "#7c2430" if own % 2 == 0 else "#2f5d8a"
	if (muslim or group == "islam") and not fem and not child:
		var wrap: String = "#eee8d8" if rank >= Title.DUCHY or own % 2 == 0 else _mix(cloth, "#e8e0cc", 0.3)
		_path(o, "M%.1f %.1f C%.1f %.1f %.1f %.1f 100 %.1f C%.1f %.1f %.1f %.1f %.1f %.1f C%.1f %.1f %.1f %.1f %.1f %.1f Z" % [
			cx - hw - 6, y + 6, cx - hw - 14, top - 20, cx - 30, top - 30, top - 30, cx + 30, top - 30, cx + hw + 14, top - 20, cx + hw + 6, y + 6,
			cx + 24, y - 4, cx - 24, y - 4, cx - hw - 6, y + 6], wrap)
		for i in 5:
			_line(o, "M%.0f %.0f Q%.0f %.0f %.0f %.0f" % [cx - hw - 6 + i * 3, y - i * 8.0, cx, top - 34 + i * 7.0, cx + hw + 4 - i * 9, y - 6 - i * 4.0], _tone(wrap, .72), 2.0, 0.8)
		if rank >= Title.DUCHY:
			_dot(o, cx, top - 8, 6.5, "url(#gd)")
			_dot(o, cx, top - 8, 3.2, jewel)
		return
	if rank >= Title.KINGDOM:
		if group in ["greek", "rus"]:
			# A closed diadem with hanging pearls.
			_path(o, "M%.1f %.1f Q100 %.1f %.1f %.1f L%.1f %.1f Q100 %.1f %.1f %.1f Z" % [cx - hw - 3, y, y - 14, cx + hw + 3, y, cx + hw - 2, y - 18, y - 38, cx - hw + 2, y - 18], "url(#gd)")
			_path(o, "M%.1f %.1f Q100 %.1f %.1f %.1f" % [cx - hw + 8, y - 20, y - 62, cx + hw - 8, y - 20], "none", 'stroke="url(#gd)" stroke-width="6"')
			_path(o, "M98 %.1f v-14 h4 v14 M93 %.1f h14 v4 h-14z" % [y - 38, y - 48], "url(#gd)")
			for side in [-1, 1]:
				for i in 5:
					_dot(o, cx + side * (hw + 4), y + 6 + i * 9, 2.8, "#f4efe2")
		elif group == "east":
			_path(o, "M%.1f %.1f h%.1f l-4 -18 h%.1f z" % [cx - hw + 2, y, hw * 2 - 4, -(hw * 2 - 12)], "#1c1712")
			_path(o, "M%.1f %.1f h%.1f v7 h%.1f z" % [cx - hw - 4, top - 14, hw * 2 + 8, -(hw * 2 + 8)], "#2a221a")
			for i in 9:
				_line(o, "M%.0f %.0f v14" % [cx - hw + i * (hw * 2) / 8.0, top - 7], "#d4ab4c", 1.2)
				_dot(o, cx - hw + i * (hw * 2) / 8.0, top + 8, 2.4, jewel)
		else:
			_path(o, "M%.1f %.1f L%.1f %.1f L%.1f %.1f L%.1f %.1f L%.1f %.1f L100 %.1f L%.1f %.1f L%.1f %.1f L%.1f %.1f L%.1f %.1f L%.1f %.1f Q100 %.1f %.1f %.1f Z" % [
				cx - hw - 2, y, cx - hw - 4, y - 32, cx - hw * .62, y - 18, cx - hw * .42, y - 38, cx - hw * .2, y - 20, y - 44,
				cx + hw * .2, y - 20, cx + hw * .42, y - 38, cx + hw * .62, y - 18, cx + hw + 4, y - 32, cx + hw + 2, y,
				y - 12, cx - hw - 2, y], "url(#gd)")
			for tip: Array in [[-hw - 4, -34], [-hw * .42, -40], [0.0, -46], [hw * .42, -40], [hw + 4, -34]]:
				_dot(o, cx + tip[0], y + tip[1], 3.4, "#f4dc8c")
			for i in 5:
				_dot(o, cx - hw * .7 + i * hw * .35, y - 10 - (3 - absi(i - 2)), 3.4, jewel if i % 2 == 0 else "#2f6a4a")
			_line(o, "M%.1f %.1f Q100 %.1f %.1f %.1f" % [cx - hw - 1, y - 3, y - 15, cx + hw + 1, y - 3], "#8a6421", 1.6)
	elif rank == Title.DUCHY:
		_line(o, "M%.1f %.1f Q100 %.1f %.1f %.1f" % [cx - hw - 1, y, y - 15, cx + hw + 1, y], "#d4ab4c", 8.0)
		_line(o, "M%.1f %.1f Q100 %.1f %.1f %.1f" % [cx - hw - 1, y - 3, y - 18, cx + hw + 1, y - 3], "#f7e3a0", 1.6)
		for i in 5:
			var x := cx - hw * .7 + i * hw * .35
			_path(o, "M%.1f %.1f l4 -9 l4 9z" % [x - 4, y - 10 - (3 - absi(i - 2))], "url(#gd)")
			_dot(o, x, y - 6 - (3 - absi(i - 2)), 2.2, jewel)
	elif group in ["rus", "steppe"] and not fem:
		_path(o, "M%.1f %.1f C%.1f %.1f %.1f %.1f %.1f %.1f Z" % [cx - hw + 2, y - 4, cx - 30, top - 38, cx + 30, top - 38, cx + hw - 2, y - 4], cloth)
		_line(o, "M%.1f %.1f Q100 %.1f %.1f %.1f" % [cx - hw - 2, y, y - 14, cx + hw + 2, y], "#6a4a2a", 13.0)
		for i in 26:
			var x := cx - hw - 2 + i * (hw * 2 + 4) / 25.0
			var t := (x - (cx - hw - 2)) / (hw * 2 + 4)
			_line(o, "M%.1f %.1f l%d -7" % [x, y + 4 - 4 * t * (1 - t) * 12, i % 3 - 1], "#9a7648", 1.1, 0.8)
	elif group in ["india", "sea", "africa"] and not covered:
		_line(o, "M%.1f %.1f Q100 %.1f %.1f %.1f" % [cx - hw, y + 2, y - 12, cx + hw, y + 2], _mix(cloth, "#f0d890", 0.4), 9.0)
		if rank >= Title.COUNTY:
			_dot(o, cx, y - 7, 5.0, "url(#gd)")
			_dot(o, cx, y - 7, 2.4, jewel)
	elif group == "americas" and rank >= Title.COUNTY:
		for i in 9:
			var a := PI * (0.12 + 0.095 * i)
			_line(o, "M%.1f %.1f L%.1f %.1f" % [cx - cos(a) * hw, y - 4, cx - cos(a) * (hw + 30), y - 12 - sin(a) * 44], ["#2f8a5a", "#c9522f", "#2f6a8a"][i % 3], 7.0)
		_line(o, "M%.1f %.1f Q100 %.1f %.1f %.1f" % [cx - hw, y, y - 13, cx + hw, y], "url(#gd)", 8.0)
	elif rank == Title.COUNTY:
		if not fem and own % 3 == 0:
			_path(o, "M%.1f %.1f C%.1f %.1f %.1f %.1f %.1f %.1f Q100 %.1f %.1f %.1f Z" % [cx - hw - 4, y + 2, cx - hw - 6, top - 24, cx + hw + 6, top - 24, cx + hw + 4, y + 2, y - 12, cx - hw - 4, y + 2], _tone(cloth, .85))
			_line(o, "M%.1f %.1f Q100 %.1f %.1f %.1f" % [cx - hw - 3, y - 1, y - 14, cx + hw + 3, y - 1], "#b8925a", 3.0)
		else:
			_line(o, "M%.1f %.1f Q100 %.1f %.1f %.1f" % [cx - hw, y, y - 13, cx + hw, y], "#c9a24a", 4.0)
			_dot(o, cx, y - 7, 3.0, jewel)
