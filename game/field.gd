extends "res://game/printer.gd"
## The settlement stays live behind nonmodal tools. Pinching zooms around the fingers.
const CONTROLS = [
	["build", "Build", "house"],
	["gather", "Gather", "wood"],
	["defend", "Defend", "bell"],
	["people", "People", "villager3"],
	["stores", "Stores", "barn"],
	["market", "Trade", "market"],
	["book", "Parish", "hall"]
]


func group(k: String) -> bool:
	return k in ["wall", "gate", "hedge", "road", "snare", "gather"]


var to_clear := 0


func blueprint():
	to_clear = 0
	picks.clear()
	planned_cost.clear()
	block_reason = ""
	if first < 0 or tool == "":
		return
	var a := Sim.xy(first)
	var b := Sim.xy(finish_at if finish_at >= 0 else first)
	if tool == "gather":
		for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
			for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
				var p := Sim.cell(Vector2i(x, y))
				if sim.s.nodes.has(p) and sim.anchor(p) < 0:
					picks.append(p)
		if picks.is_empty():
			block_reason = "No trees, stone or berries selected."
		return
	if not group(tool):
		b = a
	if absi(b.x - a.x) > absi(b.y - a.y):
		b.y = a.y
	else:
		b.x = a.x
	var dir := (b - a).sign()
	for i in Sim.dist(first, Sim.cell(b)) + 1:
		var p := Sim.cell(a + dir * i)
		picks.append(p)
		if block_reason == "":
			block_reason = sim.reason(tool, p)
			for q in Sim.footprint(tool, p):
				if sim.s.nodes.has(q):
					to_clear += 1
	for k in Sim.B[tool][2]:
		planned_cost[k] = Sim.B[tool][2][k] * picks.size()
	if block_reason == "" and not sim.can_pay(planned_cost):
		block_reason = "You need more materials."


func planned():
	var extra: Array = picks if tool in ["wall", "gate"] and block_reason == "" else []
	var id = [
		sim.s.rev,
		sim.s.raid.entry,
		sim.s.raid.k,
		sim._targets(sim.s.raid.k).keys(),
		extra.duplicate(),
		sim.raid_active()
	]
	if id != path_key or sim.raid_active():
		live_path = sim.planned_route(extra)
		path_key = id
		breach = false
		for p in live_path:
			var a := sim.anchor(p)
			if p in extra or (a >= 0 and sim.s.buildings[a].k in ["wall", "gate"]):
				breach = true
				break


func marker(p: int, n: int, c: Color):
	var r := Rect2(pos(p) - Vector2.ONE * scale_map * .5, Vector2.ONE * scale_map * n)
	draw_rect(r, Color(c, 0.21))
	draw_rect(r.grow(-1.5), c, false, 2.4)


func circle(p: int, r: float):
	draw_circle(pos(p), r * scale_map, Color("ffc95824"))
	draw_arc(pos(p), r * scale_map, 0, TAU, 96, STRAW, 2, true)


func overlays():
	var s = sim.s
	var show: bool = pathing or sim.raid_active() or (tool in Sim.DEFENSE)
	if show:
		planned()
	if tool != "":
		var tint := Color("fff4c343")
		for x in Sim.W + 1:
			var a := origin + Vector2(x - .5, -.5) * scale_map
			draw_line(a, a + Vector2(0, Sim.H * scale_map), tint)
		for y in Sim.H + 1:
			var a := origin + Vector2(-.5, y - .5) * scale_map
			draw_line(a, a + Vector2(Sim.W * scale_map, 0), tint)
		if first >= 0 and tool != "gather":
			for p in picks:
				var n := Sim.size_of(tool)
				var c := pos(p) + Vector2.ONE * (n - 1) * scale_map / 2
				marker(p, n, Color("c3ff99") if block_reason == "" else Color("ff784a"))
				stamp(tool, c.x, c.y - scale_map * .13, (n + .47) * scale_map, Color("ffffffc9"))
			if tool in ["bell", "lantern"]:
				circle(first, 3 if tool == "bell" else 3.75)
		if tool == "gather" and first >= 0:
			var a := pos(first)
			var b := pos(finish_at) if finish_at >= 0 else a
			draw_rect(Rect2(a.min(b), (a - b).abs()).grow(scale_map * .5), STRAW, false, 3)
			for p in picks:
				marker(p, 1, STRAW)
	for p in s.orders:
		var a := pos(p)
		draw_circle(a, 10, INK)
		draw_line(a - Vector2(4, 4), a + Vector2(4, 4), STRAW, 3)
		draw_line(a - Vector2(4, -4), a + Vector2(4, -4), STRAW, 3)
	if selected in s.buildings:
		var b = s.buildings[selected]
		marker(selected, Sim.size_of(b.k), STRAW)
		if b.k in ["bell", "lantern"]:
			circle(selected, sim.defense_range(selected))
	if selected in s.nodes and selected not in s.buildings:
		marker(selected, 1, STRAW)
	if show and live_path.size() > 0:
		var route := PackedVector2Array()
		for p in live_path:
			route.append(pos(p))
		if not s.raiders.is_empty() and s.raiders[0].returning:
			route.reverse()
		if route.size() > 1:
			draw_polyline(route, Color("592811bf"), 7, true)
			draw_polyline(route, Color("ffcc57"), 3.5, true)
			for i in range(0, route.size() - 1, 2):
				var a := route[i]
				var b := route[i + 1]
				var dir := (b - a).normalized()
				var pt := a.lerp(b, fposmod(clock * .8, .9) + .05)
				draw_line(pt, pt - 9 * dir + 6 * dir.orthogonal(), MILK, 3)
				draw_line(pt, pt - 9 * dir - 6 * dir.orthogonal(), MILK, 3)
			draw_circle(route[-1], 9, STRAW, false, 3)
	if follow >= 0:
		var v = person(follow)
		if not v.is_empty():
			var c: Vector2 = world.person_center(v)
			draw_circle(c, scale_map * .43, STRAW, false, 3)
			badge(v.name + "   ·   " + v.job, Rect2(c.x - 133, c.y - scale_map * .71 - 39, 266, 35))


