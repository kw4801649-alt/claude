class_name Portrait
extends RefCounted
## Original drawn faces, built as SVG from a few features that stay with a person.

const SKIN: Array[String] = ["#e0b08a", "#d9a77f", "#cf9b72", "#e6bb98"]
const HAIR: Array[String] = ["#3a2416", "#4b2f1c", "#6a4526", "#8a5a2a", "#a8542a", "#c9a262", "#1f1712"]
const CLOTH: Array[String] = ["#8c2a26", "#2f4d7a", "#3d5a3d", "#6a3f6a", "#7a5a22", "#3a5a6a", "#4a4a52"]

static var cache: Dictionary = {}

static func of(world: World, id: int) -> Texture2D:
	var c: Character = world.characters[id]
	var years := world.age(c)
	var rank := 0
	for t in world.titles_of(id):
		rank = maxi(rank, t.tier)
	var key := "%d/%d/%d/%d" % [id, years / 4, rank, c.death]
	if not cache.has(key):
		var image := Image.new()
		image.load_svg_from_string(svg(c, years, rank), 2.0)
		if not c.is_alive():
			image.convert(Image.FORMAT_LA8)
		cache[key] = ImageTexture.create_from_image(image)
	return cache[key]

static func _tone(hex: String, factor: float) -> String:
	var c := Color(hex)
	return "#" + Color(minf(c.r * factor, 1), minf(c.g * factor, 1), minf(c.b * factor, 1)).to_html(false)

