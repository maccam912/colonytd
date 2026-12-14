extends SceneTree
## Optional preparation for advanced islands
## godot --headless --script tools/playtest.gd -- --frames 1 12 24
## godot --audio-driver Dummy --script tools/gallery.gd
var game
var dir := "res://build/gallery"


func _initialize():
	set_meta("test", "user://gallery_%s" % OS.get_process_id())
	call_deferred("run")


func shot(name: String):
	game.transition = 0
	game.msg_time = 0
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir + "/" + name + ".png")


func run():
	DirAccess.make_dir_recursive_absolute(dir)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await shot("title")
	game.act("chart")
	await shot("chart")
	game.act("start")
	await shot("guide")
	game.act("close")
	await shot("day")
	game.act("tab/1")
	await shot("colony")
	game.act("buy/wood")
	game.select_plot(game.position_of(40))
	await shot("place")
	game.act("clear")
	game.select_plot(game.position_of(game.sim.lamp))
	await shot("lamp")
	game.act("clear")
	game.select_plot(game.position_of(game.sim.s.town.keys()[1]))
	game.act("roster")
	await shot("crew")
	game.act("close")
	game.act("ledger")
	await shot("ledger")
	game.act("close")
	game.act("clear")
	game.act("tab/0")
	for p in [43, 58]:
		game.act("buy/bow")
		game.select_plot(game.position_of(p))
		game.act("place")
	game.act("begin")
	game.night_mix = 1.0
	for j in 259:
		game.sim.step(1.0 / 30)
	game.fx.clear()
	await shot("night")
	for pair in [[1, 8], [12, 9], [12, 18], [24, 24]]:
		var path = dir + "/island-%d-%d.state" % pair
		if not FileAccess.file_exists(path):
			continue
		var run = FileAccess.open(path, FileAccess.READ).get_var()
		game.data.runs[run.s.id] = run
		game.enter_island(run.s.id, false)
		var prefix = "island-%d-%d" % pair
		await shot(prefix + "-day")
		game.act("harbour")
		await shot(prefix + "-harbour")
		game.act("close")
		game.act("forecast")
		await shot(prefix + "-tide")
		game.act("close")
		game.act("begin")
		game.night_mix = 1.0
		var m = game.sim
		for i in 1250:
			m.step(1.0 / 30.0)
			for f in game.fx:
				f.t += 1.0 / 30
			game.fx = game.fx.filter(func(e): return e.t < e.dur)
			if i in [386, 809, 1051, 1180] and m.s.phase == "night":
				await shot(prefix + "-night-" + str(i))
	for suffix in ["", ".bak"]:
		DirAccess.remove_absolute(get_meta("test") + suffix)
	quit()
