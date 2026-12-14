extends "res://game/theft.gd"
## Time, town accounts, building orders and the five-year lease.
const STEP = 0.2
const SEASONS = ["Spring", "Summer", "Autumn", "Winter"]
const REGIONS = ["Clover Vale", "The Fens", "High Tor"]
const LEVELS = ["Quiet", "Ordinary", "Harsh"]
const PRICES = {"food": 7, "wood": 5, "stone": 7, "grain": 6, "flour": 9, "flax": 8, "cloth": 14, "tools": 17}
const ORDERS = [
	["The abbey ovens", "flour", 12, "Abbey"],
	["A wedding feast", "food", 24, "Abbey"],
	["Slates for the priory", "stone", 22, "Abbey"],
	["Linen for the wards", "cloth", 9, "Abbey"],
	["The drovers’ coats", "cloth", 12, "Drovers"],
	["Wheelwrights’ order", "tools", 8, "Drovers"],
	["Feed for the oxen", "grain", 14, "Drovers"],
	["Fence the green", "wood", 22, "Drovers"],
	["Sailcloth", "flax", 14, "Wharf"],
	["New moorings", "wood", 24, "Wharf"],
	["Stone for the quay", "stone", 21, "Wharf"],
	["The shipwrights", "tools", 9, "Wharf"]
]
const FACTIONS = ["Abbey", "Drovers", "Wharf"]
const WORKS = [
	["Parish oven", "Each dawn the oven turns 2 flour into 7 food.", {"stone": 48, "wood": 26, "tools": 6}],
	["Village pump", "The pump supplies water to 18 extra villagers.", {"stone": 65, "wood": 22, "tools": 11}],
	["Wool fair", "Market sales earn 2 more coins per lot.", {"cloth": 42, "wood": 70, "coin": 80}],
	["Night school", "Each dawn one resident trains in a trade.", {"cloth": 50, "stone": 80, "coin": 120}],
	["Guildhall", "Receive a parcel of five tools every third dawn.", {"tools": 45, "stone": 140, "coin": 210}]
]
const DEEDS = [
	[
		"A roof and a loaf",
		"Put down roots. Feed the village through its first winter.",
		{"grain": 14, "food": 35, "wood": 36},
		10,
		2,
		1
	],
	[
		"A place to trade",
		"Fill orders at the market and keep a year’s wool in hand.",
		{"cloth": 22, "stone": 42, "coin": 65},
		15,
		9,
		2
	],
	[
		"Safe roads",
		"Protect the stores and invest in shared works.",
		{"tools": 24, "food": 64, "coin": 260},
		20,
		19,
		3
	],
	[
		"Borough rights",
		"Cover the cost of winter relief in the next valley.",
		{"cloth": 42, "flour": 42, "coin": 440},
		25,
		33,
		4
	],
	[
		"The freehold",
		"Buy out the last rent. The land will belong to its people.",
		{"tools": 38, "cloth": 54, "coin": 630},
		30,
		50,
		5
	]
]
const TALES = [
	["Honey in the hollow", "A beekeeper needs a stand of willow for his hives.", {"wood": 15}, {"food": 35}],
	[
		"A washout",
		"A rainstorm has taken a bridge downstream. The millers offer flour for stone.",
		{"stone": 24},
		{"flour": 30}
	],
	["Shearing day", "The shepherds will pay in wool if we feed their crew.", {"food": 24}, {"cloth": 16}],
	[
		"The tinker's cart",
		"A travelling tinker offers to mend every pot in the village.",
		{"coin": 18},
		{"tools": 15}
	],
	["The old kiln", "Help the potter fire a season of roof tiles.", {"wood": 30}, {"stone": 38}],
	[
		"Harvest supper",
		"The women of the village offer spinning lessons in return for bread.",
		{"flour": 14},
		{"flax": 30, "cloth": 8}
	],
	[
		"Toll road",
		"The abbey offers a purse for help mending the old track.",
		{"tools": 8, "stone": 12},
		{"coin": 56}
	],
	[
		"The long thaw",
		"A carter needs rough linen to pack a damaged wheel.",
		{"cloth": 10},
		{"wood": 40, "grain": 14}
	]
]


func start(seed_number: int, difficulty: int = 1, region: int = 0):
	init_land(seed_number, difficulty, region)
	s.merge(
		{
			"contracts": [],
			"standing": [0, 0, 0],
			"works": [],
			"seals": 0,
			"fulfilled": 0,
			"sold": 0,
			"season_offer": 0,
			"offer_used": false,
			"trade_left": 12,
			"peak": 6,
			"winter": 0,
			"last_dawn": [],
			"ended": false,
			"retired": false,
			"version": 1,
			"season_seed": rng.randi_range(0, 7)
		}
	)
	init_life()
	init_theft()
	new_orders()
	report("Six neighbours have taken a five-year lease.", s.hall)


