extends "res://game/field.gd"


## Cover, village management and the parish book.
func cover():
	var width := maxf(w, h * 1.65)
	var ox := (w - width) * 0.89
	art("cover", Rect2(ox, (h - maxf(h, width / 2)) / 2, width, maxf(h, width / 2)))
	var v := PackedVector2Array([Vector2.ZERO, Vector2(w * .57, 0), Vector2(w * .57, h), Vector2(0, h)])
	var shade := Color(.02, .11, .08, clampf(2.35 - w / h, .3, .95))
	draw_polygon(v, PackedColorArray([shade, Color.TRANSPARENT, Color.TRANSPARENT, shade]))
	for i in 22:
		var t := fposmod(i * .2411 + clock * .013, 1.0)
		var posi := Vector2(fposmod(i * 249.44 + sin(t * 12) * 54, w), h * (1 - t))
		draw_circle(posi, 1.9, Color(1, .77, .31, .43 + cos(clock + i) * .23))
	var x := left + clampf(w * .045, 43, 112)
	var y := (h - 596) / 2
	var width_title := 397.0
	mid("Croft", x + 3, y + 8, width_title, 146, SHADE, Face)
	mid("Croft", x, y, width_title, 146, MILK, Face)
	art("print/barley_l", Rect2(x + 20, y + 166, 159, 46))
	art("print/barley", Rect2(x + 220, y + 166, 159, 46))
	draw_circle(Vector2(x + 199, y + 190), 6, STRAW)
	var run: bool = prefs.last >= 0 and not files.index[prefs.last].is_empty()
	if run:
		var save = files.index[prefs.last]
		mid("%s    ·    Day %d" % [save.name, save.day], x, y + 222, width_title, 22, MILK)
	var ty := y + (268 if run else 249)
	key(
		"continue" if run else "new",
		Rect2(x + 29, ty, 340, 76),
		"Continue" if run else "Start a village",
		"oat",
		32
	)
	key(
		"slots" if run else "guide",
		Rect2(x + 38, ty + 88, 322, 67),
		"My villages" if run else "How to play",
		"leaf",
		25
	)
	for i in 2:
		var id := ["settings", "credits"][i] as String
		var a := x + 40 + i * 165
		hit(id, Rect2(a, ty + 177, 159, 59))
		mid(id.capitalize(), a, ty + 193, 159, 22, SHADE, Face)
		mid(id.capitalize(), a, ty + 190, 159, 22, STRAW if held == id else MILK, Face)
	text("v" + str(ProjectSettings.get_setting("application/config/version")), left + 7, bottom - 25, 16, MILK)


func new_game():
	var p := book("A new village", 898, 632)
	var x := p.x
	var y := p.y
	mid("Choose a piece of land", x, y + 3, 846, 25, INK, Face)
	for i in 3:
		var a := x + i * 284
		key(
			"land/%d" % i,
			Rect2(a, y + 52, 276, 70),
			Sim.REGIONS[i],
			"leaf" if region == i else "sage",
			22,
			["orchard", "fishery", "quarry"][i]
		)
	mid(
		[
			"Meadows, a pond to the west and room to grow.",
			"Water channels create bottlenecks and natural defences.",
			"Rocky pasture with plenty of stone and less timber."
		][region],
		x,
		y + 142,
		846,
		22,
		GREY,
		Body
	)
	rule(x, y + 192, 846)
	mid("Pressure at the boundary", x, y + 208, 846, 25, INK, Face)
	for i in 3:
		key(
			"difficulty/%d" % i,
			Rect2(x + i * 284, y + 255, 276, 62),
			Sim.LEVELS[i],
			"leaf" if difficulty == i else "sage",
			22
		)
	mid(
		[
			"Fewer raiders and longer stretches of peace.",
			"Boars, wolves and small bands of thieves every few days.",
			"Bigger parties and less time between raids."
		][difficulty],
		x,
		y + 331,
		846,
		22,
		GREY,
		Body
	)
	rule(x, y + 383, 846)
	key("reroll", Rect2(x, y + 408, 346, 81), "New layout   ·   %d" % number, "sage", 22)
	key("start", Rect2(x + 370, y + 408, 476, 81), "Settle here", "oat", 29)


