extends "res://scripts/watch.gd"

const HELP = [
	[
		"Your first watch",
		"We’ll need two Lookouts before dark. Choose Lookout under Towers and tap a marked plot near a bend. See how much of the trail fits inside the circle? Tap Build when you’re happy with it.",
		"The fishery and woodcutters are already working. Add a Quarry beside rocks and a Cottage for new keepers under Colony. Start night when you’re ready. The book at the top of the island opens this guide.",
		"bow"
	],
	[
		"The colony",
		"Tap the stores along the top for a full report. Green numbers include meals. Each dawn, the lamp supplies 5 timber, 3 stone and 1 food. Each person eats 1 food. At 60 morale or higher, fed newcomers fill open beds.",
		"If food runs out, morale falls and towers slow down. Each fed dawn restores morale. Staff a Fishery on the coast or grow food in a Garden beside a Cottage. Gold crosses show ideal plots.",
		"fish"
	],
	[
		"A keeper's work",
		"Tap a workplace to assign or release one keeper. An empty job marked ! produces nothing. Empty towers still fire. Staffed towers fire 40% faster. Tap Crew to swap named keepers. Each night trains their current trade for up to 12% more output or damage.",
		"Workers at the Woodcut produce 7 timber, a Quarry 5 stone and a Star loft 3 ink each dawn. Inns improve nearby harvests and tower damage. A Market trades surplus supplies. Send free keepers on voyages from the Harbour under Towers.",
		"wood"
	],
	[
		"The tide",
		"Spirits come from purple pools and follow the trail. Check Next tide for their numbers and traits. A spirit at the lamp costs light. Lose all light and you can rewind to the morning. Repair at the lamp between nights.",
		"Tap a spirit to focus every tower in reach on it. Tap a tower to cycle target priority. Still tide stops the whole wave, Quickfire boosts all towers and Flare hits a spot you tap. You can aim while paused.",
		"lamp"
	],
	[
		"Building a defence",
		"Use Rime and Furnaces on clusters. Arc lightning jumps between spirits. Mirrors cut through armour and focus on large foes if set to Strongest. At tier III choose heavier hits or longer reach.",
		"Check weather before you commit. Mist shortens range by 15%. A gale makes spirits 12% faster. An aurora speeds up ability recovery. Ink buys permanent discoveries for this settlement under Study.",
		"spark"
	],
	[
		"Relight the chain",
		"Clear both middle islands of a region to unlock its last light. Each island has its own save. Keep defending a completed island in endless mode, or chart a course to the next one.",
		"Earn medals for victory, finishing with 75% light, and the colony goal. Spend them at the Guild for future voyages. Difficulty changes spirit health. Calm is 68%, Keeper 100%, Tempest 142%. All earn medals.",
		"school"
	]
]


