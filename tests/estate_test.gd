extends SceneTree
## Village accounts, prospective routes and persistence without a display.
const Sim = preload("res://game/sim.gd")
const Files = preload("res://game/files.gd")
var prefix: String
var checks := 0
var failures := 0


func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func village(seed_number := 137) -> Sim:
	var m := Sim.new()
	m.start(seed_number)
	m.s.name = "Test village %d" % seed_number
	return m


func damage(key: String):
	# Change the body without truncating it, so recovery relies on the digest.
	var file := FileAccess.open(prefix + key, FileAccess.READ_WRITE)
	check(file != null, "Open test save for corruption")
	if not file:
		return
	var end := file.get_length() - 1
	file.seek(end)
	var byte := file.get_8()
	file.seek(end)
	file.store_8(byte ^ 0x01)
	file.close()


func test_slots():
	var files := Files.new()
	files.open(prefix)
	check(files.read("0").is_empty() and files.prefs.last == -1, "Fresh profile")
	var first := village()
	for i in 900:
		first.advance()
	check(first.s.day == 2 and first.s.time == 0, "Reached a genuine dawn")
	check(files.save(0, first, true), "Save dawn and current day")
	var dawn := first.pack().duplicate(true)
	for i in 100:
		first.advance()
	check(files.save(0, first), "Save a second generation")
	var older := first.pack().duplicate(true)
	for i in 250:
		first.advance()
	check(files.save(0, first), "Save latest generation")
	var second := village(801)
	files.prefs.music = 0
	check(files.save(1, second, true), "Save a separate settlement")
	check(files.read("0").get("state") == first.pack(), "Newest generation is preferred")
	check(files.read("0_dawn").get("state") == dawn, "Midday saves keep the morning intact")
	damage("0")
	var reopened := Files.new()
	reopened.open(prefix)
	check(reopened.prefs.last == 1 and reopened.prefs.music == 0, "Reopening recovers preferences")
	check(
		(
			reopened.index[0].get("name") == first.s.name
			and reopened.index[1].get("name") == second.s.name
			and reopened.index[2].is_empty()
		),
		"Slot index remains isolated"
	)
	check(reopened.read("0").get("state") == older, "Corrupt primary falls back to the last good generation")
	check(reopened.read("1").get("state") == second.pack(), "Damage does not affect the neighbouring slot")
	var rewind := Sim.new()
	rewind.load_state(reopened.read("0_dawn").state)
	check(rewind.pack() == dawn, "Restore the independent morning")
	for i in 100:
		rewind.advance()
	check(rewind.pack() == older, "Replaying the morning reproduces workers and raid timing")
	# The game immediately writes after loading a recovered village. A second
	# interrupted primary write must still leave a verified generation behind.
	var recovered := Sim.new()
	recovered.load_state(reopened.read("0").state)
	recovered.advance()
	check(reopened.save(0, recovered), "Resave after recovery")
	check(reopened.read("0").get("state") == recovered.pack(), "The resaved game can be read")
	damage("0")
	check(reopened.read("0").get("state") == older, "A second damaged primary keeps the verified backup")
	damage("1")
	check(reopened.read("1").is_empty(), "A corrupt sole generation is rejected")
	check(reopened.read("1_dawn").get("state") == second.pack(), "The single-generation village can still rewind")


func test_stock():
	var m := village()
	var hall: int = m.s.hall
	var barn: int = m.stores()[1]
	var total := m.total("food")
	var granary: Dictionary = m.s.buildings[barn].store
	var stored: int = granary.food
	check(
		m.move_stores(hall, barn, "food", 8) == 8 and granary.food == stored + 8,
		"Move eight meals to an outlying store"
	)
	check(
		m.move_stores(barn, hall, "food", -5) == 0 and granary.food == stored + 8,
		"Negative amounts cannot reverse a transfer"
	)
	check(m.move_stores(hall, barn, "unknown", 1) == 0, "Transfers reject unknown goods")
	check(m.move_stores(barn, barn, "food", 5) == 0, "A transfer requires two stores")
	check(m.move_stores(hall, 0, "food", 5) == 0, "An empty tile cannot receive stock")
	m.s.raid.active = true
	check(m.move_stores(barn, hall, "food", total) == 0, "Cannot move supplies during a raid")
	m.s.raid.active = false
	check(m.move_stores(barn, hall, "food", total) == stored + 8, "Withdraw only what the store contains")
	check(granary.food == 0 and m.total("food") == total, "Moving supplies conserves stock")
	var grain := m.total("grain")
	check(m.scrap(barn) and m.total("grain") == grain, "Dismantling a granary transfers its contents")


