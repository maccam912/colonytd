extends SceneTree
## Exercise village life without rendering, player accounts, or the raid director.
const Life = preload("res://game/life.gd")
const DT = 0.2
var checks := 0
var failures := 0


func check(value: bool, label: String):
	checks += 1
	if not value:
		failures += 1
		push_error(label)


func town() -> Life:
	var m = Life.new()
	m.init_land(137)
	m.init_life()
	return m


func run_for(m: Life, seconds: float):
	for n in roundi(seconds / DT):
		m.s.time += DT
		m.s.elapsed += DT
		if m.s.time > Life.DAY - 0.00001:
			m.s.time = 0.0
			m.s.day += 1
		m.tick_life(DT)


func assign(m: Life, trades: Array):
	for v in m.s.people:
		v.priority.fill(0)
	for i in trades.size():
		m.s.people[i].priority[trades[i]] = 3


func test_construction():
	var m := town()
	assign(m, [])
	var p = 18 * Life.W + 26
	var site = m.building("house", p, false)
	run_for(m, 15)
	check(not site.done and site.work == 0.0, "Without builders a plan stays on paper")
	assign(m, [0])
	run_for(m, 9)
	check(site.work > 0 and not site.done, "Builder walks out to work on site")
	var part = site.work
	assign(m, [])
	run_for(m, 5)
	check(is_equal_approx(site.work, part), "Disabling construction saves progress")
	m.s.people[1].priority[0] = 3
	run_for(m, 45)
	check(site.done and m.beds() == 14, "Another builder completes the cottage")
	site.lv = 2
	check(m.beds() == 16, "Upgrading adds beds")
	var wall = 17 * Life.W + 21
	m.building("wall", wall, false)
	run_for(m, 36)
	check(not m.passable(wall), "Finished palisade blocks foot traffic")
	for v in m.s.people:
		check(m._at(v) != wall, "A builder or passer-by is stuck inside a wall")
	m.erase_building(wall)
	m.building("gate", wall, true)
	check(m.passable(wall) and not m.passable(wall, false), "A wicket stays open to villagers")


func test_carrying():
	var m := town()
	assign(m, [1])
	var barn = m.stores()[1]
	var p = 21 * Life.W + 27
	var start = m.total("stone")
	m.s.nodes[p] = {"k": "rock", "n": 4}
	m.s.orders[p] = true
	for i in 250:
		run_for(m, DT)
		if m.s.people[0].load == "stone":
			break
	var v = m.s.people[0]
	check(v.load == "stone" and v.amount == 4 and v.target == barn, "Harvester heads to the closest granary")
	check(not m.s.nodes.has(p) and not m.s.orders.has(p), "Finished order disappears")
	check(m.total("stone") == start, "Cargo in a pack is not spendable stock")
	var old = m.s.buildings[barn].store.stone
	m.s.buildings[barn].on = false
	run_for(m, 20)
	check(m.s.buildings[barn].store.stone == old, "Granary closes to deliveries while pack is in flight")
	check(m.total("stone") == start + 4 and m.s.produced.stone == 4, "Cargo reached hall exactly once")
	m.s.nodes[p] = {"k": "berry", "n": 3}
	m.s.orders[p] = true
	run_for(m, 18)
	check(not m.s.nodes.has(p) and m.s.regrowth.has(p), "Picked berries leave a future crop")
	m.s.day += 9
	run_for(m, DT)
	check(m.s.nodes.has(p) and m.s.nodes[p].k == "berry", "Berries regrow on free ground")
	m.s.nodes[p] = {"k": "tree", "n": 9}
	m.s.orders[p] = true
	run_for(m, 4)
	m.s.orders.erase(p)
	run_for(m, 15)
	check(m.s.nodes[p].n == 9, "Cancelling a gather order keeps the tree")