func title_screen():
	var cw := maxf(W, H * 2.0)
	var ch := cw / 2
	draw_texture_rect(ART, Rect2(W - cw, (H - ch) / 2, cw, ch), false)
	# Leave a quiet reading area on tablets when the cover crops to the right.
	var corners := PackedVector2Array([Vector2.ZERO, Vector2(W * 0.72, 0), Vector2(W * 0.72, H), Vector2(0, H)])
	var shade := Color(0.01, 0.045, 0.11, clampf(1.9 - W / H, 0.13, 0.88))
	draw_polygon(corners, PackedColorArray([shade, Color.TRANSPARENT, Color.TRANSPARENT, shade]))
	for i in 30:
		var a := fposmod(i * 77.9 + clock * 5, H)
		var c := Vector2(fposmod(i * 128.14 + sin(clock * 0.55 + i) * 21, W), H - a)
		var tint := Color(1, 0.78, 0.4, 0.3 + 0.28 * cos(clock + i))
		illuminate(c, 8, tint)
		draw_rect(Rect2(c, Vector2.ONE * 3), tint)
	var l := left + clampf(W * 0.028, 24, 76)
	var y := roundf(H / 2 - 290)
	art("interface/wordmark", l, y, 620, 192)
	illuminate(Vector2(l + 63, y + 84), 28 + sin(clock * 3) * 4, Color(1, 0.59, 0.07, 0.5))
	illuminate(Vector2(l + 384, y + 24), 20, Color(1, 0.82, 0.32, 0.4 + 0.26 * sin(clock * 2)))
	var center := l + 299
	var resume: bool = data.active != -1
	y += 244
	for side in [-1, 1]:
		var nail: float = center + side * 139
		draw_rect(Rect2(nail - 7, y + 61, 14, 70), Color("351e32"))
		draw_rect(Rect2(nail - 4, y + 61, 8, 70), Color("9f5836"))
		for i in 5:
			draw_line(Vector2(nail - 5, y + 67 + i * 8), Vector2(nail + 5, y + 63 + i * 8), Color("efbc66"), 4)
	button(
		"continue" if resume else "chart",
		Rect2(center - 198, y, 396, 86),
		"Continue" if resume else "Set sail",
		"gold",
		35,
		"anchor"
	)
	button(
		"chart" if resume else "guide",
		Rect2(center - 176, y + 102, 352, 73),
		"Island chart" if resume else "How to play",
		"teal",
		26,
		"compass" if resume else "book"
	)
	round_key("pause", Rect2(center - 159, y + 207, 68, 68), "gear")
	for j in 2:
		var key := "credits" if j == 0 else "quit"
		var title := "Credits" if j == 0 else "Quit"
		var a := center - 80 + j * 131
		var w := 125 if j == 0 else 96
		hit(Rect2(a, y + 210, w, 66), key)
		for offset in [Vector2(0, 3), Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2)]:
			mid(title, a + offset.x, y + 230 + offset.y, w, 24, DARK, PIX)
		mid(title, a, y + 230, w, 24, GOLD if pressed == key else IVORY, PIX)
	draw_rect(Rect2(center + 44, y + 238, 6, 6), GOLD)
	txt("v" + ProjectSettings.get_setting("application/config/version"), left + 8, base - 26, 17, IVORY)


