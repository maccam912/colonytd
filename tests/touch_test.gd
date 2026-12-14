extends SceneTree
## godot --headless --script tests/touch_test.gd
## Use real viewport events and the controls registered in each draw pass.
const HARBOUR = preload("res://scenes/main.tscn")

var game
var test_path: String
var checks := 0
var failures := 0


func _initialize():
	test_path = "user://test_touch_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	set_meta("test", test_path)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_size = Vector2i(1280, 720)
	run.call_deferred()


func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func run():
	await launch()
	for test in [menus, day_actions, night_actions, launch_resume, outcomes, finale]:
		check(await test.call() == true, "Incomplete touch test: " + str(test.get_method()))
		if failures:
			break
	cleanup()


func launch():
	game = HARBOUR.instantiate()
	root.add_child(game)
	# Explicit deltas let the same gestures target the same frame on all machines.
	game.set_process(false)
	game._process(0.6)
	check(game.automated and game.ledger_path == test_path, "Save isolated from player profile")
	await draw_frame()


func draw_frame():
	game.queue_redraw()
	await process_frame
	await process_frame
	var screen := Rect2(0, 0, game.W, game.H)
	for entry in game.actions:
		check(screen.encloses(entry[0]), "Offscreen control " + entry[1])
		check(game.action_at(entry[0].get_center()) == entry[1], "Unreachable control " + entry[1])


