extends SceneTree
## Deterministic hands-off campaign test. Plays one Clover Vale lease on Ordinary.
## Every tick goes through advance(). The steward checks in four times a day.
## godot --headless --script tools/season.gd -- --detail --snapshots
const Sim = preload("res://game/sim.gd")
const W = Sim.W
const TICKS = int(Sim.DAY / Sim.STEP)
const GALLERY = "res://build/gallery"
const KEEP = {
	"wood": 65, "stone": 65, "food": 140, "tools": 40, "cloth": 55, "flour": 60, "grain": 50
}
const UPGRADE = [
	"bell", "lantern", "field", "bakery", "mill", "fishery", "weaver", "snare", "hedge"
]
var c = Sim.new()
var plans := []
var step := 0
var verbose := false
var trough := 100000
var snapshots := false
var scores := {}
var snapshot_error := false


func _initialize():
	verbose = "--detail" in OS.get_cmdline_user_args()
	snapshots = "--snapshots" in OS.get_cmdline_user_args()
	if snapshots:
		DirAccess.make_dir_recursive_absolute(GALLERY)
	c.start(137, 1, 0)
	blueprint()
	for tick in 204 * TICKS:
		if tick % (TICKS / 4) == 0:
			steward()
			if c.s.retired:
				break
		c.advance()
		if c.s.ended:
			break
		if snapshots:
			picture(tick)
		if tick % (TICKS / 4) == 0:
			trough = mini(trough, c.total("food"))
		if tick % TICKS == 0:
			if verbose or c.s.day % 10 == 1:
				ledger()
	trough = mini(trough, c.total("food"))
	ledger()
	if c.s.retired and c.s.seals == 5 and c.s.winter >= 5 and not c.s.ended and not snapshot_error:
		print(
			(
				"Five winters complete. %d orders, %d public works, %d residents, %d repelled, %d escapes."
				% [c.s.fulfilled, c.s.works.size(), c.s.people.size(), c.s.stopped, c.s.escapes]
			)
		)
		quit()
	else:
		push_error(
			(
				"Lease unfinished. Conditions %s, pending site %s"
				% [c.conditions(), plans[step] if step < plans.size() else "none"]
			)
		)
		quit(1)


func snapshot(label: String, score: int):
	if score <= scores.get(label, -1):
		return
	var path := GALLERY + "/" + label + ".bin"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if not f:
		push_error("Unable to write " + path)
		snapshot_error = true
		return
	f.store_var(c.pack().duplicate(true))
	f.close()
	scores[label] = score


func picture(tick: int):
	if c.s.day % 40 == 30 and tick % TICKS == int(38.0 / Sim.STEP):
		snapshot("year%d" % c.year(), 1)
	if not c.raid_active() or tick % 4 != 0:
		return
	var score := 0
	var daylight := 0 if c.night() else 1
	for a in c.s.raiders:
		if a.qty > 0:
			snapshot("cargo", daylight)
		var d: float = a.pos.distance_to(Vector2(28, 20))
		if d <= 6.0:
			score += 7 - ceili(d)
	if score > 0:
		var lit := 0
		for p in c.s.buildings:
			if c.s.buildings[p].get("glow", 0.0) > 0:
				lit += 1
		snapshot("incursion", score + 100 * daylight + lit * 2)


func ledger():
	print(
		(
			"Day %d pop %d mood %d seals %d orders %d works %d sites %d/%d low food %d%s"
			% [
				c.s.day,
				c.s.people.size(),
				c.morale(),
				c.s.seals,
				c.s.fulfilled,
				c.s.works.size(),
				step,
				plans.size(),
				trough,
				(
					"  " + " ".join(c.GOODS.map(func(k): return "%s %d" % [k, c.total(k)]))
					if verbose
					else ""
				)
			]
		)
	)
	trough = 100000


func plan(day: int, k: String, x: int, y: int):
	plans.append([day, k, y * W + x])