func villages():
	var p := book("My villages", 882, 533)
	for j in 3:
		var info = files.index[j]
		var y := p.y + j * 135
		var x := p.x
		stamp(["house", "mill", "field"][j], x + 54, y + 60, 99)
		text(info.get("name", "Fallow ground"), x + 120, y + 19, 28, INK, Face, 295)
		var line := (
			"Start a new settlement"
			if info.is_empty()
			else "Day %d  ·  %d people  ·  %d seals" % [info.day, info.count, info.seals]
		)
		text(line, x + 120, y + 68, 21, GREY, Bold, 338)
		if not info.is_empty():
			key("load/%d" % j, Rect2(x + 462, y + 24, 175, 73), "Return", "oat", 23)
		key(
			"slot/%d" % j,
			Rect2(x + 649, y + 24, 175, 73),
			"New" if info.is_empty() else "Replace",
			"leaf" if info.is_empty() else "red",
			23
		)
		rule(x, y + 124, 830)


func tabs(x: float, y: float, width: float, all: Array):
	for i in all.size():
		var step := width / all.size()
		key("tab/%d" % i, Rect2(x + i * step, y, step - 4, 52), all[i], "leaf" if sub == i else "sage", 21)


func page_nav(p: Vector2, span: float, total: int):
	key("prev", Rect2(p.x, p.y, 176, 55), "‹  Previous", "leaf" if leaf > 0 else "off", 20)
	mid("%d  /  %d" % [leaf + 1, total], p.x + 180, p.y + 13, span - 360, 22, INK)
	key("next", Rect2(p.x + span - 176, p.y, 176, 55), "Next  ›", "leaf" if leaf + 1 < total else "off", 20)


func people():
	var p := book("Village roll", 1124, 684)
	var s = sim.s
	var x := p.x
	var y := p.y
	text(
		(
			"%d / %d beds     ·     Water for %d     ·     Morale %d%%"
			% [s.people.size(), sim.beds(), sim.wells(), sim.morale()]
		),
		x,
		y + 8,
		22,
		INK,
		Bold,
		623
	)
	key(
		"welcome",
		Rect2(x + 657, y - 3, 410, 55),
		"Welcoming settlers   ·   %d%%" % s.join if s.welcome else "New arrivals paused",
		"leaf" if s.welcome else "brown",
		21
	)
	var need := "Spare beds, water and meals available"
	if sim.beds() <= s.people.size():
		need = "Newcomers need a spare bed."
	elif sim.wells() <= s.people.size():
		need = "Build another well for newcomers."
	elif sim.total("food") < 6 * s.people.size():
		need = "Newcomers need %d food in store." % (6 * s.people.size())
	elif sim.morale() < 65 or not s.warm:
		need = "Warm homes and 65 morale needed."
	text("Tap a name or priority.   " + need, x, y + 65, 20, GREY, Body, 637)
	text("Off    1 Low    2 Normal    3 High", x + 651, y + 65, 20, HERB, Bold, 413, 1)
	text("Name", x + 64, y + 108, 20, CLAY)
	text("Activity", x + 245, y + 108, 20, CLAY)
	for j in 6:
		mid(Sim.JOBS[j], x + 510 + j * 93, y + 108, 91, 19, CLAY)
	rule(x, y + 136, 1069)
	var pages := maxi(1, ceili(s.people.size() / 6.0))
	leaf = clampi(leaf, 0, pages - 1)
	for i in 6:
		var idx := leaf * 6 + i
		if idx >= s.people.size():
			break
		var v = s.people[idx]
		var yy := y + 137 + i * 62
		press_line("villager/%d" % v.id, Rect2(x, yy, 505, 62))
		stamp(avatar(v), x + 28, yy + 30, 68)
		text(v.name, x + 64, yy + 6, 21, INK, Bold, 165)
		text(
			"%d mood  ·  %d health" % [v.mood, v.health],
			x + 64,
			yy + 32,
			17,
			HERB if v.health > 55 else TERRA,
			Bold,
			170
		)
		text(v.job, x + 244, yy + 16, 20, GREY, Body, 254)
		for j in 6:
			var grade: int = v.priority[j]
			var a := x + 511 + j * 93
			key(
				"priority/%d/%d" % [v.id, j],
				Rect2(a, yy + 4, 88, 54),
				"Off" if grade == 0 else str(grade),
				["brown", "sage", "paper", "leaf"][grade],
				22
			)
			if v.skills[j] > 0:
				draw_rect(Rect2(a + 9, yy + 48, 7 * v.skills[j], 3), STRAW if grade == 3 or grade == 0 else TERRA)
	page_nav(p + Vector2(0, 519), 1068, pages)


