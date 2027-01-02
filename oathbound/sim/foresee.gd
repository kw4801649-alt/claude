class_name Foresee
extends RefCounted
## What an action would change, found by doing it to a copy of the world.

static func copy(w: World) -> World:
	return World.from_dict(w.to_dict().duplicate(true), w.scenario_path, w)

static func _measure(w: World, id: int) -> Dictionary:
	var c: Character = w.characters[id]
	var out := {"Gold": c.gold / 10, "Prestige": c.prestige / 10, "Piety": c.piety / 10, "Stress": c.stress}
	if Realm.primary(w, id) == null:
		return out
	out["Income a month"] = Economy.report(w, id).net / 10.0
	out["Men you can raise"] = Economy.levies(w, id).total
	out["Right to rule"] = Standing.legitimacy(w, id)
	var lands := Realm.domain(w, id)
	if not lands.is_empty():
		var sum := 0
		for t: Title in lands:
			sum += Land.order_goal(w, t)
		out["Order your counties head for"] = sum / lands.size()
	for estate: String in Estates.NAMES:
		var goal := 0
		for line: Array in Estates.lines(w, id, estate):
			goal += line[1]
		out["%s, in time" % Estates.NAMES[estate]] = clampi(goal, 0, 100)
		out["%s, now" % Estates.NAMES[estate]] = Estates.favour(w, id, estate)
	for axis: String in Repute.AXES:
		out["Name for %s" % Repute.NAMES[axis].to_lower()] = Repute.of(w, id, axis)
	out["Wars"] = War.of(w, id).size()
	out["Counties held"] = lands.size()
	return out

static func _people(w: World, id: int, command: Command) -> Array:
	var out: Array = []
	var add := func(who: Variant) -> void:
		if who is int and who != 0 and who != id and w.characters.has(who) and w.characters[who].is_alive() and not out.has(who):
			out.append(who)
	for field: String in ["other", "vassal", "person", "target"]:
		add.call(command.get(field))
	add.call(w.characters[id].spouse)
	add.call(Realm.liege_of(w, id))
	for v: int in Realm.vassals(w, id):
		add.call(v)
	for v: int in Court.courtiers(w, id).slice(0, 8):
		add.call(v)
	return out

## [[text, good]] for what happens to `actor` at once and what is set in motion.
static func of(w: World, actor: int, command: Command) -> Array:
	var reason := command.validate(w)
	if reason != "":
		return [["Not possible: %s" % reason, false]]
	var then := copy(w)
	# The copy must not tell what chance will bring, so its dice are thrown elsewhere.
	for stream: Variant in then.rng.states.keys():
		then.rng.states.erase(stream)
	then.rng.seed_value += 7777
	var people := _people(w, actor, command)
	var before := _measure(w, actor)
	var feelings: Dictionary = {}
	for id: int in people:
		feelings[id] = Opinion.total(w, id, actor)
	then.apply(command)
	var after := _measure(then, actor)
	var out: Array = []
	var bad := ["Stress", "Wars"]
	for key: String in before:
		if after.has(key) and after[key] != before[key]:
			var up: bool = after[key] > before[key]
			out.append(["%s: %s to %s" % [key, _number(before[key]), _number(after[key])], up != (key in bad)])
	var moved: Array = []
	for id: int in people:
		var now := Opinion.total(then, id, actor)
		if now != feelings[id]:
			moved.append([id, now - feelings[id], now])
	moved.sort_custom(func(a: Array, b: Array) -> bool: return absi(a[1]) > absi(b[1]))
	for entry: Array in moved.slice(0, 6):
		out.append(["%s: %+d to %+d" % [w.full_name(entry[0]), entry[1], entry[2]], entry[1] > 0])
	if moved.size() > 6:
		out.append(["%d others change their minds too" % (moved.size() - 6), true])
	if command is Deal.Spend and command.kind != "insult":
		out = [["Chance of it going well: %d in 100" % Ties.chance(w, actor, command.other, command.kind), true]]
	if out.is_empty():
		out.append(["Nothing changes at once; any effect comes with time.", true])
	return out

static func _number(v: Variant) -> String:
	return String.num(v, 1).trim_suffix(".0") if v is float else str(v)
