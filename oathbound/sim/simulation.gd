class_name Simulation
extends RefCounted
## The daily tick. Agents (AI) act on the first of each month, through Commands.

static func advance(world: World, days: int, agents: Array = []) -> void:
	for i in days:
		world.today += 1
		for event: Array in world.scheduler.pop_due(world.today):
			var data: Dictionary = event[3]
			match event[2]:
				"monthly":
					Life.monthly(world, data.id)
				"birth":
					Life.deliver(world, data.mother, data.father)
		War.day(world)
		if not world.provinces.is_empty():
			History.day(world)
			var date := Calendar.ymd(world.today)
			var day: int = date[2]
			if date[1] == 4 and day == 20:
				Market.new_year(world)
			_systems(world, day)
			if day <= 28:
				Land.month(world, day - 1)
		# Agents run every day and each spreads its own work.
		for agent: RefCounted in agents:
			agent.act(world)

## Each monthly system has its own day, so no single day carries them all.
static func _systems(world: World, day: int) -> void:
	match day:
		1: Economy.monthly(world, 0)
		4: Economy.monthly(world, 1)
		5: Economy.monthly(world, 2)
		7: Economy.monthly(world, 3)
		8: Economy.monthly(world, 4)
		14: Economy.monthly(world, 5)
		16: Economy.monthly(world, 6)
		17: Economy.monthly(world, 7)
		2: Standing.fade(world)
		3:
			Economy.finish_buildings(world)
			War.month(world)
		6:
			Opinion.expire(world)
			Court.monthly(world)
		9: Politics.monthly(world)
		10: Estates.monthly(world, 0)
		13: Estates.monthly(world, 1)
		11: Mind.monthly(world)
		12: Intrigue.monthly(world)
		15: Legacy.monthly(world)
		19: Market.monthly(world)
		20: Ties.monthly(world)
		18: Beliefs.monthly(world)
		22:
			if Calendar.ymd(world.today)[1] == 1:
				History.record(world)
		21: Events.monthly(world)
