extends Control
# The power ring: the ball you aim your foot at, the power around it, and the quick shots underneath.

const SHOTS := [["Roller", Vector2(0.0, -0.25)], ["Curl", Vector2(0.45, 0.05)], ["Banana", Vector2(0.88, 0.0)], ["Chip", Vector2(0.0, 0.85)], ["Rocket", Vector2(0.0, -0.9)]]
const Pop = preload("res://pop.gd")
const SIZE := Vector2(560, 600)
const C := Vector2(260, 210)
const R := 122.0
const RING := 176.0
const A0 := -2.41                  # the ring runs clockwise from here to A1 (0 = straight up)
const A1 := 2.41
const GOOD := Vector2(0.77, 0.83)  # the Perfect zone
const WILD := 0.89                 # above this the ball starts to fly off line
const HEAT := [[0.0, Color("22e6c0")], [0.38, Color("7df24a")], [0.6, Color("ffe03b")], [0.78, Color("ff8a1f")], [1.0, Color("ff1f4b")]]

var spot := Vector2.ZERO
var power := 0.0
var charging := false
var a := Color(1.0, 0.2, 0.52)
var ball_col := Color(0.85, 0.14, 0.31):
	set(v):
		ball_col = v
		queue_redraw()
var ball_base := Color(1, 1, 1)
var pad := false
static var round_tex: ImageTexture      # the shading that makes the drawn ball look round


static func heat(t: float) -> Color:
	for i in HEAT.size() - 1:
		if t <= HEAT[i + 1][0]:
			return (HEAT[i][1] as Color).lerp(HEAT[i + 1][1], (t - float(HEAT[i][0])) / (float(HEAT[i + 1][0]) - float(HEAT[i][0])))
	return HEAT[-1][1]