func test_market():
	var m := village()
	check(not m.trade("food", true) and not m.fill_order(0), "A market is required")
	m.building("market", 18 * Sim.W + 26, true)
	var coins := m.total("coin")
	var wood := m.total("wood")
	var sales := m.price("wood", false)
	var trades: int = m.s.trade_left
	check(m.trade("wood", false), "Sell a lot of timber")
	check(
		m.total("wood") == wood - 5 and m.total("coin") == coins + sales and m.s.sold == sales,
		"Sale reconciles goods and cash"
	)
	var cost := m.price("wood", true)
	check(
		m.trade("wood", true) and m.total("wood") == wood and m.total("coin") == coins + sales - cost,
		"Buy five at the quoted price"
	)
	check(m.s.trade_left == trades - 2, "Both transactions use an allowance")
	m.s.trade_left = 0
	check(not m.trade("wood", false) and m.total("wood") == wood, "Trading stops at the daily limit")
	m.s.trade_left = trades
	var order: Dictionary = m.s.contracts[0]
	var k: String = Sim.ORDERS[order.id][1]
	m.pay({k: m.total(k)})
	m.give(k, order.qty - 1)
	check(not m.fill_order(0) and m.total(k) == order.qty - 1, "Insufficient stock leaves the order untouched")
	m.give(k, 1)
	m.s.raid.active = true
	check(not m.fill_order(0), "Unfinished raid blocks an order")
	m.s.raid.active = false
	coins = m.total("coin")
	check(
		m.fill_order(0) and m.total(k) == 0 and m.total("coin") == coins + order.pay,
		"Fill an order at its stated quantity and reward"
	)
	check(not m.fill_order(0) and m.s.standing[0] == 1 and m.s.fulfilled == 1, "No duplicate rewards")


func test_public_works():
	var m := village()
	for k in Sim.GOODS:
		m.give(k, 500)
	var stone := m.total("stone")
	check(not m.invest(1) and m.total("stone") == stone, "Future works are locked even if funded")
	check(m.invest(0), "Open the parish oven")
	check(not m.invest(0) and m.total("stone") == stone - Sim.WORKS[0][2].stone, "Only pay once per public work")
	var food := m.total("food")
	var flour := m.total("flour")
	m.s.day = 2
	m.dawn()
	check(
		m.total("flour") == flour - 2 and m.total("food") == food + 7, "The oven turns flour into meals each dawn"
	)
	var water := m.wells()
	m.s.day = 42
	check(m.invest(1) and m.wells() == water + 18, "A second-year village pump adds water capacity")
	m.building("market", 18 * Sim.W + 26, true)
	var price := m.price("cloth", false)
	m.s.day = 82
	check(m.invest(2) and m.price("cloth", false) > price, "The wool fair improves market returns")
	m.s.day = 122
	check(m.invest(3), "Open the night school")
	var trained := training(m)
	m.dawn()
	check(training(m) == trained + 1, "The night school teaches one skill at dawn")
	m.s.day = 162
	check(m.invest(4), "Complete the guildhall")
	var tools := m.total("tools")
	m.dawn()
	check(m.total("tools") == tools + 5, "The guildhall provides tools every third dawn")


func training(m: Sim) -> int:
	var sum := 0
	for v in m.s.people:
		for skill in v.skills:
			sum += skill
	return sum


func test_planner():
	var m := village()
	var original := m.raid_preview()
	var p := -1
	for q in original:
		if m.reason("wall", q) == "":
			p = q
			break
	check(p != -1, "Find an open tile along the predicted approach")
	if p == -1:
		return
	var stock := m.total("wood")
	var draft := m.planned_route([p])
	check(not draft.is_empty() and not draft.has(p), "The prospective wall changes the route")
	check(
		m.raid_preview() == original and m.total("wood") == stock and m.anchor(p) == -1,
		"A preview leaves the live map and stores untouched"
	)
	check(m.place("wall", p), "Pay for the proposed wall")
	check(
		m.planned_route([]) == draft and m.raid_preview() == original,
		"Pending wall contributes only to the planned path"
	)
	m.finish(p)
	check(m.raid_preview() == draft, "The built route matches the plan")
	check(m.scrap(p) and m.raid_preview() == original, "Removing the wall restores the original route")


func test_clear_site():
	var m := village()
	var p := 18 * Sim.W + 26
	var s = m.s
	s.nodes[p] = {"k": "tree", "n": 7}
	s.nodes[p + 1] = {"k": "rock", "n": 4}
	m.designate(p + 1)
	var wood := m.total("wood")
	check(m.place("house", p) and s.nodes.has(p) and s.orders.has(p), "Site includes clearance work")
	check(
		m.scrap(p) and m.total("wood") == wood and not s.orders.has(p) and s.orders.has(p + 1),
		"Cancel job preserves earlier orders"
	)
	for v in s.people:
		v.priority[1] = 0
	check(m.place("house", p), "Restart clearing")
	m.designate(p)
	check(s.orders.has(p), "Cannot accidentally unmark site work")
	for i in 250:
		m.advance()
	check(s.buildings[p].work == 0 and s.nodes.has(p), "Builders wait for gatherers")
	m.load_state(m.pack())
	s = m.s
	for v in s.people:
		v.priority[1] = 3
	for i in 640:
		m.advance()
	check(
		not s.nodes.has(p) and not s.nodes.has(p + 1) and not s.orders.has(p) and not s.orders.has(p + 1),
		"Finished clearing the footprint"
	)
	check(s.buildings[p].done and s.produced.stone >= 4, "Site finished and stone delivered")


func cleanup():
	for key in ["prefs", "0", "0_dawn", "1", "1_dawn"]:
		for suffix in ["", ".bak", ".new"]:
			var file: String = prefix + key + suffix
			if FileAccess.file_exists(file):
				check(DirAccess.remove_absolute(file) == OK, "Remove temporary file " + file)


func _initialize():
	prefix = "user://estate_test_%d_%d_" % [OS.get_process_id(), Time.get_ticks_usec()]
	for test in [test_slots, test_stock, test_market, test_public_works, test_planner, test_clear_site]:
		test.call()
	cleanup()
	print("Croft estate: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
