extends "res://game/land.gd"
## Every work cycle has a place and a worker. Production reaches the common
## inventory only after a carrier has found a route to a working store.
const JOBS = ["Build", "Gather", "Farm", "Supply", "Cook", "Craft"]
const NAMES = [
	"Edith",
	"Kit",
	"Alma",
	"Robin",
	"Ida",
	"Hugh",
	"Eli",
	"Ada",
	"Joss",
	"Mabel",
	"Nell",
	"Will",
	"Adaiah",
	"Clem",
	"May",
	"Barney",
	"Lydia",
	"John",
	"Aster",
	"Val",
	"Hazel",
	"Ivy",
	"Beth",
	"Thomas",
	"Finn",
	"Anna",
	"Grace",
	"Hal",
	"Clara",
	"Luke",
	"Frances",
	"Alice",
	"Isaac",
	"Jo",
	"Albert",
	"Bea",
	"Miles",
	"Ellen",
	"Tom",
	"Ned",
	"Mercy",
	"Hester",
	"Frederick",
	"Joe",
	"Dick",
	"Francis",
	"Dickon",
	"Jem",
	"Elin",
	"Daisy",
	"Ruth",
	"Winnie",
	"Peter",
	"Silas",
	"Pip",
	"Mary",
	"George",
	"Albertine",
	"Winifred",
	"Sam",
	"Dora",
	"Matty",
	"Henrietta",
	"Bert",
	"Anne",
	"Jasper",
	"Eliza",
	"Harry",
	"Ada May",
	"Jane",
	"Henry",
	"Sally"
]
const TRAITS = {
	"Steady": "Works 15% faster at any trade.",
	"Spry": "Walks 25% faster.",
	"Thrifty": "Eats a fifth less often.",
	"Quick study": "Learns trades twice as fast.",
	"Hearty": "Recovers health twice as fast.",
	"Light sleeper": "Needs less time in bed.",
	"Packhorse": "Gathers two extra items on each trip.",
	"Cheerful": "Keeps spirits high, gaining 10 mood.",
}
# Trade index, action text, productive seconds, inputs, output, units per batch.
const RECIPES = {
	"hall": [3, "Gleaning", 22.0, {}, "food", 2],
	"woodcut": [3, "Splitting logs", 18.0, {}, "wood", 4],
	"quarry": [3, "Cutting stone", 23.0, {}, "stone", 3],
	"fishery": [3, "Checking nets", 19.0, {}, "food", 3],
	"mill": [4, "Grinding grain", 15.0, {"grain": 4}, "flour", 4],
	"bakery": [4, "Baking bread", 17.0, {"flour": 3, "wood": 1}, "food", 9],
	"workshop": [5, "Making tools", 24.0, {"wood": 4, "stone": 2}, "tools", 2],
	"weaver": [5, "Weaving cloth", 20.0, {"flax": 3}, "cloth", 3],
}
const GATHERED = {"rock": "stone", "tree": "wood", "berry": "food"}
const TRADE_ACTS = ["build", "gather", "farm", "supply", "cook", "craft"]
const CROP_DAYS = {"field": 1.15, "orchard": 0.89}
const RECRUIT_LIMIT = 50


func init_life():
	s.people = []
	s.serial = 0
	s.regrowth = {}
	s.join = 0.0
	s.welcome = true
	s.coats = false
	s.warm = true
	s.tool_wear = 0.0
	s.limits = {
		"food": 240,
		"wood": 220,
		"stone": 180,
		"grain": 80,
		"flour": 80,
		"flax": 80,
		"cloth": 50,
		"tools": 50,
		"coin": 9999
	}
	s.produced = {}
	for k in GOODS:
		s.produced[k] = 0
	s.life_day = s.day
	for b in s.buildings.values():
		if b.k == "field":
			b.planted = b.growth > 0
			b.seeded = b.crop
	s.next_check = 0.0
	for i in 6:
		_add_person()
	_set_homes()
	_update_mood()


func trait_info(label: String) -> String:
	return TRAITS.get(label, "")


func labor(k: String) -> int:
	if CROP_DAYS.has(k):
		return 2
	if RECIPES.has(k):
		return RECIPES[k][0]
	return -1


func _capacity(p: int) -> int:
	if not s.buildings.has(p):
		return 0
	var b = s.buildings[p]
	if not b.done:
		return 0
	if b.k == "house":
		return 4 + 2 * (b.lv - 1)
	if b.k == "hall":
		return 6 + 2 * (b.lv - 1)
	return 0


