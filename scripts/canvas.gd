extends Node2D

const A = preload("res://scripts/almanac.gd")
const Sim = preload("res://scripts/sim.gd")
const Ledger = preload("res://scripts/ledger.gd")
const Audio = preload("res://scripts/audio.gd")
const FACE = preload("res://assets/fonts/YoungSerif-Regular.ttf")
const PIX = preload("res://assets/fonts/Wharf.ttf")
const BOLD = preload("res://assets/fonts/AtkinsonHyperlegible-Bold.ttf")
const BODY = preload("res://assets/fonts/AtkinsonHyperlegible-Regular.ttf")
const ART = preload("res://assets/art/dusk.png")
const DARK = Color("0a192e")
const INK = Color("392432")
const UMBER = Color("644031")
const RUST = Color("94392a")
const JADE = Color("0f5759")
const WARN = Color("aa2227")
const IVORY = Color("fff2cb")
const RULE = Color("cc995e")
# Game effects are intentionally brighter than the printing inks.
const CYAN = Color("7ee7d3")
const GOLD = Color("ffd574")
const RED = Color("ff9a82")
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
var sheet := ""
var opened := 0.0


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
	rail = right - clampf((right - left) * 0.285, 348, 412)
	tile = minf((rail - left - 5) / 13.9, (base - roof - 125) / 8.94)
	where = Vector2((rail + left) / 2 - 6 * tile, (base + roof + 16) / 2 - 3.5 * tile)


func texture(path: String):
	if not cache.has(path):
		cache[path] = load("res://assets/" + path + ".png")
	return cache[path]


func icon(id: String, x: float, y: float, size := 34.0, tint := Color.WHITE):
	draw_texture_rect(texture("icons/" + id), Rect2(x - size / 2, y - size / 2, size, size), false, tint)


# Timber and paper use native 2-pixel borders at every phone aspect.
func skin(id: String, rect: Rect2, inset := 8, tint := Color.WHITE):
	var r := Rect2(rect.position.round(), rect.size.round())
	var key = [id, inset, tint]
	if not boxes.has(key):
		var box := StyleBoxTexture.new()
		box.texture = texture("interface/" + id)
		box.modulate_color = tint
		for side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
			box.set_texture_margin(side, inset)
			box.set_expand_margin(side, 0)
		box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		boxes[key] = box
	# Nine-patching in art coordinates keeps pixel edges and brass hardware crisp.
	draw_set_transform(r.position, 0, Vector2(2, 2))
	draw_style_box(boxes[key], Rect2(Vector2.ZERO, r.size / 2))
	draw_set_transform(Vector2.ZERO)


func art(path: String, x: float, y: float, w: float, h: float, tint := Color.WHITE):
	draw_texture_rect(texture(path), Rect2(roundf(x), roundf(y), roundf(w), roundf(h)), false, tint)


func portrait(who: String, x: float, bottom: float, size: float):
	if who == "captain" and fmod(clock, 4.8) > 4.61:
		who = "blink"
	art("portraits/" + who, x, bottom - size, size, size)


func rule(x: float, y: float, w: float, col := RULE):
	draw_rect(Rect2(x, y, w, 2), col)
	draw_rect(Rect2(x, y + 2, w, 1), Color("fff5cb"))


func entry(r: Rect2, chosen := false):
	if chosen:
		draw_rect(r, Color("f3c375"))
		draw_rect(Rect2(r.position, Vector2(5, r.size.y)), RUST)
	rule(r.position.x + 4, r.end.y - 2, r.size.x - 8)


func ribbon(title: String, x: float, y: float, w: float, h := 68.0, green := false):
	# Folded ends run to the bottom. Keep the text on the front strip.
	skin("ensign" if green else "ribbon", Rect2(x, y, w, h), 14)
	mid(title, x + 39, y + h * 0.39 - 18, w - 78, 30, Color("541c29") if not green else DARK, FACE)
	mid(title, x + 39, y + h * 0.39 - 20, w - 78, 30, IVORY, FACE)


