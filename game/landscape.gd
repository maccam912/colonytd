extends Node2D
## Croft's settlement view. The immutable ground is painted once each season.
## World coordinates match the simulation's tile centres at every zoom level.
var sim
var origin := Vector2.ZERO
var tile := 56.0
var clock := 0.0
var animating := true
var timescale := 1.0
var progress := 1.0
const SIDE := 40
const S := Vector2i(SIDE, SIDE)
const DELTAS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const WHITE := Color.WHITE
var textures: Dictionary = {}
var links: Dictionary = {}
var cutaway: Dictionary = {}
var linked_revision := -1
var world_id := 0
var ground: ImageTexture
var palette := []
var light := WHITE
var night := 0.0
var view := Rect2()
var animated: Dictionary = {}
var spots := []
var flares := []
var ponds := PackedVector2Array()


func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _tex(id: String) -> Texture2D:
	if not textures.has(id):
		textures[id] = load("res://art/" + id + ".png")
	return textures[id]


func _pixels(id: String) -> Image:
	var px: Image = _tex("detail/" + id).get_image()
	if px.is_compressed():
		px.decompress()
	if px.get_format() != Image.FORMAT_RGBA8:
		px.convert(Image.FORMAT_RGBA8)
	return px


func _make_ground():
	var s = sim.s
	var season: int = sim.season()
	palette = [s.seed, s.region, season]
	var turf := _pixels("turf%d" % season)
	var water := _pixels("water")
	var shore := _pixels("shore")
	var soils := {"meadow": _pixels("meadow"), "sand": _pixels("sand"), "dirt": _pixels("dirt")}
	var size := Vector2i(sim.W, sim.H) * SIDE
	var paper := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in range(0, size.y, 400):
		for x in range(0, size.x, 400):
			paper.blit_rect(turf, Rect2i(0, 0, 400, 400), Vector2i(x, y))
	ponds.clear()
	for p in range(s.terrain.size()):
		var kind: String = s.terrain[p]
		if not soils.has(kind) or season == 3 or (kind == "meadow" and season == 2):
			continue
		var frame := posmod(p * 127 + int(p / 19), 4)
		paper.blend_rect(soils[kind], Rect2i(frame * 64, 0, 64, 64), sim.xy(p) * SIDE - Vector2i(12, 12))
	for p in range(s.terrain.size()):
		if s.terrain[p] != "water":
			continue
		var pt: Vector2i = sim.xy(p)
		ponds.append(Vector2(pt))
		var base := pt * SIDE
		paper.blit_rect(water, Rect2i((pt % 10) * SIDE, S), base)
		var banks := 0
		for i in 4:
			var q: int = sim.cell(pt + DELTAS[i])
			if q >= 0 and s.terrain[q] != "water":
				banks |= 1 << i
				paper.blend_rect(shore, Rect2i(i * SIDE, 0, SIDE, SIDE), base)
		for i in 4:
			var prev := (i + 3) % 4
			var mask := (1 << i) | (1 << prev)
			if (banks & mask) == mask:
				paper.blend_rect(shore, Rect2i(i * SIDE, 2 * SIDE, SIDE, SIDE), base)
			if (banks & mask) != 0:
				continue
			var corner: int = sim.cell(pt + DELTAS[prev] + DELTAS[i])
			if corner >= 0 and s.terrain[corner] != "water":
				paper.blend_rect(shore, Rect2i(i * SIDE, SIDE, SIDE, SIDE), base)
	ground = ImageTexture.create_from_image(paper)


func _sun():
	var t: float = sim.s.time / sim.DAY
	var evening := smoothstep(0.47, 0.61, t)
	var dawn := smoothstep(0.87, 1.0, t)
	night = evening - dawn
	var sunset := sin(night * PI)
	light = WHITE.lerp(Color("9da6d7"), night)
	light = light.lerp(Color("ffc384"), sunset * .62)
	match sim.s.weather:
		"rain":
			light *= Color("ccd5e0")
		"snow", "frost":
			light *= Color("e0f1ff")
		"drought":
			light *= Color("ffe7b8")