func blueprint():
	plan(1, "quarry", 23, 16)
	plan(1, "fishery", 15, 17)
	plan(1, "mill", 20, 16)
	plan(1, "bakery", 25, 18)
	plan(2, "field", 21, 25)
	plan(3, "market", 21, 13)
	plan(4, "workshop", 30, 18)
	plan(5, "lantern", 27, 21)
	plan(6, "woodcut", 30, 20)
	plan(8, "flax", 24, 25)
	plan(10, "weaver", 30, 16)
	plan(11, "bell", 27, 19)
	plan(12, "snare", 27, 20)
	plan(13, "hedge", 28, 20)
	# Perimeter with resident wickets. The single public path runs over
	# the briar and snare along the eastern face of the granary.
	for x in range(18, 29):
		plan(14, "gate" if x in [20, 25] else "wall", x, 15)
		plan(14, "gate" if x in [21, 24, 27] else "wall", x, 24)
	for y in range(16, 24):
		if c.s.terrain[y * W + 18] != "water":
			plan(14, "gate" if y in [17, 19, 23] else "wall", 18, y)
		if y != 20:
			plan(14, "gate" if y in [17, 22] else "wall", 28, y)
	plan(16, "fishery", 10, 20)
	plan(17, "well", 29, 20)
	plan(18, "house", 32, 18)
	plan(19, "field", 18, 25)
	plan(20, "clinic", 32, 20)
	plan(22, "quarry", 30, 22)
	plan(24, "orchard", 27, 25)
	plan(27, "flax", 24, 28)
	plan(30, "mill", 23, 13)
	plan(33, "bakery", 25, 13)
	plan(38, "field", 18, 28)
	plan(40, "house", 32, 16)
	plan(44, "lantern", 29, 19)
	plan(50, "field", 21, 28)
	plan(57, "house", 34, 18)
	plan(66, "bell", 29, 21)
	plan(72, "house", 34, 20)
	plan(80, "well", 29, 22)
	plan(85, "house", 32, 22)


func place_sites():
	for i in range(step, mini(step + 6, plans.size())):
		var site: Array = plans[i]
		if site[0] > c.s.day + 3:
			continue
		for p in c.footprint("field" if site[1] == "flax" else site[1], site[2]):
			if c.s.nodes.has(p) and not c.s.orders.has(p):
				c.designate(p)
	while step < plans.size() and plans[step][0] <= c.s.day:
		var k: String = plans[step][1]
		var p: int = plans[step][2]
		if not c.place("field" if k == "flax" else k, p):
			break
		if k == "flax":
			c.s.buildings[p].crop = "flax"
		step += 1


func steward():
	if c.raid_active():
		return
	if c.s.day == 1 and step == 0:
		for k in ["food", "grain", "flour", "cloth"]:
			while c.s.limits[k] < (330 if k == "food" else 150):
				c.s.limits[k] += 10
		for p in c.s.nodes:
			if c.dist(c.s.hall, p) < 11:
				c.designate(p)
	place_sites()
	for i in 3:
		var order = c.s.contracts[i]
		var k: String = c.ORDERS[order.id][1]
		var keep: int = KEEP.get(k, 0)
		if not order.done and c.total(k) >= order.qty + keep:
			c.fill_order(i)
	if c.s.day > 20 and c.total("wood") >= 100 and c.total("stone") >= 90:
		for p in c.s.buildings:
			var b = c.s.buildings[p]
			if b.k in UPGRADE and b.done and b.lv < 3:
				if c.upgrade(p):
					break
	if c.s.seals < 5:
		c.claim()
	if c.s.day > 25 and c.s.works.size() < 5:
		c.invest(c.s.works.size())
	if c.s.day > 10 and c.level("market"):
		if c.total("coin") < 900:
			for k in ["wood", "stone", "flax"]:
				if c.total(k) >= c.s.limits[k] - 20:
					c.trade(k, false)
		while c.total("food") < maxi(70, c.s.people.size() * 7) and c.trade("food", true):
			pass