func header():
	var s = sim.s
	var width := right - left
	var r := Rect2(left, top, width, 70)
	frame(r, "leaf")
	var x := left + 9
	key("pause", Rect2(x, top + 8, 58, 54), "≡", "oat", 31)
	x += 70
	var hours := fposmod(s.time / Sim.DAY * 24 + 6, 24)
	var time := "%02d:%02d" % [floori(hours), floori(hours * 6) % 6 * 10]
	hit("journal", Rect2(x, top, 211, 70))
	text(
		"%s %d, year %d" % [Sim.SEASONS[sim.season()], (s.day - 1) % 10 + 1, sim.year()],
		x,
		top + 9,
		21,
		MILK,
		Face,
		202
	)
	text(time + "   ·   " + s.weather.capitalize(), x, top + 37, 19, STRAW, Bold, 195)
	x += 210
	var step := (right - x - 260) / 6
	for j in 6:
		var id: String = ["food", "wood", "stone", "tools", "coin", "villager0"][j]
		draw_rect(Rect2(x - 2, top + 12, 1, 46), Color("ae9a63"))
		var amount := str(sim.total(id)) if j < 5 else "%d/%d" % [s.people.size(), sim.beds()]
		var low: bool = (
			(j == 0 and sim.total(id) < sim.daily_food() * 3) or (j == 1 and sim.total(id) < sim.heat_need() * 3)
		)
		stamp(id, x + 24, top + 35, 45 if j < 5 else 55)
		text(amount, x + 48, top + 8, 24, RISK if low else MILK, Bold, step - 51)
		text(id.capitalize() if j < 5 else "People", x + 48, top + 37, 17, STRAW, Bold, step - 50)
		hit("stores" if j < 5 else "people", Rect2(x, top, step, 70))
		x += step
	for i in 4:
		var k := Rect2(right - 253 + i * 61, top + 8, 60, 54)
		var id := "rate/%d" % i
		if speed == i:
			key(id, k, ["Ⅱ", "1×", "3×", "8×"][i], "oat", 21)
		else:
			hit(id, k)
			mid(["Ⅱ", "1×", "3×", "8×"][i], k.position.x, top + 20, 60, 23, MILK)


func tip() -> String:
	var s = sim.s
	if sim.total("food") < sim.daily_food() * 2:
		return "Food is short. Mark berries or build a fishery."
	if not s.warm:
		return "Cold homes! Gather timber before dawn."
	if sim.wells() <= s.people.size() and sim.beds() > s.people.size():
		return "Water is short. Build or upgrade a well."
	if s.day <= 3 and not sim.s.buildings.values().any(func(b): return b.k in ["fishery", "orchard"]):
		return "Build a fishery by water or plant an orchard."
	if sim.level("quarry") == 0:
		return "Build a stone pit for a steady supply of stone."
	if sim.level("mill") == 0:
		return "A windmill grinds your grain into flour."
	if sim.level("bakery") == 0:
		return "Build a bakehouse to turn flour into meals."
	if s.winter > s.seals and s.seals < 5:
		return "A winter passed. Check your lease in Parish."
	if sim.level("market") == 0:
		return "A market opens trade and paid town orders."
	if sim.level("weaver") == 0:
		return "Grow flax and weave cloth for winter coats."
	if s.people.size() >= sim.beds() and s.welcome and s.people.size() < 50:
		return "All beds taken. Add a cottage to grow."
	return (
		"You own the land. Visit the village diary."
		if s.retired
		else "Check the parish book for this year’s lease."
	)