func chart_screen():
	for row in ceili(H / 256):
		for col in ceili(W / 460):
			art("interface/desk", col * 460, row * 256, 460, 256)
	var w := minf(1470, right - left)
	var x := (right + left - w) / 2
	var y := (roof + base) / 2 - 345
	button("home", Rect2(x, y, 141, 62), "‹ Title", "pine")
	var tally := (
		"%d / 24 lights   •   %d / 72 medals   •   %d Tempest wins"
		% [data.stars.size(), savebook.earned(), data.hard.size()]
	)
	mid(tally, x + 160, y + 23, w - 406, 24, DARK, PIX)
	mid(tally, x + 160, y + 20, w - 406, 24, IVORY, PIX)
	button(
		"guild",
		Rect2(x + w - 227, y, 227, 62),
		"Guild  •  %d free" % savebook.available(),
		"gold" if savebook.available() else "pine",
		22,
		"medal"
	)
	var bw := w * 0.605
	var mw := w - bw - 14
	var mx := x + bw + 14
	y += 75
	skin("map", Rect2(x, y, bw, 614))
	button("region/-1", Rect2(x + 16, y + 16, 68, 56), "‹", "off" if region == 0 else "pine", 34)
	button("region/1", Rect2(x + bw - 84, y + 16, 68, 56), "›", "off" if region == 5 else "pine", 34)
	var rw := minf(bw - 190, 434)
	ribbon(A.REGIONS[region], x + (bw - rw) / 2, y - 7, rw, 78)
	mid("Chapter %d of 6" % (region + 1), x + 100, y + 65, bw - 200, 19, UMBER)
	var center := Vector2(x + bw / 2, y + 285)
	var pos := [
		center + Vector2(-bw * 0.305, 0),
		center + Vector2(0, -115),
		center + Vector2(0, 109),
		center + Vector2(bw * 0.305, 0)
	]
	art("cartography/compass", x + 40, y + 81, 121, 121)
	art("cartography/waves", x + bw - 264, y + 113, 81, 39)
	art("cartography/ship", x + bw - 160, y + 99 + sin(clock * 1.75) * 2, 116, 90)
	art("cartography/whale", x + 74, y + 390 + sin(clock) * 3, 109, 68)
	art("cartography/wyrm", x + bw - 197, y + 388, 138, 79)
	art("cartography/waves", x + 195, y + 108, 81, 39)
	for pair in [[0, 1], [0, 2], [1, 3], [2, 3]]:
		draw_dashed_line(pos[pair[0]], pos[pair[1]], Color("9e6c46"), 3, 9)
	for n in 4:
		var i := region * 4 + n
		var p: Vector2 = pos[n]
		var ok: bool = savebook.unlocked(i)
		var area := Rect2(p - Vector2(102, 84), Vector2(204, 173))
		var focus := picked == i
		if focus:
			# An inked oval on the open chart, with a second pen stroke at the join.
			var ring := PackedVector2Array()
			for j in 63:
				var a := j * 0.11
				ring.append(p + Vector2(cos(a) * (93 + j * 0.08), sin(a) * 53 - 22 + cos(a) * 5))
			draw_polyline(ring, RUST, 4, true)
		art("isles/%02d" % i, p.x - 78, p.y - 79, 156, 104, Color.WHITE if ok else Color("bb9984dd"))
		if focus:
			skin("coral", Rect2(p.x - 101, p.y + 16, 202, 43))
		mid(A.ISLES[i][0], p.x - 92, p.y + 22, 184, 21, IVORY if focus else INK, FACE)
		if data.stars.has(i):
			stars(data.stars[i], p.x - 33, p.y + 73, 28)
		else:
			var label := ("Night %d" % data.runs[i].s.night if data.runs.has(i) else "Open") if ok else "Locked"
			mid(label, p.x - 95, p.y + 56, 190, 19, JADE if ok else UMBER)
		hit(area, "pick/%d" % i)
	rule(x + 22, y + 483, bw - 44)
	portrait("navigator", x + 13, y + 604, 119)
	var log_entry: String = (
		A.JOURNAL[region]
		if savebook.unlocked(4 * region)
		else "This page of the log is still sealed. Light the last beacon of the previous chapter to read it."
	)
	prose(log_entry, x + 146, y + 498, bw - 170, 21, INK, false, 4)

	var isle = A.ISLES[picked]
	var run = data.runs.get(picked)
	var ok: bool = savebook.unlocked(picked)
	skin("journal", Rect2(mx, y, mw, 614), 10)
	mx += 28
	mw -= 56
	mid("Island %02d   •   %d nights" % [picked + 1, isle[1]], mx, y + 33, mw, 24, JADE, PIX)
	mid(isle[0], mx, y + 66, mw, 35, INK, FACE)
	rule(mx, y + 124, mw)
	prose(isle[6], mx + 3, y + 141, mw - 6, 23, INK, false, 3)
	prose(A.RULES[isle[2]], mx + 3, y + 232, mw - 6, 21, UMBER, false, 3)
	icon("medal", mx + 19, y + 330, 39)
	txt("Goal   •   " + A.GOALS[isle[3]] + "  " + str(isle[4]), mx + 48, y + 315, 21, RUST, BOLD, mw - 48)
	rule(mx, y + 365, mw)
	if not ok:
		prose(
			(
				"Clear both middle islands to unlock this light."
				if picked % 4 == 3
				else "Light the previous beacon to open this passage."
			),
			mx,
			y + 415,
			mw,
			23,
			UMBER,
			true
		)
		return
	if run:
		var status := (
			"Endless" if run.s.endless else ("Complete" if run.s.phase == "won" else "Night %d" % run.s.night)
		)
		mid(
			status + "   •   " + DIFF[run.s.difficulty] + "   •   Record %d" % data.records.get(picked, 0),
			mx,
			y + 375,
			mw,
			21,
			JADE
		)
		button("resume", Rect2(mx, y + 437, mw, 70), "Return to island", "gold", 24, "anchor")
		button("new", Rect2(mx, y + 520, mw, 63), "Start over", "plain", 21)
	else:
		mid(
			"Difficulty   •   " + ["68% spirit health", "Standard strength", "142% spirit health"][data.level],
			mx,
			y + 380,
			mw,
			21,
			UMBER
		)
		difficulty(mx, y + 421, mw)
		button("start", Rect2(mx, y + 510, mw, 76), "Settle island", "gold", 26, "anchor")


