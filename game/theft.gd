extends "res://game/life.gd"
## Encounters are part of the simulation clock. The entire trip, including any
## goods in transit, belongs to the save. Only the map-preview cache is disposable.

# Courage, tiles per second, carrying capacity and preferred goods in order.
const INTRUDERS = {
	"boar": [10.0, 1.24, 3, ["food", "grain", "flour"]],
	"wolf": [7.0, 1.76, 2, ["food", "flour", "grain"]],
	"thief":
	[11.0, 1.46, 3, ["coin", "cloth", "tools", "food", "flour", "grain", "flax", "wood", "stone"]],
	"bandit":
	[17.0, 1.14, 4, ["tools", "cloth", "food", "coin", "wood", "stone", "flour", "grain", "flax"]]
}
const PACKS = {"boar": "Wild boars", "wolf": "Wolves", "thief": "Thieves", "bandit": "Bandits"}
const BORDERS = ["North", "East", "South", "West"]
# Even a detour through every other cell beats breaking one wall.
const BARRIER_COST = W * H + 1

var _preview_key: Array = []
var _preview_cells: Array = []


func init_theft():
	s.raiders = []
	s.raids_won = 0
	s.raid_settle = 0.0
	s.last_raid = {}
	_preview_key.clear()
	_schedule_raid(true)


func raid_active() -> bool:
	return s.raid.active


func _edge(side: int, n: int) -> int:
	match side:
		0:
			return n
		1:
			return n * W + W - 1
		2:
			return (H - 1) * W + n
		_:
			return n * W


func _border_name(p: int) -> String:
	var v := xy(p)
	if v.y == 0:
		return "North"
	if v.x == W - 1:
		return "East"
	if v.y == H - 1:
		return "South"
	return "West"


# Larger parties learn to ignore a familiar bell after the second winter.
# Courage, resistance and crowding ramp up gradually and plateau in year five.
func _late_pressure() -> float:
	return clampf((s.day - 81.0) / 110.0, 0.0, 1.0)


func _schedule_raid(first: bool):
	var difficulty: int = s.difficulty
	var age: float = minf(1.0, (s.day - 1) / 230.0)
	var days: float = rng.randf_range(1.6, 3.25) * [1.42, 1.0, 0.75][difficulty]
	var kind: String = ["boar", "wolf", "thief", "bandit"][rng.randi_range(0, 3)]
	if s.day < 8:
		kind = "boar" if rng.randf() < 0.55 else "wolf"
	elif season() == 3 and rng.randf() < 0.5:
		kind = "wolf"
	elif season() == 2 and rng.randf() < 0.4:
		kind = "boar"
	elif s.day < 20 and kind == "bandit":
		kind = "thief"
	var size := 1 + floori(5.0 * age) + mini(4, int(s.people.size() / 10)) + rng.randi_range(0, 1)
	size = maxi(1, size + difficulty - 1 + floori(_late_pressure() * 4.0))
	if first:
		kind = "boar"
		size = 1 + difficulty
		days = [2.7, 2.15, 1.65][difficulty]
	var side := rng.randi_range(0, 3)
	var point := _edge(side, rng.randi_range(2, (W if side % 2 == 0 else H) - 3))
	s.raid = {
		"at": s.elapsed + days * DAY,
		"warned": false,
		"active": false,
		"side": BORDERS[side],
		"entry": point,
		"k": kind,
		"count": size,
		"remaining": size,
		"stopped": 0,
		"escaped": 0,
		"lost": {},
		"recovered": {},
		"breaches": 0,
		"next": 0.0
	}


func _stock_choice(p: int, kind: String) -> String:
	for good in INTRUDERS[kind][3]:
		if s.buildings[p].store.get(good, 0) > 0:
			return good
	return ""


func _targets(kind: String) -> Dictionary:
	var targets := {}
	for p in stores():
		if _stock_choice(p, kind) != "":
			for q in footprint(s.buildings[p].k, p):
				targets[q] = p
	return targets


