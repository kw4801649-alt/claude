class_name Market
extends RefCounted
## Goods, what they cost in each part of the world, and the seasons. Prices are percents of the
## usual price; they rise where war, plague, ruin or an embargo cuts what is made.

const GOODS := {"grain": "Grain", "wool": "Wool", "timber": "Timber", "iron": "Iron", "salt": "Salt",
	"wine": "Wine", "fish": "Fish", "cloth": "Cloth"}
const SEASONS := {"fair": ["a fair year", 0], "bounty": ["a bountiful year", 20], "drought": ["drought", -28],
	"wet": ["a sodden summer", -14], "frost": ["a hard winter", -10]}

static func region_of(w: World, province: int) -> String:
	var p: Dictionary = w.provinces[province - 1]
	return "%d:%d" % [floori(p.x / 1500.0), floori(p.y / 1500.0)]

## What the land of a county is good for. Fixed by its place.
static func land_goods(w: World, province: int) -> Array:
	var p: Dictionary = w.provinces[province - 1]
	var k: int = (province * 7919) % 60
	var out: Array = []
	match p.terrain:
		"plains":
			out.append("grain")
			if k % 4 == 0:
				out.append("timber")
		"hills":
			out.append("wool")
			if k % 3 == 0:
				out.append("iron")
		_:
			out.append("timber")
			if k % 2 == 0:
				out.append("iron")
			if k % 5 == 0:
				out.append("salt")
	if p.coastal:
		out.append("fish")
		if k % 4 == 1:
			out.append("salt")
	if p.y > 3200 and p.y < 6500 and p.terrain != "mountains" and k % 2 == 1:
		out.append("wine")
	return out

static func goods_of(w: World, t: Title) -> Array:
	var out := land_goods(w, t.province)
	# Weavers gather where there is a market and wool close by.
	if t.buildings.has("market") and (out.has("wool") or w.provinces[t.province - 1].neighbours.any(
			func(n: int) -> bool: return land_goods(w, n).has("wool"))):
		out.append("cloth")
	return out

static func price(w: World, province: int, good: String) -> int:
	return w.store.prices.get(region_of(w, province), {}).get(good, 100)

static func season(w: World, province: int) -> String:
	return w.store.weather.get(region_of(w, province), "fair")

## What of its full output a county can make and send out this month, in percent.
static func _working(w: World, t: Title) -> int:
	if w.store.risings.has(t.id) or w.store.occupied.has(t.province):
		return 0
	var share := 100 - t.damage - (40 if t.plague > 0 else 0)
	return clampi(share, 0, 100)

static func monthly(w: World) -> void:
	var full: Dictionary = {}  # region -> good -> output when all is well
	var now: Dictionary = {}
	var folk: Dictionary = {}
	var world_made: Dictionary = {}
	var world_folk := 0
	var closed: Dictionary = {}  # rulers on either side of a closed market
	for pair: String in w.store.embargoes:
		closed[int(pair.get_slice(":", 0))] = true
		closed[int(pair.get_slice(":", 1))] = true
	for t: Title in w.titles.values():
		if t.province == 0:
			continue
		var region := region_of(w, t.province)
		if not full.has(region):
			full[region] = {}
			now[region] = {}
		var size: int = maxi(1, t.people / 1000)
		folk[region] = folk.get(region, 0) + size
		world_folk += size
		var working := _working(w, t)
		# Where markets are closed, less finds its way to the stalls.
		if closed.has(t.holder) or closed.has(Realm.liege_of(w, t.holder)):
			working = working * 3 / 4
		var year: int = SEASONS[season(w, t.province)][1]
		for good: String in land_goods(w, t.province):
			var grown := good in ["grain", "wine"]
			full[region][good] = full[region].get(good, 0) + size
			world_made[good] = world_made.get(good, 0) + size
			now[region][good] = now[region].get(good, 0) + size * working * (100 + (year if grown else 0)) / 10000
	for region: String in full:
		if not w.store.prices.has(region):
			w.store.prices[region] = {}
		for good: String in GOODS:
			# Cloth is woven from wool, so its price follows wool's.
			var usual: int = w.store.prices[region].get("wool", 100)
			if good != "cloth":
				# Geography: dear where little is made for the number of mouths, cheap where plenty.
				var made: int = full[region].get(good, 0)
				usual = clampi(world_made.get(good, 0) * folk[region] * 100 / maxi(1, world_folk * maxi(1, made)), 75, 135)
				if made > 0:
					usual = usual * clampi(made * 100 / maxi(1, now[region].get(good, 0)), 80, 180) / 100
			var at: int = w.store.prices[region].get(good, usual)
			w.store.prices[region][good] = clampi(at + clampi(usual - at, -6, 6), 60, 200)

## Each spring the year's weather is dealt, region by region.
static func new_year(w: World) -> void:
	var regions: Dictionary = {}
	for t: Title in w.titles.values():
		if t.province != 0:
			regions[region_of(w, t.province)] = true
	for region: String in regions:
		var roll: int = w.rng.below("market", 100)
		w.store.weather[region] = "drought" if roll < 7 else "wet" if roll < 16 else "frost" if roll < 22 \
			else "bounty" if roll < 34 else "fair"
	if w.player == 0:
		return
	var seat := Realm.capital(w, w.player)
	if seat != null and season(w, seat.province) != "fair":
		w.note("The year brings %s to your lands." % SEASONS[season(w, seat.province)][0])

## Tenths of gold a month from what a county makes.
static func produce(w: World, t: Title) -> int:
	var total := 0
	for good: String in goods_of(w, t):
		total += price(w, t.province, good) * (3 if good == "cloth" else 1)
	total = total * _working(w, t) / 100
	return total * (1 + Land.level(t, "market") + Land.level(t, "road")) / 100

static func embargoed(w: World, a: int, b: int) -> bool:
	return w.store.embargoes.has(War.key(a, b))

## How dear building is here, in percent of the usual.
static func building_percent(w: World, province: int) -> int:
	return clampi(price(w, province, "timber"), 85, 140)
