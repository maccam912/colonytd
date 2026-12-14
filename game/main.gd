extends "res://game/almanac.gd"
const View = preload("res://game/landscape.gd")
var acc := 0.0
var save_timer := 0.0
var touches := {}
var start_touch := Vector2.ZERO
var did_drag := false
var pinching := false
var automated := false
var move_map := false
var save_error := false
var last_touch := Vector2.ZERO


func _ready():
	automated = get_tree().has_meta("test")
	files.open(get_tree().get_meta("test", "user://croft_"))
	prefs = files.prefs
	add_child(mix)
	world = View.new()
	world.z_index = -1
	world.visible = false
	add_child(world)
	layout()


func play(id: String):
	if not automated:
		mix.play(id, prefs.effects * .2)


func save_game(checkpoint := false):
	if screen == "play":
		save_error = not files.save(slot, sim, checkpoint)
	else:
		save_error = not files.store("prefs", prefs)
	save_timer = 0


func cancel_tool():
	tool = ""
	drawer = ""
	selected = -1
	first = -1
	finish_at = -1
	follow = -1
	blueprint()


func open_book(id: String, section := 0, prev := ""):
	modal = id
	sub = section
	back_to = prev
	leaf = 0
	menu_time = wall_clock
	hits.clear()


func close_book():
	open_book(back_to)


func start_play(saved: Dictionary = {}):
	sim = Sim.new()
	if saved.is_empty():
		sim.start(number, difficulty, region)
		sim.s.name = [
			"Hazel End",
			"Watermead",
			"Thistledown",
			"Foxley",
			"Wicken",
			"Bramble Hill",
			"Willow Farm",
			"Oakham",
			"Hollin Bank"
		][posmod(number + region * 2, 9)]
	else:
		sim.load_state(saved)
	world.sim = sim
	world.visible = true
	if not world.animated.is_empty():
		world.animated.clear()
	sim.sound.connect(play)
	sim.news.connect(say)
	screen = "play"
	until = -1
	save_timer = 0
	open_book("")
	cancel_tool()
	speed = 0 if not saved.is_empty() else 1
	previous_speed = 1
	scale_map = 55
	focus = Vector2(23, 20)
	pathing = false
	path_key.clear()
	checked_site.clear()
	blend = .33
	acc = 0
	save_game(saved.is_empty())
	if sim.s.ended:
		open_book("lost")
	elif saved.is_empty() and prefs.hints:
		open_book("welcome")
	camera()


func load_game(index: int, dawn := false):
	var d := files.read(str(index) + ("_dawn" if dawn else ""))
	if d.get("state", {}).get("version", 0) != 1:
		say("This save could not be opened.")
		return
	slot = index
	start_play(d.state)


func cover_page():
	save_game()
	screen = "cover"
	world.visible = false
	open_book("")
	cancel_tool()
	until = -1
	blend = .28


func camera():
	if screen != "play":
		return
	if follow >= 0:
		var v := person(follow)
		if v:
			focus = v.pos
		else:
			follow = -1
	var size := Vector2(right - left, bottom - top)
	var center := Vector2(left + size.x * .5, top + size.y * .5)
	var bounds := Vector2(Sim.W, Sim.H)
	var pad := (size / scale_map * .38).min(bounds / 2 - Vector2.ONE * .5)
	focus = focus.clamp(pad - Vector2.ONE * .5, bounds - pad - Vector2.ONE * .5)
	origin = center - scale_map * focus
	world.origin = origin
	world.tile = scale_map
	world.clock = clock
	world.timescale = SPEED[speed]
	world.animating = prefs.motion and speed > 0 and modal == ""
	world.progress = clampf(acc / Sim.STEP, 0, 1)
	world.queue_redraw()


func zoom(pt: Vector2, n: float):
	var before := (pt - origin) / scale_map
	scale_map = clampf(scale_map * n, 22, 110)
	camera()
	focus += before - (pt - origin) / scale_map
	camera()


