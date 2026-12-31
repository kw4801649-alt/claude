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
		if Calendar.ymd(world.today)[2] == 1:
			if not world.provinces.is_empty():
				Economy.monthly(world)
				Economy.finish_buildings(world)
				War.month(world)
				Opinion.expire(world)
				Court.monthly(world)
				Politics.monthly(world)
				Intrigue.monthly(world)
				Legacy.monthly(world)
				Beliefs.monthly(world)
				Events.monthly(world)
			for agent: RefCounted in agents:
				agent.act(world)