func beds() -> int:
	var count := 0
	for p in s.buildings:
		count += _capacity(p)
	return count


func _service_capacity(k: String, base: int) -> int:
	var count := 0
	for b in s.buildings.values():
		if b.done and b.on and b.k == k:
			count += base + int(base / 2) * (b.lv - 1)
	return count


func wells() -> int:
	return _service_capacity("well", 12) + (18 if 1 in s.get("works", []) else 0)


func daily_food() -> int:
	var units := 0.0
	for v in s.people:
		units += 1.6 if v.trait == "Thrifty" else 2.0
	return ceili(units)


func heat_need() -> int:
	if season() != 3 and s.weather not in ["frost", "snow"]:
		return 0
	return ceili(s.people.size() / (6.0 if s.coats else 3.0))


func morale() -> int:
	var total_mood := 0.0
	for v in s.people:
		total_mood += v.mood
	return roundi(total_mood / maxi(1, s.people.size()))


func _set_homes():
	var rooms := []
	for p in s.buildings:
		if p == s.hall:
			continue
		for i in _capacity(p):
			rooms.append(p)
	for i in _capacity(s.hall):
		rooms.append(s.hall)
	for i in s.people.size():
		s.people[i].home = rooms[i] if i < rooms.size() else -1


func _add_person():
	var uid: int = s.serial
	s.serial += 1
	var label: String = NAMES[posmod(uid * 13 + s.seed, NAMES.size())]
	if uid >= NAMES.size():
		label += " " + str(1 + int(uid / NAMES.size()))
	var talent := posmod(uid * 5 + s.seed, JOBS.size())
	var skills := [0, 0, 0, 0, 0, 0]
	skills[talent] = 3
	skills[(talent + 2) % 6] = 1
	var trait_name: String = TRAITS.keys()[posmod(s.seed + uid * 3, TRAITS.size())]
	var origin: int = s.hall + W
	if uid < 6:
		origin = s.hall + [-W - 1, W - 1, 2, 2 * W, 1 - W, W + 2][uid]
	var start := Vector2(xy(origin))
	var v := {
		"id": uid,
		"name": label,
		"age": 18 + posmod(uid * 17 + s.seed, 31),
		"trait": trait_name,
		"friend": -1,
		"bond": 0,
		"grief": 0,
		"home": -1,
		"hunger": float(12 + posmod(uid * 13, 36)),
		"rest": float(96 - uid % 4 * 5),
		"health": 100.0,
		"mood": 75,
		"skills": skills,
		"practice": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
		"priority": [2, 2, 2, 2, 2, 2],
		"pos": start,
		"job": "Settling in",
		"act": "idle",
		"rate": 0.0,
		"target": -1,
		"route": [],
		"goal": -1,
		"revision": -1,
		"facing": 1,
		"walking": false,
		"sleeping": false,
		"load": "",
		"amount": 0,
		"duration": 0.0,
		"worked": 0.0,
		"wait": uid % 6 * 0.25,
		"meal_at": 0.0,
		"bed_at": 0.0,
		"leisure_until": 0.0
	}
	s.people.append(v)
	_pair_friends()


# Friends grow closer while sharing a roof or working nearby. The bond outlasts
# a change of house. A bereaved resident takes a few days before making a new one.
func _pair_friends():
	for v in s.people:
		if v.friend != -1 or v.grief > 0:
			continue
		var best = null
		var near := INF
		for other in s.people:
			if other.id == v.id or other.friend != -1 or other.grief > 0:
				continue
			var d: float = v.pos.distance_squared_to(other.pos)
			if d < near:
				near = d
				best = other
		if best:
			v.friend = best.id
			best.friend = v.id
			v.bond = 15
			best.bond = 15


