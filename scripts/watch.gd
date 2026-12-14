extends "res://scripts/world.gd"


func header():
	var s = sim.s
	var inc = sim.forecast()
	var r := Rect2(left, roof, right - left, 68)
	plate(r, DARK, FRAME, 13, 4)
	button("pause", Rect2(left + 7, roof + 6, 57, 56), "", "plain", 20, "gear")
	txt(sim.isle[0], left + 78, roof + 4, 25, GOLD, FACE, 214)
	var label := "Night %d / %d" % [s.night, sim.goal] if not s.endless else "Endless • %d" % s.night
	txt(label, left + 79, roof + 37, 20, MUTED, BOLD, 205)
	var start := left + 299
	var space := (right - start - 72) / 6
	for j in 6:
		var x := start + space * j
		var key = ["wood", "stone", "food", "ink", "people", "light"][j]
		draw_line(Vector2(x, roof + 14), Vector2(x, roof + 54), FRAME, 1)
		icon(key, x + 27, roof + 34, 37)
		var title = ["Timber", "Stone", "Food", "Ink", "Keepers", "Light"][j]
		txt(title, x + 51, roof + 6, 18, MUTED, BOLD, space - 55)
		if j < 4:
			var gain = inc[j]
			var w := minf(52, space - 90)
			txt(s.stock[j], x + 51, roof + 29, 25, WHITE, BOLD, w)
			txt("%+d" % gain, x + 53 + w, roof + 33, 20, CYAN if gain >= 0 else RED, BOLD, space - w - 58)
		else:
			var value := "%d / %d" % [s.pop, sim.beds()] if j == 4 else "%d / %d" % [maxi(0, s.hp), sim.max_hp()]
			txt(value, x + 51, roof + 30, 24, RED if j == 5 and s.hp <= 8 else WHITE, BOLD, space - 58)
		hit(Rect2(x, roof, space, 68), "ledger")
	button("guide", Rect2(right - 64, roof + 6, 57, 56), "", "plain", 20, "book")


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
	if s.id == 0 and data.tips:
		var counts := {}
		for b in s.town.values():
			counts[b.k] = counts.get(b.k, 0) + 1
		if counts.get("bow", 0) < 2:
			return "Place two Lookouts near bends in the sandy trail, then start the night."
		if s.night == 1:
			return "Ready for dusk. You can add a Cottage and Quarry before nightfall."
		if not counts.has("house"):
			return "Build a Cottage under Colony. New keepers arrive each dawn."
		if not counts.has("stone"):
			return "Build a Quarry beside rocks to bring in extra stone."
		if not counts.has("school"):
			return "Build a Star loft to make ink for research, Arcs and Mirrors."
	if sim.forecast()[2] + s.stock[2] < 0:
		return "Food shortage! Staff a garden or fishery before nightfall."
	if selected >= 0:
		return "Tap another building to inspect it, or tap open grass to return."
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
	var r := Rect2(rail, roof + 78, right - rail, base - roof - 78)
	plate(r, DARK, FRAME, 15, 5)
	var x := rail + 11
	var y := roof + 89
	var w := r.size.x - 22
	var h := r.size.y - 22
	plate(Rect2(left, base - 50, rail - left - 12, 50), DARK, FRAME, 12)
	mid(note(), left + 9, base - 38, rail - left - 30, 21, WHITE)
	hit(Rect2(left, base - 50, rail - left - 12, 50), "ledger")
	if sim.s.phase == "night" or sim.s.phase == "lost":
		combat(x, y, w, h)
		return
	var l := (w - 12) / 3
	for i in 3:
		button(
			"tab/%d" % i,
			Rect2(x + i * (l + 6), y, l, 56),
			["Towers", "Colony", "Study"][i],
			"teal" if i == tab else "plain",
			21
		)
	y += 67
	h -= 67
	if selected >= 0:
		inspect(x, y, w, h)
	elif item != "":
		placing(x, y, w, h)
	else:
		catalog(x, y, w, h - 78)
		button("begin", Rect2(x, y + h - 66, w, 66), "Start night %d" % sim.s.night, "gold", 25, "moon")


