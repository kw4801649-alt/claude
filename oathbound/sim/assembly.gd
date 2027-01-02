class_name Assembly
extends RefCounted
## The great men and women of a realm, who must consent to weighty things.

static func voters(w: World, ruler: int) -> Array:
	var out: Array = []
	for id: int in w.store.council.get(ruler, {}).values():
		if id != ruler and w.characters[id].is_alive() and not out.has(id):
			out.append(id)
	var vassals: Array = Realm.vassals(w, ruler).duplicate()
	var size := func(v: int) -> int: return Realm.counties(w, v).size()
	vassals.sort_custom(func(a: int, b: int) -> bool:
		return size.call(a) > size.call(b) or (size.call(a) == size.call(b) and a < b))
	for v: int in vassals:
		if out.size() >= 7:
			break
		if not out.has(v) and w.characters[v].is_alive():
			out.append(v)
	# A lord without great vassals hears family and household instead.
	var home: Array = [w.characters[ruler].spouse] if w.characters[ruler].spouse != 0 else []
	home.append_array(w.characters[ruler].children)
	home.append_array(Court.courtiers(w, ruler))
	for v: int in home:
		if out.size() >= 4:
			break
		if v != ruler and not out.has(v) and w.characters[v].is_alive() and w.age(w.characters[v]) >= w.config.adult_age:
			out.append(v)
	return out

## Too small a following to call an assembly: the ruler simply decides.
static func sits(w: World, ruler: int) -> bool:
	return not voters(w, ruler).is_empty()

static func motions(w: World, ruler: int) -> Dictionary:
	var out := {"aid": "Grant me a war aid", "muster": "Call a great muster", "harsh": "Let the taxes be harsh"}
	var title := Realm.primary(w, ruler)
	if title != null:
		for law: String in w.laws:
			if law != title.law:
				out["law:" + law] = "Change succession to %s" % law.replace("_", " ")
	return out

## Why one voter leans as they do. Zero or more means yes.
static func lines(w: World, voter: int, ruler: int, motion: String) -> Array:
	var c: Character = w.characters[voter]
	var out: Array = []
	var add := func(name: String, value: int) -> void:
		if value != 0:
			out.append([name, value])
	add.call("What they think of you", Opinion.total(w, voter, ruler) / 3)
	add.call("Your right to rule", (Standing.legitimacy(w, ruler) - 45) / 4)
	var at_war := not War.of(w, ruler).is_empty()
	var kind := motion.get_slice(":", 0)
	match kind:
		"aid":
			add.call("It is their silver", -14 + Mind.temper(c, "greed") * -5)
			add.call("The realm is at war", 14 if at_war else -8)
		"muster":
			add.call("Their men and harvests", -10)
			add.call("A taste for war", Mind.temper(c, "boldness") * 7)
			add.call("The realm is at war", 14 if at_war else -10)
		"harsh":
			add.call("Pity for the poor", -8 - Mind.temper(c, "mercy") * 5)
			add.call("Their share of it", Mind.temper(c, "greed") * 5)
		"law":
			add.call("Custom is custom", -10)
			add.call("A loyal heart", Mind.temper(c, "loyalty") * 6)
	var tie := Mind.bond(w, voter, ruler)
	add.call("Bound to you", 18 if tie in ["friend", "lover", "mentor"] else -18 if tie in ["rival", "nemesis"] else 0)
	add.call("Your persuasion", w.store.sway.get(ruler, {}).get(voter, 0))
	return out

static func lean(w: World, voter: int, ruler: int, motion: String) -> int:
	var total := 0
	for line: Array in lines(w, voter, ruler, motion):
		total += line[1]
	return total

## {yes, no, passes}
static func tally(w: World, ruler: int, motion: String) -> Dictionary:
	var yes := 0
	var all := voters(w, ruler)
	for v: int in all:
		yes += 1 if lean(w, v, ruler, motion) >= 0 else 0
	return {"yes": yes, "no": all.size() - yes, "passes": not sits(w, ruler) or yes * 2 >= all.size()}

static func mustering(w: World, ruler: int) -> bool:
	return w.store.muster.get(ruler, 0) > w.today

## Those who spoke against a thing that was done anyway hold it against their lord.
static func _overrule(w: World, ruler: int, motion: String) -> void:
	for v: int in voters(w, ruler):
		if lean(w, v, ruler, motion) < 0:
			Mind.remember(w, v, ruler, "Overruled me", -6, 4)

## A change of law made outside a sitting still counts as this year's law motion.
static func settle_law(w: World, ruler: int, law: String) -> void:
	_overrule(w, ruler, "law:" + law)
	w.store.cooldowns["motion:%d:law" % ruler] = w.today + 365
	w.store.sway.erase(ruler)

static func enact(w: World, ruler: int, motion: String) -> bool:
	var count := tally(w, ruler, motion)
	var all := voters(w, ruler)
	if not count.passes:
		Standing.shift(w, ruler, -3)
		w.note("The assembly of %s refuses them, %d to %d." % [w.full_name(ruler), count.no, count.yes])
	else:
		_overrule(w, ruler, motion)
		match motion.get_slice(":", 0):
			"aid":
				var raised := 0
				for v: int in Realm.vassals(w, ruler):
					var c: Character = w.characters[v]
					var gift: int = clampi(c.gold / 4, 0, 3000)
					c.gold -= gift
					raised += gift
					Mind.remember(w, v, ruler, "Took a war aid", -10, 4)
				# The towns and the church pay their part.
				raised += Realm.domain(w, ruler).reduce(func(n: int, t: Title) -> int: return n + t.development * 20, 0)
				w.characters[ruler].gold += raised
			"muster":
				w.store.muster[ruler] = w.today + 730
				for t: Title in Realm.counties(w, ruler):
					t.spent = 0
			"harsh":
				w.store.tax[ruler] = "harsh"
			"law":
				var title := Realm.primary(w, ruler)
				title.law = motion.get_slice(":", 1)
				title.nomination = 0
		if w.player == ruler:
			w.note("Your assembly consents, %d to %d." % [count.yes, count.no])
	w.store.sway.erase(ruler)
	return count.passes
