class_name Land
extends RefCounted
## People, food, order and damage in every county, and what follows from them.
## A county's `food` is months of bread in store; `spent` is men lost or away.

const MAX_FOOD := 18
const RISING_BELOW := 46

static func settle(w: World) -> void:
	for t: Title in w.titles.values():
		if t.province != 0:
			t.people = t.development * w.config.economy.people_per_development
			t.food = 9
			t.order = 70

static func level(t: Title, building: String) -> int:
	return t.buildings.count(building)

## Sum of one building effect over every level standing in a county.
static func built(w: World, t: Title, effect: String) -> int:
	var total := 0
	for b: String in t.buildings:
		total += w.config.economy.buildings[b].get(effect, 0)
	return total

static func slots(t: Title) -> int:
	return 4 + t.development / 2

## How many people the county can feed well.
static func room(w: World, t: Title) -> int:
	var per: int = w.config.economy.people_per_development
	var base: int = t.development * per * {"plains": 125, "hills": 112, "mountains": 100}[w.provinces[t.province - 1].terrain] / 100
	return base * (100 + built(w, t, "food")) / 100

static func policy(w: World, ruler: int) -> String:
	return w.store.tax.get(ruler, "fair")

## Where order is heading, and why.
static func order_lines(w: World, t: Title) -> Array:
	var ruler := t.holder
	var c: Character = w.characters[ruler]
	var lines: Array = [["Common peace", 70]]
	var add := func(name: String, value: int) -> void:
		if value != 0:
			lines.append([name, value])
	add.call("%s taxes" % w.config.economy.tax_policy[policy(w, ruler)].name, w.config.economy.tax_policy[policy(w, ruler)].order)
	add.call("Buildings", built(w, t, "order"))
	add.call("Good law and custom", Beliefs.bonus(w, Beliefs.county_culture(w, t.province), "order"))
	add.call("Hunger", -30 if t.food <= 0 else -10 if t.food < 3 else 0)
	add.call("Crowded lanes", -12 if t.people > room(w, t) else -6 if t.people * 10 > room(w, t) * 9 else 0)
	add.call("Well fed", 3 if t.food >= 12 else 0)
	add.call("War damage", -t.damage / 3)
	add.call("Dear bread", -8 if Market.price(w, t.province, "grain") > 140 else 0)
	add.call("Foreign faith", -10 if c.faith != "" and Beliefs.county_faith(w, t.province) != c.faith else 0)
	add.call("Foreign ways", -6 if c.culture != "" and Beliefs.county_culture(w, t.province) != c.culture else 0)
	add.call("Ruler's stewardship", (c.skills.stewardship - 8) / 2)
	add.call("Too much land to watch", -12 if Realm.domain(w, ruler).size() > Realm.domain_limit(w, ruler) else 0)
	add.call("Ruler is a child", -6 if w.age(c) < w.config.adult_age else 0)
	add.call("Doubtful right to rule", mini(0, (Standing.legitimacy(w, ruler) - 45) / 3))
	add.call("Newly conquered", -conquest_unrest(w, t))
	add.call("Soldiers in the county", garrison(w, t))
	add.call("Newcomers being settled", -8 if w.store.settling.has(t.province) else 0)
	add.call("The people trust the crown", maxi(0, (Standing.legitimacy(w, ruler) - 70) / 5))
	return lines

static func order_goal(w: World, t: Title) -> int:
	var total := 0
	for line: Array in order_lines(w, t):
		total += line[1]
	return clampi(total, 0, 100)

const RESENTMENT_DAYS := 1095

static func conquered(w: World, t: Title) -> void:
	w.store.conquered[t.province] = w.today

## Resentment starts at 18 and fades over three years.
static func conquest_unrest(w: World, t: Title) -> int:
	var since: int = w.today - w.store.conquered.get(t.province, -RESENTMENT_DAYS)
	return maxi(0, 18 * (RESENTMENT_DAYS - since) / RESENTMENT_DAYS)

## The holder's own soldiers keep the peace, more so among fewer people.
static func garrison(w: World, t: Title) -> int:
	var men := 0
	for army: Dictionary in w.store.armies.values():
		if army.at == t.province and army.owner == t.holder:
			men += army.men
	return mini(12, men * 400 / maxi(1, t.people))

## True while an enemy holds the county in any war.
static func in_enemy_hands(w: World, t: Title) -> bool:
	var marks: Dictionary = w.store.occupied.get(t.province, {})
	for war_id: int in marks:
		if w.store.wars.has(war_id) and marks[war_id] != War.side_of_county(w, w.store.wars[war_id], t):
			return true
	return false

