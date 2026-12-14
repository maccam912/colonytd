extends Node2D
## Printed broadsheets, brass keys and the tools shared by the field and books.
const Sim = preload("res://game/sim.gd")
const Files = preload("res://game/files.gd")
const Mix = preload("res://game/music.gd")
const Face = preload("res://assets/fonts/YoungSerif-Regular.ttf")
const Bold = preload("res://assets/fonts/AtkinsonHyperlegible-Bold.ttf")
const Body = preload("res://assets/fonts/AtkinsonHyperlegible-Regular.ttf")
const INK = Color("25291d")
const PINE = Color("1c392f")
const SHADE = Color("0c211c")
const MILK = Color("fff3cc")
const STRAW = Color("ffd574")
const TERRA = Color("a33924")
const CLAY = Color("84311f")
const GREY = Color("62563e")
const RULE = Color("b9a671")
const HERB = Color("32583e")
const MINT = Color("b6e7a4")
const RISK = Color("ffaf78")
const CATS = [
	["house", "well", "barn", "road", "clinic", "market"],
	["field", "orchard", "fishery", "mill", "bakery"],
	["woodcut", "quarry", "workshop", "weaver"],
	["wall", "gate", "lantern", "bell", "snare", "hedge"]
]
const SECTIONS = ["Village", "Food", "Craft", "Defence"]
const SPEED = [0, 1, 3, 8]
var files = Files.new()
var mix = Mix.new()
var sim = Sim.new()
var prefs: Dictionary
var screen := "cover"
var modal := ""
var back_to := ""
var region := 0
var difficulty := 1
var number := 137
var slot := -1
var sub := 0
var leaf := 0
var citizen := -1
var selected := -1
var store_from := -1
var dest_index := 0
var category := 0
var drawer := ""
var tool := ""
var first := -1
var finish_at := -1
var pathing := false
var live_path := []
var path_key := []
var breach := false
var clock := 0.0
var wall_clock := 0.0
var blend := 0.0
var scale_map := 55.0
var focus := Vector2(23, 20)
var origin: Vector2
var speed := 0
var previous_speed := 1
var notice := ""
var until := -1.0
var note_tone := ""
var note_place := -1
var menu_time := 0.0
var held := ""
var hits := []
var tex := {}
var world
var w := 1280.0
var h := 720.0
var left := 16.0
var right := 1264.0
var top := 12.0
var bottom := 708.0
var picks := []
var planned_cost := {}
var block_reason := ""
var follow := -1


func layout():
	var viewport := get_viewport_rect().size
	w = viewport.x
	h = viewport.y
	left = 14
	right = w - 14
	top = 10
	bottom = h - 10
	if OS.has_feature("android"):
		var safe := DisplayServer.get_display_safe_area()
		var total := DisplayServer.screen_get_size()
		if total.x > 0 and safe.size.x > total.x * 0.65:
			left = maxf(left, w * safe.position.x / total.x + 6)
			right = minf(right, w * safe.end.x / total.x - 6)
			top = maxf(top, h * safe.position.y / total.y + 4)
			bottom = minf(bottom, h * safe.end.y / total.y - 5)


func image(id: String) -> Texture2D:
	if not tex.has(id):
		tex[id] = load("res://art/" + id + ".png")
	return tex[id]


func art(id: String, r: Rect2, tint := Color.WHITE):
	draw_texture_rect(image(id), Rect2(r.position.round(), r.size.round()), false, tint)


func stamp(id: String, x: float, y: float, size: float, tint := Color.WHITE):
	var section := "icons/"
	if id in Sim.B:
		section = "build/"
	if id in ["wood", "stone"]:
		section = "icons/"
	if id.begins_with("villager") or id in Sim.INTRUDERS:
		draw_texture_rect_region(
			image("units/" + id), Rect2(x - size * .5, y - size * .5, size, size), Rect2(0, 0, 32, 32), tint
		)
		return
	var a := image(section + id)
	var width := size * minf(1, float(a.get_width()) / a.get_height())
	art(section + id, Rect2(x - width / 2, y - size / 2, width, size), tint)


func text(t, x: float, y: float, size := 22, c := INK, f: Font = Bold, span := -1.0, align := 0.0):
	var s := str(t)
	var used := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var fs := size
	if span > 0 and used > span:
		fs = maxi(12, floori(size * span / used))
		used = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var px := x + (span - used) * align
	draw_string(
		f,
		Vector2(roundf(px), roundf(y + f.get_ascent(fs) + (size - fs) * 0.51)),
		s,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		fs,
		c
	)


func mid(t, x: float, y: float, width: float, size := 22, c := INK, f: Font = Bold):
	text(t, x, y, size, c, f, width, 0.5)


