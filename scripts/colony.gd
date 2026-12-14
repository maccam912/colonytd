extends RefCounted
## Isolated settlement model. Only s is persistent. Every night can be rewound
## to the dawn ledger, including all purchases made since that dawn.
const A = preload("res://scripts/almanac.gd")
const Chart = preload("res://scripts/chart.gd")

var s: Dictionary
var map: Dictionary
var isle: Array
var rule: String
var lamp: int
var paths: Array
var perks: Array
var goal: int
var tiles: Dictionary


func start(i: int, ranks: Array, difficulty := 1):
	s = {
		"id": i,
		"night": 1,
		"phase": "day",
		"ranks": ranks.duplicate(),
		"difficulty": difficulty,
		"stock": [52 + 6 * ranks[0], 24 + 4 * ranks[1], 18 + 8 * ranks[2], 2 * ranks[6]],
		"pop": 5 + ranks[4],
		"town": {},
		"learn": [],
		"morale": 80,
		"hp": 20 + 2 * ranks[3],
		"today": 0,
		"trades": 0,
		"loss": 0,
		"boat": -1,
		"eta": 0,
		"away": [],
		"skills": {},
		"bonus": [0, 0, 0, 0],
		"beds": 0,
		"power": 1.0,
		"sight": 0.0,
		"cool": 0.0,
		"heal": 0,
		"light": 0,
		"event": -1,
		"decisions": [],
		"harvest": "",
		"kills": 0,
		"endless": false
	}
	setup()
	s.town[lamp] = structure("lamp")
	if rule == "shelter":
		give([14, 6, 5, 0])
	if difficulty == 0:
		give([18, 10, 12, 4])
	var wood := -1
	var place := -1
	for p in tiles:
		if valid("wood", p) and p % 13 >= 7 and (wood == -1 or (near(p, "fir") and not near(wood, "fir"))):
			wood = p
	s.town[wood] = structure("wood")
	crew(wood, 1)
	for p in tiles:
		if valid("fish", p) and (place == -1 or p % 13 > place % 13):
			place = p
	s.town[place] = structure("fish")
	crew(place, 1)


func setup():
	map = Chart.MAPS[s.id]
	paths = map.paths
	isle = A.ISLES[s.id]
	rule = isle[2]
	goal = isle[1]
	lamp = paths[0][-1]
	perks = s.ranks
	tiles = {}
	for k in map.tiles:
		tiles[int(k)] = map.tiles[k]


func restore(data: Dictionary):
	s = data.duplicate(true)
	setup()


func structure(k):
	return {
		"k": k, "who": -1, "lv": 1, "crew": 0, "xp": 0, "target": 0, "focus": 0, "spent": A.BUILD[k][1].duplicate()
	}


static func xy(p: int) -> Vector2:
	return Vector2(p % 13, floori(p / 13.0))


func near(p: int, kind: String) -> bool:
	for delta in [-14, -13, -12, -1, 1, 12, 13, 14]:
		var q: int = p + delta
		if abs(q % 13 - p % 13) > 1:
			continue
		if tiles.get(q) == kind or (s.town.has(q) and s.town[q].k == kind):
			return true
	return false


func max_hp() -> int:
	return 20 + 2 * perks[3] + (s.town[lamp].lv - 1) * 6 + s.light


func beds() -> int:
	var cap: int = 5 + perks[4] + s.beds + (s.town[lamp].lv - 1) * 2
	for b in s.town.values():
		if b.k == "house":
			cap += 3 * b.lv
	return mini(36, cap)


func idle() -> int:
	var n: int = s.pop - s.away.size()
	for b in s.town.values():
		n -= b.crew
	return n


func valid(k: String, p: int) -> bool:
	return not s.town.has(p) and (tiles.get(p) == "shore" or (tiles.get(p) == "land" and k != "fish"))


func can_pay(cost: Array) -> bool:
	for i in 4:
		if cost[i] > s.stock[i]:
			return false
	return true


