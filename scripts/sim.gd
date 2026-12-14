extends "res://scripts/colony.gd"
## Fixed-step night simulation. No sprites, nodes, audio, wall clock or input here.
signal effect(kind, source, dest)
signal noise(key)
var foes: Array = []
var wave: Array = []
var posts: Array = []
var at := 0
var elapsed := 0.0
var frost := 0.0
var haste := 0.0
var timers := [0.0, 0.0, 0.0]
var serial := 0
var threat := 0.0
var defeated := 0
var escaped := 0
var checkpoint: Dictionary
var marked: Dictionary = {}
var marked_id := 0


func report() -> Dictionary:
	return {
		"marked_id": marked.get("id", 0),
		"s": s,
		"foes": foes,
		"wave": wave,
		"posts": posts,
		"at": at,
		"elapsed": elapsed,
		"frost": frost,
		"haste": haste,
		"timers": timers,
		"serial": serial,
		"threat": threat,
		"defeated": defeated,
		"escaped": escaped,
		"checkpoint": checkpoint
	}


func load_report(data: Dictionary):
	for key in data:
		set(key, data[key])
	setup()
	marked = {}
	for e in foes:
		if e.id == marked_id:
			marked = e


func back():
	restore(checkpoint)
	foes = []
	posts = []
	marked = {}


func weather() -> String:
	if rule == "fog" or (rule == "wind" and s.night % 2 == 0):
		return "Mist"
	if rule == "squall" and s.night % 3 == 0:
		return "Squall"
	if s.id >= 4 and s.night % 5 == 0:
		return "Gale"
	if s.id >= 8 and (s.night + s.id) % 6 == 0:
		return "Aurora"
	return "Clear"


func radius(b: Dictionary) -> float:
	var r: float = A.SHOT[b.k][0] + 0.15 * (b.lv - 1) + s.sight
	if 1 in s.learn:
		r += 0.5
	if b.focus:
		r += 0.75
	return r * (0.85 if weather() == "Mist" else 1.0)


func damage(p: int, proposed := {}) -> float:
	var b = s.town[p] if proposed.is_empty() else proposed
	var value: float = A.SHOT[b.k][1] * [1.0, 1.85, 3.0][b.lv - 1]
	if 0 in s.learn:
		value *= 1.15
	if 6 in s.learn and b.k in ["bow", "sun"]:
		value *= 1.25
	if b.lv == 3 and not b.focus:
		value *= 1.25
	if b.k == "frost" and rule == "ice":
		value *= 2.0
	if b.k == "sun" and rule == "dusk":
		value *= 1.4
	return value * (s.power + support(p) + perks[5] * 0.04 + minf(6, b.xp) * 0.02)


func reload(b: Dictionary) -> float:
	return A.SHOT[b.k][2] / ((1.0 + 0.4 * b.crew) * (0.55 + 0.005 * s.morale))


func plan() -> Array:
	var n: int = s.night
	var rng := RandomNumberGenerator.new()
	rng.seed = 1317 + s.id * 711 + n * 6323
	var count := mini(74, 9 + 2 * n + floori(s.id / 3.0))
	if weather() == "Squall":
		count += 10
	var gaps := 4 + mini(3, n / 5)
	var duration := minf(56, 32 + n * 1.35)
	if s.id == 0 and n < 4:
		duration = 16 + 3 * n
	var pool := ["wisp", "wisp", isle[5], isle[5]]
	for k in ["eel", "crab", "shell", "split", "jelly", "skate", "brute"]:
		if n + s.id / 2 >= 2 + A.FOES.keys().find(k) or (s.id > 12 and n >= 4):
			pool.append(k)
	if n <= 2:
		pool = ["wisp", "wisp", "wisp", "eel" if s.id > 0 else "wisp"]
	var boss: bool = (
		n == goal
		or (rule in ["eclipse", "last"] and n % 4 == 0)
		or (n > goal and n % 3 == 0)
		or (s.id > 6 and n == goal / 2)
	)
	var seq := []
	for j in count:
		var f := j / float(count)
		var group := floori(gaps * f)
		var t := duration * (group + fmod(gaps * f, 1.0) * 0.7) / gaps
		var kind = pool[rng.randi_range(0, pool.size() - 1)]
		if boss and j == floori(count * 0.55):
			kind = "wyrm" if s.id % 2 == 1 else "queen"
		if rule == "last" and n >= goal and j == count - 4:
			kind = "queen"
		seq.append([t, kind, (j + group + n) % paths.size()])
	return seq


