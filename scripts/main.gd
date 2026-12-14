extends "res://scripts/menus.gd"

const DT := 1.0 / 30.0
var bank := 0.0
var save_time := 0.0
var touch_id := -1
var ledger_path := "user://watch"
var automated := false


func _ready():
	automated = get_tree().has_meta("test")
	if automated:
		ledger_path = get_tree().get_meta("test")
	savebook.read_save(ledger_path)
	data = savebook.data
	add_child(sound)
	gradients()
	layout()
	mix()
	sound.ambience("title")
	transition = 0.5


func mix():
	sound.volume(data.sound, data.music)


func write():
	if not is_node_ready() or not data or not is_inside_tree():
		return
	if page == "game" and sim:
		savebook.update(sim)
		data.runs[sim.s.id]["morning"] = day_ledger
	if not savebook.save(ledger_path):
		toast("Could not save. Check free storage.", 5.0)
	save_time = 0.0


func _notification(what):
	if not is_node_ready():
		return
	if (
		what
		in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT]
	):
		write()
		if page == "game" and modal == "" and not automated:
			modal = "pause"
		touch_id = -1
		pressed = ""
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()


func reset_selection():
	item = ""
	selected = -1
	plot = -1
	aimed = false


func screen(name: String):
	reset_selection()
	page = name
	modal = ""
	menu_prev = ""
	msg_time = 0
	stalled = false
	speed = 1
	transition = 0.32
	bank = 0.0
	actions.clear()
	fx.clear()
	if name != "game":
		sound.ambience("title")
		night_mix = 0.0


func enter_island(i: int, fresh: bool):
	screen("game")
	picked = i
	region = i / 4
	tab = 0
	sim = Sim.new()
	if fresh:
		sim.start(i, data.ranks, data.level)
		day_ledger = sim.s.duplicate(true)
	else:
		var run = data.runs[i].duplicate(true)
		day_ledger = run.get("morning", run.s.duplicate(true))
		run.erase("morning")
		sim.load_report(run)
	sim.effect.connect(celebrate)
	sim.noise.connect(sound.play)
	routes()
	night_mix = 1.0 if sim.s.phase in ["night", "lost"] else 0.0
	stalled = sim.s.phase == "night"
	handle_phase()
	if fresh and i == 0 and data.tips:
		section = 0
		modal = "guide"


func handle_phase():
	reset_selection()
	fx.clear()
	stalled = false if sim.s.phase != "night" else stalled
	match sim.s.phase:
		"won", "lost":
			sound.ambience("day" if sim.s.phase == "won" else "title")
			modal = "outcome"
			if sim.s.id == 23 and sim.s.phase == "won" and not data.finished:
				modal = "ending"
		"day":
			sound.ambience("day")
			modal = "event" if sim.s.event >= 0 else ""
			if sim.s.event >= 0:
				tab = 0
		"night":
			sound.ambience("night")
	write()


func _process(dt: float):
	if not data:
		return
	layout()
	ui_time += dt
	clock += dt if data.motion else 0.0
	msg_time -= dt
	transition = maxf(0.0, transition - dt)
	if page == "game":
		var active: bool = modal == "" and not stalled
		var night: bool = sim.s.phase == "night"
		var target := 1.0 if night or sim.s.phase == "lost" else 0.0
		night_mix = move_toward(night_mix, target, dt * 0.68 if data.motion else 1.0)
		if active:
			data.played += dt
			day_time += dt if data.motion else 0.0
			if night:
				save_time += dt
				bank += minf(0.25, dt) * speed
				while bank >= DT:
					sim.step(DT)
					bank -= DT
					if sim.s.phase != "night":
						if sim.s.phase == "day":
							day_ledger = sim.s.duplicate(true)
							toast("Dawn   •   %s   •   %d repelled" % [sim.s.harvest, sim.defeated], 3.2)
						handle_phase()
						bank = 0.0
						break
				if save_time >= 4:
					write()
		lamp_hit = maxf(0.0, lamp_hit - dt)
		for j in range(fx.size() - 1, -1, -1):
			fx[j].t += dt
			if fx[j].t >= fx[j].dur:
				fx.remove_at(j)
	queue_redraw()