# Two monotonically ordered queues are sufficient for Dijkstra with these two
# edge weights. Merge their heads, always settling the shortest trip first.
# The weight depends only on the destination cell, so the first predecessor
# to discover a cell is also its best one. Cost orders by breaches, then steps.
func _trail_between(start: int, goals: Dictionary) -> Array:
	if goals.is_empty():
		return []
	var paths := PackedInt32Array()
	var blocked := PackedInt32Array()
	var cost := PackedInt32Array()
	var parent := PackedInt32Array()
	cost.resize(W * H)
	parent.resize(W * H)
	parent.fill(-2)
	if not inside(start) or s.terrain[start] == "water":
		return []
	parent[start] = -1
	paths.append(start)
	var i := 0
	var j := 0
	while i < paths.size() or j < blocked.size():
		var p: int
		if j >= blocked.size() or (i < paths.size() and cost[paths[i]] <= cost[blocked[j]]):
			p = paths[i]
			i += 1
		else:
			p = blocked[j]
			j += 1
		if goals.has(p):
			var cells := []
			while p >= 0:
				cells.append(p)
				p = parent[p]
			cells.reverse()
			return cells
		for q in neighbors(p):
			if parent[q] != -2 or s.terrain[q] == "water":
				continue
			parent[q] = p
			if passable(q, false):
				cost[q] = cost[p] + 1
				paths.append(q)
			else:
				cost[q] = cost[p] + BARRIER_COST
				blocked.append(q)
	return []


func _blocked_path(cells: Array, begin := 0) -> bool:
	for i in range(begin, cells.size()):
		if not passable(cells[i], false):
			return true
	return false


func _entry_path(goals: Dictionary) -> Array:
	var key := [s.seed, s.rev, s.raid.entry, goals.keys()]
	if key != _preview_key:
		_preview_cells = _trail_between(s.raid.entry, goals)
		_preview_key = key
	return _preview_cells.duplicate()


func raid_preview() -> Array:
	# Show the real lead visitor's route when present, otherwise plan the
	# next trip using the same resolver as a spawn. Include both endpoints.
	if not s.raiders.is_empty():
		var a: Dictionary = s.raiders[0]
		if a.returning:
			var back: Array = a.path.duplicate()
			back.reverse()
			return back
		return a.trail + a.path.slice(a.step)
	return _entry_path(_targets(s.raid.k))


func _raid_warning():
	var r: Dictionary = s.raid
	r.warned = true
	var path := raid_preview()
	if not path.is_empty():
		r.entry = path[0]
		r.side = _border_name(r.entry)
	cue("alarm")
	report(
		(
			"%s from the %s in %ds. Check their route."
			% [PACKS[r.k], r.side.to_lower(), ceili(r.at - s.elapsed)]
		),
		r.entry,
		"bad"
	)


func _spawn_intruder():
	var r: Dictionary = s.raid
	var kind: String = r.k
	var serial: int = r.count - r.remaining
	if serial % 3 == 2:
		if kind == "bandit":
			kind = "thief"
		elif kind == "thief" and s.day > 20:
			kind = "bandit"
	var goals := _targets(kind)
	var path := _entry_path(goals)
	r.remaining -= 1
	var spacing := (1.25 if kind == "wolf" else 2.00) + 0.35 * (serial % 2)
	var pressure := _late_pressure()
	r.next = s.elapsed + spacing * (1.0 - 0.33 * pressure)
	if path.is_empty():
		# No reachable stores with suitable food/valuables. No reason to break a wall.
		return
	var p: int = path[0]
	if serial == 0:
		r.side = _border_name(p)
		r.entry = p
	var age := minf(1.0, (s.day - 1) / 235.0)
	var strength: float = (
		INTRUDERS[kind][0] * (1.0 + 1.75 * age + 4.0 * pressure) * [0.72, 1.0, 1.33][s.difficulty]
	)
	var pos := Vector2(xy(p))
	s.raiders.append(
		{
			"k": kind,
			"nerve": strength,
			"max_nerve": strength,
			"familiarity": 0.5 * pressure,
			"pos": pos,
			"facing": 1 if pos.x < W / 2 else -1,
			"returning": false,
			"fleeing": false,
			"good": "",
			"qty": 0,
			"entry": p,
			"target": goals[path[-1]],
			"trail": [p],
			"path": path,
			"step": 1,
			"slow": 0.0,
			"caught": 0.0,
			"flash": 0.0,
			"rev": s.rev,
			"pickup": 1.4,
			"tried": 0,
			"targets": goals.keys()
		}
	)