func _process(dt: float):
	layout()
	wall_clock += dt
	blend = maxf(0, blend - dt)
	if prefs.motion and (screen == "cover" or (speed > 0 and modal == "")):
		clock += dt
	var ambience := "pasture"
	if screen == "play":
		if speed > 0 and modal == "":
			acc += minf(dt, .22) * SPEED[speed]
			while acc + 0.000001 >= Sim.STEP:
				var before: int = sim.s.day
				var seen: bool = sim.s.raid.warned
				var attacked: bool = sim.raid_active()
				sim.advance()
				acc -= Sim.STEP
				if sim.s.ended:
					open_book("lost")
					save_game()
					break
				if before != sim.s.day:
					save_game(true)
				if not seen and sim.s.raid.warned:
					pathing = true
					if prefs.alerts:
						previous_speed = speed
						speed = 0
						acc = 0
						break
				if not attacked and sim.raid_active() and prefs.alerts:
					speed = 1
				if attacked and not sim.raid_active():
					pathing = false
			save_timer += dt
			if save_timer >= 14:
				save_game()
		if drawer == "site" and selected not in sim.s.buildings and selected not in sim.s.nodes:
			cancel_tool()
		if drawer == "order" and first >= 0:
			blueprint()
		if sim.s.weather == "rain":
			ambience = "rain"
		elif sim.night():
			ambience = "owls"
		camera()
	if not automated:
		mix.ambience(ambience, dt, prefs.ambience * .2, prefs.music * .2)
	queue_redraw()


func _draw():
	if not prefs:
		return
	hits.clear()
	if screen == "cover":
		cover()
	else:
		field()
	if modal != "":
		dialogue()
	if save_error:
		badge("Could not save. Check free space.", Rect2(w / 2 - 235, top + 9, 470, 53), true)
	elif until > wall_clock and (modal != "" or screen == "cover") and note_tone == "menu":
		badge(notice, Rect2(w / 2 - 264, top + 3, 528, 47), true)
	if blend > 0 and prefs.motion:
		draw_rect(Rect2(0, 0, w, h), Color(.03, .08, .06, blend * 2.4))


func _notification(what):
	if not is_node_ready() or not prefs:
		return
	if (
		what
		in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]
	):
		if automated:
			return
		if screen == "play":
			if speed > 0:
				previous_speed = speed
			speed = 0
		touches.clear()
		held = ""
		save_game()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()


func go_back():
	if modal == "lost":
		cover_page()
	elif modal != "":
		close_book()
	elif screen == "cover":
		open_book("quit_confirm")
	elif drawer != "" or follow >= 0:
		cancel_tool()
	elif pathing:
		pathing = false
	else:
		open_book("pause")


func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				go_back()
			KEY_SPACE:
				if screen == "play" and modal == "":
					act("resume" if speed == 0 else "rate/0")
	if event is InputEventScreenTouch:
		touch(event.index, event.position, event.pressed, event.canceled)
	elif event is InputEventScreenDrag:
		drag(event.index, event.position)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			touch(-1, event.position, event.pressed, false)
		elif screen == "play" and modal == "" and event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				zoom(event.position, 1.13)
			if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				zoom(event.position, 1 / 1.13)
			if event.button_index == MOUSE_BUTTON_RIGHT:
				go_back()
	elif event is InputEventMouseMotion and touches.has(-1):
		drag(-1, event.position)


func touch(id: int, pt: Vector2, down: bool, cancelled: bool):
	if down:
		touches[id] = pt
		if touches.size() == 1:
			did_drag = false
			pinching = false
			start_touch = pt
			last_touch = pt
			held = action_at(pt)
			move_map = held == "" and screen == "play" and modal == ""
		else:
			held = ""
			pinching = true
		return
	if not touches.has(id):
		return
	touches.erase(id)
	var key := held
	held = ""
	if pinching or cancelled or did_drag or start_touch.distance_to(pt) > 18:
		return
	if key != "" and action_at(pt) == key:
		act(key)
	elif key == "" and move_map and action_at(pt) == "" and modal == "":
		map_tap(pt)


