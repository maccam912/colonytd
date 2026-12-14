extends Node2D

const A = preload("res://scripts/almanac.gd")
const Sim = preload("res://scripts/sim.gd")
const Ledger = preload("res://scripts/ledger.gd")
const Audio = preload("res://scripts/audio.gd")
const FACE = preload("res://assets/fonts/YoungSerif-Regular.ttf")
const BOLD = preload("res://assets/fonts/AtkinsonHyperlegible-Bold.ttf")
const BODY = preload("res://assets/fonts/AtkinsonHyperlegible-Regular.ttf")
const ART = preload("res://assets/art/dusk.png")
const DARK = Color("0a192e")
const FRAME = Color("395674")
const PANEL = Color("10263f")
const DEEP = Color("0a1f36")
const BUTTON = Color("203e5b")
const CYAN = Color("7ee7d3")
const WHITE = Color("fff6db")
const MUTED = Color("afc7dc")
const GOLD = Color("ffd574")
const RED = Color("ff9a82")
const TEAL = Color("166369")
const GOODS = ["wood", "stone", "food", "ink"]
const DIFF = ["Calm", "Keeper", "Tempest"]
var savebook = Ledger.new()
var data: Dictionary
var sim
var sound = Audio.new()
var W := 1280.0
var H := 720.0
var left := 0.0
var right := 1280.0
var roof := 0.0
var base := 720.0
var clock := 0.0
var ui_time := 0.0
var page := "title"
var modal := ""
var region := 0
var picked := 0
var tab := 0
var item := ""
var selected := -1
var plot := -1
var speed := 1
var stalled := false
var aimed := false
var actions := []
var pressed := ""
var pointer := Vector2(-1000, -1000)
var cache := {}
var where := Vector2.ZERO
var tile := 60.0
var rail := 0.0
var transition := 0.0
var last_msg := ""
var msg_time := 0.0
var shadow: Texture2D
var glimmer: Texture2D
var details := 0
var section := 0
var menu_prev := ""
var day_ledger: Dictionary = {}
var boxes := {}
var night_mix := 0.0


func layout():
	var screen := get_viewport_rect().size
	W = screen.x
	H = screen.y
	left = 14
	right = W - 14
	roof = 10
	base = H - 10
	if OS.has_feature("android"):
		var safe := DisplayServer.get_display_safe_area()
		var device := Vector2(DisplayServer.screen_get_size())
		if safe.size.x > 0 and device.x > 0 and safe.size.x > device.x * 0.65:
			left = maxf(left, W * safe.position.x / device.x + 6)
			right = minf(right, W * safe.end.x / device.x - 6)
			roof = maxf(roof, H * safe.position.y / device.y + 2)
			base = minf(base, H * safe.end.y / device.y - 2)
	rail = right - clampf((right - left) * 0.266, 323, 395)
	tile = minf((rail - left - 5) / 13.9, (base - roof - 112) / 8.94)
	where = Vector2((rail + left) / 2 - 6 * tile, (base + roof + 36) / 2 - 3.5 * tile)


func texture(path: String):
	if not cache.has(path):
		cache[path] = load("res://assets/" + path + ".png")
	return cache[path]


func icon(id: String, x: float, y: float, size := 34.0, tint := Color.WHITE):
	draw_texture_rect(texture("icons/" + id), Rect2(x - size / 2, y - size / 2, size, size), false, tint)


func plate(r: Rect2, fill := PANEL, stroke := FRAME, radius := 10, depth := 0):
	var style = [fill, stroke, radius, depth]
	if not boxes.has(style):
		var box := StyleBoxFlat.new()
		box.bg_color = fill
		box.border_color = stroke
		box.set_border_width_all(2 if stroke.a > 0 else 0)
		box.set_corner_radius_all(radius)
		box.anti_aliasing = true
		box.shadow_size = depth
		box.shadow_color = Color(0.008, 0.023, 0.067, 0.48)
		box.shadow_offset = Vector2(0, depth * 0.48)
		boxes[style] = box
	draw_style_box(boxes[style], r)