func _turn(a: Dictionary):
	# Copy the cells actually visited. A new shortest path could take an
	# entirely different passage home, even on a completely unchanged map.
	a.returning = true
	a.path = a.trail.duplicate()
	a.path.reverse()
	a.step = 0 if a.pos != Vector2(xy(a.path[0])) else 1
	# Workers may have finished a barrier behind this visitor before it
	# turned. Validate the return trail once even if inbound navigation
	# has already observed the new revision.
	a.rev = -1


func _collect(a: Dictionary, dt: float):
	a.pickup -= dt
	if a.pickup > 0.0:
		return
	var kind: String = a.k
	var good := _stock_choice(a.target, kind)
	if good == "":
		# An earlier visitor or a hungry villager may have emptied this barn.
		a.tried += 1
		if a.tried <= 2:
			var goals := _targets(kind)
			var new_path := _trail_between(a.trail[-1], goals)
			if not new_path.is_empty():
				a.path = new_path
				a.step = 1
				a.targets = goals.keys()
				a.target = goals[new_path[-1]]
				a.pickup = 1.4
				a.rev = s.rev
				return
	else:
		var stock: Dictionary = s.buildings[a.target].store
		var cap: int = INTRUDERS[kind][2] + int(mini(s.day, 240) / 80)
		if good == "tools" or good == "cloth":
			cap = maxi(1, cap / 2)
		a.good = good
		a.qty = mini(cap, stock[good])
		stock[good] -= a.qty
		cue("grab")
	_turn(a)


func _add_cargo(list: Dictionary, a: Dictionary):
	list[a.good] = list.get(a.good, 0) + a.qty


func _frighten(a: Dictionary, n: float):
	a.nerve = maxf(0.0, a.nerve - n)
	a.flash = 0.35
	if a.nerve > 0.0 or a.fleeing:
		return
	a.fleeing = true
	a.slow = 0.0
	a.caught = 0.0
	s.stopped += 1
	s.raid.stopped += 1
	if a.qty > 0:
		give(a.good, a.qty, a.target)
		_add_cargo(s.raid.recovered, a)
		a.qty = 0
		a.good = ""
		cue("coin")
	if not a.returning:
		_turn(a)


func defense_range(p: int) -> float:
	var b: Dictionary = s.buildings[p]
	var bonus := 0.5 if b.get("manned", false) else 0.0
	match b.k:
		"bell":
			return 3.0 + 0.5 * (b.lv - 1) + bonus
		"lantern":
			return 3.75 + 0.5 * (b.lv - 1) + bonus
	return 0.0


func _shift_rate(b: Dictionary) -> float:
	return 1.4 if b.k in ["bell", "lantern"] and b.get("manned", false) else 1.0


func _charge_time(b: Dictionary) -> float:
	match b.k:
		"snare":
			return 7.0 - (b.lv - 1)
		"bell":
			return 3.0 - 0.2 * (b.lv - 1)
	return 1.8 - 0.2 * (b.lv - 1)


func _fear(b: Dictionary) -> float:
	match b.k:
		"snare":
			return 4.0 + 2.0 * (b.lv - 1)
		"bell":
			return 2.0 + 0.8 * (b.lv - 1)
	return 3.5 + 1.5 * (b.lv - 1)


func _delay(b: Dictionary) -> float:
	match b.k:
		"snare":
			return 2.4 + 0.8 * (b.lv - 1)
		"hedge":
			return 1.8 + 0.7 * (b.lv - 1)
	return 1.2 + 0.2 * (b.lv - 1)