func give(cost: Array, signum := 1):
	for i in 4:
		s.stock[i] += cost[i] * signum


func build(k: String, p: int) -> bool:
	if s.phase != "day" or k == "lamp" or not valid(k, p) or not can_pay(A.BUILD[k][1]):
		return false
	give(A.BUILD[k][1], -1)
	var b = structure(k)
	s.town[p] = b
	if k in A.JOBS or k in A.TOWERS:
		crew(p, 1)
	return true


func price(b: Dictionary) -> Array:
	if b.k == "lamp":
		return [20, 18, 0, 3] if b.lv == 1 else [32, 32, 0, 9]
	var cost: Array = A.BUILD[b.k][1].duplicate()
	for j in 2:
		cost[j] = ceili(cost[j] * (0.95 if b.lv == 1 else 1.5))
	if b.lv == 2:
		cost[3] += 2
	return cost


func upgrade(p: int, focus := 0) -> bool:
	var b = s.town[p]
	var cost := price(b)
	if s.phase != "day" or b.lv >= 3 or not can_pay(cost):
		return false
	give(cost, -1)
	for j in 4:
		b.spent[j] += cost[j]
	b.lv += 1
	if b.lv == 3:
		b.focus = focus
	if p == lamp:
		s.hp += 6
	return true


func salvage(p: int) -> Array:
	var v: Array = s.town[p].spent.duplicate()
	for j in 4:
		v[j] = floori(v[j] * 0.8)
	return v


func sell(p: int) -> bool:
	if s.phase != "day" or p == lamp or not s.town.has(p):
		return false
	if s.town[p].k == "house":
		var capacity: int = 5 + perks[4] + s.beds + (s.town[lamp].lv - 1) * 2
		for q in s.town:
			if q != p and s.town[q].k == "house":
				capacity += 3 * s.town[q].lv
		if capacity < s.pop:
			return false
	give(salvage(p))
	s.town.erase(p)
	return true


func crew(p: int, change: int) -> bool:
	var b = s.town[p]
	if s.phase != "day" or (b.k not in A.TOWERS and b.k not in A.JOBS):
		return false
	if change > idle() or b.crew + change > 1 or b.crew + change < 0:
		return false
	if change < 0:
		put_worker(p, -1)
		return true
	put_worker(p, best_available(b.k))
	return true


func best_available(k: String) -> int:
	var best := -1
	for i in s.pop:
		if station(i) != -1:
			continue
		if best == -1 or skill(i, k) > skill(best, k):
			best = i
	return best


func preview(k: String) -> Dictionary:
	var b = structure(k)
	if k in A.TOWERS or k in A.JOBS:
		b.who = best_available(k)
		b.crew = 1 if b.who >= 0 else 0
		b.xp = skill(b.who, k)
	return b


# Keepers learn three trades. Experience stays with them through a change of post.
static func craft(k: String) -> int:
	if k in A.TOWERS:
		return 0
	if k in ["wood", "stone", "school"]:
		return 1
	return 2


func nick(i: int) -> String:
	return A.NAMES[(i + s.id * 5) % A.NAMES.size()]


func station(i: int) -> int:
	if i in s.away:
		return -2
	for p in s.town:
		if s.town[p].who == i:
			return p
	return -1


func skill(i: int, k: String) -> int:
	return s.skills.get(i, [0, 0, 0])[craft(k)]


func put_worker(p: int, i: int):
	var b = s.town[p]
	b.who = i
	b.crew = 1 if i >= 0 else 0
	b.xp = skill(i, b.k)


func assign(p: int, i: int):
	if s.phase != "day" or i < 0 or i >= s.pop or not s.town.has(p):
		return
	if s.town[p].k not in A.JOBS + A.TOWERS:
		return
	var q := station(i)
	if q == -2:
		return
	if q != -1:
		put_worker(q, s.town[p].who)
	put_worker(p, i)


