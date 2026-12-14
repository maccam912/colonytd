extends "res://scripts/canvas.gd"

const BEAMS = {
	"bow": Color("ffedb4"),
	"sun": Color("ffda65"),
	"frost": Color("64edff"),
	"burst": Color("ff9161"),
	"spark": Color("d492ff"),
	"vanish": Color("98fff2"),
	"mend": Color("90ffb1"),
	"leak": RED,
	"flare": Color("ffd571"),
	"build": GOLD
}
var fx := []
var walkers := {}
var graph := {}
var lamp_hit := 0.0
var day_time := 0.0


func gradients():
	var ramp = GradientTexture2D.new()
	ramp.gradient = Gradient.new()
	ramp.gradient.offsets = PackedFloat32Array([0.0, 0.21, 0.5, 1.0])
	ramp.gradient.colors = PackedColorArray(
		[Color.WHITE, Color(1, 1, 1, 0.56), Color(1, 1, 1, 0.2), Color.TRANSPARENT]
	)
	ramp.fill = GradientTexture2D.FILL_RADIAL
	ramp.fill_from = Vector2(0.5, 0.5)
	ramp.fill_to = Vector2(0.5, 1.0)
	glimmer = ramp
	shadow = ramp


func illuminate(p: Vector2, r: float, c: Color):
	draw_texture_rect(glimmer, Rect2(p - Vector2.ONE * r, Vector2.ONE * r * 2), false, c)


func position_of(p: int) -> Vector2:
	return where + tile * Sim.xy(p)


func point_at(p: Vector2) -> int:
	var v := ((p - where) / tile).round()
	if v.x < 0 or v.x > 12 or v.y < 0 or v.y > 7:
		return -1
	return int(v.x + 13 * v.y)


func celebrate(kind: String, src: Vector2, dest: Vector2):
	if kind == "leak":
		lamp_hit = 0.45
	if fx.size() > 90:
		return
	var dur := 0.34
	if kind in ["frost", "burst", "flare", "build", "mend"]:
		dur = 0.67
	if kind in ["spark", "sun"]:
		dur = 0.19
	fx.append({"k": kind, "a": src, "b": dest, "t": 0.0, "dur": dur})


func ocean():
	var water := Color("116285").lerp(Color("122e54"), night_mix)
	draw_rect(Rect2(0, 0, W, H), water)
	if page == "chart":
		draw_rect(Rect2(0, 0, W, H), Color("0f3857"))
	for i in 440:
		var x := fposmod(223.77 * i + sin(i * 32.77) * 305.0 + clock * (4 + i % 4), W + 80) - 40
		var y := fposmod(i * 187.617 + cos(i * 17.61) * 164, H)
		var d := sin(clock * 1.2 + i * 33)
		var tint := Color(0.31, 0.84, 0.89, 0.12 + d * 0.09)
		draw_rect(Rect2(floorf(x), floorf(y), 12 + i % 39, 3), tint)
		if i % 4 == 0:
			draw_rect(Rect2(floorf(x + 7), floorf(y - 3), 14, 3), tint)


func routes():
	# Flood fill once per island to give porters a dry route to each workplace.
	graph = {sim.lamp: [sim.lamp]}
	# Prefer open ground. A second walk connects secluded work sites via the
	# edges of the surrounding groves rather than sending anyone over water.
	for trail_only in [true, false]:
		var q := graph.keys()
		while not q.is_empty():
			var p: int = q.pop_front()
			for d in [1, 13, -1, -13]:
				var n: int = p + d
				if graph.has(n) or not sim.tiles.has(n) or abs(p % 13 - n % 13) > 1:
					continue
				if trail_only and sim.tiles[n] in ["rock", "fir"]:
					continue
				graph[n] = graph[p] + [n]
				q.append(n)
	walkers.clear()