func cleanup():
	game.free()
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(test_path + suffix):
			DirAccess.remove_absolute(test_path + suffix)
	print("Lanternwake touch: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func point(key: String) -> Vector2:
	for i in range(game.actions.size() - 1, -1, -1):
		if game.actions[i][1] == key:
			return game.actions[i][0].get_center()
	return Vector2.INF


func send_touch(pos: Vector2, down: bool, index := 0):
	var event := InputEventScreenTouch.new()
	event.position = pos
	event.pressed = down
	event.index = index
	root.push_input(event, true)


func tap(key: String):
	var pos := point(key)
	check(pos.is_finite(), "Missing control '%s' on %s / %s" % [key, game.page, game.modal])
	if not pos.is_finite():
		return
	check(game.action_at(pos) == key, "Control '%s' covered by another action" % key)
	send_touch(pos, true)
	send_touch(pos, false)
	await draw_frame()


func board_tap(pos: Vector2):
	check(game.action_at(pos) == "", "Board tap intercepted by " + game.action_at(pos))
	send_touch(pos, true)
	send_touch(pos, false)
	await draw_frame()


func tap_plot(p: int):
	var pos: Vector2 = game.position_of(p)
	check(game.point_at(pos) == p, "Plot coordinate round trip %d" % p)
	await board_tap(pos)


func build(k: String, p: int):
	await tap("tab/0" if k in game.A.TOWERS else "tab/1")
	await tap("buy/" + k)
	check(game.item == k and not point("place").is_finite(), "Waiting for a site")
	await tap_plot(p)
	check(game.plot == p and not game.sim.s.town.has(p), "Plot preview does not purchase")
	await tap("place")
	check(game.sim.s.town.has(p) and game.sim.s.town[p].k == k and game.plot == -1, "Build " + k)


func menus():
	check(game.page == "title" and not point("continue").is_finite(), "New profile")
	# A drag across controls and a second simultaneous finger cannot activate anything.
	send_touch(point("chart"), true, 3)
	send_touch(point("credits"), true, 5)
	send_touch(point("credits"), false, 5)
	send_touch(point("guide"), false, 3)
	check(game.page == "title" and game.modal == "", "Ignore drags and secondary touches")
	await tap("credits")
	check(game.modal == "credits" and not point("chart").is_finite(), "Modal consumes touches")
	await tap("close")
	await tap("pause")
	await tap("sound/-1")
	await tap("music/1")
	await tap("motion")
	await tap("tips")
	check(not game.data.motion and not game.data.tips, "Quiet mode and hints settings")
	await tap("tips")
	await tap("guide")
	for i in 6:
		check(game.section == i, "Guide page %d" % i)
		await tap("next")
	check(game.modal == "pause", "Guide returns to settings")
	await tap("close")
	await tap("chart")
	check(game.page == "chart" and game.picked == 0, "Chart opens on Wickhaven")
	await tap("guild")
	check(not point("rank/0").is_finite(), "Medals required")
	await tap("close")
	await tap("pick/3")
	check(game.picked == 3 and not point("start").is_finite(), "Locked finale")
	await tap("region/1")
	check(game.region == 1 and game.picked == 4, "Browse another region")
	await tap("region/-1")
	await tap("level/0")
	await tap("start")
	check(game.sim.s.difficulty == 0 and game.modal == "guide", "First voyage and tutorial")
	await tap("close")
	check(game.page == "game" and game.sim.s.phase == "day", "Tutorial to island")
	return true


func day_actions():
	var starting: Dictionary = game.sim.s.duplicate(true)
	await tap("ledger")
	await tap("forecast")
	check(game.modal == "forecast", "Colony log to forecast")
	await tap("close")
	check(game.modal == "ledger", "Forecast returns to log")
	await tap("close")
	await tap("begin")
	check(game.modal == "unsafe" and game.sim.s.phase == "day", "Warn before undefended night")
	await tap("close")
	await tap("tab/1")
	await tap("buy/fish")
	await tap_plot(14)
	check(game.plot == -1 and not point("place").is_finite(), "Reject inland fishery")
	await tap("clear")
	await build("bow", 43)
	await tap_plot(43)
	var tower: Dictionary = game.sim.s.town[43]
	await tap("crew")
	check(tower.crew == 0, "Release keeper")
	await tap("crew")
	await tap("target")
	await tap("upgrade")
	check(tower.crew == 1 and tower.target == 1 and tower.lv == 2, "Staff, target and upgrade")
	await tap("upgrade")
	check(game.modal == "branch", "Tower tier III branch")
	await tap("branch/1")
	check(tower.lv == 3 and tower.focus == 1, "Select long reach")
	await tap("sell")
	await tap("close")
	check(game.selected == 43 and game.sim.s.town.has(43), "Cancel sale")
	await tap("sell")
	await tap("confirm_sell")
	check(game.selected == -1 and not game.sim.s.town.has(43), "Confirm sale")
	await build("market", 14)
	await tap_plot(14)
	await tap("trade")
	await tap("swap/4")
	check(game.sim.s.today == 1, "Trade food for ink")
	await tap("close")
	await tap("tab/2")
	await tap("tech/2")
	await tap("study")
	check(2 in game.sim.s.learn, "Research from discovery panel")
	await tap("pause")
	await tap("undo")
	await tap("close")
	check(game.modal == "pause", "Cancel rewind")
	await tap("undo")
	await tap("rewind")
	check(starting == game.sim.s and game.modal == "", "Restore original dawn")
	return true


func night_actions():
	await build("bow", 43)
	await build("bow", 58)
	await build("house", 14)
	await build("school", 15)
	await tap("begin")
	check(game.sim.s.phase == "night", "Start night")
	game._process(0.2)
	await tap("speed")
	await tap("hold")
	var elapsed: float = game.sim.elapsed
	game._process(0.2)
	check(game.stalled and game.speed == 2 and game.sim.elapsed == elapsed, "Pause combat")
	await tap_plot(43)
	await tap("target")
	check(game.sim.s.town[43].target == 1, "Change priority during battle")
	await tap("skill/0")
	await tap("skill/1")
	check(game.sim.frost > 0 and game.sim.haste > 0, "Still tide and Quickfire")
	var target: Vector2 = game.where + game.tile * game.sim.foes.front().pos
	await board_tap(target)
	check(not game.sim.marked.is_empty(), "Focus a spirit")
	await tap("skill/2")
	check(game.aimed, "Aim Flare")
	await tap("skill/2")
	check(not game.aimed and game.sim.timers[2] == 0, "Cancel targeting without spending")
	await tap("pause")
	await tap("chart")
	check(game.page == "chart" and game.data.runs[0].s.phase == "night", "Save & chart")
	await tap("new")
	await tap("close")
	check(game.data.runs[0].s.phase == "night", "Cancel replacement")
	return true


func launch_resume():
	var saved: Dictionary = game.data.runs[0].duplicate(true)
	game.free()
	# Wide phone in landscape. Headless platforms otherwise default to a square viewport.
	root.content_scale_size = Vector2i(1600, 720)
	await launch()
	check(game.W == 1600 and not game.data.motion and game.data.tips, "Settings on relaunch")
	check(is_equal_approx(game.data.sound, 0.6) and game.data.music == 1.0, "Volume persistence")
	await tap("continue")
	check(game.stalled and game.sim.s.phase == "night", "Return to paused combat")
	check(game.sim.s == saved.s and game.day_ledger == saved.morning, "Restore active and rewind states")
	check(game.sim.frost == saved.frost and game.sim.marked.id == saved.marked_id, "Effects and focus")
	await tap("skill/2")
	await board_tap(game.where + game.tile * game.sim.marked.pos)
	check(not game.aimed and game.sim.timers[2] > 0 and game.sim.s.kills > 0, "Flare on target")
	await tap("hold")
	check(not game.stalled, "Resume simulation")
	return true


func finish_night():
	# Feed the same capped steps as a slow device. No direct calls into the model.
	for j in 900:
		if game.sim.s.phase != "night":
			break
		game._process(0.25)
	check(game.sim.s.phase != "night", "Night must finish")
	await draw_frame()


func outcomes():
	await finish_night()
	check(game.sim.s.night == 2 and game.sim.s.phase == "day", "Back to daylight")
	var lookout: Dictionary = game.sim.s.town[43]
	var school: Dictionary = game.sim.s.town[15]
	var keeper: int = lookout.who
	var scholar: int = school.who
	await tap_plot(43)
	await tap("roster")
	await tap("assign/%d" % scholar)
	check(lookout.who == scholar and school.who == keeper, "Swap two named keepers")
	check(lookout.xp == 0 and school.xp == 0, "Training is trade-specific")
	await tap("roster")
	await tap("assign/%d" % keeper)
	check(lookout.xp == 1 and school.xp == 1, "Keepers retain training after changing posts")
	await tap("clear")
	await build("sun", 46)
	for n in range(2, game.sim.goal + 1):
		if game.modal == "event":
			if n == 3:
				game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
				await draw_frame()
				check(game.page == "chart", "Android back from event")
				await tap("resume")
				check(game.modal == "event" and game.sim.s.event == 0, "Restore pending decision")
			await tap("event/1")
			check(game.modal == "" and game.sim.s.event == -1, "Resolve event")
		for p in [46, 43, 58]:
			var b: Dictionary = game.sim.s.town[p]
			if b.lv < 3 and game.sim.can_pay(game.sim.price(b)):
				await tap_plot(p)
				await tap("upgrade")
				if game.modal == "branch":
					await tap("branch/0")
				await tap("clear")
		await tap("begin")
		await finish_night()
		if game.sim.s.phase == "lost":
			break
	check(game.modal == "outcome" and game.sim.s.phase == "won", "Win Wickhaven")
	await tap("endless")
	check(game.sim.s.endless and game.sim.s.phase == "day", "Endless watch")
	await tap("pause")
	await tap("chart")
	await tap("guild")
	await tap("rank/0")
	check(game.data.ranks[0] == 1, "Spend medal")
	await tap("refund")
	check(game.data.ranks[0] == 0, "Refund medal")
	await tap("close")
	await tap("new")
	await tap("level/1")
	await tap("start")
	await tap("close")
	check(game.sim.s.night == 1 and game.data.stars.has(0), "Restart keeps medals")
	for n in 3:
		await tap("begin")
		await tap("force")
		await finish_night()
		if game.sim.s.phase == "lost":
			break
		if game.modal == "event":
			await tap("event/0")
	check(game.modal == "outcome" and game.sim.s.phase == "lost", "Loss dialog")
	await tap("rewind")
	check(game.sim.s.phase == "day" and game.sim.s.hp > 0 and game.modal == "", "Recoverable defeat")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await draw_frame()
	check(game.modal == "pause", "Android back opens pause")
	await tap("chart")
	await tap("home")
	check(game.page == "title" and point("continue").is_finite(), "Saved island on title")
	return true


func finale():
	# A late-game fixture exercises the final journal and its one-time ending.
	# The first island above uses only player actions from arrival to victory.
	for i in 23:
		game.data.stars[i] = 1
	await tap("chart")
	for region in 5:
		await tap("region/1")
	await tap("pick/23")
	await tap("start")
	check(game.sim.s.id == 23 and game.sim.paths.size() == 3, "Land on Bell's End")
	game.sim.s.night = game.sim.goal
	await tap("forecast")
	check(game.forecast_counts().has("queen") and game.forecast_counts().has("wyrm"), "Final duet")
	await tap("close")
	await tap("begin")
	await tap("force")
	# Skip only the last encounter's spawns. Let the simulation and UI handle victory.
	game.sim.at = game.sim.wave.size()
	await finish_night()
	check(game.modal == "ending" and game.data.stars.size() == 24, "One-time ending")
	await tap("ending")
	check(game.data.finished and game.modal == "outcome", "End credits to results")
	await tap("chart")
	await tap("resume")
	check(game.modal == "outcome", "Already-read ending stays closed")
	return true
