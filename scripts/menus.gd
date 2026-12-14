extends "res://scripts/watch.gd"

const HELP = [
	[
		"Your first watch",
		"Place two Lookouts where the trail bends. Tap Towers, choose Lookout, then tap a marked plot to see its reach. Confirm with Build. Aim to cover several stretches of trail at once.",
		"Your fishery and woodcutters are already working. Add a Quarry beside rocks for stone and a Cottage for new keepers. Choose Start night when ready. The game waits for you every morning.",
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
	var x := left + clampf(W * 0.056, 40, 100)
	var y := H * 0.5 - 249
	var w := minf(610, W * 0.445)
	draw_line(Vector2(x, y + 26), Vector2(x + 59, y + 26), GOLD, 2)
	txt("THE  KEEPER’S  CHRONICLE", x + 75, y + 11, 22, GOLD)
	txt("Lanternwake", x + 1, y + 53, 92, Color("011223"), FACE, w)
	txt("Lanternwake", x, y + 47, 92, WHITE, FACE, w)
	txt("Build a home. Keep the light.", x + 3, y + 175, 29, MUTED, BODY)
	var resume: bool = data.active != -1
	var width := 357.0
	button(
		"continue" if resume else "chart",
		Rect2(x, y + 262, width, 75),
		"Continue" if resume else "Set sail",
		"gold",
		29,
		"anchor"
	)
	button(
		"chart" if resume else "guide",
		Rect2(x, y + 350, width, 66),
		"Island chart" if resume else "How to play",
		"plain",
		24,
		"compass" if resume else "book"
	)
	button("pause", Rect2(x, y + 429, 80, 62), "", "plain", 20, "gear")
	button("credits", Rect2(x + 91, y + 429, 130, 62), "Credits")
	button("quit", Rect2(x + 231, y + 429, 126, 62), "Quit")
	txt("v" + ProjectSettings.get_setting("application/config/version"), left + 8, base - 26, 17, MUTED)


func chart_screen():
	ocean()
	var w := minf(1220, right - left)
	var x := (W - w) / 2
	var y := (H - 688) / 2
	button("home", Rect2(x, y, 135, 61), "‹  Title", "plain", 23)
	mid("Island chart", x + 175, y + 6, w - 415, 35, WHITE, FACE)
	button(
		"guild",
		Rect2(x + w - 225, y, 225, 61),
		"Guild   •   %d free" % savebook.available(),
		"gold" if savebook.available() else "plain",
		22,
		"medal"
	)
	var bw := w * 0.60
	var mw := w - bw - 18
	var mx := x + bw + 18
	y += 75
	plate(Rect2(x, y, bw, 612), Color("0d2842"), FRAME, 18)
	plate(Rect2(mx, y, mw, 612), DARK, FRAME, 18)
	button("region/-1", Rect2(x + 14, y + 14, 66, 56), "‹", "off" if region == 0 else "plain", 34)
	button("region/1", Rect2(x + bw - 80, y + 14, 66, 56), "›", "off" if region == 5 else "plain", 34)
	mid("CHAPTER  %d / 6" % (region + 1), x + 90, y + 10, bw - 180, 17, CYAN)
	mid(A.REGIONS[region], x + 88, y + 30, bw - 176, 29, GOLD, FACE)
	prose(
		(
			A.JOURNAL[region]
			if savebook.unlocked(4 * region)
			else "This page of the log is still sealed. Light the last beacon of the previous chapter to read it."
		),
		x + 24,
		y + 86,
		bw - 48,
		21,
		MUTED,
		false,
		4
	)
	var center := Vector2(x + bw / 2, y + 381)
	var pos := [
		center + Vector2(-bw * 0.31, 0),
		center + Vector2(0, -97),
		center + Vector2(0, 97),
		center + Vector2(bw * 0.31, 0)
	]
	for pair in [[0, 1], [0, 2], [1, 3], [2, 3]]:
		draw_dashed_line(pos[pair[0]], pos[pair[1]], Color("69938e"), 3, 10)
	for n in 4:
		var i := region * 4 + n
		var p: Vector2 = pos[n]
		var ok: bool = savebook.unlocked(i)
		var area = Rect2(p - Vector2(102, 86), Vector2(204, 179))
		if picked == i:
			plate(area, Color("1c485e"), GOLD, 15, 3)
		draw_texture_rect(
			texture("isles/%02d" % i),
			Rect2(p - Vector2(78, 79), Vector2(156, 104)),
			false,
			Color.WHITE if ok else Color("678099")
		)
		mid(A.ISLES[i][0], p.x - 98, p.y + 22, 196, 21, WHITE if ok else MUTED)
		if data.stars.has(i):
			stars(data.stars[i], p.x - 33, p.y + 64, 28)
		else:
			mid(
				("Night %d" % data.runs[i].s.night if data.runs.has(i) else "Open") if ok else "Locked",
				p.x - 95,
				p.y + 50,
				190,
				18,
				CYAN if ok else MUTED
			)
		hit(area, "pick/%d" % i)
	mid(
		(
			"%d / 24 lights   •   %d / 72 medals   •   %d Tempest wins"
			% [data.stars.size(), savebook.earned(), data.hard.size()]
		),
		x + 6,
		y + 578,
		bw - 12,
		19,
		MUTED
	)
	var isle = A.ISLES[picked]
	var run = data.runs.get(picked)
	var ok: bool = savebook.unlocked(picked)
	mx += 22
	mw -= 44
	mid(isle[0], mx, y + 22, mw, 32, GOLD, FACE)
	mid("%d nights   •   Island %02d" % [isle[1], picked + 1], mx, y + 73, mw, 21, CYAN)
	prose(isle[6], mx, y + 117, mw, 22, WHITE, false, 3)
	prose(A.RULES[isle[2]], mx, y + 217, mw, 21, MUTED, false, 3)
	icon("medal", mx + 17, y + 317)
	txt("Goal   •   " + A.GOALS[isle[3]] + "  " + str(isle[4]), mx + 44, y + 302, 21, GOLD, BOLD, mw - 44)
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
			MUTED,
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
			CYAN
		)
		button("resume", Rect2(mx, y + 437, mw, 70), "Return to island", "gold", 24, "anchor")
		button("new", Rect2(mx, y + 520, mw, 63), "Start over", "plain", 21)
	else:
		mid("Difficulty", mx, y + 380, mw, 21, MUTED)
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
	txt(sim.isle[0], x, y, 28, WHITE, FACE)
	txt("Free crew   %d   •   %d%% morale" % [sim.idle(), s.morale], x, y + 49, 23, CYAN)
	txt("Beds %d / %d   •   Repelled %d" % [s.pop, sim.beds(), s.kills], x, y + 87, 21, MUTED)
	var v = sim.forecast()
	for j in 4:
		icon(GOODS[j], x + 20, y + 161 + j * 52, 36)
		txt(["Timber", "Stone", "Food", "Ink"][j], x + 53, y + 145 + j * 52)
		txt("%d" % s.stock[j], x + 176, y + 145 + j * 52)
		txt("%+d at dawn" % v[j], x + 253, y + 145 + j * 52, 21, CYAN if v[j] >= 0 else RED)
	prose(
		"Food includes meals for every keeper. A shortage slows towers and stops immigration until morale recovers.",
		x,
		y + 360,
		387,
		20,
		MUTED
	)
	x += 427
	txt("Island medals", x, y + 4, 25, GOLD, FACE)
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
		txt(goals[j], x + 48, y + 65 + j * 49, 22, WHITE, BOLD, 360)
	txt("Island rule", x, y + 230, 24, GOLD, FACE)
	prose(A.RULES[sim.rule], x, y + 277, 399, 21, MUTED)
	prose(
		"Tap any work site to change staff. Idle keepers are available to take new jobs.",
		x,
		y + 361,
		399,
		20,
		MUTED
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
		plate(Rect2(x, y, w, 89), DEEP, FRAME)
		sprite(k, Vector2(x + 47, y + 69), 0.84, false, j, Color.WHITE)
		txt("%d × %s" % [d[k], A.FOES[k][3]], x + 96, y + 5, 21, WHITE)
		txt("−%d light" % A.FOES[k][2], x + 301, y + 6, 19, RED, BOLD, 140, 2)
		prose(A.FOES[k][4], x + 96, y + 34, 348, 19, MUTED, false, 2)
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
		CYAN
	)


func settings():
	var playing := page == "game"
	var p := popup("Watch paused" if playing else "Settings", 624, 620 if playing else 525)
	for i in 2:
		var key = ["music", "sound"][i]
		var y := p.y + i * 79
		txt(["Music & sea", "Effects"][i], p.x, y + 15, 23)
		button(key + "/-1", Rect2(p.x + 274, y, 68, 59), "−", "plain", 28)
		mid("%d%%" % roundi(100 * data[key]), p.x + 348, y + 15, 140, 23, GOLD)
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
			MUTED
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
		CYAN
	)
	for j in 8:
		var x := p.x + (j % 2) * 445
		var y := p.y + 53 + int(j / 2) * 107
		var rank: int = data.ranks[j]
		plate(Rect2(x, y, 432, 98), DEEP, FRAME)
		txt(A.PERKS[j][0] + "   " + str(rank) + "/3", x + 13, y + 8, 22, WHITE)
		prose(A.PERKS[j][1], x + 14, y + 40, 288, 19, MUTED, false, 2)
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
	mid(sim.isle[0] + "   •   Night %d" % s.night, p.x, p.y, 664, 26, WHITE)
	if victory:
		stars(sim.medals(), W / 2 - 64, p.y + 83, 59)
	else:
		sprite("keeper", Vector2(W / 2, p.y + 115), 2.0, false, 0, Color.WHITE)
	mid(
		"Repelled %d   •   %d keepers   •   %d light" % [s.kills, s.pop, maxi(s.hp, 0)],
		p.x,
		p.y + 138,
		664,
		23,
		CYAN
	)
	var line := "Rewind this day to try a different layout. Your island and medals on other shores are safe."
	if victory:
		line = (
			"One medal for standing until dawn, one for 75%% light, and one for %s (%d/%d)."
			% [A.GOALS[sim.isle[3]].to_lower(), sim.progress(), sim.isle[4]]
		)
	prose(line, p.x + 27, p.y + 193, 610, 22, MUTED, true)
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
		MUTED
	)


