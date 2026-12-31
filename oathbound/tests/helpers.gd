extends RefCounted
## Builders for small hand-made worlds.

static func world() -> World:
	var w := World.new(1)
	w.today = Calendar.day(1066, 1, 6)
	w.load_content()
	return w

static func person(w: World, sex: String, age: int, father: int = 0, mother: int = 0,
		dynasty: int = 0) -> Character:
	var c := Character.new()
	c.sex = sex
	c.birth = w.today - age * 365 - age / 4 - 1
	c.father = father
	c.mother = mother
	if dynasty == 0 and father != 0:
		dynasty = w.characters[father].dynasty
	c.dynasty = dynasty
	w.add_character(c)
	c.name = "P%d" % c.id
	return c

static func title(w: World, holder: int, law: String = "male_preference_primogeniture",
		tier: int = Title.COUNTY, liege: int = 0) -> Title:
	var t := Title.new()
	t.holder = holder
	t.law = law
	t.tier = tier
	t.liege = liege
	w.add_title(t)
	t.name = "T%d" % t.id
	return t

static func dynasty(w: World) -> int:
	return w.add_dynasty("House %d" % (w.dynasties.size() + 1))
