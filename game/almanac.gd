extends "res://game/books.gd"
const HELP = [
	[
		"The first morning",
		"house",
		"You share a hall, a cottage, a granary, a field, a well and a little coppice. All six of you have a job to do. The village chooses its own routines while the clock runs.",
		"Open Build and choose Food. A fishery needs a free two-by-two patch beside water. An orchard feeds you on dry land. Tap the map to preview, then Order. Choose Done or order another."
	],
	[
		"Shaping the land",
		"woodcut",
		"Drag to look around. Pinch or use + and − to zoom. The home key takes you back. Tap Gather, then two corners to mark a whole patch. People cut trees, pick berries and haul stone. Mark an already marked patch to cancel it.",
		"Start a stone pit early. Wood and stone run out quickly. Order on wooded or rocky ground and gatherers clear it before building. Priority moves a job ahead of ordinary work. You can plan while paused."
	],
	[
		"At the table",
		"bakery",
		"Plan for about two meals per person each day. Food at the top counts ready meals. Grain needs a windmill and a bakehouse to feed everyone efficiently. Hungry people can eat grain as a last resort.",
		"Choose flax for a second field. Growing crops are harvested before switching. A weaver makes cloth. At the first winter dawn, one cloth per two residents halves fuel costs. Fields and orchards rest all winter. Fishing continues with a smaller catch."
	],
	[
		"Households",
		"villager2",
		"Tap People to see the current job, health and mood of every resident. Tap a trade number to set it high, turn it off or allow it again. A line under the number shows experience. Tap a name to follow that person.",
		"Build extra beds and wells to attract neighbours. Arrivals need spare water, warm homes, 65 morale and six food per resident. You can suspend arrivals. Friends share time together and grieve a loss."
	],
	[
		"Trades",
		"workshop",
		"Build raises new sites. Gather covers marked resources. Farm sows and reaps. Supply covers coppices, stone pits, fishing and a little foraging at the hall. Cook runs mills and bakehouses. Craft covers cloth and tools.",
		"A workplace takes one person at a time. Workers stop at the targets in Stores. Raise the cloth target above 50 to sign the last deed. Tools speed manual work. Tap a building to stop it, resume or upgrade."
	],
	[
		"A way in",
		"gate",
		"Animals seek food. Thieves prefer valuables. They take an open route to a stocked hall or granary, even if the walk is long. Only a sealed settlement forces a breach. Water blocks both sides. All buildings except walls and wickets allow passage.",
		"Use Defend. Select a palisade, tap the two ends and order a line. Wickets let residents through. Leave a different gap for intruders. The gold line previews the approach including planned walls. Tap the raid banner to show the route."
	],
	[
		"A way back",
		"lantern",
		"A thief must return along the path they took. Scare them off before they escape and the stolen goods go back into storage. Briars slow traffic. Snares hold one visitor. Bells scatter groups. Watchtowers focus on carriers.",
		"Trade and fresh construction orders pause during a raid. Builders finish existing jobs. You can adjust the clock or follow the action from Parish. The raid report lists what was lost and what came back."
	],
	[
		"Watch duty",
		"bell",
		"Tap a watchtower or bell tower and choose Add watch. When the alarm sounds, an available worker with Craft enabled heads for that tower. A staffed tower works 40% faster and reaches half a plot farther.",
		"The tower works on its own if no one comes. Workers who are hungry, exhausted or poorly may leave their post. Set Craft high for a few residents if a skilled watch is more important than the harvest."
	],
	[
		"The five-year lease",
		"market",
		"Build a market and deliver town orders for coins and standing. Each neighbour sends gifts from rank four. Direct trade uses daily lots. Each season the parish also posts one optional favour.",
		"Claim one deed per winter in Parish. Each year opens a shared project. From year two, set aside eight coins per past winter (up to forty), one wood per person and one tool per four people for each new season. Buy the freehold and stay as long as you like."
	]
]


