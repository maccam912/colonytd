extends "res://scripts/world.gd"


func header():
	var s = sim.s
	var inc = sim.forecast()
	var shelf := Rect2(left, roof, rail - left - 9, 72)
	skin("header", shelf, 14)
	round_key("pause", Rect2(left + 7, roof + 5, 62, 62), "gear")
	round_key("guide", Rect2(shelf.end.x - 69, roof + 5, 62, 62), "book")
	var step := (shelf.size.x - 142) / 6
	for j in 6:
		var x := left + 71 + step * j
		if j > 0:
			draw_rect(Rect2(x, roof + 12, 2, 47), Color("3d2235b0"))
			draw_rect(Rect2(x + 2, roof + 12, 1, 47), Color("ffcd966b"))
		var kind = ["wood", "stone", "food", "ink", "people", "light"][j]
		icon(kind, x + 24, roof + 35, 38)
		var value := (
			str(s.stock[j])
			if j < 4
			else ("%d/%d" % [s.pop, sim.beds()] if j == 4 else "%d/%d" % [maxi(0, s.hp), sim.max_hp()])
		)
		var col := RED if j == 5 and s.hp <= 8 else IVORY
		var avail := step - 50
		if j < 4:
			var gain = "%+d" % inc[j]
			var wide := minf(0.55 * avail, PIX.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x)
			txt(value, x + 46, roof + 15, 24, col, PIX, wide)
			txt(gain, x + 51 + wide, roof + 16, 19, CYAN if inc[j] >= 0 else RED, BOLD, avail - wide - 5)
		else:
			txt(value, x + 46, roof + 15, 24, col, PIX, avail)
		txt(
			["Timber", "Stone", "Food", "Ink", "Keepers", "Light"][j],
			x + 46,
			roof + 36,
			18,
			Color("ffd792"),
			BOLD,
			avail
		)
	hit(Rect2(left + 71, roof, step * 6, 70), "ledger")


func note() -> String:
	var s = sim.s
	if s.phase == "night":
		if aimed:
			return "Tap a cluster to send the flare. Tap Flare again to cancel."
		if not sim.marked.is_empty():
			return "Focused on %s   •   Tap empty ground to clear." % A.FOES[sim.marked.k][3]
		if s.night == 1:
			return "Tap a spirit to focus fire. Your three abilities recharge during battle."
		return "Tap a spirit to focus fire   •   Tap a tower to change priority."
	if item != "":
		if plot >= 0:
			return "Tap a different plot to move the preview, or confirm on the right."
		if item == "fish":
			return "Fishery   •   Pick a marked plot on the shore."
		if item in ["wood", "stone", "garden"]:
			return "Tap a marked plot. A gold + means extra production here."
		return "Tap a marked plot to preview your %s." % A.BUILD[item][0].to_lower()
	if selected >= 0:
		var building = sim.s.town[selected]
		if building.k in A.JOBS and not building.crew:
			return "This post is empty. Use Crew to move someone here."
		if building.k in A.TOWERS:
			if not building.crew:
				return "This tower fires on its own. A keeper makes it 40% faster."
			return (
				"%s is on watch   •   Training %d/6   •   %d free"
				% [sim.nick(building.who), building.xp, sim.idle()]
			)
		if building.k in A.JOBS:
			return "Tap Crew to swap keepers. Each night here trains %s." % sim.nick(building.who)
		return "Tap another building to inspect it, or tap open grass to return."
	if sim.forecast()[2] + s.stock[2] < 0:
		return "Food shortage! Staff a garden or fishery before nightfall."
	if tab == 2:
		return "Build a Star loft for ink. Discoveries last as long as this settlement."
	if s.id == 0 and data.tips:
		var counts := {}
		for b in s.town.values():
			counts[b.k] = counts.get(b.k, 0) + 1
		if counts.get("bow", 0) == 1 and s.night == 1:
			return "One Lookout in place. Find another bend to cover the trail."
		if counts.get("bow", 0) < 2 and s.night == 1:
			return "Build two Lookouts where the trail bends. Then start the night."
		if s.night == 1:
			return "Ready for dusk. You can add a Cottage and Quarry before nightfall."
		if not counts.has("house"):
			return "Build a Cottage under Colony. New keepers arrive each dawn."
		if not counts.has("stone"):
			return "Build a Quarry beside rocks to bring in extra stone."
		if not counts.has("school"):
			return "Build a Star loft to make ink for research, Arcs and Mirrors."
	var info := str(s.harvest) + "   •   " if s.harvest != "" else ""
	return (
		info
		+ (
			"%d free   •   %s %d/%d   •   %s"
			% [sim.idle(), A.GOALS[sim.isle[3]], sim.progress(), sim.isle[4], sim.weather()]
		)
	)


