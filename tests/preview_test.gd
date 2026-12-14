extends SceneTree

const Sim = preload("res://scripts/sim.gd")


func _initialize():
	if verify():
		print("Lanternwake previews: placement matches built stats on all 24 islands")
		quit()
	else:
		quit(1)


func verify() -> bool:
	for i in 24:
		var sim = Sim.new()
		sim.start(i, [0, 0, 0, 0, 0, 2, 0, 0])
		sim.s.stock = [999, 999, 999, 999]
		sim.s.skills[4] = [5, 6, 3]
		sim.s.learn = [0, 1, 6]
		for k in sim.A.TOWERS + sim.A.JOBS:
			var before = sim.s.duplicate(true)
			var p = -1
			for q in sim.tiles:
				if sim.valid(k, q):
					p = q
					break
			assert(p != -1)
			var b = sim.preview(k)
			assert(b.who == 4 and sim.s == before)
			var power = sim.damage(p, b) if k in sim.A.TOWERS else sim.output(p, b)
			assert(sim.build(k, p) and sim.s.town[p] == b)
			assert(power == (sim.damage(p) if k in sim.A.TOWERS else sim.output(p)))
			sim.restore(before)
	return true