func difficulty(x, y, w):
	for j in 3:
		button(
			"level/%d" % j,
			Rect2(x + j * (w + 6) / 3, y, (w - 12) / 3, 60),
			DIFF[j],
			"teal" if data.level == j else "plain",
			21
		)


func ledger():
	var s = sim.s
	var p := popup("Colony log", 890, 610)
	var x := p.x
	var y := p.y
	txt(sim.isle[0], x, y, 28, INK, FACE)
	txt("Free crew   %d   •   %d%% morale" % [sim.idle(), s.morale], x, y + 49, 23, JADE)
	txt("Beds %d / %d   •   Repelled %d" % [s.pop, sim.beds(), s.kills], x, y + 87, 21, UMBER)
	var v = sim.forecast()
	for j in 4:
		rule(x, y + 184 + j * 52, 387)
		icon(GOODS[j], x + 20, y + 161 + j * 52, 36)
		txt(["Timber", "Stone", "Food", "Ink"][j], x + 53, y + 145 + j * 52)
		txt("%d" % s.stock[j], x + 176, y + 145 + j * 52)
		txt("%+d at dawn" % v[j], x + 253, y + 145 + j * 52, 21, JADE if v[j] >= 0 else WARN)
	prose(
		"Food includes meals for every keeper. A shortage slows towers and stops immigration until morale recovers.",
		x,
		y + 360,
		387,
		20,
		UMBER
	)
	draw_rect(Rect2(x + 410, y + 4, 2, 423), RULE)
	x += 427
	txt("Island medals", x, y + 4, 25, RUST, FACE)
	var goals = [
		"Survive %d nights" % sim.goal,
		"Finish with 75% light",
		A.GOALS[sim.isle[3]] + "   %d / %d" % [sim.progress(), sim.isle[4]]
	]
	for j in 3:
		icon(
			"medal",
			x + 17,
			y + 79 + 49 * j,
			33,
			Color.WHITE if data.stars.get(s.id, 0) & (1 << j) else Color("9b9889")
		)
		txt(goals[j], x + 48, y + 65 + j * 49, 22, INK, BOLD, 360)
	txt("Island rule", x, y + 230, 24, RUST, FACE)
	prose(A.RULES[sim.rule], x, y + 277, 399, 21, UMBER)
	prose(
		"Tap any work site to change staff. Idle keepers are available to take new jobs.",
		x,
		y + 361,
		399,
		20,
		UMBER
	)
	button("forecast", Rect2(p.x, y + 451, 404, 57), "Tide forecast", "plain", 22, "moon")
	button("guide", Rect2(x, y + 451, 409, 57), "Keeper’s guide", "plain", 22, "book")


func forecast():
	var p := popup("Tide forecast", 990, 646)
	var d := forecast_counts()
	var w := 457
	var j := 0
	for k in d:
		var x := p.x + j % 2 * 477
		var y := p.y + 52 + int(j / 2) * 95
		entry(Rect2(x, y, w, 89))
		sprite(k, Vector2(x + 47, y + 69), 54 / tile, false, j, Color.WHITE)
		txt("%d × %s" % [d[k], A.FOES[k][3]], x + 96, y + 5, 21, INK)
		txt("−%d light" % A.FOES[k][2], x + 301, y + 6, 19, WARN, BOLD, 140, 2)
		prose(A.FOES[k][4], x + 96, y + 34, 348, 19, UMBER, false, 2)
		j += 1
	var desc = {
		"Clear": "Good visibility",
		"Mist": "Range −15%",
		"Gale": "Speed +12%",
		"Aurora": "Ability charge +30%",
		"Squall": "Ten extra spirits"
	}
	mid(
		(
			"Night %d   •   %s   •   %s   •   Routes %d"
			% [sim.s.night, sim.weather(), desc[sim.weather()], sim.paths.size()]
		),
		p.x,
		p.y,
		938,
		23,
		JADE
	)