func _draw():
	if not sim or not sim.s or not sim.s.has("terrain"):
		return
	view = get_viewport_rect()
	if palette != [sim.s.seed, sim.s.region, sim.season()]:
		_make_ground()
		animated.clear()
	if sim.s.rev != linked_revision or world_id != sim.get_instance_id():
		links.clear()
		linked_revision = sim.s.rev
		world_id = sim.get_instance_id()
	_sun()
	spots.clear()
	flares.clear()
	var bounds := Rect2(origin - Vector2.ONE * tile / 2, Vector2(sim.W, sim.H) * tile)
	draw_rect(view, Color("3f543e") * light)
	draw_rect(bounds.grow(tile * .16), Color("514235") * light)
	draw_rect(bounds.grow(tile * .09), Color("96704a") * light)
	draw_texture_rect(ground, bounds, false, light)
	_ripples()
	var lo := Vector2i((-origin / tile).floor()) - Vector2i(3, 3)
	var hi := Vector2i(((view.end - origin) / tile).ceil()) + Vector2i(3, 3)
	lo = lo.max(Vector2i.ZERO)
	hi = hi.min(Vector2i(sim.W, sim.H))
	var s = sim.s
	cutaway.clear()
	for visitor in s.get("people", []):
		if not visitor.sleeping:
			_passage(person_center(visitor))
	for j in s.get("raiders", []).size():
		_passage(_pos(s.raiders[j], -1 - j))
	var marks := []
	var objects := []
	for y in range(lo.y, hi.y):
		for x in range(lo.x, hi.x):
			var p: int = y * sim.W + x
			var a := origin + Vector2(x, y) * tile
			if s.buildings.has(p):
				var b = s.buildings[p]
				var n: int = sim.size_of(b.k)
				var c := a + Vector2.ONE * (n - 1) * tile * .5
				if b.k == "road" and b.done:
					_draw_road(p, c)
					continue
				if n == 2 or b.k in ["well", "bell", "lantern"]:
					var pad := Rect2(c - Vector2.ONE * tile * n * .5, Vector2.ONE * tile * n)
					draw_texture_rect_region(_tex("detail/yard"), pad, Rect2(p % 4 * 64, 0, 64, 64), light)
				if b.k != "road" and n < 3:
					_shadow(c + Vector2(.08, .17) * tile * n, tile * n * 1.25, tile * n * .77, .54)
				objects.append([y + n - 1, p, c, b, n])
			if s.nodes.has(p):
				var k: String = s.nodes[p].k
				var v := posmod(p * 521 + (p * p / 73) + s.seed, 48)
				var tree := k == "tree"
				_shadow(
					a + Vector2(.15, .23) * tile,
					tile * (1.55 if tree else 1.20),
					tile * (1.0 if tree else .67),
					.59
				)
				marks.append([y, a, k, v])
	objects.sort_custom(func(a, b): return a[0] < b[0])
	var midx := 0
	var season: int = sim.season()
	for elem in objects:
		while midx < marks.size() and marks[midx][0] < elem[0]:
			_node_art(marks[midx], season)
			midx += 1
		_structure(elem[1], elem[2], elem[3], elem[4])
	while midx < marks.size():
		_node_art(marks[midx], season)
		midx += 1
	for entry in spots:
		_glow(entry[0], entry[1], entry[2])
	for villager in s.get("people", []):
		_person(villager)
	for j in s.get("raiders", []).size():
		_bandit(s.raiders[j], j)
	for f in flares:
		_pulse(f[0], f[1], f[2])
	_weather()


func _node_art(mark: Array, season: int):
	var a: Vector2 = mark[1]
	var k: String = mark[2]
	var v: int = mark[3]
	var offset := Vector2((v % 7) - 3, (v % 5) - 2) * tile * .022
	var dim := tile * (1.47 + .056 * (v % 5))
	var dest := Rect2(a + offset - Vector2.ONE * dim * .5, Vector2.ONE * dim)
	if k == "tree":
		dest.position.y -= tile * .12
		var frame := Rect2(v % 8 * 64, season * 64, 64, 64)
		draw_texture_rect_region(_tex("detail/trees"), dest, frame, light)
	elif k == "berry":
		draw_texture_rect_region(_tex("detail/berries"), dest, Rect2(v % 4 * 64, 0, 64, 64), light)
	else:
		draw_texture_rect_region(_tex("detail/rocks"), dest, Rect2(v % 6 * 64, 0, 64, 64), light)


