class_name Standing
extends RefCounted
## How secure a ruler's right to rule is.

static func lines(w: World, id: int) -> Array:
	var c: Character = w.characters[id]
	var out: Array = [["A lawful lord", 50]]
	var add := func(name: String, value: int) -> void:
		if value != 0:
			out.append([name, value])
	var t := Realm.primary(w, id)
	if t != null and not t.history.is_empty():
		var years: int = (w.today - t.history.back()[0]) / 365
		add.call("%d years on the seat" % years, mini(20, years * 2))
		var father_held: bool = t.history.size() > 1 and (t.history[-2][1] == c.father or t.history[-2][1] == c.mother)
		add.call("Born to it", 12 if father_held else 0)
		add.call("New to the house", -10 if t.history.size() > 1 and years < 5 and c.dynasty != 0
			and w.characters[t.history[-2][1]].dynasty != c.dynasty else 0)
	add.call("Prestige", clampi(c.prestige / 1000, -20, 15))
	add.call("Piety", clampi(c.piety / 1500, -10, 10))
	add.call("Reputation", w.store.legitimacy.get(id, 0))
	return out

static func legitimacy(w: World, id: int) -> int:
	var total := 0
	for line: Array in lines(w, id):
		total += line[1]
	return clampi(total, 0, 100)

## Deeds raise or stain a name; the memory fades month by month.
static func shift(w: World, id: int, by: int) -> void:
	w.store.legitimacy[id] = clampi(w.store.legitimacy.get(id, 0) + by, -40, 40)

static func fade(w: World) -> void:
	if Calendar.ymd(w.today)[1] % 3 != 0:
		return
	Repute.fade(w)
	# Oaths that have run out are struck from the roll.
	for key: String in w.store.pacts.keys():
		if w.store.pacts[key] <= w.today:
			w.store.pacts.erase(key)
	for id: int in w.store.muster.keys():
		if w.store.muster[id] <= w.today:
			w.store.muster.erase(id)
	for id: int in w.store.legitimacy.keys():
		var v: int = w.store.legitimacy[id]
		if v == 0 or not w.characters[id].is_alive():
			w.store.legitimacy.erase(id)
		else:
			w.store.legitimacy[id] = v - signi(v)