func guide():
	var info = HELP[leaf]
	var p := book(info[0], 886, 568)
	stamp(info[1], p.x + 92, p.y + 86, 175)
	lines(info[2], p.x + 196, p.y + 9, 626, 22, INK, 6)
	rule(p.x, p.y + 191, 834)
	lines(info[3], p.x + 5, p.y + 218, 817, 22, GREY, 6)
	page_nav(p + Vector2(0, 405), 834, HELP.size())


func market():
	var p := book("Market day", 990, 668)
	var x := p.x
	var y := p.y
	var s = sim.s
	tabs(x, y, 941, ["Town orders", "Buy & sell", "Neighbours"])
	y += 69
	var blocked := sim.raid_active() or sim.level("market") == 0
	var note := (
		"Build a market to start trading." if sim.level("market") == 0 else "The road is closed during a raid."
	)
	if sub == 0:
		mid(
			(
				note
				if blocked
				else "%d days until new orders   ·   %d coins in store" % [5 - (s.day - 1) % 5, sim.total("coin")]
			),
			x,
			y,
			938,
			22,
			CLAY
		)
		for i in 3:
			var order = s.contracts[i]
			var def = Sim.ORDERS[order.id]
			var k = def[1]
			var qty: int = sim.total(k)
			var yy := y + 49 + i * 142
			rule(x, yy, 938)
			stamp(k, x + 46, yy + 68, 72)
			text(def[0], x + 110, yy + 15, 25, INK, Face, 392)
			text("%s  ·  %d %s  ·  Have %d" % [def[3], order.qty, k, qty], x + 110, yy + 64, 21, GREY)
			stamp("coin", x + 545, yy + 65, 44)
			text(order.pay, x + 578, yy + 49, 25, INK)
			key(
				"fill/%d" % i,
				Rect2(x + 672, yy + 29, 254, 78),
				"Delivered" if order.done else "Deliver",
				"off" if blocked or order.done or qty < order.qty else "oat",
				23
			)
	elif sub == 1:
		mid(
			(
				note
				if blocked
				else "Lots of five   ·   %d trades left today   ·   %d coins" % [s.trade_left, sim.total("coin")]
			),
			x,
			y,
			938,
			21,
			CLAY
		)
		for i in 8:
			var k = Sim.GOODS[i]
			var xx := x + (i % 2) * 475
			var yy := y + 47 + (i / 2) * 105
			rule(xx, yy, 458)
			stamp(k, xx + 28, yy + 49, 48)
			text(k.capitalize(), xx + 62, yy + 14, 21)
			text(sim.total(k), xx + 62, yy + 52, 22, HERB)
			var amt := sim.price(k, true)
			var off: bool = blocked or s.trade_left == 0
			key(
				"trade/" + k + "/buy",
				Rect2(xx + 167, yy + 15, 138, 73),
				"Buy  %d" % amt,
				"off" if off or sim.total("coin") < amt else "leaf",
				21
			)
			key(
				"trade/" + k + "/sell",
				Rect2(xx + 312, yy + 15, 143, 73),
				"Sell  %d" % sim.price(k, false),
				"off" if off or sim.total(k) < 5 else "oat",
				21
			)
	else:
		mid("Every completed order earns one point with its buyer.", x, y, 937, 22, CLAY)
		for j in 3:
			var yy := y + 62 + 129 * j
			rule(x, yy, 938)
			var item = ["food", "cloth", "wood"][j]
			stamp(item, x + 58, yy + 64, 76)
			text(Sim.FACTIONS[j], x + 131, yy + 13, 28, INK, Face)
			text("Standing   %d" % s.standing[j], x + 610, yy + 26, 22, HERB)
			var amount := mini(12, 2 + s.standing[j] / 3)
			text(
				(
					"Gift of %d %s every three days" % [amount, item]
					if s.standing[j] >= 4
					else "Reach 4 points to receive gifts of " + item + "."
				),
				x + 131,
				yy + 67,
				22,
				GREY,
				Body
			)