func drag(id: int, pt: Vector2):
	if not touches.has(id):
		return
	var old: Vector2 = touches[id]
	touches[id] = pt
	if screen != "play" or modal != "":
		return
	if pinching:
		if touches.size() != 2:
			return
		var other: Vector2 = touches[touches.keys()[0] if touches.keys()[1] == id else touches.keys()[1]]
		zoom((pt + other) * .5, pt.distance_to(other) / maxf(5, old.distance_to(other)))
	elif move_map and (did_drag or start_touch.distance_to(pt) > 9):
		follow = -1
		did_drag = true
		focus -= (pt - last_touch) / scale_map
		last_touch = pt
		camera()


func map_tap(pt: Vector2):
	var p := grid(pt)
	until = -1
	follow = -1
	if p < 0:
		return
	if tool != "":
		if first == -1 or not group(tool) or finish_at >= 0:
			first = p
			finish_at = -1
		else:
			finish_at = p
		blueprint()
		play("tap")
		return
	cancel_tool()
	var a := sim.anchor(p)
	for v in sim.s.people:
		if (
			world.person_center(v).distance_to(pt) <= minf(24, scale_map * .37)
			and (a < 0 or sim.s.buildings[a].k == "road")
		):
			citizen = v.id
			open_book("person")
			return
	if a >= 0 or p in sim.s.nodes:
		selected = a if a >= 0 else p
		drawer = "site"
		play("tap")


func order():
	blueprint()
	if block_reason != "" or picks.is_empty():
		return
	var count := 0
	if tool == "gather":
		for p in picks:
			if p not in sim.s.orders:
				sim.designate(p)
				count += 1
		if count == 0:
			for p in picks:
				sim.designate(p)
			say("Gathering cancelled.")
		else:
			say("%d gathering jobs marked." % count)
	else:
		for p in picks:
			if sim.place(tool, p):
				count += 1
		if count > 0:
			say("Construction ordered   ·   " + Sim.B[tool][0] + " × " + str(count))
	first = -1
	finish_at = -1
	blueprint()
	save_game()