func _shadow(c: Vector2, w: float, h: float, alpha: float):
	var span := Vector2(w, h)
	draw_texture_rect(_tex("detail/shadow"), Rect2(c - span * .5, span), false, Color(1, 1, 1, alpha))


func _glow(c: Vector2, r: float, intensity: float):
	draw_texture_rect(
		_tex("detail/glow"), Rect2(c - Vector2.ONE * r, Vector2.ONE * 2 * r), false, Color(1, 0.83, 0.5, intensity)
	)


func _connected(p: int, kind: String) -> int:
	if links.has(p):
		return links[p]
	var mask := 0
	for i in 4:
		var q: int = sim.cell(sim.xy(p) + DELTAS[i])
		var anchor: int = sim.anchor(q)
		var adj = sim.s.buildings.get(anchor)
		if not adj or not adj.done:
			continue
		if adj.k == kind or adj.k == "gate":
			mask |= 1 << i
		elif kind == "road":
			var n: int = sim.size_of(adj.k)
			var doorstep: int = anchor + sim.W * (n - 1) + (1 if n == 3 else 0)
			if q == doorstep and (n > 1 or adj.k == "well"):
				mask |= 1 << i
	links[p] = mask
	return mask


func _frame(mask: int, n: int) -> Rect2:
	return Rect2((mask % 4) * n, (mask / 4) * n, n, n)


func _draw_road(p: int, c: Vector2):
	var rect := Rect2((c - Vector2.ONE * tile * .5).round(), Vector2.ONE * ceilf(tile))
	var src := _frame(_connected(p, "road"), 64).grow(-12)
	draw_texture_rect_region(_tex("detail/road"), rect, src, light)


# Buildings are traversable. Peel back the roof while a traveller
# crosses its back row to distinguish walking inside from climbing.
func _passage(screen_point: Vector2):
	var grid: Vector2 = (screen_point - origin) / tile
	var p: int = sim.anchor(sim.cell(Vector2i(grid.round())))
	if p < 0:
		return
	var local := grid - Vector2(sim.xy(p))
	var dist := maxf(absf(local.y), absf(local.x - .5) - .5)
	if dist >= .5:
		return
	var alpha := .19 + .81 * smoothstep(.10, .5, dist)
	cutaway[p] = minf(cutaway.get(p, 1.0), alpha)


func _walls(tex: Texture2D, rect: Rect2, roof: Color):
	if roof.a >= .999:
		draw_texture_rect(tex, rect, false, light)
		return
	var split := rect.position.y + rect.size.y * 68 / 112
	var top := Rect2(rect.position, Vector2(rect.size.x, split - rect.position.y))
	var front := Rect2(Vector2(rect.position.x, split), Vector2(rect.size.x, rect.end.y - split))
	draw_texture_rect_region(tex, top, Rect2(0, 0, 96, 68), roof)
	draw_texture_rect_region(tex, front, Rect2(0, 68, 96, 44), light)