func watch():
	header()
	var battle: bool = sim.s.phase in ["night", "lost"]
	var r := Rect2(rail, roof, right - rail, base - roof)
	skin("nightcase" if battle else "case", r, 14)
	var x := rail + 16
	var y := roof + 16
	var w := r.size.x - 32
	var h := r.size.y - 32
	var foot := Rect2(left + 30, base - 60, rail - left - 40, 60)
	skin("paper", foot)
	var shortage: bool = sim.forecast()[2] + sim.s.stock[2] < 0
	portrait(
		"worried" if shortage or sim.s.hp <= 8 else ("happy" if sim.s.harvest != "" and not battle else "captain"),
		left - 4,
		base,
		90
	)
	var alert := msg_time > 0 and modal == ""
	mid(last_msg if alert else note(), left + 90, base - 44, rail - left - 151, 22, RUST if alert else INK)
	mid("›", rail - 52, base - 51, 35, 32, RUST, FACE)
	hit(foot, "ledger")
	art("interface/dusk" if battle else "interface/morning", x, y, w, 82)
	illuminate(Vector2(x + w * 0.89, y + 20), 18 + sin(clock * 2) * 6, Color(1, 0.77, 0.29, 0.42))
	var label := (
		("Night" if battle else "Day") + " %d / %d" % [sim.s.night, sim.goal]
		if not sim.s.endless
		else "Endless • %d" % sim.s.night
	)
	txt(sim.isle[0], x + 13, y + 7, 27, DARK, FACE, w * 0.71)
	txt(sim.isle[0], x + 13, y + 5, 27, IVORY, FACE, w * 0.71)
	txt(label, x + 14, y + 46, 24, DARK, PIX, w * 0.68)
	txt(label, x + 14, y + 44, 24, GOLD, PIX, w * 0.68)
	y += 89
	h -= 89
	if battle:
		combat(x, y, w, h)
		return
	var l := (w - 6) / 3
	for i in 3:
		var key := "tab/%d" % i
		var slot := Rect2(x + i * (l + 3), y, l, 56)
		if i == tab or key == pressed:
			button(key, slot, ["Towers", "Colony", "Study"][i], "spruce")
		else:
			hit(slot, key)
			mid(["Towers", "Colony", "Study"][i], slot.position.x + 3, y + 15, l - 6, 24, UMBER, PIX)
			if i != 0 and i - 1 != tab:
				draw_rect(Rect2(slot.position.x - 2, y + 11, 2, 32), RULE)
	y += 60
	h -= 60
	if selected >= 0:
		inspect(x, y, w, h)
	elif item != "":
		placing(x, y, w, h)
	else:
		catalog(x, y, w, h - 74)
		button("begin", Rect2(x, y + h - 67, w, 67), "Start night %d" % sim.s.night, "gold", 26, "moon")


