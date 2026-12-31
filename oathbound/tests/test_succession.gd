extends GutTest

const H := preload("res://tests/helpers.gd")
var w: World
var dyn: int
var king: Character

func before_each() -> void:
	w = H.world()
	dyn = H.dynasty(w)
	king = H.person(w, "m", 60, 0, 0, dyn)

func kid(sex: String, age: int, parent: Character = king) -> Character:
	if parent.sex == "m":
		return H.person(w, sex, age, parent.id)
	return H.person(w, sex, age, 0, parent.id, parent.dynasty)

func die(c: Character) -> void:
	w.kill(c.id, "test")

func test_male_preference_takes_eldest_son_over_elder_daughter() -> void:
	var t := H.title(w, king.id)
	var daughter := kid("f", 30)
	var son := kid("m", 20)
	die(king)
	assert_eq(t.holder, son.id)
	assert_has(daughter.claims, t.id)

func test_male_only_ignores_daughters_and_their_sons() -> void:
	var t := H.title(w, king.id, "male_only_primogeniture")
	var daughter := kid("f", 30)
	kid("m", 5, daughter)
	var brother := H.person(w, "m", 50, 0, 0, dyn)
	var grandfather := H.person(w, "m", 80, 0, 0, dyn)
	grandfather.death = w.today
	w.set_parents(king.id, grandfather.id, 0)
	w.set_parents(brother.id, grandfather.id, 0)
	die(king)
	assert_eq(t.holder, brother.id)

func test_equal_takes_eldest_child() -> void:
	var t := H.title(w, king.id, "equal_primogeniture")
	var daughter := kid("f", 30)
	kid("m", 20)
	die(king)
	assert_eq(t.holder, daughter.id)

func test_female_preference_and_female_only() -> void:
	var t := H.title(w, king.id, "female_preference_primogeniture")
	var u := H.title(w, king.id, "female_only_primogeniture")
	var son := kid("m", 30)
	var daughter := kid("f", 20)
	die(king)
	assert_eq(t.holder, daughter.id)
	assert_eq(u.holder, daughter.id)
	assert_has(son.claims, t.id)

func test_grandchild_by_dead_heir_beats_living_uncle() -> void:
	var t := H.title(w, king.id)
	var first := kid("m", 35)
	var second := kid("m", 30)
	var grandson := kid("m", 17, first)
	die(first)
	die(king)
	assert_eq(t.holder, grandson.id)
	assert_has(second.claims, t.id)

func test_wider_kin_cousin() -> void:
	var t := H.title(w, king.id)
	var grandfather := H.person(w, "m", 90, 0, 0, dyn)
	var father := H.person(w, "m", 70, grandfather.id)
	var uncle := H.person(w, "m", 65, grandfather.id)
	var cousin := kid("m", 30, uncle)
	w.set_parents(king.id, father.id, 0)
	die(grandfather)
	die(father)
	die(uncle)
	die(king)
	assert_eq(t.holder, cousin.id)

func test_child_heir_gets_regent_until_adult() -> void:
	var t := H.title(w, king.id)
	var queen := H.person(w, "f", 30)
	w.apply(MarryCommand.new(king.id, queen.id))
	var heir := H.person(w, "m", 10, king.id, queen.id)
	die(king)
	assert_eq(t.holder, heir.id)
	assert_eq(t.regent, queen.id)
	die(queen)
	assert_ne(t.regent, queen.id)
	assert_ne(t.regent, 0, "a dead regent is replaced")
	Succession.come_of_age(w, heir.id)
	assert_eq(t.regent, 0)

func test_partition_splits_titles_and_keeps_juniors_under_primary() -> void:
	var duchy := H.title(w, king.id, "male_preference_partition", Title.DUCHY)
	var c1 := H.title(w, king.id, "male_preference_partition", Title.COUNTY, duchy.id)
	var c2 := H.title(w, king.id, "male_preference_partition", Title.COUNTY, duchy.id)
	var first := kid("m", 30)
	var second := kid("m", 25)
	kid("f", 27)
	die(king)
	assert_eq(duchy.holder, first.id)
	assert_eq(c1.holder, second.id)
	assert_eq(c2.holder, first.id)
	assert_eq(c1.liege, duchy.id)

func test_elective_follows_votes() -> void:
	var t := H.title(w, king.id, "male_preference_elective", Title.KINGDOM)
	kid("m", 30)
	var nephew := H.person(w, "m", 25, 0, 0, dyn)
	var lords: Array[Character] = []
	for i in 3:
		lords.append(H.person(w, "m", 40, 0, 0, H.dynasty(w)))
		H.title(w, lords[i].id, "male_preference_primogeniture", Title.COUNTY, t.id)
		lords[i].friend = nephew.id
	die(king)
	assert_eq(t.holder, nephew.id)

func test_elective_with_no_electors_uses_nomination() -> void:
	var t := H.title(w, king.id, "male_preference_elective")
	kid("m", 30)
	var second := kid("m", 20)
	w.apply(NominateCommand.new(king.id, t.id, second.id))
	die(king)
	assert_eq(t.holder, second.id)

func test_no_heir_goes_to_liege_holder() -> void:
	var emperor := H.person(w, "m", 40, 0, 0, H.dynasty(w))
	var top := H.title(w, emperor.id, "male_preference_primogeniture", Title.KINGDOM)
	var t := H.title(w, king.id, "male_preference_primogeniture", Title.COUNTY, top.id)
	die(king)
	assert_eq(t.holder, emperor.id)

func test_no_heir_and_no_liege_creates_a_flagged_holder() -> void:
	var t := H.title(w, king.id)
	die(king)
	assert_ne(t.holder, king.id)
	var c: Character = w.characters[t.holder]
	assert_true(c.is_alive())
	assert_eq(c.provenance, "generated")

func test_ruler_and_heir_dying_same_day() -> void:
	var t := H.title(w, king.id)
	var first := kid("m", 30)
	var second := kid("m", 28)
	die(first)
	die(king)
	assert_eq(t.holder, second.id)

func test_partition_applies_each_titles_own_gender_rule() -> void:
	var open_title := H.title(w, king.id, "male_preference_partition", Title.DUCHY)
	var men_only := H.title(w, king.id, "male_only_partition", Title.COUNTY)
	var daughter := kid("f", 30)
	var brother := H.person(w, "m", 50, 0, 0, dyn)
	var father := H.person(w, "m", 80, 0, 0, dyn)
	w.set_parents(king.id, father.id, 0)
	w.set_parents(brother.id, father.id, 0)
	die(father)
	die(king)
	assert_eq(open_title.holder, daughter.id)
	assert_eq(men_only.holder, brother.id)
