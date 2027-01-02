class_name Economy
extends RefCounted
## Monthly money, levies, prestige and piety. Gold is stored in tenths.

static func county_tax(w: World, t: Title) -> int:
	var cfg: Dictionary = w.config.economy
	var tax: int = t.development * cfg.tax_per_development + Land.built(w, t, "tax")
	if not w.provinces.is_empty():
		tax += tax * Beliefs.bonus(w, Beliefs.county_culture(w, t.province), "tax_percent") / 100
		tax = tax * Land.yield_percent(w, t) / 100
	return tax

## The share of a county's tax eaten up in getting it to the seat.
static func distance_percent(w: World, seat: int, province: int) -> int:
	var a: Dictionary = w.provinces[seat - 1]
	var b: Dictionary = w.provinces[province - 1]
	var far := Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y))
	return clampi(int(far - 600) / 90, 0, 30)

static func report(w: World, id: int) -> Dictionary:
	var cfg: Dictionary = w.config.economy
	var c: Character = w.characters[id]
	var lands := Realm.domain(w, id)
	var limit := Realm.domain_limit(w, id)
	var base := 0
	for t in lands:
		base += county_tax(w, t)
	var lost := 0
	var far := 0
	var seat_county := Realm.capital(w, id)
	for t in lands:
		var tax := county_tax(w, t)
		if Land.in_enemy_hands(w, t):
			lost += tax * 3 / 4
		elif seat_county != null and not w.provinces.is_empty():
			far += tax * distance_percent(w, seat_county.province, t.province) / 100
	var policy: Dictionary = cfg.tax_policy[Land.policy(w, id)]
	var income: Array = [["Your counties", base]]
	if policy.tax != 100:
		income.append(["%s taxes" % policy.name, base * (policy.tax - 100) / 100])
	var trading := 0
	for t in lands:
		trading += Land.trade(w, t)
	if trading != 0:
		var towns := Estates.favour(w, id, "towns")
		if Estates.holds(w, id, "town_charters"):
			trading += trading / 4
		if towns < 30:
			trading /= 2
		income.append(["Trade", trading])
		if Estates.holds(w, id, "town_charters"):
			income.append(["Town charters", -base / 20])
	if Estates.holds(w, id, "church_lands"):
		income.append(["Untaxed church lands", -base / 10])
	if Estates.favour(w, id, "towns") > 70:
		income.append(["Willing townspeople", base / 10])
	var bonus: int = base * cfg.stewardship_percent * c.skills.stewardship / 100
	income.append(["Stewardship %d" % c.skills.stewardship, bonus])
	var seat := Court.seat(w, id, "treasurer")
	if seat != 0:
		income.append(["Treasurer", base * w.characters[seat].skills.stewardship / 100])
	if c.perks.has("stewardship_1"):
		income.append(["Careful accounts", base / 10])
	if Legacy.has(w, c.dynasty, "coffers"):
		income.append(["Old money", base / 10])
	if lands.size() > limit:
		var subtotal := 0
		for line: Array in income:
			subtotal += line[1]
		income.append(["Over land limit (%d of %d)" % [lands.size(), limit], -(subtotal - subtotal * limit / lands.size())])
	var tribute := 0
	for v in Realm.vassals(w, id):
		var theirs := 0
		for t in Realm.domain(w, v):
			theirs += county_tax(w, t)
		var rate: int = {"light": 5, "heavy": 25}.get(w.store.obligations.get(v, "normal"), cfg.vassal_tax_percent)
		tribute += theirs * rate * Opinion.cooperation(w, v, id) / 10000
	if Estates.holds(w, id, "noble_courts"):
		tribute -= tribute / 3
	if tribute != 0:
		income.append(["Vassal taxes", tribute])
	if w.store.tributes.has(id):
		income.append(["Tribute paid", -w.store.tributes[id].monthly])
	for payer: int in w.store.tributes:
		if w.store.tributes[payer].to == id:
			income.append(["Tribute received", w.store.tributes[payer].monthly])
	var expense: Array = []
	if lost != 0:
		expense.append(["Counties in enemy hands", -lost])
	if far != 0:
		expense.append(["Stewards for distant counties", -far])
	var upkeep := 0
	for t in lands:
		for b: String in t.buildings:
			upkeep += cfg.buildings[b].cost / 900
	if upkeep != 0:
		expense.append(["Upkeep of buildings", -upkeep])
	# A full treasury draws hangers-on: splendour costs.
	if c.gold > 20000:
		expense.append(["A splendid court", -(c.gold - 20000) / 80])
	if w.store.loans.has(id):
		expense.append(["Repaying lenders", -w.store.loans[id].monthly])
	var arms: Dictionary = w.store.arms.get(id, {})
	for kind: String in arms:
		expense.append([cfg.units[kind].name, -cfg.units[kind].upkeep * arms[kind]])
	for post: String in w.store.positions.get(id, {}):
		if Court.position(w, id, post) != 0:
			expense.append([w.config.court.positions[post].name, -w.config.court.positions[post].cost])
	for army: Dictionary in w.store.armies.values():
		if army.owner == id:
			expense.append(["Army in the field", -army.men / 100])
	if w.store.companies.has(id):
		expense.append([w.store.companies[id].name, -w.store.companies[id].wage])
	if c.gold < 0:
		expense.append(["Interest on debt", c.gold / 100])
	var net := 0
	for line: Array in income + expense:
		net += line[1]
	# Tribute changes hands in Estates, once.
	if w.store.tributes.has(id):
		net += w.store.tributes[id].monthly
	for payer: int in w.store.tributes:
		if w.store.tributes[payer].to == id:
			net -= w.store.tributes[payer].monthly
	# The loan is shown with the costs but taken by Land when it falls due.
	if w.store.loans.has(id):
		net += w.store.loans[id].monthly
	return {"income": income, "expense": expense, "net": net, "held": lands.size(), "limit": limit}

