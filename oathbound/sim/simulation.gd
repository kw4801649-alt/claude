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
		if Calendar.ymd(world.today)[2] == 1:
			for agent: RefCounted in agents:
				agent.act(world)