func settings():
	var playing := page == "game"
	var p := popup("Watch paused" if playing else "Settings", 624, 620 if playing else 525)
	for i in 2:
		var key = ["music", "sound"][i]
		var y := p.y + i * 79
		txt(["Music & sea", "Effects"][i], p.x, y + 15, 23)
		button(key + "/-1", Rect2(p.x + 274, y, 68, 59), "−", "plain", 28)
		var steps := roundi(5 * data[key])
		mid("%d%%" % (steps * 20), p.x + 348, y + 3, 140, 24, RUST, PIX)
		for level in 5:
			var bar := Rect2(p.x + 358 + level * 25, y + 34, 21, 12)
			draw_rect(bar, UMBER)
			draw_rect(bar.grow(-2), JADE if steps > level else RULE)
			draw_rect(Rect2(bar.position + Vector2(2, 2), Vector2(17, 2)), CYAN if steps > level else IVORY)
		button(key + "/1", Rect2(p.x + 503, y, 68, 59), "+", "plain", 28)
	button("motion", Rect2(p.x, p.y + 161, 277, 60), "Motion   •   " + ("Full" if data.motion else "Quiet"))
	button("tips", Rect2(p.x + 293, p.y + 161, 279, 60), "Hints   •   " + ("On" if data.tips else "Off"))
	button("guide", Rect2(p.x, p.y + 236, 572, 60), "Keeper’s guide", "plain", 22, "book")
	if playing:
		button("chart", Rect2(p.x, p.y + 314, 277, 60), "Save & chart")
		button("undo", Rect2(p.x + 293, p.y + 314, 279, 60), "Rewind day", "danger")
		button("close", Rect2(p.x, p.y + 401, 572, 78), "Resume", "gold", 26)
		mid(
			"Autosaved   •   Play time %dh %02dm" % [int(data.played / 3600), int(data.played / 60) % 60],
			p.x,
			p.y + 489,
			572,
			18,
			UMBER
		)
	else:
		button("close", Rect2(p.x, p.y + 327, 572, 72), "Done", "gold", 24)


func display_guild():
	var p := popup("Keepers’ guild", 930, 650)
	mid(
		"Available medals   %d   •   Each rank benefits newly settled islands." % savebook.available(),
		p.x,
		p.y,
		878,
		22,
		JADE
	)
	for j in 8:
		var x := p.x + (j % 2) * 445
		var y := p.y + 53 + int(j / 2) * 107
		var rank: int = data.ranks[j]
		entry(Rect2(x, y, 432, 98))
		txt(A.PERKS[j][0] + "   " + str(rank) + "/3", x + 13, y + 8, 22, INK)
		prose(A.PERKS[j][1], x + 14, y + 40, 288, 19, UMBER, false, 2)
		button(
			"rank/%d" % j,
			Rect2(x + 318, y + 14, 99, 68),
			str(rank + 1) if rank < 3 else "Max",
			"gold" if rank < 3 and savebook.available() > rank else "off",
			24,
			"medal" if rank < 3 else ""
		)
	button("refund", Rect2(p.x, p.y + 488, 421, 58), "Refund all ranks")
	button("close", Rect2(p.x + 445, p.y + 488, 433, 58), "Done", "teal")


func outcome():
	var victory: bool = sim.s.phase == "won"
	var p := popup("Beacon lit" if victory else "The light went out", 716, 536, false)
	var s = sim.s
	mid(sim.isle[0] + "   •   Night %d" % s.night, p.x, p.y, 664, 26, INK)
	if victory:
		stars(sim.medals(), W / 2 - 64, p.y + 83, 59)
	else:
		portrait("worried", W / 2 - 46, p.y + 130, 92)
	mid(
		"Repelled %d   •   %d keepers   •   %d light" % [s.kills, s.pop, maxi(s.hp, 0)],
		p.x,
		p.y + 138,
		664,
		23,
		JADE
	)
	var line := "Rewind this day to try a different layout. Your island and medals on other shores are safe."
	if victory:
		line = (
			"One medal for standing until dawn, one for 75%% light, and one for %s (%d/%d)."
			% [A.GOALS[sim.isle[3]].to_lower(), sim.progress(), sim.isle[4]]
		)
	prose(line, p.x + 27, p.y + 193, 610, 22, UMBER, true)
	button("chart", Rect2(p.x, p.y + 297, 319, 67), "Island chart", "gold" if victory else "plain", 23, "compass")
	button(
		"endless" if victory else "rewind",
		Rect2(p.x + 336, p.y + 297, 328, 67),
		"Endless watch" if victory else "Rewind day",
		"plain" if victory else "gold",
		23
	)
	mid(
		(
			"Endless play keeps this settlement. Campaign medals are banked."
			if victory
			else "Restart the island from its chart to change difficulty."
		),
		p.x,
		p.y + 392,
		664,
		19,
		UMBER
	)