func toolbar():
	var s = sim.s
	var y := bottom - 76
	var length := minf(right - left - 195, 1080)
	var step := length / CONTROLS.size()
	frame(Rect2(left, y, length, 76), "paper")
	for i in CONTROLS.size():
		var entry = CONTROLS[i]
		var x := left + i * step
		var r := Rect2(x + 5, y + 6, step - 9, 64)
		var active: bool = (
			entry[0] == held
			or (drawer == "plans" and i == (2 if category == 3 else 0))
			or (i == 1 and tool == "gather")
		)
		hit(entry[0], r)
		if active:
			paint(r, "leaf")
		if i > 0:
			draw_rect(Rect2(x, y + 12, 1.5, 52), RULE)
		stamp(entry[2], x + 35, y + 37, 57 if i != 1 else 43)
		text(entry[1], x + 65, y + 23, 22, MILK if active else INK, Face, step - 74)
	var zx := left + length + 10
	var zw := (right - zx) / 3
	for i in 3:
		key(["out", "home", "in"][i], Rect2(zx + zw * i, y + 3, zw - 2, 69), ["−", "⌂", "+"][i], "leaf", 30)
	var danger: bool = s.raid.warned
	var warning: String = Sim.PACKS[s.raid.k] + "   ·   " + s.raid.side
	if sim.raid_active():
		warning += "   ·   " + str(s.raiders.size()) + " here"
	else:
		var secs := ceili(s.raid.at - s.elapsed)
		warning += "   ·   %d:%02d" % [secs / 60, secs % 60]
	var bar := Rect2(right - 330, top + 79, 330, 52)
	key("route", bar, warning, "red" if danger else ("oat" if pathing else "leaf"), 20, s.raid.k)
	if sim.raid_active():
		var cargo := {}
		for a in sim.s.raiders:
			if a.qty > 0:
				cargo[a.good] = cargo.get(a.good, 0) + a.qty
		var label := "Carrying  ·  " + inventory_string(cargo) if cargo else "%d driven back" % s.raid.stopped
		badge(label, Rect2(right - 324, top + 131, 324, 36), not cargo.is_empty())
	if pathing and not sim.raid_active():
		var plan := (
			"No target in reach"
			if live_path.is_empty()
			else "Planned route   ·   %d steps" % (live_path.size() - 1)
		)
		badge("Sealed  ·  breach likely" if breach else plan, Rect2(right - 300, top + 131, 300, 34), breach)
	if until > wall_clock:
		var n := Rect2(left, top + 79, minf(690, right - left - 350), 52)
		frame(n, "red" if note_tone == "bad" else "leaf")
		mid(notice, n.position.x + 14, n.position.y + 12, n.size.x - 28, 21, MILK)
		hit("notice", n)
	elif drawer == "" and prefs.hints and not sim.raid_active():
		var n := Rect2(left, top + 79, 493, 51)
		frame(n, "paper")
		mid(tip() + "  ›", left + 11, n.position.y + 12, n.size.x - 22, 20, INK)
		hit("tip", n)
	if speed == 0 and drawer == "":
		key("resume", Rect2((left + right) / 2 - 103, y - 69, 206, 58), "Resume   ›", "oat", 24)


func catalogue():
	var x := left
	var n := right - left
	var y := bottom - 288
	frame(Rect2(x, y, n, 201))
	for i in 4:
		var span := (n - 300) / 4
		key(
			"category/%d" % i,
			Rect2(x + 10 + i * span, y + 10, span - 4, 51),
			SECTIONS[i],
			"leaf" if category == i else "sage",
			21
		)
	key("cancel", Rect2(right - 139, y + 10, 128, 51), "Close", "red", 21)
	var data: Array = CATS[category]
	var width := (n - 26) / data.size()
	for j in data.size():
		var k: String = data[j]
		var xx := x + 13 + j * width
		var id := "plan/" + k
		var r := Rect2(xx, y + 63, width, 129)
		hit(id, r)
		if held == id:
			draw_rect(r, Color("d9b96a66"))
		if j > 0:
			draw_rect(Rect2(xx, y + 75, 1.5, 105), RULE)
		stamp(k, r.get_center().x, y + 96, 73)
		mid(Sim.B[k][0], xx + 6, y + 129, width - 12, 22, INK, Face)
		costs(Sim.B[k][2], xx + 10, y + 157, width - 20)