func parish():
	var p := book("Parish of " + sim.s.name, 1032, 676)
	var x := p.x
	var y := p.y
	var s = sim.s
	tabs(x, y, 984, ["Lease", "Works", "Raids", "Diary", "Notices"])
	y += 69
	match sub:
		0:
			if s.seals == 5:
				mid("Freeholders", x, y + 95, 978, 43, HERB, Face)
				mid("The villagers own the land. No further rent is due.", x, y + 189, 978, 24)
				mid(
					(
						"%d winters   ·   %d residents   ·   %d local orders filled"
						% [s.winter, s.people.size(), s.fulfilled]
					),
					x,
					y + 276,
					978,
					23,
					GREY
				)
				return
			var goal = Sim.DEEDS[s.seals]
			text("Deed %d of 5" % (s.seals + 1), x + 10, y + 7, 21, CLAY)
			text(goal[0], x + 8, y + 47, 33, INK, Face)
			lines(goal[1], x + 10, y + 108, 486, 23, INK, 3)
			stamp(["bakery", "market", "bell", "clinic", "hall"][s.seals], x + 226, y + 308, 213)
			var a := x + 533
			var rows := sim.conditions()
			for j in 4:
				var row = rows[j]
				var yy := y + 15 + j * 66
				var ok: bool = row[1] >= row[2]
				text(row[0], a, yy, 22, INK)
				text("%d / %d" % [row[1], row[2]], a + 236, yy, 22, HERB if ok else CLAY, Bold, 173, 1)
				meter(a, yy + 35, 409, float(row[1]) / maxi(1, row[2]))
			costs(goal[2], a, y + 290, 410)
			key("claim", Rect2(a, y + 341, 412, 78), "Sign the deed", "oat", 27)
			rule(x + 3, y + 437, 963)
			mid(
				"You can sign late. Settle all five deeds to own the land and continue freely.",
				x,
				y + 451,
				976,
				20,
				GREY,
				Body
			)
		1:
			mid(
				"A public project opens each year. Benefits last for the life of the village.", x, y, 978, 21, CLAY
			)
			for j in Sim.WORKS.size():
				var data = Sim.WORKS[j]
				var yy := y + 47 + j * 86
				rule(x, yy, 980)
				text(data[0], x + 6, yy + 8, 22, INK, Face)
				text(data[1], x + 6, yy + 44, 19, GREY, Body, 488)
				costs(data[2], x + 505, yy + 27, 255)
				var label := "Built" if j in s.works else ("Year %d" % (j + 1) if j >= sim.year() else "Fund")
				key("invest/%d" % j, Rect2(x + 782, yy + 12, 185, 66), label, "oat" if label == "Fund" else "off")
		2:
			var r = s.raid
			stamp(r.k, x + 95, y + 73, 161)
			text("%d   ·   %s" % [r.count, Sim.PACKS[r.k]], x + 190, y + 26, 28, INK, Face)
			text(
				(
					r.side
					+ " boundary   ·   "
					+ ("Here now" if r.active else "in %d seconds" % ceili(r.at - s.elapsed))
				),
				x + 191,
				y + 77,
				23,
				CLAY
			)
			key("showroute", Rect2(x + 703, y + 38, 269, 70), "Show route", "oat", 24)
			rule(x, y + 159, 979)
			text("Previous raid", x + 5, y + 184, 25, HERB, Face)
			if not s.last_raid.is_empty():
				var last = s.last_raid
				text("Lost   ·   " + inventory_string(last.lost), x + 9, y + 239, 22, CLAY, Bold, 953)
				text("Recovered   ·   " + inventory_string(last.recovered), x + 9, y + 284, 22, HERB, Bold, 953)
				text(
					(
						"%d turned back, %d got away with goods, %d breaches"
						% [last.stopped, last.escaped, last.breaches]
					),
					x + 9,
					y + 333,
					21,
					GREY
				)
			else:
				lines(
					"Check the route and leave one public way in. A laden thief returns by the same path. A second chance to recover your goods.",
					x + 6,
					y + 239,
					898,
					23,
					GREY,
					4
				)
			rule(x, y + 393, 975)
			mid(
				(
					"All time   ·   %d repelled   ·   %d escaped   ·   %d clean defences"
					% [s.stopped, s.escapes, s.raids_won]
				),
				x,
				y + 427,
				971,
				22
			)
		3:
			for i in 7:
				var idx := leaf * 7 + i
				if idx >= s.log.size():
					break
				var logline = s.log[idx]
				var yy := y + i * 58
				if logline[2] >= 0:
					press_line("locate/%d" % logline[2], Rect2(x, yy, 965, 57))
				else:
					rule(x, yy + 56, 965)
				text("Day %d" % logline[0], x + 9, yy + 14, 20, GREY)
				text(
					logline[1] + ("   ›" if logline[2] >= 0 else ""),
					x + 131,
					yy + 14,
					22,
					TERRA if logline[3] == "bad" else INK,
					Bold,
					819
				)
			page_nav(Vector2(x, y + 424), 972, ceili(s.log.size() / 7.0))
		4:
			var offer = Sim.TALES[s.season_offer]
			text(offer[0], x + 5, y + 4, 30, INK, Face)
			lines(offer[1], x + 6, y + 65, 882, 23, GREY, 2)
			text("Give", x + 10, y + 149, 21)
			costs(offer[2], x + 67, y + 146, 215)
			text("Receive", x + 300, y + 149, 21)
			costs(offer[3], x + 398, y + 146, 201)
			key(
				"offer",
				Rect2(x + 632, y + 119, 324, 82),
				"Done" if s.offer_used else "Help out",
				"off" if s.offer_used else "oat",
				24
			)
			rule(x, y + 236, 978)
			text("Next season", x + 5, y + 257, 24, HERB, Face)
			lines(
				"From year two, keep one wood per resident and one tool for every four people. If roofs go unrepaired, damp ruins a fifth of the food. Until you own the land, rent costs eight coins per past winter, up to forty. Unpaid rent closes direct trade for a day.",
				x + 6,
				y + 308,
				904,
				22,
				GREY,
				6
			)