func test_processing():
	var m := town()
	m.s.welcome = false
	assign(m, [2, 3, 4, 4, 5, 5])
	var mill = m.building("mill", 15 * Life.W + 20, true)
	m.building("bakery", 18 * Life.W + 26, true)
	m.building("workshop", 22 * Life.W + 27, true)
	m.building("weaver", 24 * Life.W + 22, true)
	m.give("flax", 6)
	m.s.limits.tools = 0
	run_for(m, 135)
	check(m.s.produced.food >= 9 and m.s.produced.flour >= 4, "A mill and bakehouse turn grain into meals")
	check(m.s.produced.cloth == 6 and m.total("flax") == 0, "Weaver exchanges equal units of flax and cloth")
	check(m.s.produced.tools == 0, "Tool target zero pauses the shed")
	m.s.limits.tools = 30
	mill.on = false
	var before = m.s.produced.flour
	run_for(m, 100)
	check(m.s.produced.tools > 0, "Tool shed restarts when the target is raised")
	check(m.s.produced.flour == before, "Closed mill produces no flour")
	var field = m.s.buildings[21 * Life.W + 19]
	check(m.s.produced.grain >= 12, "Starting field is tended and harvested")
	field.crop = "flax"
	run_for(m, 300)
	check(m.s.produced.flax >= 7, "Switching the field yields the new crop")
	m.s.day = 31
	field.planted = true
	field.growth = 0.4
	run_for(m, 60)
	check(is_equal_approx(field.growth, 0.4), "Winter stops crop growth")
	m.s.day = 41
	m.s.weather = "rain"
	run_for(m, 60)
	check(field.growth > 0.4, "Spring rain restarts the field")


func test_households():
	var m := town()
	check(m.s.people.size() == 6 and m.beds() == 10 and m.wells() == 12, "Founders have a room and a well")
	m.s.works = [1]
	check(m.wells() == 30, "The village pump extends clean water")
	m.s.welcome = false
	m.s.join = 99
	var friend = m.s.people[0].friend
	var bond = m.s.people[0].bond
	run_for(m, Life.DAY)
	check(m.s.people.size() == 6 and m.s.join == 99, "Welcome policy pauses immigration")
	check(friend != -1 and m.s.people[0].bond > bond, "Neighbours form lasting friendships")
	m.s.welcome = true
	run_for(m, Life.DAY)
	check(m.s.people.size() == 7 and m.s.join == 0, "A stocked village attracts a new neighbour")
	m.give("cloth", 4)
	m.s.day = 31
	run_for(m, DT)
	check(m.s.coats and m.total("cloth") == 0 and m.heat_need() == 2, "Coats reduce winter wood needed")
	m.s.day = 41
	var age = m.s.people[0].age
	run_for(m, DT)
	check(not m.s.coats and m.s.people[0].age == age + 1, "Birthdays and seasonal clothing follow the year")
	assign(m, [])
	for p in m.stores():
		m.s.buildings[p].store.wood = 0
	m.s.day = 71
	run_for(m, 30)
	check(not m.s.warm and m.s.people[0].health < 100, "Cold hearths harm residents")
	m.s.day = 81
	m.building("clinic", 18 * Life.W + 26, true)
	run_for(m, 90)
	check(m.s.people[0].health > 99, "Shelter and care restore health")


func test_shortages():
	var m := town()
	assign(m, [])
	for p in m.stores():
		m.s.buildings[p].store.food = 0
		m.s.buildings[p].store.grain = 0
	m.give("grain", 2)
	m.s.people[0].hunger = 93.0
	run_for(m, 7)
	check(m.total("grain") == 1 and m.s.people[0].hunger < 80, "Hungry villagers use grain for emergency porridge")
	run_for(m, 4 * Life.DAY)
	check(m.s.people.is_empty(), "Long starvation can end a settlement")