func catalog(x: float, y: float, w: float, h: float):
	var step := floorf((h - 20) / 4) + 4
	var half := (w - 7) / 2
	if tab == 2:
		for i in 8:
			var r := Rect2(x + (i % 2) * (half + 7), y + int(i / 2) * step, half, step - 7)
			var have: bool = i in sim.s.learn
			plate(r, TEAL if have else BUTTON, FRAME)
			hit(r, "tech/%d" % i)
			mid(A.TECH[i][0], r.position.x + 5, r.get_center().y - 30, half - 10, 19, WHITE)
			if have:
				mid("Learned", r.position.x, r.get_center().y + 3, half, 19, CYAN)
			else:
				icon("ink", r.get_center().x - 15, r.get_center().y + 15, 26)
				txt(A.TECH[i][1], r.get_center().x + 3, r.get_center().y + 3, 21, GOLD)
		return
	var keys = A.TOWERS if tab == 0 else A.TOWN
	for i in keys.size():
		var k = keys[i]
		var r := Rect2(x + (i % 2) * (half + 7), y + int(i / 2) * step, half, step - 7)
		var ok: bool = sim.can_pay(A.BUILD[k][1])
		var c := r.get_center()
		var edge := GOLD if pressed == "buy/" + k else FRAME
		plate(r, BUTTON if ok else DEEP, edge)
		hit(r, "buy/" + k)
		badge(k, 1, c.x, c.y - 21, minf(51, step * 0.48))
		mid(A.BUILD[k][0], r.position.x + 4, c.y + 2, half - 8, 20, WHITE if ok else MUTED)
		cost(A.BUILD[k][1], r.position.x + 4, c.y + 24, half - 8)
	if tab == 0:
		var r := Rect2(x + half + 7, y + 2 * step, half, step - 7)
		button(
			"harbour",
			r,
			"Harbour" if sim.s.boat < 0 else "At sea • %d" % sim.s.eta,
			"plain" if sim.s.boat < 0 else "teal",
			21,
			"anchor"
		)
		var area := Rect2(x, y + 3 * step, w, step - 7)
		plate(area, PANEL, FRAME)
		hit(area, "forecast")
		txt("Next tide", x + 13, area.position.y + 8, 21, CYAN)
		txt(sim.weather() + "   ›", x + w * 0.45, area.position.y + 8, 20, GOLD, BOLD, w * 0.55 - 12, 2)
		var counts := forecast_counts()
		var j := 0
		for k in counts:
			if j < 5:
				sprite(k, Vector2(x + 30 + j * 51, area.end.y - 20), 0.76, false, j, Color.WHITE)
				mid("×" + str(counts[k]), x + 6 + j * 51, area.end.y - 22, 48, 16, MUTED)
			j += 1
		if j > 5:
			txt("+%d" % (j - 5), area.end.x - 44, area.end.y - 46, 20, GOLD)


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
	mid("NEW BUILDING", x, y + 5, w, 18, CYAN)
	badge(item, 1, x + w / 2, y + 105, 100)
	mid(def[0], x, y + 148, w, 27, WHITE, FACE)
	cost(def[1], x, y + 193, w, true)
	prose(def[2], x + 7, y + 234, w - 14, 21, MUTED, true, 3)
	var message := "Choose a marked plot"
	if plot != -1:
		var b: Dictionary = sim.preview(item)
		message = "Plot selected"
		if item in A.TOWERS:
			message = "%d hit   •   %.2fs   •   %.1f range" % [sim.damage(plot, b), sim.reload(b), sim.radius(b)]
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
	if sim.idle() == 0 and item in A.JOBS:
		message = "Needs a free keeper"
	if not sim.can_pay(def[1]):
		message = resource_notice(def[1])
	mid(message, x, y + h - 203, w, 20, GOLD)
	button(
		"place",
		Rect2(x, y + h - 155, w, 72),
		"Build " + def[0],
		"gold" if plot != -1 and sim.can_pay(def[1]) else "off",
		24
	)
	button("clear", Rect2(x, y + h - 70, w, 65), "Cancel")