func study(i: int) -> bool:
	var amount: int = A.TECH[i][1]
	if s.phase != "day" or i in s.learn or s.stock[3] < amount:
		return false
	s.stock[3] -= amount
	s.learn.append(i)
	return true


func repair() -> bool:
	if s.phase != "day" or s.hp >= max_hp() or not can_pay([5, 5, 0, 0]):
		return false
	give([5, 5, 0, 0], -1)
	s.hp = mini(max_hp(), s.hp + 5)
	return true


func exchange(p: int, i: int) -> Array:
	var vals: Array = [[0, 1, 6], [1, 0, 10], [2, 0, 8], [0, 2, 12], [2, 3, 3], [3, 1, 10]][i].duplicate()
	var cost: int = [10, 8, 12, 8, 15, 4][i]
	if rule == "trade":
		cost = ceili(cost * 0.5)
	vals.append(cost)
	vals[2] = floori(vals[2] * (1.0 + (s.town[p].lv - 1) * 0.1))
	return vals


func trade(p: int, i: int) -> bool:
	if s.phase != "day" or s.town[p].k != "market" or s.today >= s.town[p].lv + 1:
		return false
	var v := exchange(p, i)
	if s.stock[v[0]] < v[3]:
		return false
	s.stock[v[0]] -= v[3]
	s.stock[v[1]] += v[2]
	s.trades += 1
	s.today += 1
	return true


func tavern_bonus(b: Dictionary) -> float:
	return (0.12 + b.lv * 0.08 + 0.01 * b.xp) * (2.0 if rule == "siren" else 1.0) if b.crew else 0.0


func support(p: int) -> float:
	var best := 0.0
	for q in s.town:
		var b = s.town[q]
		if b.k == "inn" and b.crew > 0 and xy(q).distance_squared_to(xy(p)) <= 4.01:
			best = maxf(best, tavern_bonus(b))
	return best


func bonus_plot(p: int, k: String) -> bool:
	return (
		(k == "wood" and near(p, "fir"))
		or (k == "stone" and near(p, "rock"))
		or (k == "garden" and near(p, "house"))
	)


func output(p: int, proposed := {}) -> int:
	var b = s.town[p] if proposed.is_empty() else proposed
	if not b.crew or b.k not in A.JOBS or b.k == "inn":
		return 0
	var v: int = {"wood": 7, "stone": 5, "fish": 9, "school": 3, "garden": 6}[b.k]
	if bonus_plot(p, b.k):
		v += 3
	if rule == "pine" and b.k == "wood":
		v += 3
	if rule == "basalt" and b.k == "stone":
		v += 3
	if rule == "shoal" and b.k == "fish":
		v += 5
	if rule == "winter" and b.k == "fish":
		v = 4
	if rule == "books" and b.k == "school":
		v *= 2
	if rule == "harvest" and b.k == "garden":
		v += 4
	if rule == "wild" and b.k == "garden":
		v += 3
	return roundi(v * (1.0 + 0.62 * (b.lv - 1)) * (1.0 + support(p) + minf(b.xp, 6) * 0.02))


func forecast() -> Array:
	var v := [5, 3, 1, 0]
	if 3 in s.learn:
		v = [8, 6, 1, 0]
	if 2 in s.learn:
		v[2] += 5
	for j in 4:
		v[j] += s.bonus[j]
	for p in s.town:
		var k = s.town[p].k
		if k in A.JOBS and k != "inn":
			v[{"wood": 0, "stone": 1, "fish": 2, "garden": 2, "school": 3}[k]] += output(p)
	if s.eta == 1:
		for j in 4:
			v[j] += A.VOYAGES[s.boat][4][j]
	v[2] -= s.pop + (4 if rule == "lean" else 0)
	return v


func progress() -> int:
	match isle[3]:
		"people":
			return s.pop
		"trade":
			return s.trades
		"lamp":
			return s.town[lamp].lv
		"learn":
			return s.learn.size()
		"food":
			return s.stock[2]
		"stone":
			return s.stock[1]
		"ink":
			return s.stock[3]
		"tower":
			var n := 0
			for b in s.town.values():
				if b.lv == 3 and b.k in A.TOWERS:
					n += 1
			return n
	return 0


