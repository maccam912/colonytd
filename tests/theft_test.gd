extends SceneTree
## Exercise the colony's real movement, towers, traps, inventories and serialized
## visitors. No rendering, input or changes to the player's save.
const Colony = preload("res://game/theft.gd")
const DT := 0.2
const W := Colony.W
const ENTRY := 19 * W
var checks := 0
var failed := 0


func _initialize():
	for scenario in [
		forecast,
		player_route,
		reverse_loot,
		recovery,
		last_resort,
		stock_change,
		closing_route,
		defenses,
		tower_shifts,
		late_parties,
		multiple_trips,
		route_oracle
	]:
		check(scenario.call() == true, "Interrupted: " + scenario.get_method())
	print("Croft theft: %d checks, %d failures" % [checks, failed])
	quit(1 if failed else 0)


func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failed += 1
		push_error(message)


func settlement(kind := "boar"):
	var c = Colony.new()
	c.init_land()
	c.s.people = [0, 1, 2, 3, 4, 5]
	c.s.terrain.fill("grass")
	for p in c.s.buildings.keys():
		if p != c.s.hall:
			c.erase_building(p)
	c.init_theft()
	c.s.raid.merge(
		{
			"entry": ENTRY,
			"side": "West",
			"k": kind,
			"count": 1,
			"remaining": 1,
			"at": DT,
			"warned": true
		},
		true
	)
	return c


func tick(c):
	c.s.elapsed += DT
	c.tick_theft(DT)


func until_return(c):
	for i in 1000:
		tick(c)
		if not c.s.raiders.is_empty() and c.s.raiders[0].returning:
			return true
		if not c.s.last_raid.is_empty():
			break
	return false


func resolve(c):
	for i in 2000:
		tick(c)
		if not c.s.last_raid.is_empty():
			return
	check(false, "Visitors stranded")


func enclosure(c):
	var h: int = c.s.hall
	for n in 2:
		c.building("wall", h - W + n, true)
		c.building("wall", h + 2 * W + n, true)
		c.building("wall", h + n * W - 1, true)
		c.building("wall", h + n * W + 2, true)


func forecast():
	for difficulty in 3:
		var c = settlement()
		c.s.difficulty = difficulty
		c.init_theft()
		var r = c.s.raid
		check(r.at > c.DAY and not r.warned and not c.raid_active(), "Initial grace period")
		c.s.elapsed = r.at - 105.0
		tick(c)
		check(r.warned and not r.active and r.at - c.s.elapsed > 50.0, "Advance warning")
		var predicted = c.raid_preview()
		c.s.elapsed = r.at
		tick(c)
		check(c.raid_active() and c.s.raiders[0].path == predicted, "Forecast and arrival match")
		var food: int = c.total("food")
		resolve(c)
		check(
			c.s.escapes == r.count and c.total("food") >= food - 3 * r.count, "Bounded first losses"
		)
		check(c.s.raid.at - c.s.elapsed > c.DAY and not c.s.raid.warned, "Next incursion scheduled")
	return true


func player_route():
	var c = settlement()
	var straight = c.raid_preview()
	for y in range(1, 39):
		c.building("wall", y * W + 7, true)
	var private_gate := ENTRY + 7
	c.erase_building(private_gate)
	c.building("gate", private_gate, true)
	check(
		c.passable(private_gate, true) and not c.passable(private_gate, false), "Resident-only gate"
	)
	var around = c.raid_preview()
	check(
		around.size() > straight.size() + 30 and private_gate not in around,
		"Take even a long open detour"
	)
	for p in around:
		check(c.passable(p, false), "Impossible step at %d" % p)
	var opening := ENTRY + W * 3 + 7
	c.erase_building(opening)
	var new_path = c.raid_preview()
	check(
		new_path.size() < around.size() and opening in new_path, "Carved opening reroutes preview"
	)
	c.building("snare", opening, true)
	check(c.raid_preview() == new_path, "Traps do not distort route planning")
	resolve(c)
	check(
		c.s.last_raid.breaches == 0 and c.s.buildings[private_gate].hp == 100.0,
		"No damage on open approach"
	)
	return true


