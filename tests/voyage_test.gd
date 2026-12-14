extends SceneTree
const Sim = preload("res://scripts/sim.gd")


func _initialize():
	if run():
		print("Lanternwake voyages: all seven routes returned safely")
		quit()
	else:
		quit(1)


func run() -> bool:
	for i in 7:
		var sim = Sim.new()
		sim.start(23, [0, 0, 0, 0, 0, 0, 0, 0])
		sim.s.stock[2] = 120
		sim.s.hp = 4
		assert(sim.sail(i))
		assert(not sim.sail(0))
		var trip = sim.A.VOYAGES[i]
		assert(sim.idle() == 3 - trip[2])
		var ids = sim.s.away.duplicate()
		var p: int = sim.s.town.keys()[1]
		sim.assign(p, ids[0])
		assert(sim.s.town[p].who != ids[0])
		for j in trip[1]:
			var inc = sim.forecast()
			var before = sim.s.stock.duplicate()
			sim.dawn()
			for k in 4:
				assert(sim.s.stock[k] == before[k] + inc[k])
		assert(sim.s.away.is_empty() and sim.s.boat == -1)
		if i == 3:
			assert(sim.s.pop == 7 and sim.beds() == 7)
		if i == 4:
			assert(sim.s.hp == 16)
		if i == 5:
			assert(sim.skill(ids[0], "bow") == 6)
		if i == 6:
			assert(sim.s.power > 1.0)
	return true