func trade_panel():
	var p := popup("Market", 770, 447)
	var n: int = maxi(0, sim.s.town[selected].lv + 1 - sim.s.today)
	mid("Exchanges remaining today across all markets   •   %d" % n, p.x, p.y, 718, 21, CYAN)
	for i in 6:
		var v = sim.exchange(selected, i)
		var x := p.x + (i % 2) * 363
		var y := p.y + 58 + int(i / 2) * 97
		var ok: bool = n > 0 and sim.s.stock[v[0]] >= v[3]
		var r = Rect2(x, y, 352, 87)
		button("swap/%d" % i, r, "→", "teal" if ok else "off", 31)
		icon(GOODS[v[0]], x + 42, y + 44, 44)
		icon(GOODS[v[1]], x + 248, y + 44, 44)
		txt(v[3], x + 81, y + 26, 26)
		txt(v[2], x + 287, y + 26, 26)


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
			badge(HELP[section][3], 2, p.x + 79, p.y + 104, 144)
			prose(HELP[section][1], p.x + 174, p.y + 9, 565, 23, WHITE, false, 6)
			prose(HELP[section][2], p.x + 13, p.y + 195, 719, 22, MUTED, false, 5)
			button("prev", Rect2(p.x, p.y + 339, 194, 65), "‹  Previous", "off" if section == 0 else "plain")
			mid("%d  /  6" % (section + 1), p.x + 223, p.y + 354, 270, 23, CYAN)
			button("next", Rect2(p.x + 526, p.y + 339, 215, 65), "Next  ›" if section < 5 else "Done", "gold", 23)
		"event":
			var info = A.EVENTS[sim.s.event]
			var p := popup(info[0], 727, 450, false)
			prose(info[1], p.x + 32, p.y + 8, 612, 24, WHITE, true)
			button("event/0", Rect2(p.x, p.y + 139, 675, 83), info[2], "teal", 24)
			button("event/1", Rect2(p.x, p.y + 239, 675, 83), info[3], "plain", 24)
		"ending":
			var p := popup("The last note", 770, 505, false)
			icon("light", W / 2, p.y + 50, 89)
			prose(A.ENDING, p.x + 36, p.y + 118, 646, 25, WHITE, true)
			button(
				"ending", Rect2(p.x, p.y + 318, 718, 75), "Twenty-four lights   •   Finish the watch", "gold", 25
			)
		"credits":
			var p := popup("Lanternwake", 726, 500)
			mid("A game by maccam912", p.x, p.y + 14, 674, 26, WHITE, FACE)
			prose(
				"Built in Godot. Pixel art drawn with custom tools. Title illustration by ImageGen. Sounds and ocean ambience by ElevenLabs. Original music composed for the archipelago.",
				p.x + 25,
				p.y + 78,
				624,
				22,
				MUTED,
				true
			)
			prose(
				"Young Serif and Atkinson Hyperlegible are distributed under the SIL Open Font License. Godot and font notices are included with the game and source.",
				p.x + 25,
				p.y + 235,
				624,
				21,
				MUTED,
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
				WHITE,
				true
			)
			difficulty(p.x, p.y + 119, 582)
			button("start", Rect2(p.x, p.y + 215, 582, 73), "Replace settlement", "danger")
		"tech":
			var info = A.TECH[details]
			var p := popup(info[0], 630, 337)
			prose(info[2], p.x + 18, p.y + 5, 542, 24, WHITE, true)
			mid("Ink in store   •   %d" % sim.s.stock[3], p.x, p.y + 99, 578, 22, MUTED)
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
			button("branch/0", Rect2(p.x, p.y + 65, 600, 76), "Heavy hits   •   +25% power", "teal", 24)
			button("branch/1", Rect2(p.x, p.y + 158, 600, 76), "Long reach   •   +0.75 range", "plain", 24)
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
			prose(line, p.x + 15, p.y + 4, 568, 23, WHITE, true)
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
	mid("Choose a keeper to swap posts. " + skill_name + " training follows the worker.", p.x, p.y, 810, 21, CYAN)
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
		plate(r, TEAL if here else BUTTON, GOLD if here else FRAME)
		sprite("keeper" if i % 2 == 0 else "porter", Vector2(x + 37, y + 66), 1.36, false, i, Color.WHITE)
		txt(sim.nick(i), x + 77, y + 10, 24, WHITE)
		txt("Here" if here else job, x + 186, y + 12, 22, CYAN, BOLD, 193, 2)
		txt(skill_name + " training   %d/6" % sim.skill(i, site.k), x + 78, y + 49, 20, MUTED)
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
	mid(line, p.x, p.y, 914, 21, CYAN)
	for j in 7:
		var x := p.x + (j % 2) * 461
		var y := p.y + 54 + int(j / 2) * 120
		var v = A.VOYAGES[j]
		var r = Rect2(x, y, 451, 110)
		var enabled: bool = sim.can_sail(j)
		plate(r, TEAL if s.boat == j else DEEP, FRAME)
		if j > 1 + int(s.id / 4):
			mid("Opens in chapter %d" % j, x, y + 40, 451, 22, MUTED)
			continue
		txt(v[0], x + 12, y + 7, 23, GOLD)
		txt(
			(
				"%d nights   •   %d crew   •   %d food" % [v[1], v[2], v[3]]
				if v[1] > 1
				else "1 night   •   1 crew   •   Free"
			),
			x + 13,
			y + 40,
			19,
			MUTED
		)
		if j < 3:
			txt(["+10 food", "+25 timber and 17 stone", "+10 ink"][j], x + 12, y + 69, 21, WHITE)
		else:
			txt(v[5], x + 12, y + 69, 20, WHITE, BODY, 315)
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
		MUTED,
		false,
		4
	)