func people():
	for p in sim.s.town:
		if sim.s.town[p].crew == 0 or not graph.has(p):
			continue
		draw_worker(sim.s.town[p].who, p)

	var free := 0
	for i in sim.s.pop:
		if not graph.has(sim.lamp) or free >= 5:
			break
		if sim.station(i) == -1:
			draw_worker(i, sim.lamp)
			free += 1


func draw_worker(i: int, p: int):
	var road = graph[p]
	if p == sim.lamp:
		road = sim.paths[i % sim.paths.size()].slice(-6)
	var dist := maxf(0.0, road.size() - 1)
	var walk := fposmod(day_time * (0.98 + 0.11 * (i % 4)) + i * 5.2, 2 * dist + 5.0)
	var outbound := walk < dist + 3
	var z := clampf(walk if outbound else 2 * dist + 3 - walk, 0, dist)
	var a := position_of(road[int(z)])
	var b := position_of(road[mini(int(z) + 1, road.size() - 1)])
	var aim := a.lerp(b, fmod(z, 1.0)) + Vector2(sin(i * 54.1) * 0.2, 0.31) * tile
	if p == sim.lamp:
		aim.y -= tile * 0.17
	var body: Vector2 = walkers.get(i, aim)
	body = body.lerp(aim, 0.13 if data.motion and body.distance_to(aim) < tile * 1.3 else 1.0)
	walkers[i] = body
	var scale_factor := 0.82 * (1.0 - 0.55 * night_mix)
	sprite(
		"keeper" if outbound else "porter",
		body,
		scale_factor,
		body.x > aim.x,
		i * 3,
		Color.WHITE.lerp(Color("90b0c9"), night_mix)
	)


func sprite(k: String, p: Vector2, factor: float, flip: bool, off: int, tint: Color):
	var img = texture("creatures/" + k)
	var unit := tile * factor / 48.0
	var frame := (int(clock * (14 if k in ["eel", "skate"] else 10)) + off) % 8
	var rect := Rect2(p - Vector2(32, 50) * unit, Vector2(64, 64) * unit)
	draw_texture_rect(shadow, Rect2(p - Vector2(22, 7) * unit, Vector2(44, 13) * unit), false, Color("051831da"))
	if flip:
		rect.size.x *= -1
	draw_texture_rect_region(img, rect, Rect2(frame * 64, 0, 64, 64), tint)


func trail():
	if sim.s.phase == "day":
		for path in sim.paths:
			for j in range(0, path.size() - 1, 3):
				var a := position_of(path[j])
				var b := position_of(path[j + 1])
				var dir := (b - a).normalized()
				var c := a.lerp(b, fposmod(clock * 0.45, 1.0))
				for side in [1, -1]:
					draw_line(c - dir.rotated(side * 0.7) * 11, c, Color("8b4d389d"), 4.0, true)
	for path in sim.paths:
		var p := position_of(path.front())
		illuminate(p, 0.64 * tile, Color(0.72, 0.27, 0.72, 0.7))
		for j in 3:
			draw_arc(
				p,
				11 + j * 6 + sin(clock * 3) * 2,
				clock + j * 2,
				clock + j * 2 + 4,
				22,
				Color("ffe1dc") if j == 0 else Color("955585"),
				3.0,
				true
			)


func tile_mark(c: Vector2, tint: Color):
	var a := tile * 0.44
	for dx in [-1, 1]:
		for dy in [-1, 1]:
			var p := c + Vector2(dx, dy) * a
			draw_line(p, p - Vector2(dx * a * 0.48, 0), tint, 3.0)
			draw_line(p, p - Vector2(0, dy * a * 0.48), tint, 3.0)


