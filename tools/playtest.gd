extends SceneTree
## Deterministic campaign balance run using only player actions.
## godot --headless --script tools/playtest.gd -- 1 12 24 --detail
## Omit island numbers to play all. Other flags include --commissions,
## --no-skills, --stars=2 (per previous island) and --difficulty=1.

const Sim = preload("res://scripts/sim.gd")
const A = preload("res://scripts/almanac.gd")
const DT := 1.0 / 30.0
const SEQUENCE := [
	"bow", "bow", "sun", "frost", "sun", "spark", "sun", "spark", "sun", "frost", "sun", "spark", "sun"
]
var sim
var detail := false
var skills := true
var commissions := false
var frames := false
var stars := 2
var difficulty := 1
var elapsed := 0.0
var victories := 0
var total_stars := 0
var total_nights := 0
var orders: Array = []


func _initialize():
	var selected := []
	for arg in OS.get_cmdline_user_args():
		if arg == "--frames":
			frames = true
		elif arg == "--detail":
			detail = true
		elif arg == "--no-skills":
			skills = false
		elif arg == "--commissions":
			commissions = true
		elif arg.begins_with("--stars="):
			stars = clampi(int(arg.get_slice("=", 1)), 0, 3)
		elif arg.begins_with("--difficulty="):
			difficulty = clampi(int(arg.get_slice("=", 1)), 0, 2)
		elif arg.is_valid_int() and int(arg) >= 1 and int(arg) <= A.ISLES.size():
			selected.append(int(arg) - 1)
		else:
			printerr("Unknown option or island ", arg)
			quit(2)
			return
	if selected.is_empty():
		selected = range(A.ISLES.size())
	for i in selected:
		if not play_island(i):
			quit(1)
			return
	print(
		(
			"Cleared %d/%d   %d stars   %d nights held   %.1f min at 1x excluding decisions"
			% [victories, selected.size(), total_stars, total_nights, elapsed / 60.0]
		)
	)
	quit()


func ranks(i: int) -> Array:
	# Keep unspent stars until the next perk is affordable. No refunds between islands.
	var purse := i * stars
	var r := [0, 0, 0, 0, 0, 0, 0, 0]
	for k in [0, 1, 4, 5, 0, 1, 6, 6, 5, 0, 5, 1, 4, 3, 7, 4, 6, 7, 3, 2, 7, 3, 2, 2]:
		if purse < r[k] + 1:
			break
		r[k] += 1
		purse -= r[k]
	return r


func play_island(i: int) -> bool:
	sim = Sim.new()
	sim.start(i, ranks(i), difficulty)
	var ticks := 0
	var low: int = sim.s.hp
	var held := 0
	while sim.s.phase == "day":
		orders.clear()
		morning()
		var night: int = sim.s.night
		if frames and (night == sim.goal or night == 9):
			DirAccess.make_dir_recursive_absolute("res://build/gallery")
			var file = FileAccess.open("res://build/gallery/island-%d-%d.state" % [i + 1, night], FileAccess.WRITE)
			file.store_var(sim.report())
			file.close()
		sim.begin()
		if sim.s.phase != "night":
			push_error("Unable to start a night")
			return false
		while sim.s.phase == "night":
			sim.step(DT)
			if skills and sim.s.phase == "night":
				sim.cast(0)
				sim.cast(1)
			ticks += 1
			low = mini(low, sim.s.hp)
		if sim.s.phase != "lost":
			held += 1
		if detail:
			print(
				(
					"  %2d  hp %2d  pop %2d/%2d  %s   %s"
					% [night, sim.s.hp, sim.s.pop, sim.beds(), sim.s.stock, ", ".join(orders)]
				)
			)
	var earned := 0
	if sim.s.phase == "won":
		victories += 1
		var mask: int = sim.medals()
		for flag in [1, 2, 4]:
			if mask & flag:
				earned += 1
	total_stars += earned
	total_nights += held
	elapsed += ticks * DT
	print(
		(
			"%2d  %-17s %4s  %2d/%2d  low %2d  hp %2d/%2d  kills %4d  loss %3d  stars %d  %5.1fs  %s %d/%d"
			% [
				i + 1,
				sim.isle[0],
				sim.s.phase,
				held,
				sim.goal,
				low,
				sim.s.hp,
				sim.max_hp(),
				sim.s.kills,
				sim.s.loss,
				earned,
				ticks * DT,
				sim.isle[3],
				sim.progress(),
				sim.isle[4]
			]
		)
	)
	return true


func first(kind: String) -> int:
	for p in sim.s.town:
		if sim.s.town[p].k == kind:
			return p
	return -1


func coverage(p: int, radius: float) -> float:
	# Prefer bends with long sight lines, giving extra weight to the weakest lane.
	var total := 0.0
	var least := INF
	for path in sim.paths:
		var reach := 0.0
		for q in path:
			var d: float = Sim.xy(q).distance_to(Sim.xy(p))
			reach += clampf(radius + 0.5 - d, 0.0, 1.0)
		least = minf(least, reach)
		total += reach
	return 0.55 * least + 0.45 * total / sim.paths.size()