func trade_panel():
	var p := popup("Market", 770, 447)
	var n: int = maxi(0, sim.s.town[selected].lv + 1 - sim.s.today)
	for j in 4:
		icon(GOODS[j], p.x + 25 + j * 106, p.y + 15, 37)
		txt(sim.s.stock[j], p.x + 49 + j * 106, p.y + 3, 24, INK, PIX, 54)
	txt("Trades left today   •   %d" % n, p.x + 436, p.y + 1, 21, JADE, BOLD, 270, 2)
	rule(p.x, p.y + 43, 718)
	for i in 6:
		var v = sim.exchange(selected, i)
		var x := p.x + (i % 2) * 363
		var y := p.y + 58 + int(i / 2) * 97
		var ok: bool = n > 0 and sim.s.stock[v[0]] >= v[3]
		var r = Rect2(x, y, 352, 87)
		button("swap/%d" % i, r, "→", "teal" if ok else "off", 31)
		icon(GOODS[v[0]], x + 42, y + 44, 44)
		icon(GOODS[v[1]], x + 248, y + 44, 44)
		txt(v[3], x + 81, y + 26, 26, IVORY)
		txt(v[2], x + 287, y + 26, 26, IVORY)


func overlay():
	match modal:
		"harbour":
			harbour()
		"roster":
			roster()
		"ledger":
			ledger()
		"forecast":
			forecast()
		"pause":
			settings()
		"trade":
			trade_panel()
		"guild":
			display_guild()
		"outcome":
			outcome()
		"guide":
			var p := popup(HELP[section][0], 795, 512)
			if section == 0:
				portrait("captain", p.x + 8, p.y + 156, 142)
			elif section == 5:
				portrait("navigator", p.x + 8, p.y + 156, 142)
			else:
				badge(HELP[section][3], 2, p.x + 79, p.y + 93, 120)
			rule(p.x + 12, p.y + 180, 718)
			prose(HELP[section][1], p.x + 174, p.y + 9, 565, 23, INK, false, 6)
			prose(HELP[section][2], p.x + 13, p.y + 195, 719, 22, UMBER, false, 5)
			if section == 0 and page == "game" and menu_prev == "":
				button("next", Rect2(p.x, p.y + 339, 235, 65), "More tips  ›")
				button(
					"close",
					Rect2(p.x + 468, p.y + 339, 273, 65),
					"Back to island" if sim.s.night > 1 or sim.s.phase == "night" else "Start building",
					"gold",
					26
				)
			else:
				button("prev", Rect2(p.x, p.y + 339, 194, 65), "‹  Previous", "off" if section == 0 else "plain")
				button(
					"next", Rect2(p.x + 526, p.y + 339, 215, 65), "Next  ›" if section < 5 else "Done", "gold", 23
				)
			for j in 6:
				var c := Vector2(W / 2 - 62 + j * 23, p.y + 371)
				draw_rect(Rect2(c, Vector2(12, 12)), JADE if section == j else RULE)
				if section == j:
					draw_rect(Rect2(c - Vector2(4, 4), Vector2(20, 20)), JADE, false, 2)
		"event":
			var info = A.EVENTS[sim.s.event]
			var p := popup(info[0], 727, 450, false)
			portrait("navigator", p.x, p.y + 116, 115)
			prose(info[1], p.x + 136, p.y + 8, 523, 23, INK, false, 4)
			button("event/0", Rect2(p.x, p.y + 139, 675, 83), info[2], "teal", 24)
			button("event/1", Rect2(p.x, p.y + 239, 675, 83), info[3], "plain", 24)
		"ending":
			var p := popup("The last note", 770, 505, false)
			portrait("happy", W / 2 - 52, p.y + 100, 104)
			prose(A.ENDING, p.x + 36, p.y + 118, 646, 25, INK, true)
			button(
				"ending", Rect2(p.x, p.y + 318, 718, 75), "Twenty-four lights   •   Finish the watch", "gold", 25
			)
		"credits":
			var p := popup("Lanternwake", 726, 500)
			mid("A game by maccam912", p.x, p.y + 14, 674, 26, INK, FACE)
			prose(
				"Built in Godot. Pixel art and Wharf lettering made for Lanternwake. Title illustration by ImageGen. Sounds and ocean ambience by ElevenLabs. Original music composed for the archipelago.",
				p.x + 25,
				p.y + 78,
				624,
				22,
				UMBER,
				true
			)
			prose(
				"Young Serif and Atkinson Hyperlegible are distributed under the SIL Open Font License. Godot and font notices are included with the game and source.",
				p.x + 25,
				p.y + 235,
				624,
				21,
				UMBER,
				true
			)
			button("close", Rect2(p.x, p.y + 337, 674, 61), "Home", "teal")
		"new":
			var p := popup("New voyage", 634, 401)
			prose(
				(
					"Replace the current settlement on "
					+ A.ISLES[picked][0]
					+ "? Earned medals and endless records are kept."
				),
				p.x + 10,
				p.y + 6,
				562,
				22,
				INK,
				true
			)
			difficulty(p.x, p.y + 119, 582)
			button("start", Rect2(p.x, p.y + 215, 582, 73), "Replace settlement", "danger")
		"tech":
			var info = A.TECH[details]
			var p := popup(info[0], 630, 337)
			prose(info[2], p.x + 18, p.y + 5, 542, 24, INK, true)
			mid("Ink in store   •   %d" % sim.s.stock[3], p.x, p.y + 99, 578, 22, UMBER)
			button(
				"study",
				Rect2(p.x, p.y + 151, 578, 72),
				"Learned" if details in sim.s.learn else "Learn for %d ink" % info[1],
				"off" if details in sim.s.learn or sim.s.stock[3] < info[1] else "gold",
				24,
				"ink"
			)
		"branch":
			var p := popup("Choose tier III", 652, 344)
			cost(sim.price(sim.s.town[selected]), p.x, p.y, 600, true)
			var trial: Dictionary = sim.s.town[selected].duplicate()
			trial.lv = 3
			for j in 2:
				trial.focus = j
				var option := Rect2(p.x, p.y + 60 + j * 96, 600, 87)
				button("branch/%d" % j, option, "", "teal" if j == 0 else "plain")
				var color := IVORY if j == 0 else INK
				icon("flare" if j == 0 else "compass", p.x + 48, option.position.y + 42, 53)
				txt("Heavy hits" if j == 0 else "Long reach", p.x + 92, option.position.y + 10, 24, color, FACE)
				txt("+25% power" if j == 0 else "+0.75 range", p.x + 93, option.position.y + 44, 20, color)
				txt(
					"%.1f hit   •   %.2f range" % [sim.damage(selected, trial), sim.radius(trial)],
					p.x + 279,
					option.position.y + 26,
					22,
					color,
					BOLD,
					290,
					2
				)
		"undo", "sell", "unsafe":
			var p := popup(
				{"undo": "Rewind the day?", "sell": "Sell building?", "unsafe": "No towers yet"}[modal], 650, 334
			)
			var line = "Return to the start of this morning. Today's choices, construction and combat will be undone."
			if modal == "sell":
				line = "Refund 80% of materials, rounded down."
				cost(sim.salvage(selected), p.x, p.y + 88, 598, true)
			if modal == "unsafe":
				line = "The trail is undefended. Build a Lookout near a bend to protect your light."
			prose(line, p.x + 15, p.y + 4, 568, 23, INK, true)
			button("close", Rect2(p.x, p.y + 147, 278, 70), "Cancel")
			button(
				{"sell": "confirm_sell", "unsafe": "force", "undo": "rewind"}[modal],
				Rect2(p.x + 300, p.y + 147, 298, 70),
				{"sell": "Sell", "unsafe": "Start anyway", "undo": "Rewind"}[modal],
				"danger"
			)