func personal():
	var v = person(citizen)
	if v.is_empty():
		return
	var p := book(v.name + "   ·   " + str(v.age), 826, 573)
	var x := p.x
	var y := p.y
	stamp(avatar(v), x + 71, y + 71, 174)
	text(v.job, x + 163, y + 5, 26, HERB, Face)
	text(v.trait + "   ·   " + sim.trait_info(v.trait), x + 163, y + 56, 22, INK, Bold, 607)
	var friend = person(v.friend)
	text(
		(
			"Friend   ·   %s (%d%%)" % [friend.name, v.bond]
			if friend
			else ("Missing a friend" if v.grief > 0 else "Getting to know the village")
		),
		x + 163,
		y + 95,
		21,
		GREY,
		Body
	)
	rule(x, y + 154, 774)
	for j in 4:
		var value: int = [v.health, v.mood, 100 - v.hunger, v.rest][j]
		text(["Health", "Mood", "Fullness", "Rest"][j], x + j * 194, y + 174, 21)
		text(str(value), x + j * 194 + 106, y + 174, 21, HERB, Bold, 62, 1)
		meter(x + j * 194, y + 212, 169, value / 100.0, TERRA if value < 33 else HERB)
	text("Training", x, y + 250, 24, CLAY, Face)
	for j in 6:
		mid(Sim.JOBS[j], x + j * 129, y + 299, 124, 20)
		mid("%d / 10" % v.skills[j], x + j * 129, y + 336, 124, 21, HERB)
	key("people", Rect2(x, y + 391, 365, 65), "Work priorities", "leaf", 23)
	key("follow", Rect2(x + 380, y + 391, 391, 65), "Follow " + v.name, "oat", 24)


func stores_book():
	var p := book("The larder", 988, 672)
	var x := p.x
	var y := p.y
	var s = sim.s
	if sub == 1:
		records_page(p)
		return
	text("Stocks", x, y, 24, CLAY, Face)
	text("On hand", x + 180, y + 4, 19, GREY)
	text("Made", x + 300, y + 4, 19, GREY)
	mid("Stop at", x + 431, y + 4, 207, 19, GREY)
	var j := 0
	for k in Sim.GOODS:
		var yy := y + 44 + j * 56
		rule(x, yy - 4, 650)
		stamp(k, x + 23, yy + 22, 39)
		text(k.capitalize(), x + 52, yy + 9, 21)
		text(sim.total(k), x + 182, yy + 7, 23, HERB)
		text("—" if k == "coin" else s.produced[k], x + 301, yy + 10, 21, GREY)
		if k != "coin":
			key("cap/" + k + "/-10", Rect2(x + 430, yy, 58, 48), "−", "sage", 25)
			mid(str(s.limits[k]), x + 489, yy + 11, 93, 21)
			key("cap/" + k + "/10", Rect2(x + 584, yy, 59, 48), "+", "sage", 25)
		j += 1
	x += 680
	text("Per day", x, y + 2, 25, CLAY, Face)
	text("%d food   ·   %d wood" % [sim.daily_food(), sim.heat_need()], x, y + 49, 21)
	text(
		"Supplies for %.1f days" % (float(sim.total("food")) / maxi(sim.daily_food(), 1)),
		x,
		y + 91,
		21,
		TERRA if sim.total("food") < sim.daily_food() * 3 else HERB
	)
	lines(
		"Set a target for each good. Workers pause at the target and switch jobs. Marked gathering always continues.",
		x,
		y + 148,
		243,
		20,
		GREY,
		7
	)
	rule(x, y + 337, 244)
	text("Winter coats", x, y + 358, 23, CLAY, Face)
	lines(
		(
			"In use. Heating costs are lower."
			if s.coats
			else "Keep %d cloth for coats by winter." % ceili(s.people.size() / 2.0)
		),
		x,
		y + 402,
		246,
		20,
		GREY,
		3
	)
	key("tab/1", Rect2(x - 252, y + 491, 219, 54), "History", "sage", 21)
	key("selectstore", Rect2(x, y + 482, 248, 67), "Move goods", "leaf", 22)