func settings():
	var p := book("Settings", 730, 577)
	for j in 3:
		var id = ["music", "effects", "ambience"][j]
		var y := p.y + j * 77
		text(["Music", "Sound effects", "Countryside"][j], p.x + 10, y + 13, 22)
		key("pref/" + id + "/-1", Rect2(p.x + 277, y, 72, 58), "−", "sage", 27)
		for k in 5:
			draw_rect(Rect2(p.x + 369 + k * 42, y + 19, 35, 18), HERB if k < prefs[id] else RULE)
		key("pref/" + id + "/1", Rect2(p.x + 597, y, 72, 58), "+", "sage", 27)
	for j in 3:
		var id = ["motion", "alerts", "hints"][j]
		text(["Landscape motion", "Pause on raid warning", "Field tips"][j], p.x + 10, p.y + 249 + j * 70, 23)
		key(
			"pref/" + id,
			Rect2(p.x + 395, p.y + 233 + j * 70, 275, 60),
			"On" if prefs[id] else "Off",
			"leaf" if prefs[id] else "sage"
		)


func pause():
	var p := book(sim.s.name, 688, 585)
	mid(
		"%s  ·  Day %d  ·  %s" % [Sim.REGIONS[sim.s.region], sim.s.day, Sim.LEVELS[sim.s.difficulty]],
		p.x,
		p.y,
		636,
		22,
		CLAY
	)
	key("close", Rect2(p.x, p.y + 54, 636, 75), "Back to the village", "oat", 27)
	for i in 4:
		key(
			["guide", "settings", "rewind", "title"][i],
			Rect2(p.x + i % 2 * 323, p.y + 151 + (i / 2) * 89, 312, 78),
			["How to play", "Settings", "Rewind to dawn", "Save & leave"][i],
			"red" if i == 2 else "leaf"
		)
	lines(
		"Drag to pan. Pinch to zoom. Villagers work while the clock runs. The village saves automatically and waits for you when you leave.",
		p.x + 10,
		p.y + 353,
		616,
		21,
		GREY,
		4,
		true
	)


