extends RefCounted
## All coordinates saved as flat indices. A building owns every cell of its footprint.
signal news(message: String, p: int, tone: String)
signal sound(id: String)
const W = 48
const H = 40
const DAY = 180.0
const GOODS = ["food", "wood", "stone", "grain", "flour", "flax", "cloth", "tools", "coin"]
const DEFENSE = ["wall", "gate", "bell", "lantern", "snare", "hedge"]
const B = {
	"hall": ["Hall", "First store, 6 beds and one forager. The household's last resort.", {}, 0.0],
	"barn":
	[
		"Granary",
		"A second stockpile. Workers deliver here. Close it to new deliveries to draw thieves elsewhere.",
		{"wood": 16, "stone": 6},
		18.0
	],
	"house":
	["Cottage", "Four beds. A fed village with spare beds attracts newcomers.", {"wood": 14, "stone": 5}, 18.0],
	"woodcut":
	["Coppice", "Cut and replant a small wood. Delivers 4 wood per trip.", {"wood": 9, "stone": 4}, 18.0],
	"quarry": ["Stone pit", "Supply workers quarry 3 stone per trip.", {"wood": 12, "stone": 4}, 22.0],
	"fishery":
	["Fishery", "Place by water. Supplies 3 food per catch, 2 in winter.", {"wood": 13, "stone": 3}, 16.0],
	"mill":
	["Windmill", "Mill 4 grain into 4 flour. A bakehouse turns it into meals.", {"wood": 20, "stone": 12}, 27.0],
	"bakery": ["Bakehouse", "Bake 9 food from 3 flour and 1 wood.", {"wood": 11, "stone": 12}, 20.0],
	"workshop":
	[
		"Tool shed",
		"Make 2 tools from 4 wood and 2 stone. Tools speed up work and wear out.",
		{"wood": 15, "stone": 18},
		23.0
	],
	"weaver":
	["Weaver", "Spin 3 flax into 3 cloth. Winter coats reduce fuel use.", {"wood": 16, "stone": 6}, 21.0],
	"clinic":
	[
		"Infirmary",
		"Helps people recover from hunger, cold and exhaustion.",
		{"wood": 22, "stone": 14, "cloth": 6},
		26.0
	],
	"market":
	[
		"Market",
		"Trade at any hour and take town orders. Better stalls fetch better prices.",
		{"wood": 15, "stone": 10},
		23.0
	],
	"field": ["Field", "Raise grain for bread or flax for clothing. Dormant in winter.", {"wood": 5}, 12.0],
	"orchard":
	["Orchard", "Pick fresh food straight from the trees outside winter.", {"wood": 9, "food": 4}, 18.0],
	"well": ["Well", "Water for 12 residents. Keeps crops growing in a drought.", {"wood": 4, "stone": 8}, 10.0],
	"road": ["Footpath", "People move faster on the road. It stays open to everyone.", {"stone": 1}, 1.8],
	"wall":
	["Palisade", "Blocks everyone. Intruders only break through when every way in is shut.", {"wood": 2}, 2.8],
	"gate":
	["Wicket", "A private gate for villagers. Intruders treat it as a wall.", {"wood": 4, "stone": 1}, 5.0],
	"bell":
	[
		"Bell tower",
		"Frighten groups and slow them down. Surround the bends of your approach.",
		{"wood": 15, "stone": 10},
		18.0
	],
	"lantern":
	[
		"Watchtower",
		"A bright searchlight scares off intruders. Targets laden thieves first.",
		{"wood": 13, "stone": 9},
		17.0
	],
	"snare": ["Snare", "Holds a trespasser on this square. Resets after use.", {"wood": 4, "stone": 2}, 5.0],
	"hedge":
	["Briar", "Intruders push through slowly in either direction. Place in the open lane.", {"wood": 3}, 3.0]
}
var s: Dictionary
var rng := RandomNumberGenerator.new()
var routes_grid: Array = []
var revision := -1
var planned_blocks := {}


static func xy(p: int) -> Vector2i:
	return Vector2i(p % W, p / W)