func catalog(x: float, y: float, w: float, h: float):
	if tab == 0:
		var stride := (h - 92) / 5
		for i in 5:
			var k: String = A.TOWERS[i]
			var r := Rect2(x, y + stride * i, w, stride)
			var cy := r.get_center().y
			var key := "buy/" + k
			var materials: Array = A.BUILD[k][1]
			entry(r, pressed == key)
			hit(r, key)
			badge(k, 1, x + 34, cy + 5, minf(60, stride * 0.79))
			txt(A.BUILD[k][0], x + 73, cy - 29, 23, INK, FACE, w - 222)
			txt(["Fast shots", "Chill", "Blast", "Chain", "Pierce"][i], x + 74, cy + 3, 18, UMBER)
			var span := minf(w - 166, 150 if materials[3] else 104)
			cost(materials, x + w - span - 2, cy - 12, span)
		var row := y + 5 * stride + 5
		var harbour_w := w * 0.37
		var tw := w - harbour_w - 6
		var log_rect := Rect2(x, row, tw, 84)
		hit(log_rect, "forecast")
		skin("cream" if pressed != "forecast" else "pine", log_rect)
		mid("Next tide  •  " + sim.weather(), x + 13, row + 9, tw - 26, 19, JADE)
		var counts := forecast_counts()
		var n := mini(4, counts.size())
		var step := (tw - 22) / n
		for j in n:
			var cx := x + 11 + (j + 0.5) * step
			var k: String = counts.keys()[j]
			if j == 3 and counts.size() > n:
				mid("+%d" % (counts.size() - 3), cx - step / 2, row + 39, step, 20, RUST)
			else:
				sprite(k, Vector2(cx, row + 58), 43 / tile, false, j, Color.WHITE)
				mid("×%d" % counts[k], cx - step / 2, row + 56, step, 16)
		var harbour := Rect2(x + w - harbour_w, row, harbour_w, 84)
		hit(harbour, "harbour")
		skin("spruce", harbour, 8, Color("ffdeb7") if pressed == "harbour" else Color.WHITE)
		icon("anchor", harbour.get_center().x, row + 28, 38)
		mid(
			"Harbour" if sim.s.boat < 0 else "At sea • %d" % sim.s.eta,
			harbour.position.x + 10,
			row + 48,
			harbour_w - 20,
			24,
			IVORY,
			PIX
		)
		return
	var half := w / 2
	var step := h / 4
	draw_rect(Rect2(x + half - 1, y + 6, 2, h - 13), RULE)
	for i in 8:
		var r := Rect2(x + (i % 2) * half, y + int(i / 2) * step, half, step)
		var c := r.get_center()
		if tab == 1:
			var k: String = A.TOWN[i]
			entry(r, pressed == "buy/" + k)
			hit(r, "buy/" + k)
			badge(k, 1, c.x, c.y - 21, minf(58, step * 0.49))
			mid(A.BUILD[k][0], r.position.x + 4, c.y + 1, half - 8, 21)
			cost(A.BUILD[k][1], r.position.x + 6, c.y + 26, half - 12)
		else:
			var have: bool = i in sim.s.learn
			var key := "tech/%d" % i
			entry(r, pressed == key)
			hit(r, key)
			icon(["light", "compass", "food", "wood", "haste", "flare", "sun", "light"][i], c.x, c.y - 31, 37)
			mid(A.TECH[i][0], r.position.x + 6, c.y - 9, half - 12, 21)
			if have:
				mid("Learned", r.position.x, c.y + 21, half, 24, JADE, PIX)
			else:
				icon("ink", c.x - 16, c.y + 33, 28)
				txt(A.TECH[i][1], c.x + 2, c.y + 20, 21, RUST)


var forecasts := {}


func forecast_counts() -> Dictionary:
	var key = Vector2i(sim.s.id, sim.s.night)
	if not forecasts.has(key):
		var d := {}
		for e in sim.plan():
			d[e[1]] = d.get(e[1], 0) + 1
		forecasts[key] = d
	return forecasts[key]


func placing(x: float, y: float, w: float, h: float):
	var def = A.BUILD[item]
	var room := maxf(0, h - 517)
	var plan: Dictionary = sim.preview(item)
	var staff := "No keeper needed"
	var needs_staff: bool = item in A.TOWERS or item in A.JOBS
	if needs_staff:
		if plan.crew:
			staff = sim.nick(plan.who) + " will work here"
		else:
			staff = "Unstaffed   •   Slower fire" if item in A.TOWERS else "Vacant   •   No production"
	var scale_by := minf(0.32 * room, 64)
	badge(item, 1, x + w / 2, y + 64 + 0.42 * room, 96 + scale_by)
	var top := y + 114 + 0.56 * room
	mid(def[0], x, top, w, 27, INK, FACE)
	cost(def[1], x, top + 39, w, true)
	rule(x + 12, top + 75, w - 24)
	prose(def[2], x + 7, top + 87, w - 14, 21, UMBER, true, 3)
	mid(staff, x + 3, y + h - 237, w - 6, 20, JADE if plan.crew or not needs_staff else RUST)
	var message := "Choose a marked plot"
	if plot != -1:
		var b := plan
		message = "Plot selected"
		if item in A.TOWERS:
			message = "%.1f hit   •   %.2fs   •   %.2f range" % [sim.damage(plot, b), sim.reload(b), sim.radius(b)]
		elif item in A.JOBS and item != "inn":
			var resource = {"wood": "timber", "stone": "stone", "fish": "food", "garden": "food", "school": "ink"}[item]
			message = "+%d %s at dawn" % [sim.output(plot, b), resource]
			if sim.bonus_plot(plot, item):
				message += "   •   Good site"
		elif item == "house":
			message = "Capacity   %d → %d" % [sim.beds(), mini(36, sim.beds() + 3)]
		elif item == "inn":
			var sites := 0
			for p in sim.s.town:
				if (
					sim.s.town[p].k in A.TOWERS + A.JOBS
					and sim.s.town[p].k != "inn"
					and Sim.xy(p).distance_squared_to(Sim.xy(plot)) <= 4.01
				):
					sites += 1
			message = "Sites in reach   •   %d" % sites
	if not plan.crew and item in A.JOBS and plot >= 0:
		message = "Staff later with Crew"
	if not sim.can_pay(def[1]):
		message = resource_notice(def[1])
	mid(message, x, y + h - 203, w, 20, RUST)
	button(
		"place",
		Rect2(x, y + h - 155, w, 72),
		"Build " + def[0],
		"gold" if plot != -1 and sim.can_pay(def[1]) else "off",
		24
	)
	button("clear", Rect2(x, y + h - 70, w, 65), "Cancel")