static func levies(w: World, id: int) -> Dictionary:
	var cfg: Dictionary = w.config.economy
	var c: Character = w.characters[id]
	var lands := Realm.domain(w, id)
	var limit := Realm.domain_limit(w, id)
	var own := 0
	for t in lands:
		own += Land.levy_men(w, t) + (0 if w.store.risings.has(t.id) else Land.built(w, t, "levies"))
	if lands.size() > limit:
		own = own * limit / lands.size()
	own += own * Beliefs.bonus(w, c.culture, "levy_percent") / 100
	var lines: Array = [["Your counties", own]]
	var from_vassals := 0
	for v in Realm.vassals(w, id):
		var theirs := 0
		for t in Realm.counties(w, v):
			theirs += Land.levy_men(w, t)
		from_vassals += theirs * cfg.vassal_levy_percent * Opinion.cooperation(w, v, id) / 10000
	if Estates.favour(w, id, "nobles") > 70:
		from_vassals += from_vassals / 10
	if from_vassals != 0:
		lines.append(["Vassals", from_vassals])
	var seat := Court.seat(w, id, "marshal")
	if seat != 0:
		lines.append(["War leader", (own + from_vassals) * w.characters[seat].skills.war / 100])
	if c.gold < 0:
		lines.append(["Debt", -(own + from_vassals) / 4])
	if Assembly.mustering(w, id):
		lines.append(["Great muster", (own + from_vassals) / 5])
	var total := 0
	for line: Array in lines:
		total += line[1]
	return {"lines": lines, "total": total}

## Pays every ruler, or one of eight slices of them so no day carries all.
static func monthly(w: World, slice: int = -1) -> void:
	for id in Realm.rulers(w):
		if slice >= 0 and id % 8 != slice:
			continue
		var c: Character = w.characters[id]
		c.gold += report(w, id).net
		c.prestige += 2 * Realm.primary(w, id).tier
		var piety: int = 1 + c.skills.learning / 5
		for t in Realm.domain(w, id):
			piety += Land.built(w, t, "piety")
		var seat := Court.seat(w, id, "chaplain")
		if seat != 0:
			piety += w.characters[seat].skills.learning / 4
		if Estates.favour(w, id, "church") < 30:
			piety /= 2
		c.piety += piety

static func finish_buildings(w: World) -> void:
	for job: Dictionary in w.store.building.duplicate():
		if job.done <= w.today:
			w.titles[job.title].buildings.append(job.what)
			if w.config.economy.buildings[job.what].get("great", false):
				# A great work is remembered as long as its stones stand.
				var builder: int = w.titles[job.title].holder
				Standing.shift(w, builder, 8)
				w.characters[builder].prestige += 2000
				Repute.change(w, builder, "generosity", 20)
				w.note("The %s of %s is finished under %s." % [w.config.economy.buildings[job.what].name.to_lower(),
					w.titles[job.title].name.trim_prefix("County of "), w.full_name(builder)])
			w.store.building.erase(job)
