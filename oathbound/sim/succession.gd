class_name Succession
extends RefCounted
## Who inherits, under each law.

const MAX_ASCENT := 4

## Living candidates in order of precedence under the law's gender rule.
static func order(world: World, holder: int, law: String) -> Array[int]:
	var gender: String = world.laws[law].gender
	var out: Array[int] = []
	var seen: Dictionary = {holder: true}
	_line(world, holder, gender, out, seen)
	var front: Array = [holder]
	for level in MAX_ASCENT:
		var parents: Array = []
		for id: int in front:
			var c: Character = world.characters[id]
			for parent in _parents(c, gender):
				parents.append(parent)
		for parent: int in parents:
			_line(world, parent, gender, out, seen)
			if not seen.has(parent):
				seen[parent] = true
				var p: Character = world.characters[parent]
				if p.is_alive() and _eligible(p, gender):
					out.append(parent)
		front = parents
	var dynasty: int = world.characters[holder].dynasty
	if dynasty != 0:
		var rest: Array = []
		for id: int in world.living:
			var c: Character = world.characters[id]
			if c.dynasty == dynasty and not seen.has(id) and _eligible(c, gender):
				rest.append(id)
		rest.sort_custom(_precedes.bind(world, gender))
		out.append_array(rest)
	return out

static func _parents(c: Character, gender: String) -> Array:
	var list: Array = [c.father, c.mother]
	if gender == "male_only":
		list = [c.father]
	elif gender == "female_only":
		list = [c.mother]
	elif gender == "female_preference":
		list = [c.mother, c.father]
	return list.filter(func(p: int) -> bool: return p != 0)

static func _eligible(c: Character, gender: String) -> bool:
	if gender == "male_only":
		return c.sex == "m"
	if gender == "female_only":
		return c.sex == "f"
	return true

static func _rank(c: Character, gender: String) -> int:
	if gender == "male_preference":
		return 0 if c.sex == "m" else 1
	if gender == "female_preference":
		return 0 if c.sex == "f" else 1
	return 0

static func _precedes(a: int, b: int, world: World, gender: String) -> bool:
	var x: Character = world.characters[a]
	var y: Character = world.characters[b]
	var rx := _rank(x, gender)
	var ry := _rank(y, gender)
	if rx != ry:
		return rx < ry
	if x.birth != y.birth:
		return x.birth < y.birth
	return a < b

static func _sorted_children(world: World, id: int, gender: String) -> Array:
	var list: Array = world.characters[id].children.duplicate()
	list.sort_custom(_precedes.bind(world, gender))
	return list

## Depth-first, so a dead child's descendants stand in their place.
static func _line(world: World, id: int, gender: String, out: Array[int], seen: Dictionary) -> void:
	for child: int in _sorted_children(world, id, gender):
		var c: Character = world.characters[child]
		# A branch already walked is skipped: intermarried families share many of them.
		if not _eligible(c, gender) or seen.has(child):
			continue
		seen[child] = true
		if c.is_alive() and not world.store.disinherited.has(child):
			out.append(child)
		_line(world, child, gender, out, seen)

## Passes on every title of a person who has just died.
static func resolve(world: World, dead: int) -> void:
	var held := world.titles_of(dead)
	if held.is_empty():
		return
	held.sort_custom(func(a: Title, b: Title) -> bool:
		return a.tier > b.tier or (a.tier == b.tier and a.id < b.id))
	# Titles are shared out separately under each partition law.
	var by_law: Dictionary = {}
	for t in held:
		if world.laws[t.law].type == "partition":
			if not by_law.has(t.law):
				by_law[t.law] = [] as Array[Title]
			by_law[t.law].append(t)
	var shares: Dictionary = {}
	for law: String in by_law:
		shares.merge(_partition_heirs(world, dead, by_law[law]))
	var primary: Title = null
	var lines: Dictionary = {}  # law -> order of succession, the same for every title under it
	for t in held:
		var heir := 0
		if shares.has(t.id):
			heir = shares[t.id]
		elif world.laws[t.law].type == "elective":
			heir = _elect(world, dead, t)
		else:
			if not lines.has(t.law):
				lines[t.law] = order(world, dead, t.law)
			var line: Array = lines[t.law]
			heir = line[0] if not line.is_empty() else 0
		if heir == 0:
			heir = _fallback(world, dead, t)
		_add_claims(world, dead, t, heir)
		world.set_holder(t, heir)
		if primary == null:
			primary = t
		elif t.liege == 0 and t.tier < primary.tier and heir != primary.holder:
			t.liege = primary.id
		if world.age(world.characters[heir]) < world.config.adult_age:
			appoint_regent(world, t)
		world.note("%s inherits %s." % [world.full_name(heir), t.name])