static func cell(v: Vector2i) -> int:
	return v.x + v.y * W if v.x >= 0 and v.x < W and v.y >= 0 and v.y < H else -1


static func inside(p: int) -> bool:
	return p >= 0 and p < W * H


static func neighbors(p: int) -> Array:
	var a := []
	if p >= W:
		a.append(p - W)
	if p % W < W - 1:
		a.append(p + 1)
	if p < W * (H - 1):
		a.append(p + W)
	if p % W > 0:
		a.append(p - 1)
	return a


static func dist(a: int, b: int) -> int:
	return absi(a % W - b % W) + absi(a / W - b / W)


static func size_of(k: String) -> int:
	if k in DEFENSE or k in ["well", "road"]:
		return 1
	return 3 if k in ["field", "orchard"] else 2


static func footprint(k: String, p: int) -> Array:
	var n := size_of(k)
	var out := []
	for y in n:
		for x in n:
			out.append(cell(xy(p) + Vector2i(x, y)))
	return out


func season() -> int:
	return ((s.day - 1) / 10) % 4


func year() -> int:
	return (s.day - 1) / 40 + 1


func night() -> bool:
	return s.time >= DAY * 0.58


func report(message: String, p: int = -1, tone: String = "info"):
	s.log.push_front([s.day, message, p, tone])
	if s.log.size() > 72:
		s.log.pop_back()
	news.emit(message, p, tone)


func cue(id: String):
	sound.emit(id)


func anchor(p: int) -> int:
	return s.occ.get(p, -1)


func building(k: String, p: int, done: bool, clear_site := false) -> Dictionary:
	var b := {
		"k": k,
		"done": done,
		"on": true,
		"lv": 1,
		"work": B[k][3] if done else 0.0,
		"crop": "grain",
		"growth": 0.0,
		"hp": 100.0,
		"cool": 0.0,
		"store": {}
	}
	for key in GOODS:
		b.store[key] = 0
	s.buildings[p] = b
	for q in footprint(k, p):
		s.occ[q] = p
		if clear_site and s.nodes.has(q):
			# Remember prior designations so cancellations only release our own jobs.
			if not b.has("clearing"):
				b.clearing = {}
			b.clearing[q] = s.orders.has(q)
			s.orders[q] = true
		else:
			s.nodes.erase(q)
			s.orders.erase(q)
	s.rev += 1
	return b


func finish(p: int):
	var b = s.buildings[p]
	b.done = true
	b.work = B[b.k][3]
	s.rev += 1
	cue("build")
	if size_of(b.k) > 1:
		report(B[b.k][0] + " finished", p, "good")


func erase_building(p: int):
	if not s.buildings.has(p):
		return
	var clearing: Dictionary = s.buildings[p].get("clearing", {})
	for q in clearing:
		if not clearing[q]:
			s.orders.erase(q)
	for q in footprint(s.buildings[p].k, p):
		s.occ.erase(q)
	s.buildings.erase(p)
	s.rev += 1


func stores() -> Array:
	var a := [s.hall]
	for p in s.buildings:
		var b = s.buildings[p]
		if b.k == "barn" and b.done:
			a.append(p)
	return a


func total(k: String) -> int:
	var n: int = 0
	for p in stores():
		n += s.buildings[p].store[k]
	return n


func can_pay(cost: Dictionary) -> bool:
	for k in cost:
		if total(k) < cost[k]:
			return false
	return true


func pay(cost: Dictionary) -> bool:
	if not can_pay(cost):
		return false
	for k in cost:
		var remaining: int = cost[k]
		for p in stores():
			var store = s.buildings[p].store
			var n := mini(store[k], remaining)
			store[k] -= n
			remaining -= n
			if remaining == 0:
				break
	return true


func give(k: String, n: int, p: int = -1):
	if p < 0:
		p = s.hall
	s.buildings[p].store[k] += n


func passable(p: int, worker: bool = true) -> bool:
	if not worker and planned_blocks.has(p):
		return false
	if not inside(p) or s.terrain[p] == "water":
		return false
	var a := anchor(p)
	if a < 0:
		return true
	var b = s.buildings[a]
	return not b.done or (b.k != "wall" and (worker or b.k != "gate"))