func _new_day():
	s.life_day = s.day
	var winter := season() == 3
	if not winter:
		s.coats = false
	elif not s.coats and not s.people.is_empty() and pay({"cloth": ceili(s.people.size() / 2.0)}):
		s.coats = true
		report("Winter coats are out. The hearths use half as much wood.", s.hall, "good")
	var heat := heat_need()
	s.warm = heat == 0 or pay({"wood": heat})
	if not s.warm:
		report("Cold hearths. Set aside %d wood by tomorrow morning." % heat, s.hall, "bad")
	_set_homes()
	for v in s.people:
		if (s.day - 1) % 40 == 0:
			v.age += 1
		v.grief = maxi(0, v.grief - 1)
		for friend in s.people:
			if friend.id == v.friend:
				var close: bool = friend.home == v.home or v.pos.distance_to(friend.pos) < 6
				v.bond = mini(100, v.bond + (6 if close else 2))
				break
	_pair_friends()
	_update_mood()
	var pop: int = s.people.size()
	if pop == 0 or not s.welcome or pop >= RECRUIT_LIMIT:
		return
	if beds() <= pop or wells() <= pop or total("food") < 6 * pop or morale() < 65 or not s.warm:
		return
	s.join += 20 + clampi(morale() - 70, 0, 25) * 0.5
	if s.join >= 100:
		s.join = 0.0
		_add_person()
		_set_homes()
		report("%s has come to stay." % s.people.back().name, s.hall, "good")
		cue("come")


func _update_mood():
	var clean: bool = wells() >= s.people.size()
	var clinic := _service_capacity("clinic", 10)
	var food := total("food")
	var tools := total("tools")
	var crowded: bool = beds() < s.people.size()
	var fields := []
	for p in s.buildings:
		var b = s.buildings[p]
		if b.k in CROP_DAYS and b.done and b.on:
			fields.append(p)
	s.crops = fields
	s.clean = clean
	s.clinic = clampf(float(clinic) / maxi(1, s.people.size()), 0.0, 1.0)
	s.equipped = tools > 0
	for v in s.people:
		var mood := 75
		if v.home < 0:
			mood -= 24
		elif v.home != s.hall:
			mood += 5
		if crowded:
			mood -= 3
		if not s.warm:
			mood -= 20
		if not clean:
			mood -= 10
		if food < s.people.size() * 2:
			mood -= 8
		if v.hunger > 72:
			mood -= roundi((v.hunger - 72) * 1.15)
		if v.rest < 24:
			mood -= 12
		mood -= roundi((100 - v.health) * 0.22)
		mood += 10 if v.trait == "Cheerful" else 0
		mood += int(v.bond / 10)
		mood -= v.grief * 5
		v.mood = clampi(mood, 0, 100)


func _remove_person(v: Dictionary):
	for other in s.people:
		if other.friend == v.id:
			other.friend = -1
			other.bond = 0
			other.grief = 3
	_idle(v)
	report("%s died of hardship." % v.name, _at(v), "bad")
	cue("gone")
	s.people.erase(v)
	_set_homes()


func _needs(v: Dictionary, dt: float):
	v.hunger = minf(100.0, v.hunger + dt * 96.0 / DAY * (0.8 if v.trait == "Thrifty" else 1.0))
	if not v.sleeping:
		v.rest = maxf(0.0, v.rest - dt * 0.55)
	var harm := 0.0
	if v.hunger >= 99.9:
		harm += 40.0
	if not s.warm:
		harm += 18.0
	if v.home == -1 and night():
		harm += 18.0
	if v.rest <= 0:
		harm += 12.0
	if not s.clean:
		harm += 4.0
	if harm > 0:
		harm *= 1.0 - 0.25 * s.clinic
	elif v.hunger < 85:
		harm = -(8.0 + 18.0 * s.clinic) * (2 if v.trait == "Hearty" else 1)
	v.health = clampf(v.health - harm * dt / DAY, 0, 100)


# The address used in orders is the north-west corner. Walk to the front door
# instead, so the resident stands on the ground and not on top of the roof.
func _door(p: int) -> int:
	if s.buildings.has(p):
		match size_of(s.buildings[p].k):
			2:
				return p + W
			3:
				return p + W * 2 + 1
	return p


func _at(v: Dictionary) -> int:
	return cell(Vector2i(v.pos.round()))


func _idle(v: Dictionary, wait := 0.0):
	if v.act == "watch" and s.buildings.has(v.target):
		s.buildings[v.target].manned = false
	if v.act in TRADE_ACTS and s.buildings.has(v.target):
		s.buildings[v.target].busy = false
	v.job = "Off duty"
	v.act = "idle"
	v.rate = 0.0
	v.target = -1
	v.route = []
	v.walking = false
	v.sleeping = false
	v.worked = 0.0
	v.duration = 0.0
	v.wait = wait
	v.leisure_until = 0.0


