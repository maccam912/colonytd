extends SceneTree
## Check the expanded landscape canvas at both extremes of the phone/tablet layout.
const MAIN = preload("res://scenes/main.tscn")
var game
var screen: Rect2
var failures := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, message: String):
	if not ok:
		failures += 1
		push_error("%s %s/%s: %s" % [screen.size, game.page, game.modal, message])


func inspect_frame(required: Array, board := false):
	game.queue_redraw()
	await process_frame
	await process_frame
	check(Vector2(game.W, game.H).is_equal_approx(screen.size), "Wrong logical viewport")
	var keys := []
	for action in game.actions:
		var r: Rect2 = action[0]
		var key: String = action[1]
		keys.append(key)
		check(screen.encloses(r), "Offscreen " + key)
		check(minf(r.size.x, r.size.y) >= 48, "Small touch target " + key)
		check(game.action_at(r.get_center()) == key, "Covered " + key)
	for key in required:
		check(key in keys, "Missing " + key)
	if not board:
		return
	# Every island uses this 13 x 8 grid. Keep a finger-sized patch free of controls
	# around every possible tower, trail, and village site, including the corners.
	for plot in 13 * 8:
		var center: Vector2 = game.position_of(plot)
		var area := Rect2(center - Vector2(24, 24), Vector2(48, 48))
		check(screen.encloses(area) and area.end.x <= game.rail, "Clipped plot %d" % plot)
		check(game.point_at(center) == plot, "Shifted plot %d" % plot)
		for action in game.actions:
			check(not area.intersects(action[0]), "Plot %d behind %s" % [plot, action[1]])


func run():
	# The headless window has a fixed physical size. Supply the logical dimensions
	# produced by canvas_items/expand on 4:3 and 20:9 displays, respectively.
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	for size in [Vector2i(1280, 960), Vector2i(1600, 720)]:
		root.content_scale_size = size
		screen = Rect2(Vector2.ZERO, size)
		var path := "user://layout_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
		set_meta("test", path)
		game = MAIN.instantiate()
		root.add_child(game)
		game.set_process(false)
		game.layout()
		await inspect_frame(["chart", "pause", "credits"])
		game.act("chart")
		await inspect_frame(["pick/0", "pick/3", "guild", "level/2", "start"])
		game.data.tips = false
		game.act("start")
		game.act("guide")
		await inspect_frame(["close", "next"])
		game.act("close")
		await inspect_frame(["ledger", "guide", "buy/bow", "harbour", "begin"], true)
		game.act("tab/1")
		await inspect_frame(["buy/wood", "buy/market", "begin"], true)
		game.act("tab/2")
		await inspect_frame(["tech/0", "tech/7", "begin"], true)
		game.act("tab/0")
		game.act("buy/bow")
		game.select_plot(game.position_of(43))
		await inspect_frame(["place", "clear"], true)
		game.act("place")
		game.act("begin")
		await inspect_frame(["skill/0", "skill/1", "skill/2", "hold", "speed"], true)
		game.free()
		for suffix in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(path + suffix):
				DirAccess.remove_absolute(path + suffix)
	print("Lanternwake layout: 4:3 and 20:9, %d failures" % failures)
	quit(1 if failures else 0)