func reverse_loot():
	var c = settlement("thief")
	for p in [ENTRY + 8, ENTRY + W + 8, ENTRY + 2 * W + 8, ENTRY - W + 16, ENTRY + 16]:
		c.building("wall", p, true)
	var path: Array = c.raid_preview()
	var before: int = c.total("coin")
	check(until_return(c), "Thief found stock")
	var a = c.s.raiders[0]
	check(a.trail == path and a.qty == 3 and a.good == "coin", "Predicted trip to the coin store")
	check(c.total("coin") == before - a.qty and c.s.escapes == 0, "Loot physically in transit")
	path.reverse()
	check(a.path == path, "Exact return through the same entrance")
	# A newly opened shortcut must not replace a valid escape trail.
	c.erase_building(ENTRY + 8)
	tick(c)
	check(a.path == path, "No shortcut out")
	var resumed = Colony.new()
	resumed.s = bytes_to_var(var_to_bytes(c.s))
	resumed.rng.state = c.rng.state
	var walked := [path[0]]
	var step: int = a.step
	for frame in 500:
		if not c.raid_active():
			break
		tick(c)
		if step != a.step:
			step = a.step
			walked.append(a.path[step - 1])
	check(walked == path, "Escape visited each tile of the actual approach in reverse")
	resolve(resumed)
	check(c.s == resumed.s, "Mid-escape save reproduces the same outcome and schedule")
	check(
		c.s.last_raid.lost == {"coin": 3} and c.s.escapes == 1, "Escaping commits a single transfer"
	)
	return true


func recovery():
	var c = settlement("wolf")
	var food: int = c.total("food")
	var trap = c.building("snare", ENTRY + 14, true)
	check(until_return(c), "Wolf collected food on first trip over trap")
	check(c.total("food") == food - 2, "Food removed during getaway")
	resolve(c)
	check(
		c.total("food") == food and c.s.last_raid.recovered == {"food": 2},
		"Reset trap recovers cargo"
	)
	check(
		c.s.escapes == 0 and c.s.stopped == 1 and c.s.raids_won == 1,
		"Escaping and stopped are disjoint"
	)
	check(trap.hp == 100.0, "Snare survives use")
	return true


func last_resort():
	var c = settlement()
	enclosure(c)
	var old: Array = c.raid_preview()
	check(c._blocked_path(old), "Sealed stores require breach")
	var other := 33 * W + 43
	c.building("barn", other, true)
	c.give("food", 4, other)
	var long_way: Array = c.raid_preview()
	check(
		not c._blocked_path(long_way) and c.anchor(long_way[-1]) == other,
		"Any open stocked store wins"
	)
	c.s.buildings[other].store.food = 0
	check(c.raid_preview() == old, "Empty store ignored")
	resolve(c)
	check(c.s.last_raid.breaches == 1 and c.s.escapes == 1, "Break just one barrier when sealed")
	check(not c._blocked_path(c.raid_preview()), "Breach remains open on the map")
	return true


func stock_change():
	var c = settlement()
	enclosure(c)
	var p: int = c.s.hall - 1
	var other := 30 * W + 17
	c.building("barn", other, true)
	for i in 400:
		tick(c)
		if c.s.buildings[p].hp < 100.0:
			break
	var before: float = c.s.buildings[p].hp
	check(before < 100.0, "Breach in progress")
	# A delivery changes which stores can attract this visitor without
	# changing the wall, gate, or route revision.
	c.give("food", 5, other)
	resolve(c)
	check(
		c.s.buildings[p].hp == before and c.s.last_raid.breaches == 0,
		"Abandon breach when new path opens"
	)
	check(c.s.buildings[other].store.food == 2, "Reached newly stocked granary")
	return true


func closing_route():
	var c = settlement()
	var p := ENTRY + 12
	c.building("gate", p, false)
	check(until_return(c), "Construction site was traversable")
	c.finish(p)
	tick(c)
	var a = c.s.raiders[0]
	check(not a.path.has(p) and a.path[-1] == ENTRY, "Detour around newly completed barrier")
	resolve(c)
	check(c.s.last_raid.breaches == 0 and c.s.escapes == 1, "Return remains possible after reroute")
	c = settlement()
	c.building("wall", p, false)
	for i in 125:
		tick(c)
		if c.s.raiders[0].trail.size() > 15:
			break
	c.finish(p)
	resolve(c)
	check(
		c.s.escapes == 1 and c.s.buildings[p].hp == 100.0,
		"Do not breach a wall finished while approaching"
	)
	return true