func planning():
	var y := bottom - 210
	frame(Rect2(left, y, right - left, 122))
	var collecting := tool == "gather"
	var title: String = "Gather" if collecting else Sim.B[tool][0]
	var width := right - left - 595
	text(
		title + ("   × %d" % picks.size() if picks.size() > 1 else ""),
		left + 20,
		y + 10,
		26,
		INK,
		Face,
		width - 35
	)
	if collecting:
		lines(
			"Tap two corners to mark a patch of trees, stone and berries. People will carry the harvest home.",
			left + 20,
			y + 52,
			width - 36,
			20,
			INK,
			2
		)
	else:
		lines(Sim.B[tool][1], left + 20, y + 50, width - 36, 20, INK, 2)
	var x := right - 585
	var hint := "Tap a plot" if not group(tool) else "Tap a start and end"
	if first >= 0:
		hint = (
			"Tap to move"
			if not group(tool)
			else ("Tap to set other end" if finish_at < 0 else "Tap to start again")
		)
	if to_clear > 0:
		hint = "Clear %d plot%s first" % [to_clear, "" if to_clear == 1 else "s"]
	if block_reason != "":
		hint = block_reason
	mid(hint, x, y + 17, 251, 19, TERRA if block_reason != "" else HERB)
	if not collecting:
		costs(planned_cost if first >= 0 else Sim.B[tool][2], x, y + 60, 251)
	else:
		mid("%d marked jobs" % sim.s.orders.size(), x, y + 62, 251, 20)
	var label := "Clear & build" if to_clear > 0 else "Order"
	if collecting:
		label = "Unmark" if picks and picks.all(func(p): return p in sim.s.orders) else "Mark"
	key(
		"commit",
		Rect2(right - 323, y + 12, 170, 96),
		label,
		"oat" if first >= 0 and block_reason == "" else "off",
		26
	)
	key("reset", Rect2(right - 146, y + 11, 134, 48), "Reset", "sage", 20)
	key("cancel", Rect2(right - 146, y + 63, 134, 48), "Done", "leaf", 20)


var checked_site := []
var reachable := false


func accessible() -> bool:
	var id := [sim.s.rev, selected]
	if id != checked_site:
		var a: int = sim._door(sim.s.hall)
		var b: int = sim._door(selected)
		reachable = a == b or not sim.route(a, b).is_empty()
		checked_site = id
	return reachable