func pack() -> Dictionary:
	s.random_state = rng.state
	return s


func load_state(save: Dictionary):
	s = save.duplicate(true)
	rng.seed = s.seed
	rng.state = s.random_state
	revision = -1
	_preview_key.clear()


func advance():
	if s.ended:
		return
	s.elapsed += STEP
	s.time += STEP
	if s.time >= DAY - 0.00001:
		s.time = 0.0
		s.day += 1
		dawn()
	tick_life(STEP)
	tick_theft(STEP)
	s.peak = maxi(s.peak, s.people.size())
	if s.people.is_empty():
		s.ended = true
		report("The last household has left the croft.", s.hall, "bad")


func dawn():
	cue("dawn")
	if s.day % 40 == 1:
		s.winter += 1
		report("Another winter behind us. Review your lease.", s.hall, "good")
	if (s.day - 1) % 10 == 0:
		if s.winter > 0:
			# Upkeep draws on real stock. Without rent the bailiff takes a day of market fees instead.
			var rent := mini(5, s.winter) * 8
			if s.seals < 5:
				if pay({"coin": rent}):
					report("%d coins paid in rent." % rent, s.hall)
				else:
					s.arrears = true
					report("Rent unpaid. Market closed for a day.", s.hall, "bad")
			var repair := {"wood": s.people.size(), "tools": ceili(s.people.size() / 4.0)}
			if not pay(repair):
				report("Roof repairs need wood and tools. The stores lost food to damp.", s.hall, "bad")
				pay({"food": total("food") / 5})
		s.season_offer = (s.season_seed + (s.day - 1) / 10) % TALES.size()
		s.offer_used = false
		report(SEASONS[season()] + " begins. A new notice on the green.", s.hall)
	var chances = [
		["fair", "fair", "fair", "rain", "rain"],
		["fair", "fair", "rain", "drought", "fair"],
		["fair", "rain", "fair", "rain", "frost"],
		["snow", "fair", "snow", "frost", "frost"]
	]
	s.weather = chances[season()][rng.randi_range(0, 4)]
	if (s.day - 1) % 5 == 0:
		new_orders()
	s.trade_left = 0 if s.get("arrears", false) else 12 + 4 * level("market")
	s.arrears = false
	if 0 in s.works and pay({"flour": 2}):
		give("food", 7)
	if 3 in s.works and not s.people.is_empty():
		var worker = s.people[rng.randi_range(0, s.people.size() - 1)]
		var j = rng.randi_range(0, 5)
		worker.skills[j] = mini(10, worker.skills[j] + 1)
	if 4 in s.works and s.day % 3 == 0:
		give("tools", 5)
	for i in 3:
		if s.standing[i] >= 4 and s.day % 3 == 0:
			give(["food", "cloth", "wood"][i], mini(12, 2 + s.standing[i] / 3))
	if s.day % 5 == 0:
		s.last_dawn.append([s.day, s.people.size(), total("food"), total("wood"), morale()])
		if s.last_dawn.size() > 9:
			s.last_dawn.pop_front()


func level(k: String) -> int:
	var high := 0
	for b in s.buildings.values():
		if b.k == k and b.done:
			high = maxi(high, b.lv)
	return high


func new_orders():
	s.contracts = []
	for i in 3:
		var index := 4 * i + rng.randi_range(0, 3)
		var term = ORDERS[index]
		var n := ceili(term[2] * (1.0 + minf(1.25, s.day / 150.0)))
		var value := ceili(n * PRICES[term[1]] * 0.24) + 5 + mini(s.standing[i], 10)
		s.contracts.append({"id": index, "qty": n, "pay": value, "done": false})


func fill_order(i: int) -> bool:
	var order = s.contracts[i]
	if not level("market") or order.done or raid_active():
		return false
	var what: String = ORDERS[order.id][1]
	if not pay({what: order.qty}):
		return false
	give("coin", order.pay)
	order.done = true
	s.fulfilled += 1
	s.standing[i] += 1
	cue("coin")
	report("%s paid %d coins." % [FACTIONS[i], order.pay], s.hall, "good")
	return true


func price(k: String, buy: bool) -> int:
	var base: int = PRICES[k]
	if k in ["food", "flour"] and season() == 3:
		base += 3
	if buy:
		return base + 3
	return mini(base + 1, floori(base * 0.58) + level("market") - 1 + (2 if 2 in s.works else 0))


