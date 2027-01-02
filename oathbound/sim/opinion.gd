class_name Opinion
extends RefCounted
## Opinion is always a sum of named parts, clamped to -100..100.

static func of(w: World, a: int, b: int) -> Dictionary:
	var x: Character = w.characters[a]
	var y: Character = w.characters[b]
	var lines: Array = []
	var add := func(name: String, value: int) -> void:
		if value != 0:
			lines.append([name, value])
	if a != b:
		if x.spouse == b:
			add.call("Spouse", 25)
		if x.children.has(b) or y.children.has(a):
			add.call("Parent and child", 30)
		elif x.dynasty != 0 and x.dynasty == y.dynasty:
			add.call("Same dynasty", 10)
		for t: String in x.traits:
			if w.traits.get(t, {}).get("kind", "") != "personality":
				continue
			if y.traits.has(t):
				add.call("Both %s" % t, 10)
			elif y.traits.has(w.traits[t].get("opposite", "")):
				add.call("%s dislikes %s" % [t.capitalize(), w.traits[t].opposite], -10)
		if x.faith != "" and y.faith != "" and x.faith != y.faith:
			add.call("Different faith", -10 if Beliefs.has_tenet(w, x.faith, "tolerant") else -25)
		if x.culture != y.culture and x.culture != "" and y.culture != "":
			add.call("Foreign ways", -10)
		add.call("Their diplomacy", (y.skills.diplomacy - 8))
		add.call("Renown", mini(15, w.store.houses.get(y.dynasty, {}).get("renown", 0) / 100))
		add.call("Prestige", clampi(y.prestige / 2000, -15, 15))
		if Realm.liege_of(w, a) == b:
			var duty: String = w.store.get("obligations", {}).get(a, "normal")
			add.call("Light dues" if duty == "light" else "Heavy dues", {"light": 10, "heavy": -20}.get(duty, 0))
			if Realm.domain(w, b).size() > Realm.domain_limit(w, b):
				add.call("Liege hoards land", -15)
			if Court.expects_seat(w, b, a) and not Court.has_seat(w, b, a):
				add.call("Left off the council", -20)
			var envoy := Court.seat(w, b, "envoy")
			if envoy != 0:
				add.call("Envoy at work", w.characters[envoy].skills.diplomacy / 2)
			if y.prestige < 0:
				add.call("A liege without honour", -15)
		for line: Array in Repute.lines(w, x, b):
			add.call(line[0], line[1])
		var tie: String = w.store.bonds.get(War.key(a, b), "")
		if tie != "":
			add.call(tie.capitalize(), {"friend": 30, "rival": -30, "nemesis": -60, "lover": 35, "mentor": 20}.get(tie, 0))
		if Realm.liege_of(w, a) == b:
			add.call("A loyal heart" if x.traits.has("loyal") else "Hungry for more",
				10 if x.traits.has("loyal") else -10 if x.traits.has("ambitious") else 0)
			var nobles: int = w.store.estates.get(b, {}).get("nobles", 50)
			add.call("The nobles resent you" if nobles < 30 else "The nobles are content", -15 if nobles < 30 else 8 if nobles > 70 else 0)
		if w.store.excommunicated.has(b) and x.faith == y.faith:
			add.call("Cast out of the faith", -25)
		if y.perks.has("diplomacy_1"):
			add.call("Gracious", 8)
		if x.stress >= 200:
			add.call("Under strain", -5)
		for m: Dictionary in w.store.modifiers:
			if m.from == a and m.to == b and m.until > w.today:
				# Memories with a start date fade as they age.
				add.call(m.name, m.value * (m.until - w.today) / maxi(1, m.until - m.since) if m.has("since") else m.value)
	var total := 0
	for line: Array in lines:
		total += line[1]
	return {"total": clampi(total, -100, 100), "lines": lines}

static func total(w: World, a: int, b: int) -> int:
	return of(w, a, b).total

static func modify(w: World, from: int, to: int, name: String, value: int, days: int) -> void:
	for m: Dictionary in w.store.modifiers:
		if m.from == from and m.to == to and m.name == name:
			m.value = value
			m.until = w.today + days
			return
	w.store.modifiers.append({"from": from, "to": to, "name": name, "value": value, "until": w.today + days})

static func expire(w: World) -> void:
	w.store.modifiers = w.store.modifiers.filter(func(m: Dictionary) -> bool: return m.until > w.today)

## Percent of their dues a vassal actually delivers.
static func cooperation(w: World, vassal: int, lord: int) -> int:
	return clampi(100 + mini(0, total(w, vassal, lord)) * 6 / 10, 40, 100)