func _structure(p: int, c: Vector2, b: Dictionary, n: int):
	var k: String = b.k
	var snow: bool = palette[2] == 3 and (n == 2 or k in ["bell", "lantern", "gate", "well"])
	var dim: Vector2 = [Vector2.ZERO, Vector2(64, 64), Vector2(96, 112), Vector2(128, 128)][n] * tile / SIDE
	var rect := Rect2(c - dim * .5, dim)
	if n == 2:
		rect.position.y -= tile * .25
	if not b.done:
		draw_texture_rect(_tex("build/" + k), rect, false, Color(1, 1, 1, .46) * light)
		draw_texture_rect(
			_tex("detail/site"), Rect2(c - Vector2.ONE * tile * .65, Vector2.ONE * 1.3 * tile), false, light
		)
		_meter(
			c + Vector2(0, tile * .37 * n), float(b.work) / maxf(0.1, sim.B[k][3]), Color("ffcf54"), tile * .86 * n
		)
		return
	var roof := light
	if n == 2:
		roof.a = cutaway.get(p, 1.0)
	if n == 3:
		var crop := k if k == "orchard" else str(b.crop)
		var stage := clampi(ceili(4 * b.growth), 0, 4)
		var frozen: bool = palette[2] == 3 and b.growth < 1
		var crop_light := light * Color("b7c6cc") if frozen else light
		draw_texture_rect_region(_tex("detail/" + crop), rect, Rect2(stage * 128, 0, 128, 128), crop_light)
	elif k == "mill":
		_walls(_tex("snow/mill" if snow else "detail/mill"), rect, roof)
		draw_set_transform(c - Vector2(0, .45 * tile), clock * .54 if b.on else 0.0)
		draw_texture_rect(
			_tex("detail/sails"), Rect2(-Vector2.ONE * tile * 1.2, Vector2.ONE * tile * 2.4), false, roof
		)
		draw_set_transform(Vector2.ZERO)
	elif k == "wall":
		draw_texture_rect_region(_tex("detail/wall"), rect, _frame(_connected(p, k), 64), light)
	else:
		_walls(_tex(("snow/" if snow else "build/") + k), rect, roof)
	if k == "barn" and night < .8:
		_chickens(c, p)
	if b.get("glow", 0) > 0:
		flares.append([p, c, b])
	if k == "lantern":
		spots.append([c - Vector2(0, tile * .3), tile * (1.1 + night), .62])
	if b.get("hp", 100) < 100:
		_meter(c + Vector2(0, tile * .41), b.hp * .01, Color("ef8a4c"), tile * .78)
	if n == 2 and k not in ["quarry", "woodcut"]:
		var level := float(b.get("busy", false)) * .22 + .56 * night
		if level > 0.01:
			spots.append([c + Vector2(-.12, .27) * tile, tile * 1.3, level])
		if k in ["hall", "house", "workshop", "bakery"]:
			var smoke: Vector2 = {
				"hall": Vector2(.43, -1.11),
				"house": Vector2(.35, -.89),
				"workshop": Vector2(.36, -1.34),
				"bakery": Vector2(.3, -1.18)
			}[k]
			if k in ["house", "hall"] or b.get("busy", false):
				_smoke(c + tile * smoke, p)
	if not b.on:
		_badge(c, Color("554340"), false)
	elif b.lv > 1:
		var here := c + Vector2(.3, -.28) * n * tile
		for i in range(1, b.lv):
			var point := here + Vector2(0, -i * tile * .16)
			var p1 := PackedVector2Array(
				[point + Vector2(-.12, .075) * tile, point, point + Vector2(.12, .075) * tile]
			)
			draw_polyline(p1, Color("472830"), maxf(tile * .11, 4))
			draw_polyline(p1, Color("ffe37f"), maxf(tile * .056, 2))


func _chickens(c: Vector2, p: int):
	for i in 2:
		var t := clock * (.77 + i * .25) + p + i * 1.7
		var off := sin(t)
		var frame := int(t * 9) % 2 if absf(off) < .79 else 2 + int(t * 7) % 4
		var q := c + Vector2(off * .74, 1.0 + .16 * sin(t * 2) + i * .15) * tile
		var side := tile * .52
		var r := Rect2(q - Vector2(.5, .77) * side, Vector2.ONE * side)
		if cos(t) < 0:
			r.size.x *= -1
		_shadow(q, side * .81, side * .31, .8)
		draw_texture_rect_region(_tex("detail/hens"), r, Rect2(24 * frame, 24 * i, 24, 24), light)


func _meter(c: Vector2, v: float, tint: Color, width: float):
	var h := maxf(3, roundf(tile * .074))
	var r := Rect2(c - Vector2(width, h) / 2, Vector2(width, h))
	draw_rect(r.grow(1.5), Color("302336"))
	draw_rect(Rect2(r.position, Vector2(width * clampf(v, 0., 1.), h)), tint)


func _badge(c: Vector2, tint: Color, urgent := true):
	var m := maxf(6, tile * .16)
	draw_circle(c, m + 1, Color("241a25"))
	draw_circle(c, m, tint)
	if urgent:
		draw_rect(Rect2(c + Vector2(-.12, -.67) * m, Vector2(.24, .81) * m), WHITE)
		draw_rect(Rect2(c + Vector2(-.12, .35) * m, Vector2(.24, .24) * m), WHITE)
	else:
		for x in [-.35, .12]:
			draw_rect(Rect2(c + Vector2(x, -.45) * m, Vector2(.23, .9) * m), WHITE)