func inspect(x: float, y: float, w: float, h: float):
	var b = sim.s.town[selected]
	var k = b.k
	var tower: bool = k in A.TOWERS
	var job: bool = k in A.JOBS
	badge(k, b.lv, x + 39, y + 49, 69)
	txt(A.BUILD[k][0], x + 83, y + 7, 26, GOLD, FACE, w - 86)
	txt("Tier " + ["I", "II", "III"][b.lv - 1], x + 83, y + 45, 21, CYAN)
	prose(A.BUILD[k][2], x + 2, y + 91, w - 4, 20, MUTED, false, 3)
	var line1 := ""
	if tower:
		line1 = "%d hit   •   %.2fs   •   %.1f range" % [sim.damage(selected), sim.reload(b), sim.radius(b)]
	elif k == "inn":
		line1 = "+%d%% within 2 plots" % [roundi(100 * sim.support(selected))]
	elif job:
		line1 = "+%d per dawn%s" % [sim.output(selected), "   •   +3 site" if sim.bonus_plot(selected, k) else ""]
	elif k == "house":
		line1 = "%d beds   •   %d open across town" % [3 * b.lv, sim.beds() - sim.s.pop]
	elif k == "lamp":
		line1 = "Light %d / %d" % [sim.s.hp, sim.max_hp()]
	elif k == "market":
		line1 = "Trades left today   •   %d" % maxi(0, b.lv + 1 - sim.s.today)
	mid(line1, x, y + 170, w, 21, CYAN)
	if tower or job:
		button(
			"crew",
			Rect2(x, y + 206, w - 100, 60),
			"Release " + sim.nick(b.who) if b.crew else "Assign (%d free)" % sim.idle(),
			"teal" if b.crew else "plain",
			21,
			"people"
		)
		button("roster", Rect2(x + w - 92, y + 206, 92, 60), "Crew", "plain", 21)
		if tower:
			button("target", Rect2(x, y + 275, w, 52), "Target • " + ["First", "Strongest", "Fastest"][b.target])
		else:
			mid("Practice  %d/6   •   %d free" % [b.xp, sim.idle()], x, y + 283, w, 20, MUTED)
	if k == "lamp":
		button(
			"repair",
			Rect2(x, y + 222, w, 63),
			"Repair 5   •   5 wood, 5 stone",
			"teal" if sim.s.hp < sim.max_hp() else "off",
			21
		)
	if k == "market":
		button("trade", Rect2(x, y + 222, w, 63), "Open market", "teal", 23)
	if k == "house":
		button("ledger", Rect2(x, y + 222, w, 63), "View keepers", "teal", 23)
	if b.lv < 3:
		var r = Rect2(x, y + h - 149, w, 73)
		plate(r, BUTTON, FRAME)
		hit(r, "upgrade")
		mid("Upgrade to tier " + ("II" if b.lv == 1 else "III"), x, r.position.y + 6, w, 22, GOLD)
		cost(sim.price(b), x, r.position.y + 36, w, true)
	else:
		mid(
			("Long reach" if b.focus else "Heavy hits") if tower else "Fully upgraded", x, y + h - 120, w, 22, GOLD
		)
	if k != "lamp":
		button("sell", Rect2(x, y + h - 65, w * 0.37, 63), "Sell", "danger")
		button("clear", Rect2(x + w * 0.37 + 9, y + h - 65, w * 0.63 - 9, 63), "Done", "teal")
	else:
		button("clear", Rect2(x, y + h - 65, w, 63), "Done", "teal")


func combat(x: float, y: float, w: float, h: float):
	mid("Night watch", x, y + 3, w, 28, GOLD, FACE)
	var progress: float = 1.0 - float(sim.wave.size() - sim.at + sim.foes.size()) / sim.wave.size()
	draw_rect(Rect2(x + 10, y + 56, w - 20, 8), FRAME)
	draw_rect(Rect2(x + 10, y + 56, (w - 20) * maxf(0, progress), 8), CYAN)
	mid("%d repelled  •  %d incoming" % [sim.defeated, sim.wave.size() - sim.at], x, y + 77, w, 20, MUTED)
	if selected >= 0 and sim.s.town[selected].k in A.TOWERS:
		var b = sim.s.town[selected]
		button(
			"target",
			Rect2(x, y + 114, w, 61),
			A.BUILD[b.k][0] + "   •   " + ["First", "Strongest", "Fastest"][b.target],
			"teal"
		)
	else:
		button("forecast", Rect2(x, y + 114, w, 61), sim.weather() + "   •   Tide log", "plain", 21, "book")
	var dy := (h - 267) / 3
	for j in 3:
		var rect = Rect2(x, y + 192 + j * dy, w, dy - 10)
		var cd: float = sim.timers[j]
		plate(
			rect, TEAL if aimed and j == 2 else (BUTTON if cd <= 0 else DEEP), GOLD if aimed and j == 2 else FRAME
		)
		icon(["snow", "haste", "flare"][j], x + 37, rect.get_center().y, 48)
		txt(["Still tide", "Quickfire", "Flare"][j], x + 73, rect.get_center().y - 30, 24, WHITE)
		var hint = ["Freeze all  •  3.5s", "Fire faster  •  6s", "Tap a target area"][j]
		if cd > 0:
			hint = "Ready in %ds" % ceili(cd)
		if sim.frost > 0 and j == 0:
			hint = "Frozen   %.1fs" % sim.frost
		if sim.haste > 0 and j == 1:
			hint = "Faster   %.1fs" % sim.haste
		txt(hint, x + 73, rect.get_center().y + 2, 20, CYAN if cd <= 0 else MUTED)
		if cd > 0:
			draw_rect(Rect2(x + 8, rect.end.y - 6, (w - 16) * (1.0 - cd / sim.cooldown(j)), 3), CYAN)
		hit(rect, "skill/%d" % j)
	button(
		"hold",
		Rect2(x, y + h - 65, w * 0.58, 65),
		"Resume" if stalled else "Pause",
		"gold" if stalled else "plain",
		23
	)
	button("speed", Rect2(x + w * 0.58 + 8, y + h - 65, w * 0.42 - 8, 65), "%d×" % speed, "teal", 26)