func roster():
	var site = sim.s.town[selected]
	var p := popup("Crew  •  " + A.BUILD[site.k][0], 862, 628)
	var skill_name = ["Watch", "Craft", "Provision"][sim.craft(site.k)]
	mid("Choose a keeper to swap posts. " + skill_name + " training follows the worker.", p.x, p.y, 810, 21, JADE)
	var pages := ceili(sim.s.pop / 8.0)
	for j in 8:
		var i := details * 8 + j
		if i >= sim.s.pop:
			break
		var x := p.x + (j % 2) * 409
		var y := p.y + 47 + int(j / 2) * 100
		var from: int = sim.station(i)
		var here: bool = selected == from
		var job := "At sea" if from == -2 else ("Free" if from == -1 else str(A.BUILD[sim.s.town[from].k][0]))
		var r = Rect2(x, y, 399, 91)
		entry(r, here or pressed == "assign/%d" % i)
		sprite("keeper" if i % 2 == 0 else "porter", Vector2(x + 37, y + 66), 86 / tile, false, i, Color.WHITE)
		txt(sim.nick(i), x + 77, y + 10, 24, INK)
		txt("Here" if here else job, x + 186, y + 12, 22, JADE, BOLD, 193, 2)
		txt(skill_name + " training   %d/6" % sim.skill(i, site.k), x + 78, y + 49, 20, UMBER)
		if from != -2:
			hit(r, "assign/%d" % i)
	button("more/-1", Rect2(p.x, p.y + 458, 200, 61), "‹  Previous", "off" if details == 0 else "plain")
	mid("%d  /  %d" % [details + 1, pages], p.x + 205, p.y + 473, 400, 22)
	button("more/1", Rect2(p.x + 610, p.y + 458, 200, 61), "Next  ›", "off" if details >= pages - 1 else "plain")