## title id -> heir, sharing out partition titles among the lines of the children.
static func _partition_heirs(world: World, dead: int, shared: Array[Title]) -> Dictionary:
	var out: Dictionary = {}
	if shared.is_empty():
		return out
	var gender: String = world.laws[shared[0].law].gender
	var reps: Array[int] = []
	var ranks: Array[int] = []
	for child: int in _sorted_children(world, dead, gender):
		var c: Character = world.characters[child]
		if not _eligible(c, gender):
			continue
		var line: Array[int] = []
		if c.is_alive() and not world.store.disinherited.has(child):
			line.append(child)
		_line(world, child, gender, line, {child: true})
		if not line.is_empty():
			reps.append(line[0])
			ranks.append(_rank(c, gender))
	if reps.is_empty():
		return out
	var best: int = ranks.min()
	var heirs: Array[int] = []
	for i in reps.size():
		if ranks[i] == best:
			heirs.append(reps[i])
	for i in shared.size():
		out[shared[i].id] = heirs[i % heirs.size()]
	return out

## Each direct vassal votes; without vassals the holder's nomination decides.
static func _elect(world: World, dead: int, title: Title) -> int:
	var gender: String = world.laws[title.law].gender
	var electors: Array[int] = []
	for t: Title in world.titles.values():
		if t.liege == title.id and t.holder != dead and not electors.has(t.holder) \
				and world.characters[t.holder].is_alive():
			electors.append(t.holder)
	var candidates := order(world, dead, title.law)
	for elector in electors:
		if not candidates.has(elector) and _eligible(world.characters[elector], gender):
			candidates.append(elector)
	if candidates.is_empty():
		return 0
	if electors.is_empty():
		return title.nomination if candidates.has(title.nomination) else candidates[0]
	var votes: Dictionary = {}
	for elector in electors:
		var choice := candidates[0]
		var best := -1
		for candidate in candidates:
			var score := _appeal(world, elector, candidate, title)
			if score > best:
				best = score
				choice = candidate
		votes[choice] = votes.get(choice, 0) + 1
	var winner := candidates[0]
	for candidate in candidates:
		if votes.get(candidate, 0) > votes.get(winner, 0):
			winner = candidate
	return winner

static func _appeal(world: World, elector: int, candidate: int, title: Title) -> int:
	var e: Character = world.characters[elector]
	var c: Character = world.characters[candidate]
	var score: int = c.prestige
	for skill in Character.SKILLS:
		score += c.skills[skill]
	if e.friend == candidate:
		score += 1000
	if elector == candidate:
		score += 500
	if e.dynasty != 0 and e.dynasty == c.dynasty:
		score += 200
	if title.nomination == candidate:
		score += 100
	return score

static func _fallback(world: World, dead: int, title: Title) -> int:
	if title.liege != 0:
		var lord: int = world.titles[title.liege].holder
		if lord != dead and world.characters[lord].is_alive():
			return lord
	var sex := "f" if world.laws[title.law].gender == "female_only" else "m"
	return Life.newcomer(world, sex, 25, world.add_dynasty(Life.house_name(world))).id

static func _add_claims(world: World, dead: int, title: Title, heir: int) -> void:
	for child: int in world.characters[dead].children:
		var c: Character = world.characters[child]
		if child != heir and c.is_alive() and not c.claims.has(title.id):
			c.claims.append(title.id)

static func appoint_regent(world: World, title: Title) -> void:
	var ward: Character = world.characters[title.holder]
	for parent in [ward.mother, ward.father]:
		if parent != 0 and world.characters[parent].is_alive():
			title.regent = parent
			return
	var best := 0
	for id: int in world.living:
		var c: Character = world.characters[id]
		if id != ward.id and ward.dynasty != 0 and c.dynasty == ward.dynasty \
				and world.age(c) >= world.config.adult_age \
				and (best == 0 or c.skills.stewardship > world.characters[best].skills.stewardship):
			best = id
	if best == 0:
		best = Life.newcomer(world, "m", 40, 0).id
	title.regent = best

static func replace_regent(world: World, dead: int) -> void:
	for t: Title in world.titles.values():
		if t.regent == dead:
			appoint_regent(world, t)

static func come_of_age(world: World, id: int) -> void:
	for t in world.titles_of(id):
		t.regent = 0