func _plan(v: Dictionary, p: int) -> bool:
	var point := _at(v)
	var path := route(point, p)
	if point != p and path.is_empty():
		return false
	# Rejoin the tile centre before changing direction when interrupted.
	if v.pos.distance_squared_to(Vector2(xy(point))) > 0.0025:
		path.push_front(point)
	v.route = path
	v.goal = p
	v.revision = s.rev
	v.walking = not path.is_empty()
	return true


func _walk(v: Dictionary, dt: float):
	if v.revision != s.rev and not _plan(v, v.goal):
		_idle(v)
		return
	if v.route.is_empty():
		v.walking = false
		return
	var q: int = v.route[0]
	var r := anchor(q)
	var road: bool = r >= 0 and s.buildings[r].k == "road" and s.buildings[r].done
	var pace := 2.35 if road else 1.7
	if v.trait == "Spry":
		pace *= 1.25
	if v.health < 30:
		pace *= 0.75
	if v.rest <= 0:
		pace *= 0.75
	var toward := Vector2(xy(q))
	var x: float = toward.x - v.pos.x
	if absf(x) > 0.01:
		v.facing = signi(roundi(x * 100))
	v.pos = v.pos.move_toward(toward, pace * dt)
	if v.pos == toward:
		v.route.pop_front()
	v.walking = not v.route.is_empty()


func _task(v: Dictionary, act: String, descr: String, p: int, seconds: float):
	v.act = act
	v.job = descr
	v.target = p
	v.duration = seconds
	v.worked = 0.0
	v.wait = 0.0
	v.rate = 0.0


func _store_trip(v: Dictionary, meal: bool) -> bool:
	var candidates := stores()
	var here := _at(v)
	candidates.sort_custom(func(a, b): return dist(_door(a), here) < dist(_door(b), here))
	var emergency: bool = meal and total("food") == 0 and v.hunger >= 82
	for p in candidates:
		var b = s.buildings[p]
		if meal:
			if b.store["grain" if emergency else "food"] <= 0:
				continue
		elif p != s.hall and not b.on:
			continue
		if not _plan(v, _door(p)):
			continue
		if meal:
			_task(v, "eat", "Eating porridge" if emergency else "Taking a meal", p, 3.0)
		else:
			_task(v, "haul", "Hauling " + v.load, p, 0.6)
		return true
	return false


func _sleep_trip(v: Dictionary) -> bool:
	var target: int = v.home if v.home >= 0 else s.hall
	if _plan(v, _door(target)):
		_task(v, "sleep", "Going to bed" if v.home >= 0 else "Camping out", target, 0.0)
		return true
	if v.rest <= 1.0:
		_plan(v, _at(v))
		_task(v, "sleep", "Camping out", _at(v), 0.0)
		return true
	return false


func _personal_task(v: Dictionary, dt: float):
	if v.act == "sleep":
		v.sleeping = true
		var sheltered: bool = v.home >= 0 and v.home == v.target
		v.job = "Sleeping" if sheltered else "Camping out"
		var rate := 2.3 if sheltered else 1.25
		if v.trait == "Light sleeper":
			rate *= 1.3
		v.rest = minf(100.0, v.rest + dt * rate)
		v.rate = v.rest / 100.0
		if v.rest >= 100 or v.hunger >= 98:
			_idle(v)
			v.bed_at = s.elapsed + 3.0
		return
	if not s.buildings.has(v.target):
		_idle(v)
		return
	var b = s.buildings[v.target]
	if not b.done or b.k not in ["hall", "barn"]:
		_idle(v)
		return
	v.worked += dt
	v.rate = minf(1.0, v.worked / v.duration)
	if v.rate < 1:
		return
	if v.act == "haul":
		if v.target == s.hall or b.on:
			give(v.load, v.amount, v.target)
			s.produced[v.load] += v.amount
			v.amount = 0
			v.load = ""
	elif b.store.food > 0:
		b.store.food -= 1
		v.hunger = maxf(0, v.hunger - 48.0)
	elif v.hunger >= 82 and b.store.grain > 0:
		b.store.grain -= 1
		v.hunger = maxf(0, v.hunger - 26.0)
	_idle(v)


func choose_crop(p: int):
	var b = s.buildings[p]
	if b.has("after_harvest"):
		b.erase("after_harvest")
		return
	var other := "flax" if b.crop == "grain" else "grain"
	if b.growth > 0:
		b.after_harvest = other
	else:
		if b.done:
			life_changed(p)
		b.crop = other
		b.tended = 0.0


