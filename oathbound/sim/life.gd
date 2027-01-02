class_name Life
extends RefCounted
## Births, deaths, illness, injury and coming of age.

static func house_name(world: World) -> String:
	var pool: Array = world.names.house
	var base: String = pool[world.rng.below("names", pool.size())]
	var taken: Array = world.dynasties.values()
	var candidate := base
	var n := 2
	while taken.has(candidate):
		candidate = "%s %d" % [base, n]
		n += 1
	return candidate

static func _given_name(world: World, sex: String, culture: String = "") -> String:
	var group: String = world.names.cultures.get(culture.get_slice("-", 0), "")
	var pool: Array = world.names.groups[group][sex] if group != "" else world.names[sex]
	return pool[world.rng.below("names", pool.size())]

static func _roll_skills(world: World, c: Character) -> void:
	for skill in Character.SKILLS:
		c.skills[skill] = 2 + world.rng.below("life", 9)

static func _add_trait(world: World, c: Character, id: String) -> bool:
	var spec: Dictionary = world.traits[id]
	if c.traits.has(id) or c.traits.has(spec.get("opposite", "")):
		return false
	c.traits.append(id)
	for skill: String in spec.get("skills", {}):
		c.skills[skill] = maxi(0, c.skills[skill] + spec.skills[skill])
	c.health += spec.get("health", 0)
	c.fertility += spec.get("fertility", 0)
	return true

## A generated adult with no recorded parents.
static func newcomer(world: World, sex: String, years: int, dynasty: int, culture: String = "", faith: String = "") -> Character:
	var c := Character.new()
	c.sex = sex
	c.name = _given_name(world, sex, culture)
	c.culture = culture
	c.faith = faith
	c.birth = world.today - years * 365 - world.rng.below("life", 360)
	c.dynasty = dynasty
	c.adult = true
	_roll_skills(world, c)
	world.add_character(c)
	return c

static func birth(world: World, mother: int, father: int) -> Character:
	var m: Character = world.characters[mother]
	var f: Character = world.characters[father]
	var c := Character.new()
	c.sex = "m" if world.rng.chance("life", 1, 2) else "f"
	c.name = _given_name(world, c.sex, f.culture)
	c.birth = world.today
	c.father = father
	c.mother = mother
	c.dynasty = f.dynasty if f.dynasty != 0 else m.dynasty
	c.culture = f.culture
	c.faith = f.faith
	_roll_skills(world, c)
	_inherit(world, c, m, f, "congenital")
	var ids: Array = world.traits.keys()
	ids.sort()
	for id: String in ids:
		if world.rng.chance("life", world.traits[id].get("mutate", 0), 1000):
			_add_trait(world, c, id)
	world.add_character(c)
	world.note("%s is born to %s and %s." % [world.full_name(c.id),
		world.full_name(mother), world.full_name(father)])
	return c

static func _inherit(world: World, c: Character, m: Character, f: Character, kind: String) -> void:
	var pool: Array = m.traits + f.traits
	while not pool.is_empty():
		var id: String = pool.pop_at(world.rng.below("life", pool.size()))
		var spec: Dictionary = world.traits[id]
		if spec.kind == kind and world.rng.chance("life", spec.get("inherit", 0), 1000):
			_add_trait(world, c, id)

static func monthly(world: World, id: int) -> void:
	var c: Character = world.characters[id]
	if not c.is_alive():
		return
	var cfg := world.config
	var years := world.age(c)
	var risk := 0
	for band: Array in cfg.mortality_yearly_per_100k:
		if years >= band[0]:
			risk = band[1]
	risk = risk * maxi(100, 2000 - c.health) / 1000
	if c.ill:
		risk *= cfg.illness_death_multiplier
	if world.rng.chance("death", risk, 1200000):
		world.kill(id, "illness" if c.ill else "old age" if years >= 60 else "misfortune")
		return
	if c.ill:
		if world.rng.chance("life", cfg.recovery_monthly_per_1000, 1000):
			c.ill = false
	elif world.rng.chance("life", cfg.illness_monthly_per_100k, 100000):
		c.ill = true
	if world.rng.chance("life", cfg.injury_monthly_per_100k, 100000):
		c.health = maxi(100, c.health - cfg.injury_health_loss)
		world.note("%s is injured." % world.full_name(id))
	if not c.adult and years >= cfg.adult_age:
		_come_of_age(world, c)
	_try_conception(world, c, years)
	world.scheduler.push(world.today + 30, "monthly", {"id": id})

static func _come_of_age(world: World, c: Character) -> void:
	c.adult = true
	var best: String = Character.SKILLS[0]
	for skill in Character.SKILLS:
		if c.skills[skill] > c.skills[best]:
			best = skill
	var ids: Array = world.traits.keys()
	ids.sort()
	var personalities: Array = []
	for id: String in ids:
		var spec: Dictionary = world.traits[id]
		if spec.kind == "education" and spec.skills.has(best):
			_add_trait(world, c, id)
		elif spec.kind == "personality":
			personalities.append(id)
	if c.father != 0 and c.mother != 0:
		_inherit(world, c, world.characters[c.mother], world.characters[c.father], "personality")
	var has := c.traits.filter(func(t: String) -> bool: return world.traits[t].kind == "personality").size()
	while has < 3 and not personalities.is_empty():
		if _add_trait(world, c, personalities.pop_at(world.rng.below("life", personalities.size()))):
			has += 1
	# A guardian passes on what they are best at.
	var guardian: int = world.store.guardians.get(c.id, 0)
	if guardian != 0:
		var teacher: Character = world.characters[guardian]
		var gift: String = Character.SKILLS[0]
		for skill in Character.SKILLS:
			if teacher.skills[skill] > teacher.skills[gift]:
				gift = skill
		c.skills[gift] += teacher.skills[gift] / 4
		Mind.remember(world, c.id, guardian, "Raised me", 20, 30)
		world.store.guardians.erase(c.id)
	Succession.come_of_age(world, c.id)

static func _try_conception(world: World, c: Character, years: int) -> void:
	var cfg := world.config
	if c.sex != "f" or c.pregnant or c.spouse == 0 \
			or years < cfg.fertile_from or years > cfg.fertile_to:
		return
	var husband: Character = world.characters[c.spouse]
	var room: int = maxi(0, cfg.population_cap - world.living.size())
	var chance: int = cfg.conception_monthly_per_1000 * c.fertility * husband.fertility / 1000000
	chance = chance * room / cfg.population_cap
	if c.children.size() >= cfg.large_family:
		chance /= 3
	if world.rng.chance("birth", chance, 1000):
		c.pregnant = true
		var spread: int = world.rng.below("birth", cfg.gestation_spread * 2 + 1) - cfg.gestation_spread
		world.scheduler.push(world.today + cfg.gestation_days + spread, "birth",
			{"mother": c.id, "father": husband.id})

static func deliver(world: World, mother: int, father: int) -> void:
	var m: Character = world.characters[mother]
	if not m.is_alive() or not m.pregnant:
		return
	m.pregnant = false
	birth(world, mother, father)
	if world.rng.chance("birth", world.config.maternal_death_per_1000, 1000):
		world.kill(mother, "childbirth")