func transfer():
	var p := book("Move goods", 899, 675)
	var stock: Array = sim.stores()
	var others := stock.duplicate()
	others.erase(store_from)
	var x := p.x
	var y := p.y
	if others.is_empty():
		mid("Build a granary to open a second stockpile.", x, y + 110, 847, 25)
		return
	dest_index = posmod(dest_index, others.size())
	var to: int = others[dest_index]
	for j in 2:
		var a: int = store_from if j == 0 else to
		var label := "Hall" if a == sim.s.hall else "Granary %d" % stock.find(a)
		mid(("From  " if j == 0 else "To  ") + label, x + j * 421, y + 7, 400, 24, HERB, Face)
	key("reverse", Rect2(x + 348, y, 135, 52), "Swap", "sage", 19)
	for j in Sim.GOODS.size():
		var k = Sim.GOODS[j]
		var yy := y + 61 + j * 54
		rule(x, yy - 3, 847)
		stamp(k, x + 25, yy + 21, 34)
		text(k.capitalize(), x + 57, yy + 8, 21)
		var amount: int = sim.s.buildings[store_from].store[k]
		text(amount, x + 224, yy + 7, 22)
		text(sim.s.buildings[to].store[k], x + 606, yy + 7, 22)
		key(
			"move/" + k,
			Rect2(x + 328, yy, 178, 48),
			"Move 10   ›",
			"leaf" if amount > 0 and not sim.raid_active() else "off",
			20
		)
	if others.size() > 1:
		key("other", Rect2(x + 676, y + 495, 160, 52), "Next store", "sage", 18)


func records_page(p: Vector2):
	var x := p.x
	var y := p.y
	var samples: Array = sim.s.last_dawn.duplicate()
	samples.append([sim.s.day, sim.s.people.size(), sim.total("food"), sim.total("wood"), sim.morale()])
	text("The past year", x, y, 27, INK, Face)
	text("Village totals sampled every fifth dawn", x + 390, y + 5, 21, GREY, Body, 539, 1)
	for j in 4:
		var a := x + 475 * (j % 2)
		var b := y + 66 + 191 * (j / 2)
		var peak := 1
		for sample in samples:
			peak = maxi(peak, sample[j + 1])
		rule(a, b, 450)
		text(["Residents", "Meals stored", "Wood stored", "Morale"][j], a, b + 11, 22, HERB)
		var interval := 438.0 / samples.size()
		for i in samples.size():
			var point = samples[i]
			var col := TERRA if i == samples.size() - 1 else HERB
			var bar := interval * (i + .5) + a
			var length: float = 77.0 * point[j + 1] / peak
			draw_rect(Rect2(bar - minf(14, interval * .4), b + 148 - length, minf(28, interval * .8), length), col)
			mid(point[j + 1], bar - interval * .5, b + 121 - length, interval, 17, INK)
			mid(
				"Now" if i == samples.size() - 1 else str(point[0]),
				bar - interval * .5,
				b + 152,
				interval,
				16,
				GREY
			)
	text("Figures beneath each bar show the day of the lease.", x + 5, y + 486, 21, GREY, Body)
	key("tab/0", Rect2(x + 667, y + 469, 255, 65), "Back to stocks", "leaf", 21)