func lines(
	t: String, x: float, y: float, width: float, size := 22, c := INK, count := 6, center := false
) -> float:
	var parts := []
	var row := ""
	for word in t.split(" "):
		if row != "" and Body.get_string_size(row + " " + word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			parts.append(row)
			row = ""
		if row != "":
			row += " "
		row += word
	parts.append(row)
	if parts.size() > count and size > 16:
		return lines(t, x, y, width, size - 1, c, count, center)
	for part in parts:
		text(part, x, y, size, c, Body, width, .5 if center else 0.0)
		y += size + 5
	return y


func rule(x: float, y: float, width: float, col := RULE):
	draw_rect(Rect2(x, y, width, 1.5), col)


func paint(r: Rect2, kind: String):
	art("print/" + kind, r)


func frame(r: Rect2, kind := "paper"):
	draw_rect(Rect2(r.position + Vector2(1, 5), r.size), Color("0d191884"))
	draw_rect(r.grow(2), SHADE)
	paint(r, kind)
	var tint := RULE if kind == "paper" else Color("dcb76b")
	draw_rect(r.grow(-5), tint, false, 1.4)
	for x in [r.position.x + 6, r.end.x - 6]:
		for y in [r.position.y + 6, r.end.y - 6]:
			draw_rect(Rect2(x - 2, y - 2, 5, 5), tint)


func hit(id: String, r: Rect2):
	hits.append([id, r])


func action_at(pt: Vector2) -> String:
	for j in range(hits.size() - 1, -1, -1):
		if hits[j][1].has_point(pt):
			return hits[j][0]
	return ""


func key(id: String, r: Rect2, label: String, kind := "leaf", size := 23, ico := ""):
	var down := held == id and kind != "off"
	if kind != "off":
		hit(id, r)
	var c := MILK if kind in ["leaf", "red", "brown", "ink"] else INK
	if kind == "off":
		c = GREY
	var rr := Rect2(
		r.position.round() + Vector2(0, 3 if down else 0), r.size.round() - Vector2(0, 3 if down else 0)
	)
	draw_rect(rr, SHADE)
	var inside := Rect2(rr.position + Vector2(2, 2), rr.size - Vector2(4, 6))
	paint(inside, "sage" if kind == "off" else kind)
	if down:
		draw_rect(inside, Color("1c211a30"))
	draw_rect(inside.grow(-3), Color(c, 0.36), false, 1)
	var gap := 0.0
	if ico != "":
		var side := minf(r.size.y - 12, 49)
		gap = side + 5
		stamp(ico, inside.position.x + 10 + side / 2, inside.get_center().y, side)
	if label != "":
		mid(
			label,
			inside.position.x + 10 + gap,
			inside.get_center().y - size * .62,
			inside.size.x - gap - 20,
			size,
			c,
			Face if size >= 25 else Bold
		)


func press_line(id: String, r: Rect2, active := false):
	hit(id, r)
	if held == id or active:
		draw_rect(r, Color("c7aa655e"))
	rule(r.position.x + 4, r.end.y - 1, r.size.x - 8)


func badge(t: String, r: Rect2, bad := false):
	paint(r, "red" if bad else "leaf")
	mid(t, r.position.x + 4, r.get_center().y - 13, r.size.x - 8, 21, MILK)


func meter(x: float, y: float, width: float, v: float, tint := HERB):
	draw_rect(Rect2(x, y, width, 11), Color("cab886"))
	draw_rect(Rect2(x, y, width * clampf(v, 0, 1), 11), tint)


func costs(d: Dictionary, x: float, y: float, width: float, dark := false):
	var a := []
	for k in d:
		if d[k] > 0:
			a.append(k)
	if a.is_empty():
		return
	var inc := minf(width / a.size(), 82.0)
	x += (width - a.size() * inc) / 2
	for k in a:
		stamp(k, x + 15, y + 16, 31)
		text(
			d[k],
			x + 32,
			y + 2,
			22,
			(MILK if dark else INK) if sim.total(k) >= d[k] else (RISK if dark else TERRA),
			Bold,
			inc - 32
		)
		x += inc


func book(title: String, width: float, height: float, close := true) -> Vector2:
	hits.clear()
	draw_rect(Rect2(0, 0, w, h), Color("101d1bb2"))
	var drop := roundf(12 * pow(clampf(1 - (wall_clock - menu_time) * 6, 0, 1), 2)) if prefs.motion else 0.0
	var x := (left + right - width) / 2
	var y := (h - height) / 2 + drop
	var r := Rect2(x, y, width, height)
	frame(r)
	paint(Rect2(x + 9, y + 9, width - 18, 66), "leaf")
	art("print/barley_l", Rect2(x + 39, y + 21, 118, 34))
	art("print/barley", Rect2(r.end.x - 201, y + 21, 118, 34))
	mid(title, x + 110, y + 17, width - 220, 34, MILK, Face)
	if close:
		key("close", Rect2(r.end.x - 70, y + 14, 56, 55), "×", "red", 31)
	return Vector2(x + 26, y + 90)


func person(id: int) -> Dictionary:
	for v in sim.s.people:
		if v.id == id:
			return v
	return {}


func avatar(v) -> String:
	return "villager" + str(v.id % 8)


func say(t: String, p := -1, tone := "info"):
	notice = t
	note_place = p
	note_tone = tone
	until = wall_clock + 4.1


func inventory_string(d: Dictionary) -> String:
	var items := []
	for k in d:
		if d[k]:
			items.append(str(d[k]) + " " + k)
	return ", ".join(items) if not items.is_empty() else "None"


func pos(p: int) -> Vector2:
	return origin + Vector2(Sim.xy(p)) * scale_map


func grid(p: Vector2) -> int:
	return Sim.cell(Vector2i(((p - origin) / scale_map).round()))