func _grow(dt: float):
	if season() == 3:
		return
	var moisture := 1.0
	match s.weather:
		"rain":
			moisture = 1.3
		"drought":
			moisture = 0.80 if s.clean else 0.45
		"frost", "snow":
			moisture = 0.40
	for p in s.crops:
		var b = s.buildings.get(p)
		if not b or not b.done or not b.on or b.k not in CROP_DAYS:
			continue
		if not b.has("planted"):
			b.planted = b.growth > 0
		if b.planted and b.get("seeded", b.crop) != b.crop:
			b.planted = false
			b.growth = 0.0
			b.tended = 0.0
		if b.planted and b.growth < 1:
			b.growth = minf(1.0, b.growth + dt * moisture / (CROP_DAYS[b.k] * DAY))


func _ripe_berries():
	if season() == 3:
		return
	for p in s.regrowth.keys():
		if s.regrowth[p] <= s.day:
			if anchor(p) == -1 and not s.nodes.has(p):
				s.nodes[p] = {"k": "berry", "n": 6}
			s.regrowth.erase(p)


func _crop_key(b: Dictionary) -> String:
	return "food" if b.k == "orchard" else b.crop


func _offer(v: Dictionary, jobs: Array, p: int, trade: int, score: float, extra := false):
	var rank: int = v.priority[trade]
	if rank <= 0:
		return
	var weight: float = score + (rank - 2) * 85 + v.skills[trade] * 1.5
	weight -= 0.8 * dist(_at(v), p)
	jobs.append([weight, p, trade, extra])


func _choose_work(v: Dictionary) -> bool:
	# Assign one person per workplace. Workers can have off, low, ordinary
	# and preferred trades. Nearby work beats a long commute at equal priority.
	var taken := {}
	var berry_pickers := 0
	for other in s.people:
		if other.act in TRADE_ACTS:
			taken[other.target] = true
			if other.act == "gather" and not s.orders.has(other.target):
				berry_pickers += 1
	var jobs := []
	var stock := {}
	for k in GOODS:
		stock[k] = 0
	for p in stores():
		for k in GOODS:
			stock[k] += s.buildings[p].store[k]
	var short: bool = stock.food < s.people.size() * 4
	for p in s.buildings:
		if taken.has(p):
			continue
		var b = s.buildings[p]
		if not b.on:
			continue
		if not b.done:
			if b.has("clearing"):
				continue
			_offer(v, jobs, p, 0, 115 if b.get("rush", false) else 83)
			continue
		if b.k in CROP_DAYS:
			var crop := _crop_key(b)
			# Finish one last harvest even if storage hit its target.
			if stock[crop] >= s.limits[crop] and not b.has("after_harvest"):
				continue
			if b.growth >= 1:
				_offer(v, jobs, p, 2, 92)
			elif not b.get("planted", false) and season() != 3:
				_offer(v, jobs, p, 2, 68)
		elif b.k in RECIPES:
			var r = RECIPES[b.k]
			if stock[r[4]] >= s.limits[r[4]]:
				continue
			var ready := true
			for key in r[3]:
				if stock[key] < r[3][key]:
					ready = false
			if not ready:
				continue
			var score := 41.0
			match b.k:
				"bakery":
					score = 86 if short else 62
				"mill":
					score = 69 if short else 57
				"hall":
					score = 54 if short else 21
				"fishery":
					score = 80 if short else 61
				"woodcut":
					score = 73 if stock.wood < 25 else 43
				"quarry":
					score = 63 if stock.stone < 20 else 43
				"workshop":
					score = 61 if stock.tools < 6 else 38
				"weaver":
					score = 56 if stock.cloth < s.people.size() else 43
			_offer(v, jobs, p, r[0], score)
	for p in s.orders:
		if s.nodes.has(p) and not taken.has(p):
			var site := anchor(p)
			var priority := 76
			if site >= 0:
				priority = 115 if s.buildings[site].get("rush", false) else 85
			_offer(v, jobs, p, 1, priority)
	if (
		v.priority[1] > 0
		and berry_pickers < 2
		and season() != 3
		and stock.food < mini(60, mini(s.limits.food, s.people.size() * 6))
	):
		for p in s.nodes:
			if s.nodes[p].k == "berry" and not s.orders.has(p) and not taken.has(p):
				_offer(v, jobs, p, 1, 88 if short else 53, true)
	jobs.sort_custom(func(a, b): return a[0] > b[0])
	for j in jobs:
		var p: int = j[1]
		var trade: int = j[2]
		if trade == 0 and s.buildings[p].k == "wall":
			var q := neighbors(p)
			var here := _at(v)
			q.sort_custom(func(a, b): return dist(a, here) < dist(b, here))
			var ok := false
			for place in q:
				if passable(place) and _plan(v, place):
					ok = true
					break
			if not ok:
				continue
		else:
			var goal := _door(p)
			if not _plan(v, goal):
				continue
		match trade:
			0:
				var b = s.buildings[p]
				_task(v, "build", "Building " + B[b.k][0].to_lower(), p, B[b.k][3])
				v.worked = b.work
			1:
				var node = s.nodes[p]
				var task: String = {"berry": "Picking berries", "tree": "Felling timber", "rock": "Breaking rock"}[
					node.k
				]
				_task(v, "gather", task, p, 5.0 if node.k == "berry" else 8.0)
				v.automatic = j[3]
			2:
				var b = s.buildings[p]
				var crop := _crop_key(b)
				var ripe: bool = b.growth >= 1
				var desc := (
					("Picking fruit" if ripe else "Tending trees")
					if b.k == "orchard"
					else (("Harvesting " if ripe else "Sowing ") + crop)
				)
				_task(v, "farm", desc, p, 10.0 if ripe else 7.0)
				v.worked = b.get("tended", 0.0)
				v.ripe = ripe
				v.crop = crop
			_:
				var b = s.buildings[p]
				var r = RECIPES[b.k]
				_task(v, TRADE_ACTS[trade], r[1], p, r[2])
				v.worked = b.get("tended", 0.0)
		if trade != 1:
			v.site = s.buildings[p].k
		v.trade = trade
		return true
	return false