# Text uses top-left coordinates with optional centered alignment in a fixed line.
func txt(t, x: float, y: float, size := 22, color := WHITE, font: Font = BOLD, width := -1.0, align := 0):
	var string := str(t)
	var length := font.get_string_size(string, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var fs := size
	if width > 0 and length > width:
		fs = maxi(12, floori(size * width / length))
		length = font.get_string_size(string, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if align == 1:
		x += (width - length) * 0.5
	elif align == 2:
		x += width - length
	draw_string(
		font,
		Vector2(roundf(x), roundf(y + font.get_ascent(fs) + (size - fs) * 0.45)),
		string,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		fs,
		color
	)


func mid(t, x, y, w, size := 22, c := WHITE, f: Font = BOLD):
	txt(t, x, y, size, c, f, w, 1)


func prose(
	t: String, x: float, y: float, width: float, size := 22, c := MUTED, center := false, limit := 10
) -> float:
	var lines := []
	var line := ""
	for word in t.split(" "):
		if (
			not line.is_empty()
			and BODY.get_string_size(line + " " + word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width
		):
			lines.append(line)
			line = ""
		line += ("" if line.is_empty() else " ") + word
	if line != "":
		lines.append(line)
	if lines.size() > limit and size > 15:
		return prose(t, x, y, width, size - 1, c, center, limit)
	for part in lines:
		txt(part, x, y, size, c, BODY, width, 1 if center else 0)
		y += size + 5
	return y


func hit(r: Rect2, key: String):
	actions.append([r, key])


func action_at(p: Vector2) -> String:
	for i in range(actions.size() - 1, -1, -1):
		if actions[i][0].has_point(p):
			return actions[i][1]
	return ""


func button(key: String, r: Rect2, label: String, style := "plain", font_size := 22, ico := ""):
	var bg := BUTTON
	var edge := FRAME
	var fg := WHITE
	match style:
		"gold":
			bg = GOLD
			fg = DARK
			edge = Color("ffe9ab")
		"teal":
			bg = TEAL
			edge = Color("3eaaa6")
		"off":
			bg = DEEP
			edge = Color("253f57")
			fg = Color("7993a9")
		"danger":
			bg = Color("673747")
			edge = Color("a95b62")
		"clear":
			bg = DEEP
	var active := style != "off"
	if active and pressed == key:
		bg = bg.lightened(0.24)
	plate(r, bg, edge, 10, 2)
	if active:
		hit(r, key)
	var ix := 0.0
	if ico != "":
		var sz := minf(38, r.size.y - 12)
		icon(ico, r.get_center().x if label.is_empty() else r.position.x + sz / 2 + 12, r.get_center().y, sz)
		ix = sz + 7
	if label != "":
		mid(label, r.position.x + ix + 5, r.get_center().y - font_size * 0.63, r.size.x - ix - 10, font_size, fg)


func badge(k: String, lv: int, x: float, y: float, size: float, tint := Color.WHITE):
	var art = texture("buildings/" + k + "_" + str(lv))
	draw_texture_rect(
		art, Rect2(x - size / 2, y - size * (0.75 if k == "lamp" else 0.94), size, size * 1.5), false, tint
	)


func cost(v: Array, x: float, y: float, w: float, large := false):
	var d := 0
	for n in v:
		if n > 0:
			d += 1
	if d == 0:
		return
	var step := minf(w / d, 68 if large else 52)
	x += (w - step * d) / 2
	for j in 4:
		if not v[j]:
			continue
		icon(GOODS[j], x + 12, y + 13, 27 if large else 22)
		txt(v[j], x + 25, y, 22 if large else 19, WHITE if v[j] <= sim.s.stock[j] else RED, BOLD, step - 24)
		x += step


func toast(t: String, secs := 2.6):
	last_msg = t
	msg_time = secs


func dim():
	draw_rect(Rect2(0, 0, W, H), Color(0.012, 0.042, 0.10, 0.76))
	actions.clear()


func popup(title: String, w: float, h: float, close := true) -> Vector2:
	dim()
	var p := Vector2((W - w) / 2, (H - h) / 2)
	plate(Rect2(p, Vector2(w, h)), PANEL, Color("618197"), 20, 16)
	mid(title, p.x + 66, p.y + 19, w - 132, 33, GOLD, FACE)
	if close:
		button("close", Rect2(p.x + w - 65, p.y + 12, 53, 53), "×", "plain", 30)
	return p + Vector2(26, 82)


func stars(mask: int, x: float, y: float, size := 33.0):
	for j in 3:
		icon("medal", x + j * (size + 5), y, size, Color.WHITE if mask & (1 << j) else Color("656779"))


func resource_notice(v: Array) -> String:
	var parts = []
	for j in 4:
		var shortfall: int = v[j] - sim.s.stock[j]
		if shortfall > 0:
			parts.append("%d %s" % [shortfall, ["timber", "stone", "food", "ink"][j]])
	return "Need " + ", ".join(parts)
