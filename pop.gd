extends RefCounted
# The Arcade Pop look: chunky outlined lettering, glossy buttons with hard shadows, key caps, token chip.

const INK := Color("1b0b33")
const PINK := Color("ff2f7d")
const PURPLE := Color("8b45ff")
const YELLOW := Color("ffe03b")
const AMBER := Color("ffb300")
const SKY := Color("2fc8ff")
static var font: FontFile


static func f() -> FontFile:
	if font == null:
		font = load("res://fonts/LilitaOne.ttf")
		font.set_extra_spacing(0, TextServer.SPACING_SPACE, 3)
		font.fallbacks = [load("res://fonts/Quicksand.ttf")]
	return font


static func width(t: String, fs: int) -> float:
	return f().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


static func text(ci: CanvasItem, t: String, at: Vector2, fs: int, col: Color, edge := 0.0, align := 0) -> void:
	# at = middle of the baseline (align 0) or its left end (align 1); edge = outline as a part of the letter size
	var o := at - Vector2(width(t, fs) * 0.5 if align == 0 else 0.0, 0)
	if edge > 0.0:
		var w := maxi(int(fs * edge), 3)
		ci.draw_string_outline(f(), o + Vector2(0, fs * 0.08), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, w, INK)
		ci.draw_string_outline(f(), o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, w, INK)
	ci.draw_string(f(), o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


static func box(ci: CanvasItem, r: Rect2, rad: float, fill: Color, line := INK, lw := 5.0, hard := 6.0, soft := 0.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(int(rad))
	sb.corner_detail = 12
	if hard > 0.0:
		sb.bg_color = Color("0b0419", 0.75)
		ci.draw_style_box(sb, Rect2(r.position + Vector2(0, hard), r.size))
	sb.bg_color = fill
	sb.border_color = line
	sb.set_border_width_all(int(lw))
	if soft > 0.0:
		sb.shadow_color = Color(0.02, 0.01, 0.05, 0.5)
		sb.shadow_size = int(soft)
		sb.shadow_offset = Vector2(0, soft * 0.7)
	ci.draw_style_box(sb, r)


static func shine(ci: CanvasItem, r: Rect2, amt := 0.4) -> void:
	var y := r.position.y + 11.0
	for x in [r.position.x + 15.0, r.end.x - 15.0]:
		ci.draw_circle(Vector2(x, y), 2.5, Color(1, 1, 1, amt), true, -1.0, true)
	ci.draw_line(Vector2(r.position.x + 15.0, y), Vector2(r.end.x - 15.0, y), Color(1, 1, 1, amt), 5.0, true)


static func coin(ci: CanvasItem, at: Vector2, r: float) -> void:
	ci.draw_circle(at + Vector2(0, r * 0.18), r, Color("0b0419", 0.6), true, -1.0, true)
	ci.draw_circle(at, r, INK, true, -1.0, true)
	ci.draw_circle(at, r * 0.84, Color("ff9d00"), true, -1.0, true)
	ci.draw_circle(at - Vector2(0, r * 0.07), r * 0.74, Color("ffd42e"), true, -1.0, true)
	var star := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10.0
		star.append(at + Vector2(sin(a), -cos(a)) * r * (0.5 if i % 2 == 0 else 0.22) - Vector2(0, r * 0.05))
	ci.draw_colored_polygon(star, Color("fff7cf"))


class Hints extends Control:
	# "KEY : what it does" pairs, each key drawn as a key cap
	const Pop = preload("res://pop.gd")
	var text := "":
		set(v):
			text = v
			queue_redraw()
	var room := 0.0          # space on the right taken by the meter

	func _draw() -> void:
		var bits: Array = []
		var total := 0.0
		for p in text.split("      ", false):
			var q := p.split(" : ")
			var cap := q[0].strip_edges() if q.size() > 1 else ""
			var say := q[-1].strip_edges()
			say = say.left(1).to_upper() + say.substr(1)
			var cw := maxf(36.0, 20.0 + Pop.width(cap, 19)) if cap != "" else 0.0
			var lw := Pop.width(say, 20)
			bits.append([cap, say, cw, lw])
			total += cw + (9.0 if cap != "" else 0.0) + lw + 20.0
		total -= 20.0
		var x := maxf((size.x - room - total) * 0.5, 14.0)
		for b in bits:
			if b[0] != "":
				Pop.box(self, Rect2(x, 4, b[2], 35), 9, Color.WHITE, Pop.INK, 4, 5)
				Pop.text(self, b[0], Vector2(x + b[2] * 0.5, 28), 19, Pop.INK)
				x += b[2] + 9.0
			Pop.text(self, b[1], Vector2(x, 29), 20, Color.WHITE, 0.34, 1)
			x += b[3] + 20.0


class Chip extends Control:
	# how many tokens the player has, with a little hop when some come in
	const Pop = preload("res://pop.gd")
	var n := 0
	var plus := 0
	var t := 9.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(180, 60)

	func gain(k: int, total: int) -> void:
		plus = (plus if t < 1.6 else 0) + k
		n = total
		t = 0.0
		queue_redraw()

	func _process(d: float) -> void:
		if t < 2.0:
			t += d
			queue_redraw()

	func _draw() -> void:
		var hop := sin(clampf(t / 0.3, 0.0, 1.0) * PI) * 7.0 if t < 0.3 else 0.0
		var w := 62.0 + Pop.width(str(n), 26)
		Pop.box(self, Rect2(8, 8 - hop, w, 38), 19, Pop.PURPLE, Color.WHITE, 4, 6)
		Pop.coin(self, Vector2(26, 27 - hop), 22)
		Pop.text(self, str(n), Vector2(54, 36 - hop), 26, Color.WHITE, 0.24, 1)
		if t < 1.6 and plus > 0:
			Pop.text(self, "+%d" % plus, Vector2(w + 18, 38 - t * 8.0), 32, Color(Pop.YELLOW, 1.0), 0.3, 1)