func life_changed(p: int):
	for v in s.people:
		if v.target == p:
			_idle(v)
	if s.buildings.has(p):
		s.buildings[p].busy = false
		if s.buildings[p].k in ["bell", "lantern"]:
			s.buildings[p].manned = false
			s.buildings[p].watch_retry = 0.0
	s.next_check = 0.0


func _take(v: Dictionary, k: String, n: int):
	v.load = k
	v.amount = n
	_idle(v)
	if not _store_trip(v, false):
		v.job = "No way to storage"
		v.wait = 3.0


func _learn(v: Dictionary):
	var i: int = v.trade
	var multiplier := 2 if v.trait == "Quick study" else 1
	v.practice[i] += v.duration * multiplier
	var required: float = 60 + v.skills[i] * 35
	if v.practice[i] >= required and v.skills[i] < 10:
		v.practice[i] -= required
		v.skills[i] += 1
	if s.equipped and i in [0, 1, 2, 3]:
		s.tool_wear += v.duration
		if s.tool_wear >= 260.0:
			s.tool_wear = 0.0
			pay({"tools": 1})


func _work(v: Dictionary, dt: float):
	var p: int = v.target
	var b = null if v.act == "gather" else s.buildings.get(p)
	if v.act == "gather":
		if not s.nodes.has(p) or (not v.automatic and not s.orders.has(p)):
			_idle(v)
			return
	elif not b or not b.on or b.k != v.site or (not b.done) != (v.act == "build"):
		_idle(v)
		return
	elif v.act == "farm" and (v.crop != _crop_key(b) or (season() == 3 and not v.ripe)):
		_idle(v)
		return
	if b:
		b.busy = true
	var pace: float = 1.0 + 0.06 * v.skills[v.trade]
	if s.equipped and v.trade in [0, 1, 2, 3]:
		pace *= 1.15
	if v.trait == "Steady":
		pace *= 1.15
	if v.rest < 20 or v.hunger > 82:
		pace *= 0.75
	if v.health < 50:
		pace *= 0.75
	if v.mood >= 85:
		pace *= 1.08
	elif v.mood < 40:
		pace *= 0.85
	if b and b.done:
		pace *= 1.0 + 0.2 * (b.lv - 1)
	v.worked += dt * pace
	v.rate = minf(1.0, v.worked / maxf(0.01, v.duration))
	if v.act == "build":
		b.work = minf(v.worked, v.duration)
	elif b:
		b.tended = v.worked
	if v.rate < 1:
		return
	if b:
		b.tended = 0.0
	match v.act:
		"build":
			_learn(v)
			finish(p)
			if b.k == "wall":
				# A passing neighbour may be halfway across the site when its
				# last post goes up. Step them clear on the builder's side.
				for other in s.people:
					if _at(other) == p:
						other.pos = Vector2(xy(v.goal))
						other.revision = -1
			_idle(v)
		"gather":
			var node = s.nodes[p]
			var k: String = GATHERED[node.k]
			var n := mini(node.n, 7 if v.trait == "Packhorse" else 5)
			node.n -= n
			if node.n <= 0:
				if node.k == "berry":
					s.regrowth[p] = s.day + 8
				s.nodes.erase(p)
				s.orders.erase(p)
				var site := anchor(p)
				if site >= 0 and s.buildings[site].has("clearing"):
					var plan = s.buildings[site]
					plan.clearing.erase(p)
					if plan.clearing.is_empty():
						plan.erase("clearing")
			_learn(v)
			_take(v, k, n)
		"farm":
			_learn(v)
			if not v.ripe:
				b.planted = true
				b.seeded = b.crop
				b.growth = 0.001
				_idle(v)
			else:
				b.planted = false
				b.growth = 0.0
				if b.has("after_harvest"):
					b.crop = b.after_harvest
					b.erase("after_harvest")
				var yield_base: int = {"food": 10, "grain": 12, "flax": 7}[v.crop]
				cue("harvest")
				_take(v, v.crop, roundi(yield_base * (1.0 + 0.25 * (b.lv - 1))))
		_:
			var recipe = RECIPES[b.k]
			if not pay(recipe[3]):
				_idle(v)
				return
			_learn(v)
			var n: int = recipe[5]
			if season() == 3 and b.k in ["hall", "fishery"]:
				n -= 1
			_take(v, recipe[4], n)