func round_key(key: String, r: Rect2, ico: String):
	hit(r, key)
	var drop := 3 if pressed == key else 0
	var size := minf(r.size.x, r.size.y)
	var c := r.get_center() + Vector2(0, drop)
	art("interface/" + ("seal" if key == "close" else "brass"), c.x - size / 2, c.y - size / 2, size, size)
	if not ico.is_empty():
		icon(ico, c.x, c.y, size * 0.61)
	else:
		for v in [Vector2(1, 1), Vector2(-1, 1)]:
			draw_line(c - 9 * v, c + 9 * v, IVORY, 5)


# Text uses top-left coordinates with optional centered alignment in a fixed line.
func txt(t, x: float, y: float, size := 22, color := INK, font: Font = BOLD, width := -1.0, align := 0):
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
	if font == PIX:
		y += maxi(0, (size - fs) / 2)
	draw_string(
		font,
		Vector2(roundf(x), roundf(y + font.get_ascent(fs) + ((size - fs) * 0.45 if font != PIX else 0.0))),
		string,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		fs,
		color
	)


func mid(t, x, y, w, size := 22, c := INK, f: Font = BOLD):
	txt(t, x, y, size, c, f, w, 1)


func prose(
	t: String, x: float, y: float, width: float, size := 22, c := UMBER, center := false, limit := 10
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
	var active := style != "off"
	var down := active and key == pressed
	var kind: String = (
		{"teal": "spruce", "gold": "saffron", "plain": "cream", "off": "slate", "danger": "coral"}
		. get(style, style)
	)
	var bright: bool = kind in ["saffron", "cream", "pine"]
	var fg := INK if bright else (Color("f7e1bf") if active else Color("dec6ae"))
	if active:
		hit(r, key)
	var q := r
	if down:
		q.position.y += 4
		q.size.y -= 4
	skin(kind, q, 8, Color("ffead0") if down else Color.WHITE)
	var cy := q.get_center().y - 2
	var width := q.size.x - 32
	var label_font: Font = PIX if font_size < 26 else FACE
	var fs := 24 if font_size >= 20 and font_size < 26 else font_size
	var avail := width
	var gap := 0.0
	var sz := 0.0
	if ico != "":
		sz = minf(40, q.size.y - 19)
		gap = sz + 7 if not label.is_empty() else sz
		avail -= gap
		var tw := minf(avail, label_font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		icon(ico, q.get_center().x - (tw + gap) / 2 + sz / 2, cy, sz)
	if not label.is_empty():
		if label in ["‹", "›", "×", "+", "−", "→"]:
			label_font = BOLD
			fs = 34
		mid(
			label,
			q.position.x + 16 + gap,
			cy - fs * (0.46 if label_font == PIX else 0.6),
			avail,
			fs,
			fg,
			label_font
		)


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
		txt(v[j], x + 25, y, 22 if large else 19, INK if v[j] <= sim.s.stock[j] else WARN, BOLD, step - 24)
		x += step


func toast(t: String, secs := 2.6):
	last_msg = t
	msg_time = secs


func dim():
	draw_rect(Rect2(0, 0, W, H), Color(0.065, 0.037, 0.104, 0.65))
	actions.clear()


func popup(title: String, w: float, h: float, close := true) -> Vector2:
	dim()
	# Move the paper, its contents and its touch geometry as a single sheet.
	var settle := 1.0 - clampf((ui_time - opened) / 0.16, 0.0, 1.0) if data.motion else 0.0
	var p := Vector2((W - w) / 2, (H - h) / 2 + roundf(13 * settle * settle))
	skin("journal", Rect2(p + Vector2(0, 6), Vector2(w, h - 6)), 10)
	var span := clampf(FACE.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 140, 325, w - 148)
	ribbon(
		title,
		W / 2 - span / 2,
		p.y - 4,
		span,
		72,
		modal in ["ledger", "guide", "harbour", "trade", "roster", "forecast"]
	)
	if close:
		round_key("close", Rect2(p.x + w - 80, p.y + 12, 66, 66), "")
	return p + Vector2(26, 82)


func stars(mask: int, x: float, y: float, size := 33.0):
	for j in 3:
		icon("medal", x + j * (size + 5), y, size, Color.WHITE if mask & (1 << j) else Color("9a73638a"))


func resource_notice(v: Array) -> String:
	var parts = []
	for j in 4:
		var shortfall: int = v[j] - sim.s.stock[j]
		if shortfall > 0:
			parts.append("%d %s" % [shortfall, ["timber", "stone", "food", "ink"][j]])
	return "Need " + ", ".join(parts)