static func word(t: float) -> String:
	if t < 0.35:
		return "SOFT"
	if t < 0.6:
		return "GOOD"
	if t < GOOD.x:
		return "HARD"
	if t <= GOOD.y:
		return "SWEET SPOT"
	return "HARD" if t < WILD else "WILD"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SIZE
	custom_minimum_size = SIZE
	if round_tex == null:
		var n := 192
		var im := Image.create(n, n, true, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var p := Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE
				var edge := clampf((1.0 - p.length()) * n * 0.5, 0.0, 1.0)
				var d := p.distance_to(Vector2(-0.3, -0.42))
				var lit := smoothstep(0.62, 0.0, d) * 0.6
				var dark := smoothstep(0.75, 1.55, d) * 0.62
				im.set_pixel(x, y, Color(1, 1, 1, lit * edge) if lit > dark else Color(0.1, 0.04, 0.23, dark * edge))
		im.generate_mipmaps()
		round_tex = ImageTexture.create_from_image(im)


func shot_rect(i: int) -> Rect2:
	return Rect2(C.x - 245 + i * 99, C.y + 300, 91, 62)


func pick(p: Vector2) -> bool:
	# p in this panel's own space; true if it landed on the ball or a quick shot
	for i in SHOTS.size():
		if shot_rect(i).has_point(p):
			choose(i)
			return true
	if p.distance_to(C) < R * 1.25:
		set_spot((p - C) / R)
		return true
	return false


func set_spot(s: Vector2) -> void:
	spot = s.limit_length(0.95)
	queue_redraw()


func choose(i: int) -> void:
	# pressing the same curling shot again bends it the other way
	var s: Vector2 = SHOTS[i][1]
	if spot.is_equal_approx(s):
		s.x = -s.x
	set_spot(s)


func current() -> int:
	for i in SHOTS.size():
		var s: Vector2 = SHOTS[i][1]
		if spot.distance_to(s) < 0.02 or spot.distance_to(Vector2(-s.x, s.y)) < 0.02:
			return i
	return -1


func _at(r: float, ang: float) -> Vector2:
	return C + Vector2(sin(ang), -cos(ang)) * r


func _arc(r: float, from: float, to: float, w: float, col: Color) -> void:
	# from / to are power values, 0..1
	var pts := PackedVector2Array()
	var n := maxi(int((to - from) * 90.0), 2)
	for i in n + 1:
		pts.append(_at(r, lerpf(A0, A1, lerpf(from, to, float(i) / n))))
	draw_polyline(pts, col, w, true)


func _ring(w: float, col: Color, off := Vector2.ZERO) -> void:
	var pts := PackedVector2Array()
	for i in 97:
		pts.append(_at(RING, lerpf(A0, A1, i / 96.0)) + off)
	draw_polyline(pts, col, w, true)
	for e in [pts[0], pts[-1]]:
		draw_circle(e, w * 0.5, col, true, -1.0, true)


func _draw() -> void:
	var live := power > 0.01
	for i in 4:
		_ring(50.0 + i * 5.0, Color(0.02, 0.01, 0.05, 0.13), Vector2(0, 9))
	_ring(50, Pop.INK)
	_ring(38, Color.WHITE)
	_ring(27, Color("3a1c66"))
	# past the Perfect zone the ball starts to fly wild
	_arc(RING, WILD, 1.0, 27.0, Color("7a1746"))
	draw_circle(_at(RING, A1), 13.5, Color("7a1746"), true, -1.0, true)
	if live:
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var n := maxi(int(power * 90.0), 2)
		for i in n + 1:
			var t := power * i / n
			pts.append(_at(RING, lerpf(A0, A1, t)))
			cols.append(heat(t))
		draw_circle(_at(RING, A0), 13.5, heat(0.0), true, -1.0, true)
		draw_polyline_colors(pts, cols, 27.0, true)
		if power > 0.06:
			_arc(RING + 7.0, 0.01, power - 0.03, 6.0, Color(1, 1, 1, 0.45))
	# the Perfect zone: candy stripes
	_arc(RING, GOOD.x, GOOD.y, 27.0, Pop.YELLOW)
	for i in 3:
		var t := lerpf(GOOD.x, GOOD.y, (i + 0.5) / 3.0)
		_arc(RING, t - 0.004, t + 0.004, 27.0, Color.WHITE)
	var hot := heat(power) if live else a
	if live:
		var h := _at(RING, lerpf(A0, A1, power))
		draw_circle(h + Vector2(0, 6), 28, Color("0b0419", 0.7), true, -1.0, true)
		draw_circle(h, 28, Pop.INK, true, -1.0, true)
		draw_circle(h, 21, Color.WHITE, true, -1.0, true)
		draw_circle(h, 11, hot, true, -1.0, true)
	_ball()
	# where her foot will hit
	var p := C + spot * R
	draw_circle(p + Vector2(0, 5), 30, Color("0b0419", 0.6), true, -1.0, true)
	draw_circle(p, 30, Color.WHITE, true, -1.0, true)
	draw_circle(p, 23, hot, true, -1.0, true)
	draw_circle(p, 7, Color.WHITE, true, -1.0, true)
	if live:
		Pop.text(self, str(roundi(power * 100.0)), C + Vector2(0, 190), 86, hot, 0.2)
		Pop.text(self, word(power) + "!", C + Vector2(0, 226), 30, Color.WHITE, 0.26)
	else:
		Pop.text(self, "KICK SPOT", C + Vector2(0, 188), 42, Color.WHITE, 0.24)
		Pop.text(self, "Hit the ball where you like", C + Vector2(0, 220), 21, Pop.YELLOW, 0.32)
	# what the spot does
	var bend := "STRAIGHT" if absf(spot.x) < 0.03 else "CURL %s  %d%%" % ["LEFT" if spot.x > 0.0 else "RIGHT", roundi(absf(spot.x) * 100)]
	var up := "FLAT" if absf(spot.y) < 0.03 else "%s  %d%%" % ["LIFT" if spot.y > 0.0 else "LOW", roundi(absf(spot.y) * 100)]
	for k in [[C.x - 200, bend, Pop.SKY, 192.0], [C.x + 8, up, Color("ff5fa2"), 192.0]]:
		var r := Rect2(k[0], C.y + 242, k[3], 40)
		Pop.box(self, r, 20, k[2], Pop.INK, 5, 6)
		Pop.text(self, k[1], r.position + Vector2(k[3] * 0.5, 28), 22, Color.WHITE)
	# quick shots
	var on := current()
	for i in SHOTS.size():
		var r := shot_rect(i)
		Pop.box(self, r, 18, Pop.AMBER if i == on else Pop.PURPLE, Pop.INK, 5, 6)
		Pop.shine(self, r)
		if not pad:
			Pop.text(self, str(i + 1), r.position + Vector2(45, 32), 19, Color.WHITE)
		Pop.text(self, SHOTS[i][0], r.position + Vector2(45, 43 if pad else 53), 21, Color.WHITE)


func _pt(r: float, ang: float) -> Vector2:
	return C + Vector2(sin(ang), -cos(ang)) * r * R


func _ball() -> void:
	for i in 4:
		draw_circle(C + Vector2(0, 9), R + 9.0 + i * 3.0, Color(0.02, 0.01, 0.05, 0.14), true, -1.0, true)
	draw_circle(C, R + 8, Pop.INK, true, -1.0, true)
	draw_circle(C, R, ball_base, true, -1.0, true)
	var seam := Color("3a3458")
	var mid := PackedVector2Array()
	for i in 5:
		var ang := TAU * i / 5.0
		mid.append(_pt(0.33, ang))
		draw_line(_pt(0.33, ang), _pt(0.66, ang), seam, 5.5, true)
		for s in [-0.36, 0.36]:
			draw_line(_pt(0.66, ang), _pt(0.8, ang + s), seam, 5.5, true)
		var c := ang + PI / 5.0
		var q := PackedVector2Array([_pt(0.79, c - 0.27), _pt(0.79, c + 0.27)])
		for k in 9:
			q.append(_pt(0.997, c + 0.31 - k * 0.62 / 8.0))
		draw_colored_polygon(q, ball_col)
		draw_polyline(PackedVector2Array([q[2], q[1], q[0], q[-1]]), seam, 5.5, true)
	draw_colored_polygon(mid, ball_col)
	mid.append(mid[0])
	draw_polyline(mid, seam, 5.5, true)
	draw_texture_rect(round_tex, Rect2(C - Vector2(R, R), Vector2(R, R) * 2.0), false)
	draw_arc(C, R + 3, 0, TAU, 90, Pop.INK, 7.0, true)