# People stay on call during spare time. Drop in on neighbours, lend a hand
# at a cottage or walk the lane. These visits never claim a production slot.
func _leisure(v: Dictionary, dt: float):
	if v.walking:
		_walk(v, dt)
		return
	if v.leisure_until > s.elapsed:
		if v.get("visit", -1) >= 0 and v.visit == v.friend:
			for friend in s.people:
				if friend.id == v.visit and v.pos.distance_to(friend.pos) < 2.5:
					v.bond = mini(100, v.bond + 1)
					friend.bond = v.bond
					v.visit = -1
					break
		return
	v.leisure_until = s.elapsed + 11 + posmod(v.id * 11 + int(s.elapsed), 14)
	v.visit = -1
	var pin: int = v.home
	var what := "Mending clothes"
	# Keep rest stops near home, especially in bad weather.
	if v.health < 85 and s.clinic > 0:
		for p in s.buildings:
			var b = s.buildings[p]
			if b.k == "clinic" and b.done and b.on:
				pin = p
				what = "At the infirmary"
				break
	elif night() or s.weather in ["rain", "snow"]:
		what = "Tending the hearth" if s.warm else "Huddling indoors"
	elif v.friend >= 0 and posmod(v.id + int(s.elapsed / 15), 4) == 1:
		for other in s.people:
			if other.id == v.friend:
				pin = _at(other)
				what = "Visiting " + other.name
				v.visit = other.id
				break
	else:
		var places: Array = []
		for p in s.buildings:
			var b = s.buildings[p]
			if b.done and b.k in ["road", "hall", "house", "market", "well", "orchard"] and dist(s.hall, p) < 13:
				places.append(p)
		if not places.is_empty():
			pin = places[posmod(31 * v.id + int(s.elapsed / 10), places.size())]
			what = {
				"road": "Taking a stroll",
				"hall": "Sharing news",
				"house": "Helping neighbours",
				"market": "Browsing stalls",
				"well": "Drawing water",
				"orchard": "Walking the orchard"
			}[s.buildings[pin].k]
	if not inside(pin):
		pin = s.hall
	var choices := neighbors(_door(pin))
	var first := posmod(v.id + int(s.elapsed / 10), choices.size())
	for idx in choices.size():
		var q: int = choices[(first + idx) % choices.size()]
		if anchor(q) >= 0 and _door(anchor(q)) != q:
			continue
		if _plan(v, q):
			v.job = what
			return
	v.job = "Resting"


func _watch_needed() -> bool:
	return s.has("raid") and (s.raid.get("warned", false) or s.raid.get("active", false))


func _watch_post(b: Dictionary) -> bool:
	return b.done and b.on and b.get("staff", false) and b.k in ["bell", "lantern"]