func _smoke(c: Vector2, p: int):
	for i in 5:
		var t := fposmod(clock * .35 + i * .2 + p * .13, 1.)
		var q := c + Vector2(.39 * t + .04 * sin(11 * t + clock), -.89 * t) * tile
		draw_circle(q, (.054 + .065 * t) * tile, Color(.98, .92, .82, .52 * (1 - t)))


func _ripples():
	for i in ponds.size():
		var c := origin + ponds[i] * tile
		if not view.has_point(c):
			continue
		var t := sin(clock * 1.9 + 123.67 * i)
		var a := c + Vector2(cos(i * 112.97) * .26 + sin(clock * .9 + i * 37.) * .08, sin(i * 5.6) * .23) * tile
		var tail := Vector2(.24 + .09 * t, 0) * tile
		draw_line(a - tail * .5, a + tail * .5, Color(.8, .99, .92, .29 + t * .21) * light, maxf(1, tile * .027))
		draw_line(
			a + Vector2(0, .07) * tile,
			a + Vector2(0, .07) * tile + tail * .55,
			Color(.8, .99, .92, .17 + t * .09) * light,
			maxf(1, tile * .027)
		)


func _pos(a: Dictionary, key: int) -> Vector2:
	# Preserve prior states outside the model. Saves, routefinding and
	# interaction always refer to the actual simulation coordinates.
	var current: Vector2 = a.pos
	var t: float = sim.s.elapsed
	if not animated.has(key) or not is_same(animated[key][0], a):
		animated[key] = [a, t, current, current]
	var pair: Array = animated[key]
	if pair[1] != t:
		pair[2] = pair[3]
		pair[3] = current
		pair[1] = t
	if not animating or timescale > 5:
		pair[2] = current
		return origin + current * tile
	var prev: Vector2 = pair[2]
	return origin + prev.lerp(current, clampf(progress, 0, 1)) * tile


func _unit(k: String, base: Vector2, frame: int, face: int, tint: Color, raider: bool):
	var size := maxf(22, tile * (1.02 if raider else .90))
	var r := Rect2(base - Vector2(.5, .87) * size, Vector2.ONE * size)
	if face < 0:
		r.size.x *= -1
	_shadow(base, size * .68, size * .28, .91)
	draw_texture_rect_region(_tex("units/" + k), r, Rect2(frame * 32, 0, 32, 32), tint)


func _cargo(item: String, c: Vector2, big: bool):
	var w := maxf(17, tile * .44) if big else maxf(11, tile * .31)
	if big:
		draw_circle(c, w * .63, Color("592b21"))
		draw_circle(c, w * .56, Color("ffd170"))
	draw_texture_rect(_tex("icons/" + item), Rect2(c - Vector2.ONE * w * .5, Vector2.ONE * w), false)


func person_center(v: Dictionary) -> Vector2:
	if not sim or not sim.s.has("elapsed"):
		return origin + v.pos * tile
	var center := _pos(v, v.id)
	var here := Vector2i(v.pos.round())
	var cell: int = sim.cell(here)
	var visit = sim.s.buildings.get(cell)
	# Keep faces off the well roof and give gatherers space around a tree.
	if (visit and visit.k in ["well", "gate", "lantern", "bell"]) or sim.s.nodes.has(cell):
		var proximity := 1.0 - smoothstep(.12, .5, Vector2(here).distance_to(v.pos))
		center += Vector2(-.29 if v.id % 2 == 0 else .29, .25) * tile * proximity
	return center


func _person(v: Dictionary):
	var id: int = v.id
	var c := person_center(v)
	if not view.grow(tile).has_point(c):
		return
	if v.sleeping:
		return
	var t := clock * 1.5 + id * .17
	var foot := c + Vector2(0, .31) * tile
	var f := 0
	if v.walking:
		f = 1 + int(t * 6) % 6
	elif v.act in ["build", "farm", "craft", "gather", "cook", "supply"]:
		f = 7 + [0, 1, 2, 1][int(t * 5) % 4]
		if v.get("rate", 0) > 0 and v.rate < 1 and tile >= 42:
			_meter(foot + Vector2(0, .07) * tile, v.rate, Color("e0e9ac"), tile * .55)
	else:
		foot.y += sin(t * 4) * tile * .018
	_unit("villager%d" % (id % 8), foot, f, v.facing, light.lerp(WHITE, .55), false)
	if v.amount > 0 and not v.load.is_empty():
		_cargo(v.load, foot + Vector2(.18 * v.facing, -.26) * tile, false)
	if v.health < 40 or v.hunger > 86:
		_badge(foot - Vector2(0, .93) * tile, Color("bf372b"))