func medals() -> int:
	return 1 + (2 if s.hp * 4 >= max_hp() * 3 else 0) + (4 if progress() >= isle[4] else 0)


func choose(i: int):
	if s.event < 0 or i not in [0, 1]:
		return
	var key: int = s.event * 2 + i
	match key:
		0:
			s.beds += 2
			s.pop = mini(beds(), s.pop + 2)
		1:
			give([22, 12, 0, 0])
		2:
			s.bonus[2] += 4
		3:
			s.bonus[3] += 2
		4:
			s.hp += 10
			s.light += 10
		5:
			s.power += 0.12
		6:
			give([0, 0, 35, 8])
		7:
			s.bonus[1] += 4
		8:
			s.sight += 0.35
		9:
			s.cool += 0.18
		10:
			s.bonus[0] += 3
			s.bonus[2] += 3
		11:
			s.power += 0.1
		12:
			give([0, 0, 0, 18])
		13:
			give([28, 20, 0, 0])
		14:
			s.heal += 3
		15:
			s.power += 0.15
	s.decisions.append(key)
	s.event = -1


func dawn():
	s.today = 0
	var v := forecast()
	give(v)
	var arrivals := 0
	var hungry: bool = s.stock[2] < 0
	if hungry:
		s.stock[2] = 0
		s.morale = maxi(20, s.morale - 32)
	else:
		s.morale = mini(100, s.morale + 12)
		if s.morale >= 60:
			arrivals = mini(beds() - s.pop, 2 if rule in ["twin", "wild"] else 1)
	s.pop += arrivals
	for b in s.town.values():
		if b.crew:
			if not s.skills.has(b.who):
				s.skills[b.who] = [0, 0, 0]
			b.xp = mini(b.xp + 1, 6)
			s.skills[b.who][craft(b.k)] = b.xp
	s.hp = mini(max_hp(), s.hp + s.heal + (2 if 7 in s.learn else 0))
	s.harvest = (
		"Hungry • towers slowed"
		if hungry
		else (
			"One new keeper"
			if arrivals == 1
			else ("+%d new keepers" % arrivals if arrivals else "All keepers fed")
		)
	)
	dock()
	s.phase = "day"
	if s.night == goal and not s.endless:
		s.phase = "won"
	else:
		s.night += 1
		if s.night in [3, 6, 10, 14, 18, 22]:
			s.event = (s.id + s.decisions.size() * 3) % A.EVENTS.size()


func extend():
	if s.phase != "won":
		return
	s.phase = "day"
	s.endless = true
	s.night += 1


func can_sail(i: int) -> bool:
	if i < 0 or i > 1 + int(s.id / 4):
		return false
	var v = A.VOYAGES[i]
	return s.phase == "day" and s.away.is_empty() and idle() >= v[2] and s.stock[2] >= v[3]


func sail(i: int) -> bool:
	if not can_sail(i):
		return false
	var v = A.VOYAGES[i]
	s.stock[2] -= v[3]
	s.boat = i
	s.eta = v[1]
	for j in s.pop:
		if station(j) == -1:
			s.away.append(j)
		if s.away.size() == v[2]:
			break
	return true


func dock():
	if s.boat < 0:
		return
	s.eta -= 1
	if s.eta > 0:
		return
	var voyage = A.VOYAGES[s.boat]
	s.harvest = voyage[0] + " returned"
	# The incoming goods were already included in the dawn forecast.
	match s.boat:
		3:
			s.beds += 2
			s.pop = mini(beds(), s.pop + 2)
		4:
			s.hp = mini(max_hp(), s.hp + 12)
		5:
			for i in s.away:
				s.skills[i] = [6, 6, 6]
		6:
			s.power += 0.1
	s.away.clear()
	s.boat = -1