# A preview shares the colony calculations, including training and local bonuses.
func next_tier(b: Dictionary) -> String:
	var next := b.duplicate()
	next.lv += 1
	match b.k:
		"lamp":
			return "+6 light   •   +%d beds" % mini(2, 36 - sim.beds())
		"house":
			return "%d → %d beds in town" % [sim.beds(), mini(36, sim.beds() + 3)]
		"market":
			return "%d trades per day, better rates" % (next.lv + 1)
		"inn":
			if not b.crew:
				return "Staff this tavern to boost neighbours"
			return (
				"%d%% → %d%% support" % [roundi(100 * sim.tavern_bonus(b)), roundi(100 * sim.tavern_bonus(next))]
			)
	if b.k in A.TOWERS:
		if next.lv == 3:
			return "Choose power or extra reach"
		return "%.1f hit   •   %.2f range" % [sim.damage(selected, next), sim.radius(next)]
	if not b.crew:
		return "Assign a keeper to see output"
	return "+%d → +%d per dawn" % [sim.output(selected), sim.output(selected, next)]


func inspect(x: float, y: float, w: float, h: float):
	var b = sim.s.town[selected]
	var k = b.k
	var tower: bool = k in A.TOWERS
	var job: bool = k in A.JOBS
	var room := maxf(h - 518, 0)
	var step := minf(0.22 * room, 45)
	badge(k, b.lv, x + 39 + step / 2, y + 46 + step, 64 + step)
	txt(A.BUILD[k][0], x + 83 + step, y + 7 + step, 26, RUST, FACE, w - 86 - step)
	txt("Tier " + ["I", "II", "III"][b.lv - 1], x + 83 + step, y + 45 + step, 21, JADE)
	var content := y + room * 0.49
	prose(A.BUILD[k][2], x + 5, content + 85, w - 10, 20, UMBER, false, 3)
	var line1 := ""
	if tower:
		line1 = "%.1f hit   •   %.2fs   •   %.2f range" % [sim.damage(selected), sim.reload(b), sim.radius(b)]
	elif k == "inn":
		line1 = "+%d%% within 2 plots" % [roundi(100 * sim.tavern_bonus(b))]
	elif job:
		line1 = "+%d per dawn%s" % [sim.output(selected), "   •   +3 site" if sim.bonus_plot(selected, k) else ""]
	elif k == "house":
		line1 = "%d beds   •   %d open across town" % [3 * b.lv, sim.beds() - sim.s.pop]
	elif k == "lamp":
		line1 = "Light %d / %d" % [sim.s.hp, sim.max_hp()]
	elif k == "market":
		line1 = "Trades left today   •   %d" % maxi(0, b.lv + 1 - sim.s.today)
	mid(line1, x, content + 158, w, 21, JADE)
	if tower or job:
		button(
			"crew",
			Rect2(x, content + 191, w - 100, 60),
			"Release " + sim.nick(b.who) if b.crew else "Assign (%d free)" % sim.idle(),
			"teal" if b.crew else "plain",
			21,
			"people"
		)
		button("roster", Rect2(x + w - 92, content + 191, 92, 60), "Crew", "plain", 21)
		if tower:
			button(
				"target", Rect2(x, content + 257, w, 52), "Target • " + ["First", "Strongest", "Fastest"][b.target]
			)
		else:
			mid("Practice  %d/6   •   %d free" % [b.xp, sim.idle()], x, content + 272, w, 20, UMBER)
	if k == "lamp":
		button(
			"repair",
			Rect2(x, content + 211, w, 63),
			"Repair 5   •   5 wood, 5 stone",
			"teal" if sim.s.hp < sim.max_hp() else "off",
			21
		)
	if k == "market":
		button("trade", Rect2(x, content + 211, w, 63), "Open market", "teal", 23)
	if k == "house":
		button("ledger", Rect2(x, content + 211, w, 63), "View keepers", "teal", 23)
	if b.lv < 3:
		var r = Rect2(x, y + h - 149, w, 73)
		if room > 98:
			rule(x + 15, r.position.y - 91, w - 30)
			mid("Next tier", x, r.position.y - 79, w, 23, RUST, FACE)
		var result := next_tier(b)
		if room <= 98 and tower and b.lv == 1:
			result = "Next   •   " + result
		mid(result, x + 5, r.position.y - 37, w - 10, 20, UMBER)
		var price: Array = sim.price(b)
		skin(
			"saffron" if sim.can_pay(price) else "cream",
			r,
			8,
			Color("ffdeb7") if pressed == "upgrade" else Color.WHITE
		)
		hit(r, "upgrade")
		mid("Upgrade to tier " + ("II" if b.lv == 1 else "III"), x, r.position.y + 6, w, 22, INK)
		cost(price, x, r.position.y + 36, w, true)
	else:
		mid(
			("Long reach" if b.focus else "Heavy hits") if tower else "Fully upgraded", x, y + h - 120, w, 22, RUST
		)
	if k != "lamp":
		button("sell", Rect2(x, y + h - 65, w * 0.37, 63), "Sell", "danger")
		button("clear", Rect2(x + w * 0.37 + 9, y + h - 65, w * 0.63 - 9, 63), "Done", "teal")
	else:
		button("clear", Rect2(x, y + h - 65, w, 63), "Done", "teal")