func harbour():
	var p := popup("The harbour", 966, 650)
	var s = sim.s
	var line := (
		"Free crew   %d   •   %d food   •   One boat. Each chapter opens a new route." % [sim.idle(), s.stock[2]]
	)
	if s.boat >= 0:
		var names := []
		for i in s.away:
			names.append(sim.nick(i))
		var due := "Back at dawn" if s.eta == 1 else "Back in %d nights" % s.eta
		line = "%s   •   %s   •   %s" % [A.VOYAGES[s.boat][0], ", ".join(names), due]
	mid(line, p.x, p.y, 914, 21, JADE)
	for j in 7:
		var x := p.x + (j % 2) * 461
		var y := p.y + 54 + int(j / 2) * 120
		var v = A.VOYAGES[j]
		var r = Rect2(x, y, 451, 110)
		var enabled: bool = sim.can_sail(j)
		entry(r, s.boat == j)
		if j > 1 + int(s.id / 4):
			mid("Opens in chapter %d" % j, x, y + 40, 451, 22, UMBER)
			continue
		txt(v[0], x + 12, y + 7, 23, RUST)
		txt(
			(
				"%d nights   •   %d crew   •   %d food" % [v[1], v[2], v[3]]
				if v[1] > 1
				else "1 night   •   1 crew   •   Free"
			),
			x + 13,
			y + 40,
			19,
			UMBER
		)
		if j < 3:
			txt(["+10 food", "+25 timber and 17 stone", "+10 ink"][j], x + 12, y + 69, 21, INK)
		else:
			txt(v[5], x + 12, y + 69, 20, INK, BODY, 315)
		button(
			"sail/%d" % j,
			Rect2(x + 341, y + 16, 96, 77),
			"Away" if s.boat == j else "Sail",
			"gold" if enabled else "off",
			22
		)
	prose(
		"Sailors still eat each night. Release staff to make up a crew. Cargo arrives with the dawn harvest.",
		p.x + 472,
		p.y + 426,
		427,
		20,
		UMBER,
		false,
		4
	)