func route(a: int, b: int, worker: bool = true) -> Array:
	if a == b or not inside(a) or not passable(b, worker):
		return []
	if revision != s.rev:
		routes_grid.clear()
		revision = s.rev
	for i in range(routes_grid.size(), 1 if worker else 2):
		var grid := AStarGrid2D.new()
		grid.region = Rect2i(0, 0, W, H)
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
		grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
		grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
		grid.update()
		for p in W * H:
			if not passable(p, i == 0):
				grid.set_point_solid(xy(p))
			elif i == 0:
				var r := anchor(p)
				if r < 0 or s.buildings[r].k != "road" or not s.buildings[r].done:
					grid.set_point_weight_scale(xy(p), 1.38)
		routes_grid.append(grid)
	var path := []
	for v in routes_grid[0 if worker else 1].get_id_path(xy(a), xy(b)):
		if cell(v) != a:
			path.append(cell(v))
	return path


func init_land(world_seed: int = 137, difficulty: int = 1, region: int = 0):
	rng.seed = world_seed
	revision = -1
	s = {
		"seed": world_seed,
		"difficulty": difficulty,
		"region": region,
		"day": 1,
		"time": 0.0,
		"elapsed": 0.0,
		"terrain": [],
		"nodes": {},
		"buildings": {},
		"occ": {},
		"orders": {},
		"rev": 0,
		"weather": "fair",
		"hall": 19 * W + 23,
		"escapes": 0,
		"stopped": 0,
		"log": []
	}
	var noise := FastNoiseLite.new()
	noise.seed = world_seed
	noise.frequency = 0.098
	var pools := [Vector2(15, 22), Vector2(39, 9), Vector2(32, 34), Vector2(7, 7)]
	var radii := [Vector2(3.7, 3.1), Vector2(3, 4), Vector2(5, 2), Vector2(2, 2)]
	if region == 1:
		pools.append_array([Vector2(33, 17), Vector2(8, 27), Vector2(17, 10), Vector2(26, 29)])
		radii.append_array([Vector2(2, 6), Vector2(5, 3), Vector2(8, 2), Vector2(7, 2)])
	for p in W * H:
		var pos := Vector2(xy(p))
		var n := noise.get_noise_2dv(pos)
		var t := "meadow" if n > 0.14 else ("dirt" if n < -0.43 else "grass")
		var d := 99.0
		for i in pools.size():
			d = minf(d, ((pos - pools[i]) / radii[i]).length())
		d += 0.35 * n
		if d < 1:
			t = "water"
		elif d < 1.2:
			t = "sand"
		var gap := pos.distance_to(Vector2(23.5, 19.5))
		if gap < 5.25:
			t = "grass"
		s.terrain.append(t)
		if gap < 5.1 or t == "water":
			continue
		var roll = rng.randf()
		if roll < 0.038:
			s.nodes[p] = {"k": "berry", "n": rng.randi_range(5, 9)}
		elif roll < (0.21 if region == 2 else 0.108):
			s.nodes[p] = {"k": "rock", "n": rng.randi_range(5, 10)}
		elif roll < 0.32 + n * 0.55 and t != "sand":
			s.nodes[p] = {"k": "tree", "n": rng.randi_range(6, 12)}
	building("hall", s.hall, true)
	var barn := building("barn", 21 * W + 25, true)
	building("house", 18 * W + 20, true)
	building("woodcut", 16 * W + 25, true)
	building("well", 21 * W + 22, true)
	building("field", 21 * W + 19, true).growth = 0.64
	for y in range(18, 24):
		building("road", y * W + 24 if y >= 21 else y * W + 22, true)
	for p in [21 * W + 23, 18 * W + 23, 18 * W + 24]:
		building("road", p, true)
	for q in s.occ:
		s.terrain[q] = "grass"
	for k in GOODS:
		var amount: int = [76, 80, 45, 10, 0, 0, 0, 8, 20][GOODS.find(k)]
		barn.store[k] = amount / 2
		give(k, amount - barn.store[k])
