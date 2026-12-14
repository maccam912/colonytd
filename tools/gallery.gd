extends SceneTree
## Run tools/season.gd -- --snapshots for the late-game photographs.
const Main = preload("res://scenes/main.tscn")
var game
var out := "res://build/prints/"


func _initialize():
	set_meta("test", "user://gallery%d_" % OS.get_process_id())
	call_deferred("run")


func shot(id: String):
	game.blend = 0
	game.menu_time = -1.0
	game.until = -1.0
	game._process(0.0)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + id + ".png")


func run():
	DirAccess.make_dir_recursive_absolute(out)
	game = Main.instantiate()
	root.add_child(game)
	game.set_process(false)
	await shot("cover")
	game.act("new")
	await shot("new")
	game.act("start")
	await shot("welcome")
	game.act("close")
	await shot("morning")
	game.act("defend")
	await shot("defend")
	game.act("plan/wall")
	game.map_tap(game.pos(17 * 48 + 21))
	game.map_tap(game.pos(17 * 48 + 22))
	await shot("walls")
	game.act("cancel")
	game.pathing = false
	game.map_tap(game.pos(game.sim.s.hall))
	await shot("inspect")
	game.act("cancel")
	for id in ["guide", "settings", "pause", "people", "stores", "market", "book", "credits", "transfer"]:
		game.store_from = game.sim.s.hall
		game.open_book(id)
		await shot(id)
		if id == "stores":
			game.act("tab/1")
			await shot("history")
		elif id == "people":
			game.act("villager/1")
			await shot("person")
		elif id == "guide":
			for j in range(1, game.HELP.size()):
				game.leaf = j
				await shot("guide%d" % j)
		elif id in ["book", "market"]:
			for j in range(1, 5 if id == "book" else 3):
				game.act("tab/%d" % j)
				await shot(id + str(j))
	for name in ["year1", "year3", "year5", "incursion", "cargo"]:
		var path := "res://build/gallery/" + str(name) + ".bin"
		if not FileAccess.file_exists(path):
			continue
		var data = FileAccess.open(path, FileAccess.READ).get_var()
		data.name = "Wicken"
		game.start_play(data)
		game.speed = 1
		game.scale_map = 42 if name != "cargo" else 60
		if name == "incursion":
			game.focus = Vector2(26, 20)
			game.scale_map = 51
		await shot(name)
		if name == "year1":
			game.pathing = true
			await shot("route")
			game.sim.s.day = 32
			game.sim.s.weather = "snow"
			await shot("snow")
		if name == "year3":
			game.act("stores")
			game.act("tab/1")
			await shot("trends")
			game.act("people")
			await shot("elders")
			game.act("close")
			game.act("market")
			await shot("orders")
	game.free()
	for path in DirAccess.get_files_at("user://"):
		if ("user://" + path).begins_with(get_meta("test")):
			DirAccess.remove_absolute("user://" + path)
	quit()
