extends SceneTree
## Exercise Croft via the actual viewport input and the hit targets registered at draw time.
const MAIN = preload("res://scenes/main.tscn")
const Sim = preload("res://game/sim.gd")
var game
var prefix: String
var checks := 0
var failures := 0


func _initialize():
	prefix = "user://touch_%d_%d_" % [OS.get_process_id(), Time.get_ticks_usec()]
	set_meta("test", prefix)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_size = Vector2i(1280, 720)
	run.call_deferred()


func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func run():
	game = MAIN.instantiate()
	root.add_child(game)
	game.set_process(false)
	check(game.files.prefix == prefix, "Isolated touch profile")
	if failures == 0:
		await draw_frame()
		for test in [settle, orders, gathering, camera, management, resume_village]:
			check(await test.call() == true, "Incomplete test: " + str(test.get_method()))
			if failures:
				break
	game.free()
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with(prefix.get_file()):
			DirAccess.remove_absolute("user://" + file)
	print("Croft touch: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func draw_frame():
	# Settle page motion independently of machine speed.
	game._process(0.25)
	game.queue_redraw()
	await process_frame
	await process_frame
	var viewport := Rect2(0, 0, game.w, game.h)
	for hit in game.hits:
		var r: Rect2 = hit[1]
		check(viewport.encloses(r), "Offscreen target " + hit[0])
		check(game.action_at(r.get_center()) == hit[0], "Covered target " + hit[0])


func point(key: String) -> Vector2:
	for i in range(game.hits.size() - 1, -1, -1):
		if game.hits[i][0] == key:
			return game.hits[i][1].get_center()
	return Vector2.INF


func touch(at: Vector2, pressed: bool, finger := 0):
	var event := InputEventScreenTouch.new()
	event.position = at
	event.index = finger
	event.pressed = pressed
	root.push_input(event, true)


func drag(start: Vector2, end: Vector2, finger := 0):
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = end
	event.relative = end - start
	root.push_input(event, true)


func tap(key: String):
	var at := point(key)
	check(at.is_finite(), "Missing %s on %s/%s/%s" % [key, game.screen, game.modal, game.drawer])
	if at.is_finite():
		touch(at, true)
		touch(at, false)
		await draw_frame()


func plot(cell: int):
	var at: Vector2 = game.pos(cell)
	check(game.grid(at) == cell and game.action_at(at) == "", "Unreachable cell %d" % cell)
	touch(at, true)
	touch(at, false)
	await draw_frame()


func settle():
	check(game.screen == "cover" and not point("continue").is_finite(), "First launch")
	var start := point("new")
	touch(start, true)
	touch(point("credits"), false)
	await draw_frame()
	check(game.modal == "", "Dragging between menu items leaves the cover open")
	await tap("new")
	check(not point("credits").is_finite(), "New village consumes cover input")
	await tap("land/1")
	await tap("difficulty/0")
	await tap("start")
	check(game.modal == "welcome", "First village welcome")
	await tap("guide")
	await tap("next")
	check(game.leaf == 1 and point("prev").is_finite(), "Advance the guide")
	await tap("close")
	check(game.modal == "welcome", "Guide returns to the welcome page")
	await tap("close")
	check(game.screen == "play" and game.modal == "", "Entered village")
	if failures:
		return false
	await tap("rate/0")
	check(game.sim.s.region == 1 and game.sim.s.difficulty == 0, "Settlement choices applied")
	check(game.speed == 0 and game.sim.s.people.size() == 6, "Paused with founding villagers")
	return true


func orders():
	var s = game.sim.s
	var stock: int = game.sim.total("wood")
	await tap("build")
	await tap("plan/house")
	await plot(s.hall)
	check(not point("commit").is_finite(), "Cannot build on the hall")
	var site := Sim.cell(Vector2i(26, 18))
	await plot(site)
	check(game.sim.total("wood") == stock, "Preview reserves no timber")
	await tap("commit")
	check(s.buildings.has(site), "Ordered cottage at selected plot")
	if failures:
		return false
	check(s.buildings[site].k == "house" and not s.buildings[site].done, "Construction queued")
	check(game.sim.total("wood") == stock - Sim.B.house[2].wood, "Paid once")
	await tap("cancel")
	await plot(site + Sim.W + 1)
	check(game.selected == site, "Inspect via far corner of the footprint")
	await tap("rush")
	check(s.buildings[site].get("rush", false), "Prioritized construction")
	await tap("cancel")
	await tap("defend")
	await tap("plan/bell")
	var bell := Sim.cell(Vector2i(21, 17))
	await plot(bell)
	check(not game.live_path.is_empty(), "Route preview in defence planning")
	await tap("commit")
	check(s.buildings.get(bell, {}).get("k") == "bell", "Ordered a bell tower")
	await tap("cancel")
	return true


func gathering():
	await tap("gather")
	var s = game.sim.s
	var patch := Rect2i(14, 17, 19, 5)
	var first := Sim.cell(patch.position)
	var last := Sim.cell(patch.end - Vector2i.ONE)
	var expected: Array = s.nodes.keys().filter(func(cell): return patch.has_point(Sim.xy(cell)))
	check(not expected.is_empty(), "Gathering patch contains resources")
	await plot(first)
	await plot(last)
	check(s.orders.is_empty(), "Gathering preview has no jobs yet")
	await tap("commit")
	check(s.orders.size() == expected.size() and s.orders.has_all(expected), "Marked a patch")
	await plot(last)
	await plot(first)
	await tap("commit")
	check(s.orders.is_empty(), "Marking the same patch in reverse cancels all its jobs")
	await tap("cancel")
	return true


func management():
	await tap("people")
	var s = game.sim.s
	var worker = s.people[0]
	var before: Array = worker.priority.duplicate()
	await tap("priority/%d/0" % worker.id)
	check(worker.priority[0] != before[0] and worker.priority.slice(1) == before.slice(1), "One trade changed")
	await tap("villager/%d" % worker.id)
	check(game.citizen == worker.id, "Opened the selected villager")
	await tap("people")
	await tap("close")
	await tap("stores")
	var limit: int = s.limits.food
	await tap("cap/food/-10")
	check(s.limits.food == limit - 10, "Lowered production target")
	var stock: int = s.buildings[s.hall].store.food
	var total: int = game.sim.total("food")
	await tap("selectstore")
	await tap("move/food")
	check(s.buildings[s.hall].store.food == stock - 10 and game.sim.total("food") == total, "Transferred food")
	await tap("close")
	check(game.modal == "stores", "Return to the larder")
	await tap("close")
	for book in ["book", "market"]:
		await tap(book)
		var count := 5 if book == "book" else 3
		for page in count:
			await tap("tab/%d" % page)
			check(game.modal == book and game.sub == page, "Opened %s tab %d" % [book, page])
			if book == "market" and page == 1:
				check(not point("trade/food/buy").is_finite(), "Trading needs a market")
		await tap("close")
	return true


func camera():
	var origin: Vector2 = game.focus
	var start_zoom: float = game.scale_map
	await tap("in")
	check(game.scale_map > start_zoom, "Zoom in")
	var zoom: float = game.scale_map
	await tap("out")
	check(game.scale_map < zoom, "Zoom out")
	var start := Vector2(512, 308)
	var end := start + Vector2(130, 65)
	touch(start, true)
	drag(start, end)
	touch(end, false)
	await draw_frame()
	check(game.focus.x < origin.x and game.focus.y < origin.y, "Pan follows the finger")
	check(game.drawer == "", "Panning does not select a site")
	zoom = game.scale_map
	touch(start, true)
	touch(end, true, 1)
	drag(end, end + Vector2(70, 0), 1)
	touch(end + Vector2(70, 0), false, 1)
	touch(start, false)
	await draw_frame()
	check(game.scale_map > zoom and game.drawer == "", "Pinch zoom without a stray tap")
	await tap("home")
	check(game.focus.is_equal_approx(origin) and is_equal_approx(game.scale_map, start_zoom), "Recentered")
	for size in [Vector2i(1600, 720), Vector2i(1280, 960), Vector2i(1280, 720)]:
		root.content_scale_size = size
		await draw_frame()
		var center: Vector2 = game.pos(Sim.cell(Vector2i(origin)))
		check(center.is_equal_approx(Vector2(size) / 2), "Viewport recentered")
		await tap("build")
		await tap("cancel")
	return true


func resume_village():
	var s = game.sim.s
	var time: float = s.elapsed
	await tap("rate/2")
	check(s.elapsed > time and game.speed == 2, "Unpausing advances the settlement")
	time = s.elapsed
	await tap("pause")
	check(s.elapsed == time and not point("build").is_finite(), "Pause menu stops time and field commands")
	await tap("title")
	check(game.screen == "cover" and not game.save_error, "Saved to the test profile")
	await tap("continue")
	check(game.screen == "play" and game.speed == 0, "Continue opens the paused settlement")
	var restored = game.sim.s
	check(restored.elapsed == time and restored.buildings == s.buildings, "Construction orders survived")
	check(restored.people[0].priority == s.people[0].priority, "Work priority survived")
	return true