func begin():
	if s.phase != "day" or s.event != -1:
		return
	checkpoint = s.duplicate(true)
	wave = plan()
	at = 0
	elapsed = 0.0
	defeated = 0
	escaped = 0
	frost = 0
	haste = 0
	timers = [0.0, 0.0, 0.0]
	marked = {}
	var n: int = s.night
	threat = (21.0 + 5 * n + 0.67 * n * n) * (1.0 + 0.029 * s.id) * [0.68, 1.0, 1.42][s.difficulty]
	if s.id == 0:
		threat *= 0.74
	threat *= 1.0 + minf(0.13, s.id * 0.015) * minf(1.0, n / 6.0)
	if s.endless:
		threat *= pow(1.08, mini(n - goal, 80))
	foes = []
	posts = []
	for p in s.town:
		var b = s.town[p]
		if b.k in A.TOWERS:
			posts.append(
				{
					"p": p,
					"pos": xy(p),
					"r2": radius(b) ** 2,
					"hit": damage(p),
					"delay": reload(b),
					"wait": 0.0,
					"k": b.k
				}
			)
	s.phase = "night"
	noise.emit("dusk")


func position_on(lane: int, d: float) -> Vector2:
	var path = paths[lane]
	var i := mini(path.size() - 2, int(d))
	return xy(path[i]).lerp(xy(path[i + 1]), d - i)


func summon(k: String, lane: int, d := 0.0, size_mod := 1.0):
	var hp: float = threat * A.FOES[k][0] * size_mod
	serial += 1
	foes.append(
		{
			"k": k,
			"id": serial,
			"pos": position_on(lane, d),
			"d": d,
			"left": paths[lane].size() - 1 - d,
			"path": lane,
			"hp": hp,
			"cap": hp,
			"slow": 0.0,
			"age": 0.0,
			"next": 3.0 if k == "jelly" else 6.0,
			"small": size_mod < 1.0,
			"flash": 0.0,
			"flip": false
		}
	)


func hurt(e: Dictionary, power: float, kind: String):
	if e.hp <= 0:
		return
	if kind in ["bow", "burst"]:
		if e.k == "shell":
			power *= 0.5
		elif e.k == "crab":
			power *= 0.6
		if rule == "armour" or (rule == "kiln" and e.k in ["crab", "shell"]):
			power *= 0.75
	e.hp -= power
	e.flash = 0.12
	if e.hp <= 0:
		effect.emit("vanish", e.pos, e.pos)
		defeated += 1
		s.kills += 1
		noise.emit("hit")


func target(post: Dictionary) -> Dictionary:
	var mode: int = s.town[post.p].target
	var best: Dictionary = {}
	var high := -INF
	for e in foes:
		if e.hp <= 0 or post.pos.distance_squared_to(e.pos) > post.r2:
			continue
		if e == marked:
			return e
		var score: float = -e.left
		if mode == 1:
			score = e.hp
		if mode == 2:
			score = A.FOES[e.k][1] * 100.0 - e.left
		if score > high:
			high = score
			best = e
	return best


func shoot(post: Dictionary, victim: Dictionary):
	var k = post.k
	var pos: Vector2 = victim.pos
	var power: float = post.hit
	effect.emit(k, post.pos + Vector2(0, -0.47), pos)
	noise.emit(k if k != "sun" else "spark")
	match k:
		"burst", "frost":
			var spread := 0.86 if k == "frost" else (1.48 if 5 in s.learn else 1.1)
			for e in foes:
				if pos.distance_squared_to(e.pos) <= spread * spread:
					if k == "frost":
						e.slow = 2.0
					hurt(e, power, k)
		"spark":
			var seen := [victim.id]
			hurt(victim, power, k)
			for bounce in 4 if 5 in s.learn else 2:
				var dist := 3.24
				var next: Dictionary = {}
				for e in foes:
					if e.hp <= 0 or e.id in seen:
						continue
					var r := pos.distance_squared_to(e.pos)
					if r < dist:
						dist = r
						next = e
				if next.is_empty():
					break
				effect.emit("spark", pos, next.pos)
				pos = next.pos
				power *= 0.76
				hurt(next, power, k)
				seen.append(next.id)
		"sun":
			hurt(victim, power * (1.6 if victim.k in ["queen", "wyrm", "brute"] else 1.0), k)
		_:
			hurt(victim, power, k)