func _bandit(a: Dictionary, index: int):
	var c := _pos(a, -1 - index)
	if not view.grow(tile * 2).has_point(c):
		return
	var foot := c + Vector2(0, .31) * tile
	var f := int(clock * 9) % 8 if a.caught <= 0 else 0
	var pulse := sin(clock * 9) * .12
	var danger := Color("e34e23") if not a.fleeing else Color("c1c1bc")
	draw_arc(foot, maxf(tile * .34, 8), 0, TAU, 24, Color("491e25"), maxf(tile * .103, 4))
	draw_arc(foot, maxf(tile * .34, 8), 0, TAU, 24, danger, maxf(tile * .051, 2))
	if a.caught > 0 or a.slow > 0:
		draw_arc(foot - Vector2(0, tile * .20), tile * .44, clock * 3, clock * 3 + 4.5, 32, Color("b7f1ff"), 2)
	_unit(a.k, foot, f, a.facing, Color(1.6, 1.2, 1.2) if a.flash > 0 else WHITE, true)
	var bar := foot - Vector2(0, tile * .84)
	_meter(bar, a.nerve / a.max_nerve, danger, maxf(23, tile * .79))
	if a.qty > 0:
		_cargo(a.good, bar - Vector2(0, maxf(18, tile * (.37 + pulse * .3))), true)


func _pulse(p: int, c: Vector2, b: Dictionary):
	var t := clampf(b.glow / .6, 0, 1)
	var hue := Color(1, .93, .57, .87 * t)
	if b.k == "lantern" and b.has("aim"):
		var q: Vector2 = origin + tile * b.aim
		var w := c - Vector2(0, tile * .3)
		var fan := (q - w).orthogonal().normalized() * tile * .48
		if fan.length_squared() > .1:
			draw_colored_polygon(PackedVector2Array([w, q + fan, q - fan]), Color(1, .77, .27, .29 * t))
		draw_line(w, q, hue, maxf(1, tile * .04))
		_glow(q, tile, t)
	elif b.k == "bell":
		var radius: float = sim.defense_range(p) * tile * (1.18 - t)
		draw_arc(c, radius, 0, TAU, 52, hue, 2.5, true)
		draw_arc(c, radius * .85, 0, TAU, 52, hue, 1.5, true)
	else:
		for i in 9:
			var off := Vector2.from_angle(i * TAU / 9)
			var a := c + tile * off * (1 - t) * .60
			draw_line(a, a + off * tile * .095, hue, 2.5)


func _weather():
	var snow: bool = sim.s.weather == "snow"
	var rain: bool = sim.s.weather == "rain"
	var area := view.size
	var many := 157 if rain or snow else 27
	for i in many:
		var z := .65 + fposmod(i * .871, .56)
		var x := fposmod(i * 131.78 + sin(i * 17.47) * 307 + clock * (77 if rain else 18) * z, area.x)
		var y := fposmod(
			i * 273.14 + cos(i * 130.31) * 293 + clock * (540 if rain else (70 if snow else -6)) * z, area.y
		)
		var c := Vector2(x + sin(clock * z + i) * 8, y)
		if rain:
			draw_line(c, c + Vector2(2, 12) * z, Color(.82, .87, .91, .39), 1.7)
		elif snow:
			draw_rect(Rect2(c, Vector2.ONE * 3.25 * z), Color(1, 1, 1, .63))
		else:
			var intensity := .38 + .32 * sin(clock * z * 2 + i)
			var tint := Color(1., .95, .55, intensity)
			if night > .32:
				_glow(c, 14, intensity * .74)
			draw_rect(Rect2(c, Vector2.ONE * 2.5 * z), tint)