func defense_text(p: int) -> String:
	var b: Dictionary = s.buildings[p]
	match b.k:
		"wall", "gate":
			return (
				"%d%% intact  ·  %ds to breach alone" % [ceili(b.hp), ceili(b.hp / _breach_rate(b))]
			)
		"snare":
			return "Hold %.1fs  ·  %d fright  ·  %ds reset" % [_delay(b), _fear(b), _charge_time(b)]
		"hedge":
			return "Half speed for %.1fs" % _delay(b)
		"bell", "lantern":
			return (
				"%.2f range  ·  %.1f fright every %.1fs"
				% [defense_range(p), _fear(b), _charge_time(b) / _shift_rate(b)]
			)
	return ""


func _ground_defense(a: Dictionary, p: int):
	if a.fleeing or (a.returning and a.qty == 0) or not s.buildings.has(p):
		return
	var b: Dictionary = s.buildings[p]
	if not b.done or not b.on or b.cool > 0.0:
		return
	match b.k:
		"snare":
			b.glow = 0.6
			b.cool = _charge_time(b)
			a.caught = _delay(b)
			_frighten(a, _fear(b))
			cue("snare")
		"hedge":
			b.glow = 0.35
			a.slow = maxf(a.slow, _delay(b))


func _watch(p: int, b: Dictionary):
	var origin := Vector2(xy(p))
	var radius2 := pow(defense_range(p), 2)
	var focus := {}
	var best := -INF
	for a in s.raiders:
		if a.fleeing or (a.returning and a.qty == 0):
			continue
		var d: float = origin.distance_squared_to(a.pos)
		if d > radius2:
			continue
		if b.k == "bell":
			var response: float = 1.0 - a.get("familiarity", 0.0)
			a.slow = maxf(a.slow, _delay(b) * response)
			_frighten(a, _fear(b) * response)
			focus = a
		else:
			# Light follows stolen cargo first, then the closest visitor.
			var score: float = a.qty * 100.0 - d
			if score > best:
				best = score
				focus = a
	if focus.is_empty():
		return
	if b.k == "lantern":
		_frighten(focus, _fear(b))
	else:
		cue("bell")
	b.glow = 0.6
	b.aim = focus.pos
	b.cool += _charge_time(b)


func _service_defenses(dt: float):
	for p in s.buildings:
		var b: Dictionary = s.buildings[p]
		if not b.done or b.k not in DEFENSE:
			continue
		if b.get("glow", 0.0) > 0.0:
			b.glow = maxf(0.0, b.glow - dt)
		# Cooldown is measured in work remaining. A worker arriving or leaving
		# mid-cycle changes the rate immediately. Preserve fractional ticks
		# across consecutive uses so a 40% bonus stays 40% at 0.2s per step.
		if b.cool > 0.0:
			b.cool -= dt * _shift_rate(b)
		if b.on and b.cool < 0.0001 and b.k in ["bell", "lantern"]:
			_watch(p, b)
		if b.cool < 0.0001:
			b.cool = 0.0


func _breach_rate(b: Dictionary) -> float:
	return 100.0 / (7.0 + 5.0 * (b.lv - 1))


func _breach(p: int, dt: float):
	var b: Dictionary = s.buildings[p]
	b.glow = 0.3
	b.hp = maxf(0.0, b.hp - _breach_rate(b) * dt)
	if b.hp < 0.001:
		erase_building(p)
		s.raid.breaches += 1
		report(
			"A breach in the %s. Leave an open approach to the stores." % B[b.k][0].to_lower(),
			p,
			"bad"
		)


func _reconsider(a: Dictionary, goals: Dictionary):
	# Building works can finish during a raid. On the way out keep following
	# the original trail unless a newly completed barrier has made it impassable.
	a.rev = s.rev
	if a.returning and not _blocked_path(a.path, a.step):
		return
	var p: int = a.path[maxi(0, a.step - 1)]
	var cells := _trail_between(p, {a.entry: a.entry} if a.returning else goals)
	if cells.is_empty():
		_turn(a)
		return
	a.path = cells
	a.step = 1
	if not a.returning:
		a.target = goals[cells[-1]]
		a.targets = goals.keys()