func combat(x: float, y: float, w: float, h: float):
	var progress: float = clampf(
		1.0 - float(sim.wave.size() - sim.at + sim.foes.size()) / maxi(1, sim.wave.size()), 0, 1
	)
	var track := w - 68
	var marker := x + 34 + progress * track
	draw_dashed_line(Vector2(x + 34, y + 32), Vector2(x + w - 34, y + 32), Color("ba8864"), 4, 7)
	draw_rect(Rect2(x + 34, y + 30, track * progress, 4), GOLD)
	icon("moon", x + 19, y + 31, 32)
	icon("sun", x + w - 19, y + 31, 36)
	art("cartography/ship", marker - 29, y + 2 + sin(clock * 3) * 2, 58, 45)
	mid("%d repelled  •  %d incoming" % [sim.defeated, sim.wave.size() - sim.at], x, y + 52, w, 21, IVORY)
	if selected >= 0 and sim.s.town[selected].k in A.TOWERS:
		var b = sim.s.town[selected]
		button(
			"target",
			Rect2(x, y + 90, w, 60),
			A.BUILD[b.k][0] + "  •  " + ["First", "Strongest", "Fastest"][b.target],
			"gold"
		)
	else:
		button("forecast", Rect2(x, y + 90, w, 60), sim.weather() + "  •  Tide log", "plain", 21, "book")
	var dy := (h - 229) / 3
	for j in 3:
		var rect := Rect2(x, y + 157 + j * dy, w, dy - 9)
		var cd: float = sim.timers[j]
		var key := "skill/%d" % j
		var firing := aimed and j == 2
		hit(rect, key)
		if pressed == key:
			rect.position.y += 4
			rect.size.y -= 4
		var kind: String = ["blue", "violet", "coral"][j]
		skin("slate" if cd > 0 else ("saffron" if firing else kind), rect)
		var cy := rect.get_center().y - 2
		art("interface/brass", x + 14, cy - 34, 68, 68)
		var charged: bool = cd <= 0 or (j == 0 and sim.frost > 0) or (j == 1 and sim.haste > 0)
		icon(["snow", "haste", "flare"][j], x + 48, cy, 46, Color.WHITE if charged else Color("a699a0"))
		txt(["Still tide", "Quickfire", "Flare"][j], x + 96, cy - 32, 25, INK if firing else IVORY, FACE, w - 107)
		var hint = ["Freeze all  •  3.5s", "Fire faster  •  6s", "Tap to aim"][j]
		if firing:
			hint = "Aiming  •  Cancel"
		if cd > 0:
			hint = "Ready in %ds" % ceili(cd)
		if sim.frost > 0 and j == 0:
			hint = "Frozen   %.1fs" % sim.frost
		if sim.haste > 0 and j == 1:
			hint = "Faster   %.1fs" % sim.haste
		txt(hint, x + 97, cy + 5, 20, UMBER if firing else (IVORY if charged else Color("d4c4b8")), BOLD, w - 112)
		if cd > 0:
			draw_rect(Rect2(x + 14, rect.end.y - 14, w - 28, 5), DARK)
			draw_rect(Rect2(x + 14, rect.end.y - 14, (w - 28) * (1.0 - cd / sim.cooldown(j)), 5), CYAN)
	button(
		"hold",
		Rect2(x, y + h - 65, w * 0.58, 65),
		"Resume" if stalled else "Pause",
		"gold" if stalled else "plain",
		23
	)
	button("speed", Rect2(x + w * 0.58 + 8, y + h - 65, w * 0.42 - 8, 65), "%d×" % speed, "teal", 26)