func test_calendar_and_save():
	var m := town()
	run_for(m, 16.2)
	var other := Life.new()
	other.s = bytes_to_var(var_to_bytes(m.s))
	run_for(other, 50.0)
	run_for(m, 50.0)
	check(m.s == other.s, "Saving in the middle of a job preserves paths, needs and deliveries")
	run_for(m, Life.DAY * 40)
	check(m.s.people.size() >= 6 and m.morale() >= 50, "Households can survive their first winter")
	for k in Life.GOODS:
		check(m.total(k) >= 0, "A full year never puts " + k + " into debt")


func test_access_and_priorities():
	var m := town()
	var pos := {}
	for v in m.s.people:
		pos[m._at(v)] = true
	check(pos.size() == 6, "All six founders have their own tile")
	assign(m, [1])
	var v = m.s.people[0]
	v.priority[0] = 1
	var p = 18 * Life.W + 26
	var site = m.building("house", p, false)
	var order = 17 * Life.W + 22
	m.s.nodes[order] = {"k": "tree", "n": 8}
	m.s.orders[order] = true
	run_for(m, 1)
	check(v.act == "gather" and v.target == order, "Preferred gathering beats low priority building")
	v.priority[1] = 0
	run_for(m, 1)
	check(v.act == "build" and v.target == p and v.goal == p + Life.W, "Builder uses the front door")
	m.life_changed(p)
	m.erase_building(p)
	check(v.act == "idle", "Demolition releases the builder")
	run_for(m, 30)
	check(not m.s.buildings.has(p) and not site.done, "Cancelled order cannot finish itself")
	var blocked = 19 * Life.W + 30
	for q in m.neighbors(blocked):
		m.building("wall", q, true)
	m.s.terrain[blocked] = "grass"
	m.s.nodes[blocked] = {"k": "rock", "n": 4}
	m.s.orders.clear()
	m.s.orders[blocked] = true
	v.priority[1] = 2
	run_for(m, 25)
	check(m.s.nodes.has(blocked), "No harvesting across a sealed wall")
	m.erase_building(blocked - 1)
	m.building("gate", blocked - 1, true)
	run_for(m, 50)
	check(not m.s.nodes.has(blocked) and m.s.produced.stone == 4, "Adding a wicket opens a path for workers")


func test_migration_barriers():
	var m := town()
	var p = 21 * Life.W + 22
	m.s.buildings[p].on = false
	m.s.join = 99
	run_for(m, Life.DAY)
	check(m.s.people.size() == 6, "Insufficient well capacity blocks migration")
	m.s.buildings[p].on = true
	m.s.works = [1]
	m.s.buildings[18 * Life.W + 20].done = false
	m.s.buildings[18 * Life.W + 20].on = false
	run_for(m, Life.DAY)
	check(m.s.people.size() == 6, "Insufficient housing blocks migration")
	m.s.buildings[18 * Life.W + 20].done = true
	m.s.buildings[18 * Life.W + 20].on = true
	run_for(m, Life.DAY)
	check(m.s.people.size() == 7, "A vacancy and a working well allow arrivals again")