func _draw():
	if not data:
		return
	actions.clear()
	match page:
		"title":
			title_screen()
		"chart":
			chart_screen()
		"game":
			board()
			watch()
	if modal != "":
		overlay()
	if msg_time > 0 and modal in ["", "trade", "guild"]:
		var w := clampf(BOLD.get_string_size(last_msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 56, 230, W - 60)
		var x := ((rail + left) / 2 if page == "game" and modal == "" else W / 2) - w / 2
		var y := roof + 90 if modal == "" else base - 73
		plate(Rect2(x, y, w, 53), DEEP, GOLD, 14, 6)
		mid(last_msg, x + 10, y + 12, w - 20, 22, WHITE)
	if transition > 0:
		draw_rect(Rect2(0, 0, W, H), Color(0.026, 0.07, 0.13, minf(1.0, transition * 2.5)))


func go_back():
	if modal in ["outcome", "event", "ending"]:
		act("chart")
	elif modal != "":
		act("close")
	elif page == "game":
		if item != "" or selected >= 0 or aimed:
			reset_selection()
		else:
			act("pause")
	elif page == "chart":
		act("home")
	else:
		act("quit")


func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			go_back()
		elif event.keycode == KEY_SPACE and page == "game" and modal == "":
			act("hold" if sim.s.phase == "night" else "begin")
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			touch(event.position, event.pressed, 99)
	elif event is InputEventScreenTouch:
		if event.canceled:
			pressed = ""
			touch_id = -1
		else:
			touch(event.position, event.pressed, event.index)


func touch(pos: Vector2, down: bool, index: int):
	if down:
		if touch_id != -1:
			return
		touch_id = index
		pointer = pos
		pressed = action_at(pos)
		return
	if index != touch_id:
		return
	touch_id = -1
	var key = pressed
	pressed = ""
	if key != action_at(pos) or pointer.distance_to(pos) > 55:
		return
	if key != "":
		act(key)
	elif modal == "" and page == "game" and pos.x < rail:
		select_plot(pos)
	queue_redraw()


func select_plot(pos: Vector2):
	var p := point_at(pos)
	if sim.s.phase == "day" and item == "" and not sim.s.town.has(p):
		# The beacon lantern extends well into the cell above its base.
		if pos.distance_to(position_of(sim.lamp) - Vector2(0, tile * 0.88)) < tile * 0.38:
			p = sim.lamp
	if sim.s.phase == "night":
		if aimed:
			if sim.cast(2, (pos - where) / tile):
				aimed = false
			else:
				toast("Wait for spirits to arrive")
			return
		var best := tile * 0.7
		sim.marked = {}
		for e in sim.foes:
			var d := pos.distance_to(where + tile * e.pos)
			if d < best:
				sim.marked = e
				best = d
		selected = p if sim.marked.is_empty() and sim.s.town.has(p) and sim.s.town[p].k in A.TOWERS else -1
		return
	if item != "":
		if sim.valid(item, p):
			plot = p
			sound.play("tap")
		else:
			toast("Choose a marked shore plot" if item == "fish" else "Choose a marked grass plot")
		return
	reset_selection()
	if sim.s.town.has(p):
		selected = p
		tab = 0 if sim.s.town[p].k in A.TOWERS else 1
		sound.play("tap")
	elif sim.tiles.get(p) == "fir":
		toast("Pines   •   +3 timber at adjacent Woodcuts")
	elif sim.tiles.get(p) == "rock":
		toast("Crag   •   +3 stone at adjacent Quarries")
	elif sim.tiles.get(p) == "road":
		act("forecast")
	elif p >= 0:
		toast("Pick a tower or colony building first.", 1.6)


func improve(branch := 0):
	if sim.upgrade(selected, branch):
		sound.play("upgrade")
		celebrate("build", Sim.xy(selected), Sim.xy(selected))
	modal = ""


func act(key: String):
	var cmd := key.get_slice("/", 0)
	var arg := key.get_slice("/", 1)
	var j := int(arg)
	if key not in ["hold", "speed", "skill/0", "skill/1", "skill/2", "place"]:
		sound.play("tap")
	match cmd:
		"quit":
			write()
			get_tree().quit()
		"close":
			modal = menu_prev
			menu_prev = ""
		"home":
			screen("title")
		"chart":
			write()
			screen("chart")
			picked = maxi(0, data.active)
			region = picked / 4
		"region":
			region = clampi(region + j, 0, 5)
			picked = region * 4
		"pick":
			picked = j
		"continue":
			enter_island(data.active, false)
		"start":
			enter_island(picked, true)
		"resume":
			enter_island(picked, false)
		"level":
			data.level = j
			toast(
				[
					"Calm   •   Spirit health 68%",
					"Keeper   •   Standard strength",
					"Tempest   •   Spirit health 142%"
				][j]
			)
		"guide":
			menu_prev = modal
			section = 0
			modal = "guide"
		"prev":
			section = maxi(0, section - 1)
		"next":
			if section >= 5:
				modal = menu_prev
				menu_prev = ""
			else:
				section += 1
		"music", "sound":
			data[cmd] = clampf(roundf((data[cmd] + j * 0.2) * 5.0) / 5.0, 0, 1)
			mix()
		"motion", "tips":
			data[cmd] = not data[cmd]
		"guild", "credits", "pause", "ledger", "forecast", "trade", "sell", "new", "undo":
			menu_prev = modal if cmd in ["forecast", "undo"] else ""
			modal = cmd
		"rank":
			savebook.rank_up(j)
			sound.play("research")
		"refund":
			data.ranks.fill(0)
		"tab":
			tab = j
			reset_selection()
		"buy":
			reset_selection()
			item = arg
		"place":
			if plot >= 0 and item != "" and sim.build(item, plot):
				sound.play("build")
				celebrate("build", Sim.xy(plot), Sim.xy(plot))
				if not sim.s.town[plot].crew and item in A.JOBS:
					toast("Assign a keeper here to begin production.")
				reset_selection()
		"clear":
			reset_selection()
		"harbour":
			modal = "harbour"
		"sail":
			if sim.sail(j):
				sound.play("bell")
				modal = ""
				toast(
					(
						"Boat away   •   Back at dawn"
						if sim.s.eta == 1
						else "Boat away   •   Back in %d nights" % sim.s.eta
					)
				)
		"roster":
			details = 0
			modal = "roster"
		"more":
			details += j
		"assign":
			sim.assign(selected, j)
			modal = ""
		"crew":
			if not sim.crew(selected, -1 if sim.s.town[selected].crew else 1):
				toast("Release a keeper elsewhere or build a Cottage.")
		"target":
			sim.s.town[selected].target = (sim.s.town[selected].target + 1) % 3
		"upgrade":
			var b = sim.s.town[selected]
			if not sim.can_pay(sim.price(b)):
				toast(resource_notice(sim.price(b)))
			elif b.lv == 2 and b.k in A.TOWERS:
				modal = "branch"
			else:
				improve()
		"branch":
			improve(j)
		"swap":
			if sim.trade(selected, j):
				sound.play("collect")
		"repair":
			if sim.repair():
				sound.play("upgrade")
			else:
				toast("Repair costs 5 timber and 5 stone")
		"confirm_sell":
			modal = ""
			if sim.sell(selected):
				reset_selection()
				sound.play("sell")
			else:
				toast("Occupied beds. Build another Cottage first.")
		"tech":
			modal = "tech"
			details = j
		"study":
			if sim.study(details):
				sound.play("research")
			modal = ""
		"event":
			sim.choose(j)
			sound.play("collect")
			modal = ""
		"begin", "force":
			var ready := false
			for b in sim.s.town.values():
				if b.k in A.TOWERS:
					ready = true
			if not ready and cmd != "force":
				modal = "unsafe"
			else:
				modal = ""
				sim.begin()
				handle_phase()
		"hold":
			stalled = not stalled
		"speed":
			speed = 1 if speed == 2 else 2
		"skill":
			if sim.timers[j] > 0:
				return
			if j == 2:
				aimed = not aimed
			elif not sim.cast(j):
				toast("Wait for spirits to arrive")
		"ending":
			data.finished = true
			modal = "outcome"
		"endless":
			sim.extend()
			day_ledger = sim.s.duplicate(true)
			handle_phase()
		"rewind":
			sim.restore(day_ledger)
			sim.marked = {}
			sim.foes = []
			sim.posts = []
			menu_prev = ""
			tab = 0
			handle_phase()
	if (
		cmd
		not in [
			"close",
			"pause",
			"guide",
			"next",
			"prev",
			"forecast",
			"ledger",
			"target",
			"skill",
			"speed",
			"hold",
			"tab",
			"buy",
			"clear",
			"tech",
			"pick",
			"region"
		]
	):
		write()
	actions.clear()
