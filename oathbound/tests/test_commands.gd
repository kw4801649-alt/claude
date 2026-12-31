extends GutTest

const H := preload("res://tests/helpers.gd")
var w: World

func before_each() -> void:
	w = H.world()

func _rejects(cmd: Command, why: String) -> void:
	var before := w.state_hash()
	assert_ne(w.apply(cmd), "", why)
	assert_eq(w.state_hash(), before, why + " left the state unchanged")

func test_marry_joins_two_adults() -> void:
	var a := H.person(w, "m", 20)
	var b := H.person(w, "f", 18)
	assert_eq(w.apply(MarryCommand.new(a.id, b.id)), "")
	assert_eq(a.spouse, b.id)
	assert_eq(b.spouse, a.id)

func test_marry_rejections() -> void:
	var dyn := H.dynasty(w)
	var father := H.person(w, "m", 50, 0, 0, dyn)
	var son := H.person(w, "m", 20, father.id)
	var daughter := H.person(w, "f", 18, father.id)
	var child := H.person(w, "f", 15)
	var woman := H.person(w, "f", 30)
	_rejects(MarryCommand.new(son.id, son.id), "self")
	_rejects(MarryCommand.new(son.id, child.id), "under 16")
	_rejects(MarryCommand.new(son.id, daughter.id), "siblings")
	_rejects(MarryCommand.new(father.id, daughter.id), "parent and child")
	_rejects(MarryCommand.new(son.id, 999), "unknown")
	_rejects(MarryCommand.new(son.id, father.id), "same sex")
	w.apply(MarryCommand.new(father.id, woman.id))
	_rejects(MarryCommand.new(son.id, woman.id), "already married")
	daughter.death = w.today
	_rejects(MarryCommand.new(H.person(w, "m", 30).id, daughter.id), "dead")

func test_grant_title_needs_owner_and_living_target() -> void:
	var a := H.person(w, "m", 30)
	var b := H.person(w, "m", 30)
	var t := H.title(w, a.id)
	_rejects(GrantTitleCommand.new(b.id, t.id, a.id), "not the holder")
	_rejects(GrantTitleCommand.new(a.id, t.id, a.id), "to self")
	assert_eq(w.apply(GrantTitleCommand.new(a.id, t.id, b.id)), "")
	assert_eq(t.holder, b.id)
	assert_eq(t.history.back()[1], b.id)

func test_set_law_and_nomination() -> void:
	var a := H.person(w, "m", 30)
	var b := H.person(w, "m", 20)
	var t := H.title(w, a.id)
	_rejects(SetLawCommand.new(a.id, t.id, "no_such_law"), "unknown law")
	_rejects(NominateCommand.new(a.id, t.id, b.id), "not elective")
	assert_eq(w.apply(SetLawCommand.new(a.id, t.id, "male_preference_elective")), "")
	assert_eq(w.apply(NominateCommand.new(a.id, t.id, b.id)), "")
	assert_eq(t.nomination, b.id)

func test_hash_changes_with_state() -> void:
	var before := w.state_hash()
	H.person(w, "m", 20)
	assert_ne(w.state_hash(), before)