func highlights():
	if item != "" and sim.s.phase == "day":
		for p in sim.tiles:
			if not sim.valid(item, p):
				continue
			var pos := position_of(p)
			var extra: bool = sim.bonus_plot(p, item)
			var color := Color("ffee98") if extra else Color("ecffdcba")
			if extra:
				draw_circle(pos, 14, Color("0f514e"))
				mid("+", pos.x - 14, pos.y - 17, 28, 26, GOLD)
			tile_mark(pos, color)
	var focus := plot if plot != -1 else selected
	if focus < 0:
		return
	var pos := position_of(focus)
	var b = sim.structure(item) if plot != -1 and item != "" else sim.s.town.get(focus, {})
	if b.is_empty():
		return
	var radius := 0.0
	if b.k in A.TOWERS:
		radius = sim.radius(b)
	if b.k == "inn":
		radius = 2.0
	if radius > 0:
		draw_circle(pos, tile * radius, Color("acecda2c"))
		draw_arc(pos, tile * radius, 0, TAU, 100, Color("d1ffedee"), 2.0, true)
	tile_mark(pos, GOLD)
	if plot != -1:
		illuminate(pos, tile * 0.9, Color(1.0, 0.82, 0.25, 0.64))
		var scale_unit := tile * 1.04 / 48
		draw_texture_rect(
			texture("buildings/" + b.k + "_1"),
			Rect2(pos - Vector2(32, 72) * scale_unit, Vector2(64, 96) * scale_unit),
			false,
			Color(1, 1, 1, 0.87)
		)
		draw_arc(pos, tile * 0.56, 0, TAU, 42, GOLD, 3, true)


func village():
	var night := Color.WHITE.lerp(Color("a3afdb"), night_mix)
	var order = sim.s.town.keys()
	order.sort()
	for p in order:
		var b = sim.s.town[p]
		var c := position_of(p)
		var factor := 1.04 if b.k != "lamp" else 1.19
		if p < 13:
			factor = minf(factor, 0.94)
		draw_texture_rect(
			shadow, Rect2(c - Vector2(0.61, 0.14) * tile, tile * Vector2(1.29, 0.74)), false, Color("091631cc")
		)
		var start := c - Vector2(32, 72) * factor * tile / 48.0
		draw_texture_rect(
			texture("buildings/" + b.k + "_" + str(b.lv)),
			Rect2(start.round(), Vector2(64, 96) * tile * factor / 48),
			false,
			night
		)
		if b.k == "lamp":
			var light_pos := start + Vector2(32, 32) * factor * tile / 48.0
			illuminate(light_pos, 1.25 * tile, Color(1.0, 0.72, 0.27, 0.52 + 0.1 * sin(clock * 2.0)))
			draw_circle(light_pos, 5, GOLD)
			if night_mix > 0:
				var angle := clock * 0.48
				var a := Vector2.from_angle(angle - 0.11) * tile * 6.0
				var end := Vector2.from_angle(angle + 0.11) * tile * 6.0
				draw_polygon(
					PackedVector2Array([light_pos, light_pos + a, light_pos + end]),
					PackedColorArray(
						[Color(1, 0.89, 0.44, night_mix * 0.32), Color.TRANSPARENT, Color.TRANSPARENT]
					)
				)
		elif b.k in A.TOWERS:
			if sim.s.phase == "night" and sim.haste > 0:
				draw_arc(c, tile * 0.47, clock * 4, clock * 4 + 4.5, 32, GOLD, 2.5, true)
			illuminate(c - Vector2(0, tile * 0.49), tile * 0.52, Color(BEAMS[b.k], night_mix * 0.57))
		elif night_mix > 0:
			illuminate(c, tile * 0.42, Color(1, 0.69, 0.2, night_mix * 0.46))
		if b.k in ["wood", "house", "inn", "burst"] and data.motion:
			for i in 4:
				var t := fposmod(clock * 0.45 + i * 0.25 + p, 1)
				draw_rect(
					Rect2(c.x + (0.18 + 0.2 * t) * tile, c.y - (0.54 + 0.44 * t) * tile, 4 + t * 5, 4 + t * 5),
					Color(0.97, 0.93, 0.85, 0.54 * (1 - t))
				)
		if selected == p:
			tile_mark(c, GOLD)
		if b.k in A.JOBS + A.TOWERS and b.crew == 0 and night_mix < 0.5:
			draw_circle(c + Vector2(0.3, 0.29) * tile, 12, DARK)
			mid("!", c.x + tile * 0.3 - 11, c.y + tile * 0.29 - 14, 22, 21, RED)