func place(k: String) -> bool:
	if not sim.can_pay(A.BUILD[k][1]):
		return false
	if sim.idle() == 0 and (k in A.TOWERS or k in A.JOBS):
		return false
	var best := -INF
	var where := -1
	for p in sim.tiles:
		if not sim.valid(k, p):
			continue
		var score := 0.0
		if k in A.TOWERS:
			var r: float = A.SHOT[k][0] + sim.s.sight + (0.5 if 1 in sim.s.learn else 0.0)
			if sim.rule in ["wind", "fog"]:
				r *= 0.85
			score = coverage(p, r) * (1.0 + sim.support(p))
		elif k == "inn":
			for q in sim.s.town:
				if Sim.xy(q).distance_squared_to(Sim.xy(p)) <= 4.01:
					score += 2.0 if sim.s.town[q].k in A.TOWERS else 0.5
		else:
			score = -coverage(p, 3.0) + (12.0 if sim.bonus_plot(p, k) else 0.0)
		if score > best:
			where = p
			best = score
	if where != -1 and sim.build(k, where):
		orders.append(k)
		return true
	return false


func raise_tier(p: int, target: int = 3) -> bool:
	if p == -1 or sim.s.town[p].lv >= target or not sim.upgrade(p):
		return false
	orders.append(sim.s.town[p].k + str(sim.s.town[p].lv))
	return true


func morning():
	var s: Dictionary = sim.s
	var remaining: int = sim.goal - s.night
	var commission: String = sim.isle[3] if commissions else ""
	if s.event >= 0:
		sim.choose([1, 1, 1, 0, 0, 1, 1, 1][s.event])
	var towers := []
	var mills := []
	var schools := []
	for p in s.town:
		var kind: String = s.town[p].k
		if kind in A.TOWERS:
			towers.append(p)
		elif kind == "wood":
			mills.append(p)
		elif kind == "school":
			schools.append(p)
	if s.night == 1:
		place("bow")
		place("bow")
		raise_tier(first("wood"), 2)
		place("house")
		place("stone")
		place("wood")
		return
	if s.night == 2:
		if not place("sun"):
			place("school")
		raise_tier(first("wood"))
		raise_tier(towers[0], 2)
		return
	if sim.max_hp() - s.hp >= 4:
		sim.repair()
	if first("sun") == -1:
		if place("sun"):
			towers.append(first("sun"))
		elif first("school") == -1:
			place("school")
	raise_tier(first("sun"), 2)
	if towers.size() < 4:
		for p in towers:
			raise_tier(p, 2)
	if s.night >= 4 and first("school") == -1:
		place("school")
	if s.pop >= sim.beds() and remaining > 1 and sim.beds() < 23:
		place("house")
	if sim.forecast()[2] < 1 or (sim.isle[3] == "food" and s.night > 5):
		if sim.rule == "winter" and first("garden") == -1:
			place("garden")
		else:
			raise_tier(first("fish"))
	for p in mills:
		raise_tier(p, 2)
	raise_tier(first("stone"), 2)
	raise_tier(first("school"), 2)
	if towers.size() == 3 and place("frost"):
		towers.append(first("frost"))
	for j in [1, 0, 3, 6, 2, 5, 4, 7]:
		if j not in s.learn:
			if not sim.study(j):
				break
			orders.append("study" + str(j))
	if s.night < 10:
		if mills.size() < 2:
			place("wood")
		for p in mills:
			raise_tier(p)
		raise_tier(first("school"))
		if schools.size() < 2:
			place("school")
		raise_tier(first("stone"))
	if towers.size() >= 5 and first("inn") == -1:
		place("inn")
	if s.night >= 6 and first("market") == -1:
		place("market")
	var market := first("market")
	if market != -1:
		if s.stock[2] > 35 and sim.isle[3] != "food":
			sim.trade(market, 4)
		if s.stock[0] >= 30 and s.stock[1] < 12:
			sim.trade(market, 0)
		elif s.stock[1] >= 30 and s.stock[0] < 30:
			sim.trade(market, 1)
		var surplus: bool = s.stock[0] > 100 and s.stock[0] > 2 * s.stock[1]
		if surplus or (commission in ["tower", "stone", "trade"] and s.stock[0] > 55):
			for _trade in 2:
				if not sim.trade(market, 0):
					break
	if commission == "tower" and s.night >= 7:
		# A smaller number of fully upgraded towers earns this seal.
		for p in towers:
			raise_tier(p)
		if towers.size() < sim.isle[4] and place("bow"):
			towers.append(sim.s.town.keys()[-1])
			raise_tier(towers[-1])
	if commission in ["stone", "ink"] and remaining <= 2:
		return
	if sim.isle[3] == "lamp" or s.night >= 12:
		raise_tier(sim.lamp)
	if towers.size() < SEQUENCE.size() and place(SEQUENCE[towers.size()]):
		towers.append(sim.s.town.keys()[-1])
	for p in towers:
		raise_tier(p, 2)
	if towers.size() > 6:
		raise_tier(first("inn"))
	for p in towers:
		raise_tier(p)