static func svg(c: Character, years: int, rank: int) -> String:
	var seed := absi(hash(c.id * 7919 + 17))
	var skin: String = SKIN[seed % SKIN.size()]
	var hair: String = HAIR[(seed >> 3) % HAIR.size()]
	if years > 55:
		hair = "#9a958c"
	var cloth: String = CLOTH[(seed >> 6) % CLOTH.size()]
	var fem := c.sex == "f"
	var child := years < 13
	var hw := 23 if child or fem else 25
	var hh := 25 if child else (29 if fem else 31)
	var cy := 58 if child else 52
	var jaw := cy + hh
	var o: Array[String] = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 120" width="100" height="120">',
		'<defs><radialGradient id="s" cx=".4" cy=".36" r=".75"><stop offset="0" stop-color="%s"/><stop offset=".6" stop-color="%s"/><stop offset="1" stop-color="%s"/></radialGradient>' % [_tone(skin, 1.05), skin, _tone(skin, .72)],
		'<linearGradient id="c" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % [_tone(cloth, 1.3), _tone(cloth, .5)],
		'<radialGradient id="b" cx=".5" cy=".35" r=".8"><stop offset="0" stop-color="#6b5a43"/><stop offset="1" stop-color="#211a14"/></radialGradient></defs>',
		'<rect width="100" height="120" fill="url(#b)"/>',
		'<g fill="#d9b96c" fill-opacity=".10">']
	for row in 7:
		for col in 6:
			var px := col * 20 + (10 if row % 2 == 1 else 0)
			o.append('<path d="M%d %d l5 8 -5 8 -5 -8z"/>' % [px, row * 18 - 4])
	o.append('</g>')
	if fem or (seed >> 9) % 3 == 0:
		o.append('<path d="M50 %d C%d %d %d %d %d %d L%d %d C%d %d %d %d 50 %d Z" fill="%s"/>' % [cy - hh - 6,
			50 - hw - 13, cy - hh - 4, 50 - hw - 7, cy + 10, 50 - hw - 10, cy + 44, 50 + hw + 10, cy + 44,
			50 + hw + 7, cy + 10, 50 + hw + 13, cy - hh - 4, cy - hh - 6, _tone(hair, .8)])
	var sh := 8 if child else 0
	o.append('<path d="M%d 120 C%d 96 %d 89 40 %d L60 %d C%d 89 %d 96 %d 120 Z" fill="url(#c)"/>' % [6 + sh, 8 + sh, 24 + sh, jaw, jaw, 76 - sh, 92 - sh, 94 - sh])
	for fold: Array in [[20, 30], [80, 70], [34, 40], [66, 60]]:
		o.append('<path d="M%d 120 Q%d 104 %d %d" stroke="%s" stroke-width="2.2" fill="none" opacity=".55"/>' % [
			fold[0], fold[0] + 2, fold[1], jaw + 9, _tone(cloth, .45)])
	if rank >= Title.DUCHY:
		# Ermine: a white collar with black tails.
		o.append('<path d="M%d %d Q50 %d %d %d L%d %d Q50 %d %d %d Z" fill="#e9e4d4"/>' % [
			20 + sh, jaw + 17, jaw + 40, 80 - sh, jaw + 17, 71 - sh, jaw + 4, jaw + 24, 29 + sh, jaw + 4])
		for tail: Array in [[28, 17], [38, 24], [50, 27], [62, 24], [72, 17]]:
			o.append('<path d="M%d %d l1.6 5 -1.6 -1.4 -1.6 1.4z" fill="#221c16"/>' % [tail[0], jaw + tail[1] - 4])
	elif rank == Title.COUNTY:
		o.append('<path d="M%d %d Q50 %d %d %d" stroke="#8a6a44" stroke-width="6" fill="none" stroke-linecap="round"/>' % [
			28 + sh, jaw + 8, jaw + 30, 72 - sh, jaw + 8])
	o.append('<path d="M41 %d h18 v%d q-9 8 -18 0 z" fill="%s"/>' % [cy + 14, hh - 6, _tone(skin, .74)])
	o.append('<path d="M38 %d q12 12 24 0 l3 4 q-15 15 -30 0 z" fill="#c9a24a"/>' % jaw)
	if rank >= Title.COUNTY:
		o.append('<path d="M34 %d Q50 %d 66 %d" stroke="#e2bd5c" stroke-width="1.8" stroke-dasharray="2.4 1.2" fill="none"/>' % [jaw + 8, jaw + 27, jaw + 8])
		o.append('<circle cx="50" cy="%d" r="3.6" fill="#2f5d8a" stroke="#e2bd5c" stroke-width="1.4"/>' % (jaw + 19))
	o.append('<path d="M%d %d C%d %d %d %d %d %d C%d %d %d %d 50 %d C%d %d %d %d %d %d Z" fill="url(#s)"/>' % [
		50 - hw, cy - 6, 50 - hw, cy - hh - 9, 50 + hw, cy - hh - 9, 50 + hw, cy - 6,
		50 + hw, cy + 14, 50 + hw * 55 / 100, jaw, jaw + 1, 50 - hw * 55 / 100, jaw, 50 - hw, cy + 14, 50 - hw, cy - 6])
	for side in [-1, 1]:
		var ex: int = 50 + side * 10
		o.append('<path d="M%d %d q6 -3.5 12 0" stroke="%s" stroke-width="%s" fill="none" stroke-linecap="round"/>' % [ex - 6, cy - 7, _tone(hair, .7), "1.5" if fem or child else "2.6"])
		o.append('<ellipse cx="%d" cy="%d" rx="4.6" ry="%s" fill="#f1e7da"/><circle cx="%d" cy="%d" r="2.1" fill="%s"/>' % [ex, cy - 1, "2.9" if child else "2.3", ex, cy - 1, "#3d5a78" if (seed >> 12) % 3 == 0 else "#4a3526"])
		o.append('<path d="M%d %d q5 -3 10 0" stroke="%s" stroke-width="1.1" fill="none"/>' % [ex - 5, cy - 3, _tone(skin, .5)])
		o.append('<ellipse cx="%d" cy="%d" rx="3" ry="6" fill="%s"/>' % [50 + side * (hw + 1), cy + 2, _tone(skin, .85)])
	for side in [-1, 1]:
		o.append('<ellipse cx="%d" cy="%d" rx="6" ry="4" fill="#c4564a" opacity=".16"/>' % [50 + side * (hw - 9), cy + 9])
	o.append('<path d="M51 %d q3 8 1 13 q4 -1 4 -4 z" fill="%s" opacity=".35"/>' % [cy - 2, _tone(skin, .6)])
	o.append('<path d="M50 %d q-1 9 -4 12 q4 3 8 0" stroke="%s" stroke-width="1.5" fill="none" stroke-linecap="round"/>' % [cy - 1, _tone(skin, .6)])
	var my := cy + (16 if child else 19)
	if not fem and years >= 20 and (seed >> 15) % 3 != 0:
		# Jaw beard that leaves the cheeks bare, then a moustache.
		var long := 4 + (seed >> 18) % 8
		o.append('<path d="M%d %d C%d %d 40 %d 50 %d C60 %d %d %d %d %d C%d %d 62 %d 50 %d C38 %d %d %d %d %d Z" fill="%s"/>' % [
			50 - hw + 2, cy + 9, 50 - hw + 3, jaw + 2, jaw + long, jaw + long, jaw + long, 50 + hw - 3, jaw + 2, 50 + hw - 2, cy + 9,
			50 + hw - 6, cy + 22, jaw - 4, jaw - 5, jaw - 4, 50 - hw + 6, cy + 22, 50 - hw + 2, cy + 9, hair])
		o.append('<path d="M39 %d q5 -6 11 -3 q6 -3 11 3 q-6 -2 -11 -1 q-5 -1 -11 1 z" fill="%s"/>' % [my + 1, _tone(hair, .9)])
	o.append('<path d="M43 %d q7 %s 14 0 q-7 -2.5 -14 0 z" fill="%s"/>' % [my, "4" if fem else "2.5", "#a4504a" if fem else "#8d5348"])
	if years > 45:
		o.append('<path d="M38 %d q12 -3 24 0 M39 %d q-2 5 0 9 M61 %d q2 5 0 9" stroke="%s" stroke-width=".9" fill="none"/>' % [cy - 15, cy + 10, cy + 10, _tone(skin, .68)])
	o.append('<path d="M%d %d C%d %d %d %d %d %d C%d %d 59 %d 50 %d C38 %d %d %d %d %d Z" fill="%s"/>' % [
		50 - hw - 2, cy, 50 - hw - 7, cy - hh - 14, 50 + hw + 7, cy - hh - 14, 50 + hw + 2, cy,
		50 + hw - 3, cy - hh + 9, cy - hh + 9, cy - hh + 7, cy - hh + 14, 50 - hw + 2, cy - hh + 8, 50 - hw - 2, cy, hair])
	if fem and years >= 16:
		o.append('<path d="M%d %d C%d %d %d %d %d %d L%d %d C%d %d %d %d %d %d Z" fill="#cfc4a6"/>' % [
			50 - hw - 4, cy + 30, 50 - hw - 9, cy - hh - 16, 50 + hw + 9, cy - hh - 16, 50 + hw + 4, cy + 30,
			50 + hw - 2, cy, 50 + hw - 6, cy - hh + 2, 50 - hw + 6, cy - hh + 2, 50 - hw + 2, cy])
	if rank >= Title.KINGDOM:
		o.append('<path d="M%d %d l1 -13 8 7 7 -10 9 8 9 -8 7 10 8 -7 1 13 q-25 -7 -50 0 z" fill="#d8b453" stroke="#7a5c1e"/><circle cx="50" cy="%d" r="2.6" fill="#9a2f2f"/>' % [50 - hw, cy - hh + 4, cy - hh - 2])
	elif rank == Title.DUCHY:
		o.append('<path d="M%d %d q%d -9 %d 0 l0 5 q-%d -8 -%d 0 z" fill="#c9a24a" stroke="#6e5220"/>' % [
			50 - hw, cy - hh + 5, hw, hw * 2, hw, hw * 2])
		for x in [-12, 0, 12]:
			o.append('<circle cx="%d" cy="%d" r="2" fill="#e8d089"/>' % [50 + x, cy - hh - 1 + absi(x) / 6])
	elif rank == Title.COUNTY and not fem and seed % 2 == 0:
		o.append('<path d="M%d %d C%d %d %d %d %d %d Q50 %d %d %d Z" fill="%s" stroke="%s"/>' % [
			50 - hw - 3, cy - hh + 12, 50 - hw - 2, cy - hh - 13, 50 + hw + 2, cy - hh - 13, 50 + hw + 3, cy - hh + 12,
			cy - hh + 2, 50 - hw - 3, cy - hh + 12, _tone(cloth, .9), _tone(cloth, .5)])
	o.append('</svg>')
	return "".join(o)