static func _settle(w: World, t: Title) -> void:
	if not w.store.settling.has(t.province):
		return
	var job: Dictionary = w.store.settling[t.province]
	if job.by != t.holder:
		w.store.settling.erase(t.province)
	elif w.today >= job.done:
		w.store.settling.erase(t.province)
		w.store.county_culture[t.province] = job.culture
		w.note("%s now follows %s ways." % [t.name, job.culture])
		w.touch()

## Percent of the normal tax a county pays, and why.
static func yield_percent(w: World, t: Title) -> int:
	if w.store.risings.has(t.id):
		return 0
	var per: int = w.config.economy.people_per_development
	var peopled := clampi(t.people * 100 / maxi(1, t.development * per), 40, 160)
	return peopled * (65 + t.order / 2) / 100 * (100 - t.damage) / 100

## Men this county can still put in the field.
static func levy_men(w: World, t: Title) -> int:
	if w.store.risings.has(t.id) or in_enemy_hands(w, t):
		return 0
	var full: int = t.people * w.config.economy.levy_per_thousand / 1000
	return maxi(0, full - t.spent) * (70 + t.order * 3 / 7) / 100

## The dead are taken from the homes they came from.
static func lose_men(w: World, ruler: int, men: int) -> void:
	var lands := Realm.counties(w, ruler)
	var total := 0
	for t: Title in lands:
		total += t.people
	if total <= 0 or men <= 0:
		return
	for t: Title in lands:
		var share: int = men * t.people / total
		t.people = maxi(500, t.people - share)
		t.spent += share

## A month for every county, or for one of 28 slices of them so no day carries all.
static func month(w: World, slice: int = -1) -> void:
	var date := Calendar.ymd(w.today)
	var harvest: bool = date[1] == 9
	var weather := 0
	for t: Title in w.titles.values():
		if t.province == 0 or (slice >= 0 and t.province % 28 != slice):
			continue
		if harvest:
			# Neighbouring counties share a summer.
			weather = 100 + ((date[0] * 31 + int(w.provinces[t.province - 1].x) / 300 * 17 + int(w.provinces[t.province - 1].y) / 300 * 53 + w.rng.seed_value) % 61) - 30
			_harvest(w, t, weather)
		_month_of(w, t)
	if slice <= 0:
		for ruler: int in w.store.loans.keys():
			_repay(w, ruler)
		if date[1] == 10:
			_harvest_news(w)

static func _harvest(w: World, t: Title, weather: int) -> void:
	var fed := clampi(room(w, t) * 100 / maxi(1, t.people), 40, 150)
	var hands: int = clampi(100 - t.spent * 1000 / maxi(1, t.people) * 2, 60, 100)
	var skill := Beliefs.bonus(w, Beliefs.county_culture(w, t.province), "food_percent")
	weather += Market.SEASONS[Market.season(w, t.province)][1]
	# Without salt the store will not keep.
	weather -= 10 if Market.price(w, t.province, "salt") > 140 else 0
	var months: int = (12 + 12 * skill / 100) * fed / 100 * weather / 100 * hands / 100 * (100 - t.damage) / 100
	t.food = clampi(t.food + months, 0, MAX_FOOD + built(w, t, "store"))

static func _month_of(w: World, t: Title) -> void:
	t.food = maxi(0, t.food - 1)
	_settle(w, t)
	var goal := order_goal(w, t)
	t.order += clampi(goal - t.order, -3, 2)
	var space := room(w, t)
	if t.food <= 0:
		t.people = maxi(500, t.people - t.people / 120)
	elif t.damage < 20 and t.people < space:
		t.people += maxi(1, t.people * (space - t.people) / space / 450)
	elif t.people > space:
		t.people -= (t.people - space) / 100
	t.damage = maxi(0, t.damage - 1)
	t.spent = maxi(0, t.spent - maxi(1, t.spent / 30))
	_sickness(w, t)
	_prosper(w, t)
	_rising(w, t)

static func _sickness(w: World, t: Title) -> void:
	if t.plague > 0:
		t.plague -= 1
		t.people = maxi(500, t.people - t.people / 40)
		if t.plague == 3:
			# It travels to a neighbour once.
			var near: Array = w.provinces[t.province - 1].neighbours.duplicate()
			# Ships carry it too.
			for s: Array in w.provinces[t.province - 1].sea.slice(0, 4):
				near.append(s[0])
			if not near.is_empty() and w.rng.chance("land", 2, 5):
				var other := Realm.county(w, int(near[w.rng.below("land", near.size())]))
				if other != null and other.plague == 0:
					other.plague = 5
	elif w.rng.chance("land", 3 if t.food <= 0 else 1, 40000):
		t.plague = 6
		w.note("Pestilence breaks out in %s." % t.name)