func act(id: String):
	var c := id.get_slice("/", 0)
	var arg := id.get_slice("/", 1)
	var j := int(arg)
	var k := id.get_slice("/", 2)
	var s: Dictionary = sim.s
	until = -1
	if c in ["guide", "people", "book", "stores", "journal", "slots", "next", "prev"]:
		play("paper")
	else:
		play("tap")
	match c:
		"close":
			close_book()
		"continue":
			load_game(prefs.last)
		"new":
			slot = 0
			open_book("new")
		"slots":
			open_book("slots")
		"load":
			load_game(j)
		"slot":
			slot = j
			open_book("replace" if files.index[j] else "new", 0, "slots")
		"agree":
			open_book("new", 0, "slots")
		"reroll":
			number = randi_range(100, 9999)
		"difficulty":
			difficulty = j
		"land":
			region = j
		"start":
			start_play()
		"settings", "credits", "guide":
			open_book(c, 0, modal)
		"tip":
			var hint := tip()
			if hint.contains("diary"):
				open_book("book", 3)
			elif hint.contains("lease"):
				open_book("book")
			else:
				open_book("guide")
				if hint.contains("market"):
					leaf = 8
				elif hint.contains("beds") or hint.contains("Water"):
					leaf = 3
				elif hint.contains("stone") or hint.contains("timber"):
					leaf = 1
				elif not hint.contains("orchard"):
					leaf = 2
		"pause":
			open_book("pause")
		"title":
			cover_page()
		"quit":
			save_game()
			get_tree().quit()
		"rewind":
			open_book("rewind", 0, modal)
		"rewind_yes":
			load_game(slot, true)
		"pref":
			if k == "":
				prefs[arg] = not prefs[arg]
			else:
				prefs[arg] = clampi(prefs[arg] + int(k), 0, 5)
			files.store("prefs", prefs)
		"tab":
			sub = j
			leaf = 0
		"prev":
			leaf = maxi(0, leaf - 1)
		"next":
			leaf += 1
		"rate":
			if j == 0 and speed > 0:
				previous_speed = speed
			speed = j
		"resume":
			speed = previous_speed
		"in", "out":
			zoom(Vector2((right + left) / 2, h / 2), 1.28 if c == "in" else 1 / 1.28)
		"home":
			focus = Vector2(23, 20)
			scale_map = 55
			follow = -1
		"route":
			if sim.raid_active():
				open_book("book", 2)
			else:
				pathing = not pathing
		"notice":
			if note_place >= 0:
				focus = Vector2(Sim.xy(note_place))
				follow = -1
		"people", "stores", "market", "book":
			open_book(c)
		"journal":
			open_book("book", 3)
		"welcome":
			s.welcome = not s.welcome
		"priority":
			var v := person(j)
			v.priority[int(k)] = (v.priority[int(k)] + 1) % 4
		"villager":
			citizen = j
			open_book("person", 0, "people")
		"follow":
			open_book("")
			cancel_tool()
			follow = citizen
			if speed == 0:
				speed = 1
		"cap":
			s.limits[arg] = clampi(s.limits[arg] + int(k), 0, 500)
		"selectstore", "transfer":
			store_from = s.hall if c == "selectstore" else selected
			dest_index = 0
			open_book("transfer", 0, modal)
		"move", "reverse", "other":
			var options := sim.stores()
			options.erase(store_from)
			var to: int = options[dest_index % options.size()]
			if c == "move":
				sim.move_stores(store_from, to, arg, 10)
			elif c == "other":
				dest_index += 1
			else:
				var prev := store_from
				store_from = to
				options = sim.stores()
				options.erase(to)
				dest_index = options.find(prev)
		"trade":
			if not sim.trade(arg, k == "buy"):
				say("Check supplies, trade limit and current raid.", -1, "menu")
		"fill":
			if not sim.fill_order(j):
				say("Gather the supplies and wait for a clear road.", -1, "menu")
		"invest":
			if not sim.invest(j):
				say("Check supplies and current raid.", -1, "menu")
		"offer":
			if not sim.offer():
				say("Not enough supplies or a raid is active.", -1, "menu")
		"claim":
			if sim.claim():
				open_book("win" if s.retired else "signed")
				save_game()
			else:
				say("Meet all four terms and set aside the rent.", -1, "menu")
		"locate":
			open_book("")
			focus = Vector2(Sim.xy(j))
			follow = -1
		"showroute":
			pathing = true
			open_book("")
			follow = -1
			focus = Vector2(23, 19)
			scale_map = minf((right - left) / 48, (bottom - top - 140) / 40)
			scale_map = maxf(18, scale_map)
		"build", "defend", "category":
			cancel_tool()
			category = j if c == "category" else (3 if c == "defend" else 0)
			drawer = "plans"
			if category == 3:
				pathing = true
		"plan", "gather":
			cancel_tool()
			drawer = "order"
			tool = arg if c == "plan" else "gather"
		"reset":
			first = -1
			finish_at = -1
			blueprint()
		"commit":
			order()
		"cancel":
			cancel_tool()
		"mark":
			sim.designate(selected)
			cancel_tool()
		"rush":
			s.buildings[selected].rush = not s.buildings[selected].get("rush", false)
		"staff":
			var tower = s.buildings[selected]
			tower.staff = not tower.get("staff", false)
			if not tower.staff:
				sim.life_changed(selected)
			say("Craft workers will stand watch when a raid is near." if tower.staff else "Watch shift cancelled.")
		"toggle":
			sim.life_changed(selected)
			s.buildings[selected].on = not s.buildings[selected].on
		"crop":
			sim.choose_crop(selected)
			var b = s.buildings[selected]
			say(
				(
					("After harvest, sow " + b.after_harvest + ".")
					if b.has("after_harvest")
					else ("This field will grow " + b.crop + ".")
				)
			)
		"repair":
			if not sim.raid_active() and sim.pay({"wood": 1}):
				s.buildings[selected].hp = 100.0
			else:
				say("Wait until after the raid. Repair costs 1 wood.")
		"upgrade":
			if not sim.upgrade(selected):
				say("Check the materials or wait for the raid to end.")
		"scrap":
			if sim.raid_active():
				say("Wait for the raid to end.")
			else:
				open_book("scrap")
		"demolish":
			sim.scrap(selected)
			cancel_tool()
			open_book("")
	hits.clear()
	queue_redraw()