func dialogue():
	match modal:
		"new":
			new_game()
		"slots":
			villages()
		"person":
			personal()
		"people":
			people()
		"stores":
			stores_book()
		"transfer":
			transfer()
		"market":
			market()
		"book":
			parish()
		"guide":
			guide()
		"settings":
			settings()
		"pause":
			pause()
		"credits":
			var p := book("Croft", 780, 476)
			mid("A village game by maccam912", p.x, p.y + 14, 728, 28, INK, Face)
			lines(
				"Built in Godot. Original pixel art, lettering ornaments and score. Cover illustration by ImageGen. Ambience and effects generated with ElevenLabs.",
				p.x + 27,
				p.y + 89,
				671,
				22,
				INK,
				4,
				true
			)
			lines(
				"Young Serif and Atkinson Hyperlegible are distributed under the SIL Open Font License. The game includes font and engine notices.",
				p.x + 27,
				p.y + 233,
				671,
				21,
				GREY,
				4,
				true
			)
		"welcome":
			var p := book("The first morning", 817, 475)
			stamp("house", p.x + 95, p.y + 101, 192)
			lines(
				"Six neighbours have taken a five-year lease. Feed them through winter and one day the land will be theirs.",
				p.x + 207,
				p.y + 2,
				543,
				24,
				INK,
				4
			)
			lines(
				"Start with Build, then Food. An orchard grows on land. A fishery needs a spot beside water. The whole village can pitch in.",
				p.x + 207,
				p.y + 137,
				542,
				22,
				GREY,
				4
			)
			key("guide", Rect2(p.x, p.y + 273, 289, 73), "How to play", "leaf", 23)
			key("close", Rect2(p.x + 308, p.y + 273, 452, 73), "Meet the village", "oat", 27)
		"quit_confirm":
			var p := book("Leave Croft?", 594, 249)
			key("close", Rect2(p.x, p.y + 18, 258, 82), "Stay", "leaf", 24)
			key("quit", Rect2(p.x + 279, p.y + 18, 258, 82), "Quit", "red", 24)
		"scrap", "replace", "rewind":
			var data = {
				"scrap":
				[
					"Remove this site?",
					"An unfinished order returns its cost. Finished buildings return half their original materials. Stored goods go back to the hall.",
					"demolish",
					"Remove"
				],
				"replace":
				[
					"Settle new land?",
					"Starting the new village will replace this save and its morning checkpoint.",
					"agree",
					"Set up village"
				],
				"rewind":
				[
					"Return to dawn?",
					"Everything since the start of this morning will be undone.",
					"rewind_yes",
					"Rewind"
				]
			}[modal]
			var p := book(data[0], 711, 379)
			lines(data[1], p.x + 20, p.y + 18, 618, 23, INK, 4, true)
			key("close", Rect2(p.x, p.y + 170, 300, 77), "Cancel", "sage")
			key(data[2], Rect2(p.x + 316, p.y + 170, 343, 77), data[3], "red", 24)
		"lost", "win", "signed":
			var lost := modal == "lost"
			var win := modal == "win"
			var p := book(
				"The village fell quiet" if lost else ("The freehold" if win else "Deed signed"), 816, 484, false
			)
			stamp("house" if lost else "hall", p.x + 103, p.y + 112, 190)
			var message := "The last resident has gone. Rewind to this morning and see who needs food, sleep or shelter."
			if win:
				message = (
					"Five winters and five wax seals. Your neighbours take the rent book out to the green and drop it on the bonfire. The land belongs to all %d of them now. You can stay as long as you like."
					% sim.s.people.size()
				)
			elif not lost:
				message = (
					"The parish clerk has inked the roll. You have earned %d of five seals. Open the parish book for the next terms."
					% sim.s.seals
				)
			lines(message, p.x + 216, p.y + 15, 538, 24, INK, 7)
			key("title", Rect2(p.x, p.y + 271, 302, 77), "Save & leave", "leaf")
			key(
				"rewind_yes" if lost else "close",
				Rect2(p.x + 321, p.y + 271, 438, 77),
				"Replay this morning" if lost else "Stay in the village",
				"oat",
				26
			)