## Peace and plenty make a county richer over the years; ruin makes it poorer.
static func _prosper(w: World, t: Title) -> void:
	if t.order >= 70 and t.food >= 6 and t.damage == 0:
		t.growth += 1 + built(w, t, "trade") / 6
	elif t.damage > 40 or t.food <= 0:
		t.growth -= 4
	# The richer a county already is, the harder the next step.
	if t.growth >= 120 + t.development * t.development * 30 and t.development < 16:
		t.growth = 0
		t.development += 1
		w.note("%s grows more prosperous." % t.name)
		w.touch()
	elif t.growth <= -120 and t.development > 1:
		t.growth = 0
		t.development -= 1
		w.note("%s falls into decline." % t.name)
		w.touch()

static func _rising(w: World, t: Title) -> void:
	if w.store.risings.has(t.id):
		var r: Dictionary = w.store.risings[t.id]
		r.months += 1
		t.damage = mini(60, t.damage + 2)
		if r.months >= 12 or t.order >= 50:
			w.store.risings.erase(t.id)
			t.order = maxi(t.order, 40)
			w.note("The rising in %s burns itself out." % t.name)
	elif t.order < RISING_BELOW and w.rng.chance("land", RISING_BELOW - t.order, 500):
		w.store.risings[t.id] = {"men": maxi(100, t.people * 8 / 1000), "months": 0}
		var causes: Array = order_lines(w, t).filter(func(l: Array) -> bool: return l[1] < 0)
		causes.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
		var why := ", ".join(causes.slice(0, 2).map(func(l: Array) -> String: return l[0].to_lower()))
		w.note("The people rise in %s%s." % [t.name, ": " + why if why != "" else ""])

## An army in the county breaks a rising, at a price in blood.
static func crush(w: World, t: Title, army: Dictionary) -> void:
	var r: Dictionary = w.store.risings[t.id]
	if army.men < r.men:
		return
	army.men -= r.men / 4
	lose_men(w, army.owner, r.men / 4)
	t.people = maxi(500, t.people - r.men)
	t.damage = mini(60, t.damage + 10)
	t.order = 35
	w.store.risings.erase(t.id)
	w.note("%s puts down the rising in %s." % [w.full_name(army.owner), t.name])

static func _repay(w: World, ruler: int) -> void:
	var loan: Dictionary = w.store.loans[ruler]
	if not w.characters[ruler].is_alive():
		w.store.loans.erase(ruler)
		return
	w.characters[ruler].gold -= loan.monthly
	loan.left -= 1
	if loan.left <= 0:
		w.store.loans.erase(ruler)

static func _harvest_news(w: World) -> void:
	if w.player == 0:
		return
	var hungry: Array = Realm.domain(w, w.player).filter(func(t: Title) -> bool: return t.food < 6)
	if hungry.is_empty():
		return
	w.note("A thin harvest leaves %s short of bread." % ", ".join(hungry.slice(0, 3).map(func(t: Title) -> String: return t.name.trim_prefix("County of "))))

# --- trade ------------------------------------------------------------------

## Tenths of gold a month a county earns by trading with its neighbours.
static func trade(w: World, t: Title) -> int:
	if w.store.risings.has(t.id) or w.store.occupied.has(t.province):
		return 0
	var made := Market.produce(w, t)
	var worth := built(w, t, "trade")
	if worth == 0:
		return made
	var p: Dictionary = w.provinces[t.province - 1]
	var links := 0
	var near: Array = p.neighbours.duplicate()
	for s: Array in p.sea:
		near.append(s[0])
	for raw: Variant in near:
		var other := Realm.county(w, int(raw))
		if other == null or w.store.occupied.has(int(raw)):
			continue
		if other.holder != t.holder and (Market.embargoed(w, t.holder, other.holder)
				or not War.between(w, t.holder, other.holder).is_empty()):
			continue
		# Any friendly neighbour buys and sells; a town with a market does twice as much.
		links += 2 if other.buildings.has("market") or other.buildings.has("port") or other.development >= 5 else 1
	var earned: int = worth * mini(links + (2 if p.coastal else 0), 8) * yield_percent(w, t) / 500
	return made + earned + earned * Beliefs.bonus(w, Beliefs.county_culture(w, t.province), "trade_percent") / 100