func invaders():
	for e in sim.foes:
		var c: Vector2 = where + tile * e.pos
		var big: bool = e.k in ["queen", "wyrm"]
		var factor := 1.18 if big else (0.66 if e.small else 1.04)
		var ice: bool = e.slow > 0 or sim.frost > 0
		var tint := Color(0.61, 0.95, 1.45) if ice else Color.WHITE
		if e.flash > 0:
			tint *= 1.6
		if ice:
			illuminate(c, tile * 0.48, Color("5adffff0"))
		sprite(e.k, c + Vector2(0, tile * 0.24), factor, e.flip, e.id, tint)
		if sim.marked == e:
			tile_mark(c, RED)
		if e.hp < e.cap or big:
			var length := tile * (0.86 if big else 0.49)
			var rect := Rect2(c.x - length / 2, c.y - (0.95 if big else 0.51) * tile, length, 6)
			draw_rect(rect.grow(2), DARK)
			rect.size.x *= clampf(e.hp / e.cap, 0, 1)
			draw_rect(rect, RED if not ice else CYAN)


func sparks():
	for f in fx:
		var a: Vector2 = where + tile * f.a
		var b: Vector2 = where + tile * f.b
		var c: Color = BEAMS[f.k]
		var t: float = f.t / f.dur
		c.a = 1.0 - t
		if f.k in A.TOWERS:
			var width := 4 if f.k in ["spark", "sun"] else 2
			var end := a.lerp(b, minf(1, t * 5.0))
			draw_line(a, end, c, width, true)
			draw_circle(end, 3 + width, c)
			if f.k == "sun" or f.k == "spark":
				draw_line(a, end, Color(1, 1, 1, 1 - t), 1.5, true)
		if f.k in ["frost", "burst", "flare", "mend", "build", "leak"]:
			var r := tile * t * (2.0 if f.k == "flare" else 1.0)
			draw_arc(b, r, 0, TAU, 40, c, 4, true)
			illuminate(b, r * 1.2, c)
		if data.motion:
			for j in 7:
				var p := b + Vector2.from_angle(j * 0.896) * t * tile * (0.35 + j * 0.05)
				draw_rect(Rect2(p, Vector2.ONE * 5 * (1.0 - t)), c)
	if sim.s.phase == "night" and sim.frost > 0:
		draw_rect(Rect2(0, 0, W, H), Color(0.27, 0.88, 1.0, 0.09 * minf(sim.frost * 4, 1.0)))
	if lamp_hit > 0:
		draw_rect(Rect2(0, 0, W, H), Color(1, 0.1, 0.04, 0.32 * lamp_hit))


func board():
	ocean()
	var n: float = night_mix
	var tint := Color.WHITE.lerp(Color("778aba"), n)
	draw_texture_rect(
		texture("isles/%02d" % sim.s.id),
		Rect2(where - Vector2.ONE * tile * 1.5, Vector2(15, 10) * tile),
		false,
		tint
	)
	trail()
	highlights()
	village()
	if n < 0.95:
		people()
	invaders()
	sparks()
	if data.motion:
		for i in 70:
			var snow: bool = sim.s.id / 4 == 3
			var rain: bool = sim.weather() in ["Squall", "Gale"] or sim.s.id / 4 == 2
			var x := fposmod(i * 271.28 + sin(i) * 231 + clock * (85 if rain else 22), W)
			var y := fposmod(i * 171.37 + cos(i * 89) * 245 + clock * (430 if rain else (43 if snow else -11)), H)
			var col := Color(1, 0.93, 0.58, 0.25 + sin(clock * 1.8 + i) * 0.23)
			if snow or rain:
				col = Color(0.9, 0.96, 1.0, 0.52)
			draw_line(Vector2(x, y), Vector2(x + 2, y + (13 if rain else 2)), col, 2.5, true)