func test_watch():
	var m := town()
	assign(m, [5, 5])
	var better = m.s.people[1]
	var backup = m.s.people[0]
	better.skills[5] = 9
	backup.skills[5] = 1
	var p := 17 * Life.W + 21
	var tower = m.building("lantern", p, true)
	m.s.raid = {"warned": true, "active": false}
	run_for(m, DT)
	check(not tower.get("manned", false) and better.act != "watch", "Unstaffed tower stays automatic")
	tower.staff = true
	m.s.raid.warned = false
	run_for(m, DT)
	check(better.act != "watch", "No staffing during peace")
	m.s.raid.warned = true
	run_for(m, DT)
	check(
		better.act == "watch" and better.walking and backup.act != "watch", "Skilled crafter answers the warning"
	)
	check(not tower.manned, "Tower waits until its watcher arrives")
	run_for(m, 8)
	check(tower.manned and better.pos == Vector2(Life.xy(p)), "Only a present worker staffs a tower")
	var saved := Life.new()
	saved.s = bytes_to_var(var_to_bytes(m.s))
	run_for(saved, 3)
	run_for(m, 3)
	check(saved.s == m.s, "A staffed tower survives a save and resume")
	better.hunger = 94.0
	run_for(m, DT)
	check(not tower.manned and better.act != "watch", "Hungry watcher leaves the post")
	run_for(m, 10)
	check(tower.manned and backup.act == "watch", "A replacement takes over")
	backup.priority[5] = 0
	run_for(m, DT)
	check(not tower.manned and backup.act != "watch", "Craft priority off releases a watcher")
	backup.priority[5] = 3
	var q := 20 * Life.W + 21
	var bell = m.building("bell", q, true)
	bell.staff = true
	m.s.raid.active = true
	m.s.raid.warned = false
	run_for(m, 10)
	check(tower.manned and bell.manned and backup.target != better.target, "Two separate posts take two people")
	m.life_changed(p)
	tower.staff = false
	check(not tower.manned and bell.manned, "Releasing one post keeps the other staffed")
	m.life_changed(q)
	m.erase_building(q)
	check(not bell.manned and backup.act != "watch" and better.act != "watch", "Demolition releases the watcher")


func test_watch_access_and_work():
	var m := town()
	assign(m, [0])
	var v = m.s.people[0]
	v.priority[5] = 3
	var p := 17 * Life.W + 21
	var tower = m.building("bell", p, true)
	tower.staff = true
	var site = m.building("quarry", 18 * Life.W + 26, false)
	run_for(m, 6)
	check(v.act == "build" and not site.done, "Only crafter is building")
	m.s.raid = {"warned": true, "active": false}
	run_for(m, 2)
	check(v.act == "build" and not tower.manned, "A warning allows the current job to finish")
	run_for(m, 30)
	check(site.done and tower.manned, "Crafter answers the warning after work")
	m.s.raid.warned = false
	run_for(m, DT)
	check(not tower.manned and v.act != "watch", "The all-clear releases the watcher")
	var second = m.building("workshop", 16 * Life.W + 23, false)
	run_for(m, 6)
	var built: float = second.work
	check(built > 0.0 and not second.done, "Work resumes during peace")
	m.s.raid.active = true
	run_for(m, 4)
	check(v.act == "watch" and is_equal_approx(built, second.work), "An active raid preserves interrupted work")
	m.s.raid.active = false
	run_for(m, 36)
	check(second.done and not tower.manned, "Worker resumes interrupted construction")
	for q in m.neighbors(p):
		m.building("wall", q, true)
	m.s.raid.active = true
	run_for(m, 8)
	check(not tower.manned and v.act != "watch", "Sealed tower cannot be staffed from afar")
	m.erase_building(p + 1)
	m.building("gate", p + 1, true)
	run_for(m, 18)
	check(tower.manned, "A wicket opens a route to the post")


func test_rotation():
	var m := town()
	assign(m, [2])
	var p := 21 * Life.W + 19
	var field = m.s.buildings[p]
	m.s.limits.grain = 0
	m.choose_crop(p)
	check(field.after_harvest == "flax" and field.growth > 0.6, "Rotation keeps current grain")
	m.choose_crop(p)
	check(not field.has("after_harvest") and field.crop == "grain", "Cancel pending rotation")
	m.choose_crop(p)
	run_for(m, 150)
	check(
		m.s.produced.grain >= 12 and field.crop == "flax",
		"Gather grain before turning field over even when grain hits target"
	)
	run_for(m, 300)
	check(m.s.produced.flax >= 7, "Second yield is flax")


func _initialize():
	for test in [
		test_rotation,
		test_construction,
		test_watch,
		test_watch_access_and_work,
		test_access_and_priorities,
		test_migration_barriers,
		test_carrying,
		test_processing,
		test_households,
		test_shortages,
		test_calendar_and_save
	]:
		test.call()
	print("Croft village: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