func cooldown(i: int) -> float:
	var rate: float = 1.0 + s.cool + 0.06 * perks[7] + 0.12 * (s.town[lamp].lv - 1)
	if 4 in s.learn:
		rate += 0.25
	if weather() == "Aurora":
		rate += 0.3
	return [30.0, 34.0, 24.0][i] * (1.4 if rule == "quiet" else 1.0) / rate


func cast(i: int, pos := Vector2.ZERO) -> bool:
	if s.phase != "night" or timers[i] > 0 or foes.is_empty():
		return false
	match i:
		0:
			frost = 3.5
		1:
			haste = 6.0
		2:
			for e in foes:
				if pos.distance_squared_to(e.pos) < 4.0:
					hurt(e, threat * 1.6, "flare")
			effect.emit("flare", pos, pos)
	timers[i] = cooldown(i)
	noise.emit("skill")
	return true


func advance(e: Dictionary, dt: float):
	e.age += dt
	e.slow = maxf(0.0, e.slow - dt)
	e.flash = maxf(0.0, e.flash - dt)
	var v: float = A.FOES[e.k][1]
	if e.slow > 0:
		v *= 0.74 if e.k in ["skate", "queen", "wyrm"] else 0.48
	if e.k == "brute" and e.hp < e.cap / 2:
		v *= 1.55
	if weather() == "Gale" or rule == "rush":
		v *= 1.12
	if rule == "bloom":
		e.hp = minf(e.cap, e.hp + dt * e.cap * 0.025)
	if e.age >= e.next:
		e.next += 3.0 if e.k == "jelly" else 6.0
		if e.k == "queen":
			summon("wisp", e.path, e.d, 0.7)
		if e.k == "jelly":
			for ally in foes:
				if ally.hp > 0 and ally != e and e.pos.distance_squared_to(ally.pos) < 4.0:
					ally.hp = minf(ally.cap, ally.hp + threat * 0.26)
			effect.emit("mend", e.pos, e.pos)
	if e.k == "wyrm" and e.age >= 6 and fmod(e.age, 6.0) < 1.0:
		v *= 2.4
	e.d += v * dt
	e.left = paths[e.path].size() - 1 - e.d
	if e.left <= 0:
		s.hp -= A.FOES[e.k][2]
		s.loss += A.FOES[e.k][2]
		escaped += 1
		effect.emit("leak", xy(lamp), xy(lamp))
		noise.emit("leak")
	else:
		var point := position_on(e.path, e.d)
		if point.x != e.pos.x:
			e.flip = point.x < e.pos.x
		e.pos = point


func step(dt: float):
	if s.phase != "night":
		return
	elapsed += dt
	for j in 3:
		timers[j] = maxf(0.0, timers[j] - dt)
	while at < wave.size() and elapsed >= wave[at][0]:
		summon(wave[at][1], wave[at][2])
		at += 1
	for i in range(foes.size() - 1, -1, -1):
		var e = foes[i]
		if e.hp > 0:
			if frost <= 0:
				advance(e, dt)
			else:
				e.flash = maxf(0.0, e.flash - dt)
		if e.hp <= 0 or e.left <= 0:
			if e == marked:
				marked = {}
			if e.k == "split" and e.hp <= 0:
				for d in [0.0, 0.46]:
					summon("wisp", e.path, maxf(0, e.d - d), 0.56)
			foes.remove_at(i)
	if s.hp <= 0:
		s.phase = "lost"
		noise.emit("lose")
		return
	for post in posts:
		post.wait -= dt * (1.8 if haste > 0 else 1.0)
		if post.wait > 0:
			continue
		var victim := target(post)
		if not victim.is_empty():
			shoot(post, victim)
			post.wait = post.delay
		else:
			post.wait = 0.1
	frost = maxf(0.0, frost - dt)
	haste = maxf(0.0, haste - dt)
	if at == wave.size() and foes.is_empty():
		dawn()
		noise.emit("win" if s.phase == "won" else "bell")