func inspector():
	var y := bottom - 221
	frame(Rect2(left, y, right - left, 134))
	var x := left + 125
	var s = sim.s
	key("cancel", Rect2(right - 115, y + 15, 98, 104), "Done", "leaf", 21)
	if selected in s.nodes and selected not in s.buildings:
		var node = s.nodes[selected]
		var item = Sim.GATHERED[node.k]
		stamp(item, left + 64, y + 68, 77)
		text({"tree": "Timber", "berry": "Wild berries", "rock": "Stone"}[node.k], x, y + 19, 28, INK, Face)
		text("%d %s left   ·   Gatherers carry this back to a store." % [node.n, item], x, y + 70, 22, GREY, Body)
		key(
			"mark",
			Rect2(right - 365, y + 24, 233, 84),
			"Cancel job" if selected in s.orders else "Gather",
			"oat",
			25
		)
		return
	if selected not in s.buildings:
		return
	var b = s.buildings[selected]
	var k: String = b.k
	stamp(k, left + 62, y + 64, 105)
	var span := right - x - 665
	text(Sim.B[k][0], x, y + 10, 27, INK, Face, span * .58)
	var desc: String = Sim.B[k][1]
	var status: String = "Tier " + ["I", "II", "III"][b.lv - 1]
	if b.done:
		if k in Sim.DEFENSE:
			desc = sim.defense_text(selected)
			if k in ["bell", "lantern"] and b.get("staff", false):
				desc += ". " + ("On watch" if b.get("manned", false) else "Craft shift at raid warning")
				for worker in s.people:
					if worker.act == "watch" and worker.target == selected:
						status = worker.name
						break
		elif k in ["hall", "barn"]:
			desc = inventory_string(b.store)
		elif k in ["field", "orchard"]:
			desc = (
				(
					"%s   ·   %d%% grown   ·   "
					% [b.crop.capitalize() if k == "field" else "Fruit", roundi(100 * b.growth)]
				)
				+ ("Dormant" if sim.season() == 3 else "Farm")
			)
			if b.has("after_harvest"):
				desc += ". Next crop is " + b.after_harvest + "."
		elif k == "house":
			desc = (
				"%d beds   ·   " % sim._capacity(selected)
				+ ", ".join(s.people.filter(func(v): return v.home == selected).map(func(v): return v.name))
			)
		elif k == "well":
			desc = "Water for %d people   ·   %d covered in town" % [6 + 6 * b.lv, sim.wells()]
		elif k == "market":
			desc = "%d more lots today. Paid orders change every five days." % s.trade_left
		for v in s.people:
			if v.target == selected and v.act in Sim.TRADE_ACTS:
				status = v.name + "  ·  %d%%" % roundi(v.rate * 100)
		if not b.on:
			status = "Stopped"
		elif k in Sim.RECIPES and k != "hall" and not b.get("busy", false):
			var recipe = Sim.RECIPES[k]
			var product: String = recipe[4]
			if sim.total(product) >= s.limits[product]:
				status = "Target reached"
			elif not sim.can_pay(recipe[3]):
				status = "Waiting for supplies"
			elif not s.people.any(func(v): return v.priority[recipe[0]] > 0):
				status = "Enable " + Sim.JOBS[recipe[0]]
	else:
		status = "%d%% built" % floori(100 * b.work / Sim.B[k][3])
		if b.has("clearing"):
			status = "Clearing site"
			desc = (
				"Waiting for gatherers to clear %d plot%s before building."
				% [b.clearing.size(), "" if b.clearing.size() == 1 else "s"]
			)
			if not s.people.any(func(v): return v.priority[1] > 0):
				desc = "No gatherers. Open People and turn on Gather for a resident."
		elif not s.people.any(func(v): return v.priority[0] > 0):
			desc = "No builders. Open People and turn on Build for a resident."
		elif not b.get("busy", false) and not accessible():
			desc = "No route from the hall. Open a gap or build a wicket for your workers."
		meter(x, y + 110, span, b.work / Sim.B[k][3])
	text(status, x + span * .59, y + 15, 20, HERB, Bold, span * .41, 1.0)
	lines(desc, x, y + 52, span, 20, GREY, 3)
	var a := right - 647
	var items := []
	if not b.done:
		items = [["rush", "Priority" if b.get("rush", false) == false else "Urgent"]]
		if k == "field":
			items.append(
				[
					"crop",
					(
						"Keep " + b.crop
						if b.has("after_harvest")
						else ("Sow flax" if b.crop == "grain" else "Sow grain")
					)
				]
			)
	else:
		if k in ["hall", "barn"]:
			items.append(["transfer", "Move goods"])
		if k == "market":
			items.append(["market", "Trade"])
		if k == "house":
			items.append(["people", "People"])
		if k == "field":
			items.append(
				[
					"crop",
					(
						"Keep " + b.crop
						if b.has("after_harvest")
						else ("Sow flax" if b.crop == "grain" else "Sow grain")
					)
				]
			)
		if k in Sim.DEFENSE:
			items.append(["route", "Hide route" if pathing else "Route"])
		if k in ["bell", "lantern"]:
			items.append(["staff", "Call off shift" if b.get("staff", false) else "Add watch"])
		if k == "barn":
			items.append(["toggle", "Refuse loads" if b.on else "Accept loads"])
		elif sim.labor(k) >= 0 or k == "clinic":
			items.append(["toggle", "Stop work" if b.on else "Restart"])
		if k in ["gate", "wall"] and b.hp < 100:
			items.append(["repair", "Repair"])
	for j in items.size():
		key(items[j][0], Rect2(a, y + 12 + j * 55, 166, 54 if items.size() > 1 else 109), items[j][1], "sage", 21)
	if b.done and b.lv < 3 and k not in ["barn", "road", "clinic"]:
		key("upgrade", Rect2(a + 174, y + 12, 217, 61), "Upgrade to " + ("II" if b.lv == 1 else "III"), "oat", 22)
		costs(sim.upgrade_cost(selected), a + 174, y + 80, 217)
	elif b.lv == 3:
		mid("Fully improved", a + 170, y + 50, 222, 22, HERB)
	if k != "hall":
		key("scrap", Rect2(right - 248, y + 12, 121, 109), "Remove" if b.done else "Cancel job", "red", 20)


func field():
	overlays()
	header()
	toolbar()
	match drawer:
		"plans":
			catalogue()
		"site":
			inspector()
		"order":
			planning()