# Assign before ordinary job selection so the most experienced free crafter
# answers the warning. A walking resident reserves the post, but provides no
# bonus until reaching it. During an incursion, save partial job progress at
# the workplace if nobody is off duty. Never abandon a load or a meal.
func _call_watch():
	var reserved := {}
	for v in s.people:
		if v.act == "watch":
			reserved[v.target] = true
	for p in s.buildings:
		var b = s.buildings[p]
		if not _watch_post(b) or reserved.has(p):
			continue
		b.manned = false
		if b.get("watch_rev", -1) == s.rev and b.get("watch_retry", 0.0) > s.elapsed:
			continue
		var candidates := []
		for v in s.people:
			if v.priority[5] == 0 or v.amount > 0 or v.hunger >= 76 or v.rest < 22 or v.health < 45:
				continue
			var free: bool = v.act == "idle"
			if not free and (not s.raid.get("active", false) or v.act not in TRADE_ACTS or v.rate >= 0.8):
				continue
			var rank: int = (10000 if free else 0) + 300 * v.skills[5] + 85 * v.priority[5] - dist(_at(v), p)
			candidates.append([rank, v])
		candidates.sort_custom(func(a, best): return a[0] > best[0])
		for entry in candidates:
			var v = entry[1]
			if not _plan(v, p):
				continue
			if v.act in TRADE_ACTS and s.buildings.has(v.target):
				s.buildings[v.target].busy = false
			_task(v, "watch", "Heading to " + B[b.k][0].to_lower(), p, 0.0)
			reserved[p] = true
			break
		if not candidates.is_empty() and not reserved.has(p):
			# A sealed district does not need every route retried every tick.
			b.watch_retry = s.elapsed + 2.0
			b.watch_rev = s.rev


func _stand_watch(v: Dictionary, dt: float):
	var post = s.buildings.get(v.target)
	if (
		not post
		or not _watch_needed()
		or not _watch_post(post)
		or v.priority[5] == 0
		or v.hunger >= 90
		or v.rest <= 12
		or v.health < 40
	):
		_idle(v)
		return
	if v.walking:
		_walk(v, dt)
		if v.act != "watch" or v.walking:
			return
	if _at(v) != v.target:
		_idle(v)
		return
	post.manned = true
	v.job = "Ringing the bell" if post.k == "bell" else "Keeping watch"


func _worker(v: Dictionary, dt: float):
	_needs(v, dt)
	if v.health <= 0:
		return
	if v.act == "watch":
		_stand_watch(v, dt)
		return
	if v.act in TRADE_ACTS:
		var disabled: bool = v.priority[v.trade] == 0
		if disabled or v.rest <= 5 and s.elapsed >= v.bed_at:
			_idle(v)
		elif v.hunger >= 90 and s.elapsed >= v.meal_at:
			var old_target: int = v.target
			if _store_trip(v, true):
				if s.buildings.has(old_target):
					s.buildings[old_target].busy = false
				return
			v.meal_at = s.elapsed + 6.0
	if v.act == "idle":
		v.wait -= dt
		if v.wait > 0:
			if v.amount == 0 and v.leisure_until > 0:
				_leisure(v, dt)
			return
		if v.hunger >= 51 and s.elapsed >= v.meal_at:
			if _store_trip(v, true):
				return
			v.meal_at = s.elapsed + 6.0
		if (v.rest <= 12 or night() and v.rest < 42) and s.elapsed >= v.bed_at:
			if _sleep_trip(v):
				return
			v.bed_at = s.elapsed + 5.0
		if v.amount > 0:
			if not _store_trip(v, false):
				v.job = "No way to storage"
				v.wait = 3.0
			return
		if not _choose_work(v):
			_leisure(v, dt)
			v.wait = 3.0 + 0.2 * (v.id % 6)
		return
	if v.walking:
		_walk(v, dt)
	elif v.act in TRADE_ACTS:
		_work(v, dt)
	else:
		_personal_task(v, dt)


func tick_life(dt: float):
	if s.life_day != s.day:
		_ripe_berries()
		_new_day()
	if s.elapsed >= s.next_check:
		_set_homes()
		_update_mood()
		s.next_check = s.elapsed + 3.0
	_grow(dt)
	if _watch_needed():
		_call_watch()
	var dead := []
	for v in s.people:
		_worker(v, dt)
		if v.health <= 0:
			dead.append(v)
	for v in dead:
		_remove_person(v)