func defenses():
	var c = settlement("bandit")
	c.s.raid.count = 4
	c.s.raid.remaining = 4
	var b = c.building("bell", ENTRY + 11 - W, true)
	var l = c.building("lantern", ENTRY + 11 + W, true)
	c.building("hedge", ENTRY + 9, true)
	b.lv = 3
	l.lv = 3
	check(c.defense_range(ENTRY + 11 - W) == 4.0, "Tower upgrade changes range")
	var slowed := false
	for i in 600:
		tick(c)
		if c.s.raiders.is_empty():
			break
		if c.s.raiders[0].slow > 0:
			slowed = true
	check(slowed and c.s.stopped == 4 and c.s.escapes == 0, "Layered protection at the bend")
	check(c.s.last_raid.lost.is_empty(), "Frightened visitors flee without supplies")
	return true


func tower_shifts():
	for kind in ["bell", "lantern"]:
		var c = settlement()
		var p := ENTRY + 8
		var b = c.building(kind, p, true)
		var normal: float = c.defense_range(p)
		var description: String = c.defense_text(p)
		c._spawn_intruder()
		var a = c.s.raiders[0]
		a.pos = Vector2(c.xy(p)) + Vector2.RIGHT * (normal + 0.25)
		a.nerve = 1000.0
		b.staff = true
		c._service_defenses(DT)
		check(c.defense_range(p) == normal and a.nerve == 1000.0, "Assigned but not at the post")
		b.manned = true
		check(
			c.defense_range(p) == normal + 0.5 and c.defense_text(p) != description,
			"Staffed range and display"
		)
		c._service_defenses(DT)
		check(a.nerve < 1000.0, "On-duty worker reaches the extra half-tile")
		for i in 450:
			c._service_defenses(DT)
		var cycles := 1 + floori((90.0 * 1.4 + 0.00001) / c._charge_time(b))
		check(
			is_equal_approx(1000.0 - a.nerve, cycles * c._fear(b)),
			"Exact 40% gain across 90 seconds"
		)
		b.manned = false
		c._service_defenses(DT)
		check(is_equal_approx(b.cool, c._charge_time(b) - DT), "Leaving shift mid-cycle")
		check(c.defense_text(p) == description, "Unstaffed stats restored")
	return true


func late_parties():
	var early = settlement("bandit")
	var late = settlement("bandit")
	early.s.day = 80
	late.s.day = 200
	for c in [early, late]:
		c._schedule_raid(false)
		c.s.raid.k = "bandit"
		c._spawn_intruder()
		var a = c.s.raiders[0]
		var p: int = a.entry
		c.building("bell", p, true)
		c._service_defenses(DT)
	var first = early.s.raiders[0]
	var seasoned = late.s.raiders[0]
	check(early._late_pressure() == 0, "First two years remain approachable")
	check(late.s.raid.count > early.s.raid.count, "Larger late parties")
	check(late.s.raid.next < early.s.raid.next, "Groups enter more closely")
	check(seasoned.max_nerve > first.max_nerve, "Late visitors have more courage")
	check(
		(
			seasoned.slow < first.slow
			and seasoned.max_nerve - seasoned.nerve < first.max_nerve - first.nerve
		),
		"Bell familiarity"
	)
	late.s.day = 4000
	check(late._late_pressure() == 1, "Late pressure is capped")
	return true


func multiple_trips():
	var c = settlement("boar")
	c.s.raid.count = 5
	c.s.raid.remaining = 5
	var stock = c.s.buildings[c.s.hall].store
	stock.food = 4
	stock.grain = 0
	stock.flour = 0
	resolve(c)
	check(stock.food == 0 and c.s.last_raid.lost == {"food": 4}, "Visitors cannot duplicate loot")
	check(c.s.escapes == 2, "Only successful carriers count as escapes")
	return true


func route_oracle():
	# Independent comparison with Godot's ordinary open-cell A*.
	var c = settlement()
	for trial in 10:
		var from := trial * W
		for i in 60:
			var p: int = c.rng.randi_range(W, 38 * W - 1)
			if c.anchor(p) < 0 and p % W > 0 and p % W < W - 1:
				c.building("wall" if trial % 2 else "gate", p, true)
		var actual: Array = c._trail_between(from, {c.s.hall: true})
		var direct: Array = c.route(from, c.s.hall, false)
		if direct.is_empty():
			check(c._blocked_path(actual), "No available open path")
		else:
			check(
				not c._blocked_path(actual) and actual.size() == direct.size() + 1,
				"Shortest open path"
			)
	return true