# Returns true when the visitor has reached the departure cell.
func _walk_visitor(a: Dictionary, dt: float) -> bool:
	a.flash = maxf(0.0, a.flash - dt)
	if a.caught > 0.0001:
		a.caught = maxf(0.0, a.caught - dt)
		return false
	if a.step >= a.path.size():
		if not a.returning:
			_collect(a, dt)
			return false
		if a.qty > 0:
			s.escapes += 1
			s.raid.escaped += 1
			_add_cargo(s.raid.lost, a)
		return true
	_move_visitor(a, dt)
	return false


func _move_visitor(a: Dictionary, dt: float):
	var p: int = a.path[a.step]
	var was: int = a.path[maxi(0, a.step - 1)]
	var speed: float = INTRUDERS[a.k][1]
	if a.fleeing:
		speed *= 1.7
	elif a.qty > 0:
		speed *= 0.74
	if a.slow > 0.0001:
		speed *= 0.5
		a.slow = maxf(a.slow - dt, 0.0)
	# At each wall, recheck if delivery to another barn has opened an
	# alternative. Mobility changes are handled at cell centres to avoid
	# diagonal corner cuts when someone is partway between two cells.
	var blocked := not passable(p, false)
	if blocked or a.rev != s.rev:
		if a.pos == Vector2(xy(was)):
			var goals := {} if a.returning else _targets(a.k)
			if a.rev != s.rev or (not a.returning and a.targets != goals.keys()):
				_reconsider(a, goals)
				if a.step >= a.path.size():
					return
				p = a.path[a.step]
				blocked = not passable(p, false)
		elif blocked:
			a.pos = a.pos.move_toward(Vector2(xy(was)), speed * dt)
			return
	if blocked:
		_breach(p, dt)
		return
	var goal := Vector2(xy(p))
	if goal.x != a.pos.x:
		a.facing = 1 if goal.x > a.pos.x else -1
	a.pos = a.pos.move_toward(goal, speed * dt)
	if a.pos == goal:
		a.step += 1
		if not a.returning:
			a.trail.append(p)
		_ground_defense(a, p)


func _loot_text(cargo: Dictionary) -> String:
	var parts := PackedStringArray()
	for good in cargo:
		parts.append("%d %s" % [cargo[good], good])
	return ", ".join(parts)


func _raid_report():
	var r: Dictionary = s.raid
	var line := "%s fled empty-handed." % PACKS[r.k]
	if r.escaped > 0:
		line = "Lost %s." % _loot_text(r.lost)
	elif r.stopped > 0:
		s.raids_won += 1
	if not r.recovered.is_empty():
		line += " Recovered %s." % _loot_text(r.recovered)
	r.active = false
	s.last_raid = r
	s.raid_settle = 8.0
	_schedule_raid(false)
	report(line, r.entry, "good" if r.escaped == 0 else "bad")


func tick_theft(dt: float):
	var r: Dictionary = s.raid
	if not r.warned and s.elapsed >= r.at - 105.0:
		_raid_warning()
	if not r.active:
		if s.elapsed < r.at:
			if s.raid_settle > 0.0:
				s.raid_settle -= dt
				_service_defenses(dt)
			return
		r.active = true
		cue("alarm")
		report("%s near the %s boundary!" % [PACKS[r.k], r.side.to_lower()], r.entry, "bad")
	if r.remaining > 0 and s.elapsed >= r.next:
		_spawn_intruder()
	_service_defenses(dt)
	for i in range(s.raiders.size() - 1, -1, -1):
		if _walk_visitor(s.raiders[i], dt):
			s.raiders.remove_at(i)
	if r.remaining == 0 and s.raiders.is_empty():
		_raid_report()