func trade(k: String, buy: bool) -> bool:
	if not PRICES.has(k) or not level("market") or s.trade_left <= 0 or raid_active():
		return false
	var amt := price(k, buy)
	if not pay({"coin": amt} if buy else {k: 5}):
		return false
	give(k if buy else "coin", 5 if buy else amt)
	if not buy:
		s.sold += amt
	s.trade_left -= 1
	cue("coin")
	return true


func offer() -> bool:
	var e = TALES[s.season_offer]
	if raid_active() or s.offer_used or not pay(e[2]):
		return false
	for k in e[3]:
		give(k, e[3][k])
	s.offer_used = true
	report(e[0] + " • The neighbours sent their thanks.", s.hall, "good")
	cue("come")
	return true


func invest(i: int) -> bool:
	if raid_active() or i >= year() or i in s.works or not pay(WORKS[i][2]):
		return false
	s.works.append(i)
	cue("come")
	report(WORKS[i][0] + " opened to all.", s.hall, "good")
	return true


func conditions() -> Array:
	if s.seals >= DEEDS.size():
		return []
	var stage = DEEDS[s.seals]
	return [
		["Winters lived", s.winter, s.seals + 1],
		["Residents", s.people.size(), stage[3]],
		["Orders filled", s.fulfilled, stage[4]],
		["Public works", s.works.size(), stage[5]]
	]


func claim() -> bool:
	if raid_active() or s.seals >= DEEDS.size():
		return false
	for goal in conditions():
		if goal[1] < goal[2]:
			return false
	if not pay(DEEDS[s.seals][2]):
		return false
	s.seals += 1
	if s.seals == 5:
		s.retired = true
	cue("come")
	report("Lease signed • " + DEEDS[s.seals - 1][0], s.hall, "good")
	return true


func reason(k: String, p: int) -> String:
	var bank := false
	for q in footprint(k, p):
		if q < 0 or xy(q).x in [0, W - 1] or xy(q).y in [0, H - 1]:
			return "Leave the outer boundary clear."
		if anchor(q) != -1:
			return "There’s already a building here."
		if s.terrain[q] == "water":
			return "Choose dry ground."
		if k == "fishery":
			for t in neighbors(q):
				if s.terrain[t] == "water":
					bank = true
	if k == "fishery" and not bank:
		return "One side must touch the water."
	if raid_active():
		return "Building resumes after the raid."
	return ""


func place(k: String, p: int) -> bool:
	if not B.has(k) or k == "hall" or reason(k, p) != "" or not pay(B[k][2]):
		return false
	building(k, p, false, true)
	return true


func designate(p: int):
	if not s.nodes.has(p) or anchor(p) >= 0:
		return
	if s.orders.has(p):
		s.orders.erase(p)
	else:
		s.orders[p] = true


func upgrade_cost(p: int) -> Dictionary:
	var b = s.buildings[p]
	var n: int = b.lv
	var cost := {"wood": n * 7, "stone": n * 5}
	if b.k in ["wall", "gate", "hedge", "snare"]:
		cost = {"stone": 2 * n}
	elif b.k == "hall":
		cost = {"stone": n * 24, "wood": n * 24, "cloth": n * 4}
	if n == 2:
		cost.tools = 3
	return cost


func upgrade(p: int) -> bool:
	if not s.buildings.has(p) or raid_active():
		return false
	var b = s.buildings[p]
	if not b.done or b.lv >= 3 or b.k in ["road", "barn", "clinic"] or not pay(upgrade_cost(p)):
		return false
	b.lv += 1
	b.hp = 100.0
	cue("build")
	return true


func scrap(p: int) -> bool:
	if not s.buildings.has(p) or raid_active() or p == s.hall:
		return false
	var b = s.buildings[p]
	for k in GOODS:
		if b.store[k] > 0:
			give(k, b.store[k])
	for k in B[b.k][2]:
		var v: int = B[b.k][2][k]
		give(k, v / 2 if b.done else v)
	life_changed(p)
	erase_building(p)
	cue("tap")
	return true


func move_stores(p: int, q: int, k: String, amount: int) -> int:
	if amount <= 0 or k not in GOODS or raid_active() or p == q or p not in stores() or q not in stores():
		return 0
	var n: int = mini(amount, s.buildings[p].store[k])
	s.buildings[p].store[k] -= n
	give(k, n, q)
	return n


# Test the same route finder against jobs that are still on the drawing board.
func planned_route(extra: Array) -> Array:
	if raid_active():
		return raid_preview()
	for p in s.buildings:
		var b = s.buildings[p]
		if not b.done and b.k in ["gate", "wall"]:
			planned_blocks[p] = true
	for p in extra:
		planned_blocks[p] = true
	var answer := _trail_between(s.raid.entry, _targets(s.raid.k))
	planned_blocks.clear()
	return answer
