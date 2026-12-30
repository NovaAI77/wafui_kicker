extends Control
# After PLAY: bowling, nine balls of skee-ball, or skee-ball against the clock.
const Pop = preload("res://pop.gd")
const GAMES := [["bowl", "BOWLING", ["Ten frames,", "ten pins"]], ["nine", "SKEE-BALL", ["Nine balls,", "the last counts double"]], ["clock", "BEAT THE CLOCK", ["Skee-ball,", "60 seconds"]]]
const CARD := Vector2(380, 470)

var g
var sk
var open := false
var at := 0
var t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func start() -> void:
	open = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	t = 0.0
	at = 0 if not sk.on else (2 if sk.timed else 1)
	g._sfx("knock", -14.0, 1.2)
	g._hints()
	queue_redraw()


func close() -> void:
	open = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	g._hints()


func _process(d: float) -> void:
	if open:
		t += d
		queue_redraw()


func rect(i: int) -> Rect2:
	var k := minf(1.0, size.x / 1320.0)
	var c := size * 0.5 + Vector2((i - 1) * (CARD.x + 44.0) * k, 34)
	return Rect2(c - CARD * k * 0.5, CARD * k)


func input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		for i in 3:
			if rect(i).has_point(e.position):
				at = i
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in 3:
			if rect(i).has_point(e.position):
				at = i
				_go()
				return
		if t > 0.25:
			close()
	elif e.is_action_pressed("ui_cancel") or e.is_action_pressed("wb_lockers"):
		close()
	elif e.is_action_pressed("ui_left") or e.is_action_pressed("wb_aim_left") or (not g.use_pad and e.is_action_pressed("wb_move_left")):
		_step(-1)
	elif e.is_action_pressed("ui_right") or e.is_action_pressed("wb_aim_right") or (not g.use_pad and e.is_action_pressed("wb_move_right")):
		_step(1)
	elif (e.is_action_pressed("wb_kick") or e.is_action_pressed("ui_accept")) and not e.is_echo():
		_go()
	else:
		return
	get_viewport().set_input_as_handled()


func _step(d: int) -> void:
	at = posmod(at + d, 3)
	g._sfx("knock", -18.0, 1.4)


func _go() -> void:
	g._sfx("perfect", -12.0)
	close()
	g._leave_card(GAMES[at][0])


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.03, 0.015, 0.72 * minf(t * 5.0, 1.0)))
	Pop.text(self, "PICK A GAME", Vector2(size.x * 0.5, rect(0).position.y - 44), 74, Pop.YELLOW, 0.2)
	for i in 3:
		var r := rect(i)
		var on := i == at
		var k := r.size.x / CARD.x * (1.04 if on else 0.97) * lerpf(0.8, 1.0, ease(clampf((t - i * 0.05) * 5.0, 0.0, 1.0), 0.3))
		draw_set_transform(r.get_center(), 0.0, Vector2.ONE * k)
		_card(i, on)
	draw_set_transform(Vector2.ZERO)


func _card(i: int, on: bool) -> void:
	var o := -CARD * 0.5
	Pop.box(self, Rect2(o, CARD), 34, [Pop.PINK, Pop.PURPLE, Color("1487d4")][i], Pop.YELLOW if on else Color.WHITE, 9 if on else 7, 10)
	var pic := Rect2(o + Vector2(22, 22), Vector2(CARD.x - 44, 250))
	Pop.box(self, pic, 22, [Color("ffd0e6"), Color("dccbff"), Color("bfe6f2")][i], Pop.INK, 5, 0)
	var c := pic.get_center()
	var bob := sin(t * 3.0) * 5.0 if on else 0.0
	if i == 0:
		for p in [[-66.0, -10.0, 0.82], [66.0, -10.0, 0.82], [0.0, 2.0, 1.0]]:
			_pin(c + Vector2(p[0], p[1] + 6.0), p[2])
		_ball(c + Vector2(-104, 78 + bob), 32)
	elif i == 1:
		_rings(c + Vector2(0, 4), 1.0)
		_ball(c + Vector2(118, 72 + bob), 30)
	else:
		_rings(c + Vector2(-66, 14), 0.74)
		_watch(c + Vector2(84, 6 + bob * 0.5))
	Pop.text(self, GAMES[i][1], Vector2(0, 90), 46 if i < 2 else 38, Color.WHITE, 0.22)
	for q in 2:
		Pop.text(self, GAMES[i][2][q], Vector2(0, 128 + q * 29), 25, Color("fff6d6"), 0.24)
	if i > 0:
		var b: int = sk.best[GAMES[i][0]]
		Pop.text(self, "Best %d" % b if b > 0 else "No score yet", Vector2(0, 205), 30, Pop.YELLOW, 0.26)


func _ball(p: Vector2, r: float) -> void:
	draw_circle(p, r + 5, Pop.INK, true, -1.0, true)
	draw_circle(p, r, Color.WHITE, true, -1.0, true)
	var five := func(m: Vector2, rr: float, a0: float) -> PackedVector2Array:
		var o := PackedVector2Array()
		for i in 5:
			o.append(m + Vector2.from_angle(a0 + TAU * i / 5.0) * rr)
		return o
	draw_colored_polygon(five.call(p, r * 0.4, -PI * 0.5), Pop.PURPLE)
	for i in 5:
		var a := -PI * 0.5 + TAU * i / 5.0
		draw_line(p + Vector2.from_angle(a) * r * 0.4, p + Vector2.from_angle(a) * r * 0.74, Pop.INK, 3.0, true)
		draw_colored_polygon(PackedVector2Array([p + Vector2.from_angle(a) * r * 0.7, p + Vector2.from_angle(a - 0.32) * r * 0.97, p + Vector2.from_angle(a + 0.32) * r * 0.97]), Pop.PURPLE)


func _pin(p: Vector2, s: float) -> void:
	for pass_n in 2:
		var pts := PackedVector2Array()
		var grow := 5.0 if pass_n == 0 else 0.0
		for sd in [1.0, -1.0]:
			for q in 25:
				var v := q / 24.0 if sd > 0.0 else 1.0 - q / 24.0
				# belly, neck, head
				var w := 13.0 + 20.0 * exp(-pow((v - 0.66) / 0.24, 2.0)) + 5.0 * exp(-pow((v - 0.13) / 0.12, 2.0))
				w *= sqrt(clampf(v / 0.07, 0.0, 1.0))
				pts.append(p + Vector2(sd * (w * s + grow), (v - 0.5) * (178.0 * s + grow * 2.0)))
		draw_colored_polygon(pts, Pop.INK if pass_n == 0 else Color("fffaf0"))
	for y in [-0.24, -0.17]:
		draw_line(p + Vector2(-14.5 * s, 178.0 * s * y), p + Vector2(14.5 * s, 178.0 * s * y), Pop.PINK, 7.0 * s, true)


func _rings(c: Vector2, s: float) -> void:
	var cols := [Color("8b45ff"), Color("fff1cf"), Pop.PINK, Color("fff1cf"), Pop.INK]
	for i in 5:
		var r: float = (106.0 - i * 21.0) * s
		if i == 0:
			draw_circle(c, r + 5, Pop.INK, true, -1.0, true)
		draw_circle(c, r, cols[i], true, -1.0, true)
	for sd in [-1.0, 1.0]:
		var p := c + Vector2(sd * 112.0, -84.0) * s
		draw_circle(p, 30 * s, Pop.INK, true, -1.0, true)
		draw_circle(p, 25 * s, Pop.AMBER, true, -1.0, true)
		Pop.text(self, "100", p + Vector2(0, 8 * s), int(24 * s), Pop.INK)
	Pop.text(self, "50", c + Vector2(0, 8 * s), int(24 * s), Color.WHITE)


func _watch(p: Vector2) -> void:
	draw_rect(Rect2(p + Vector2(-9, -88), Vector2(18, 26)), Pop.INK)
	draw_circle(p, 65, Pop.INK, true, -1.0, true)
	draw_circle(p, 58, Pop.AMBER, true, -1.0, true)
	draw_circle(p, 46, Color("fffaf0"), true, -1.0, true)
	for i in 12:
		var a := TAU * i / 12.0
		draw_line(p + Vector2.from_angle(a) * 37, p + Vector2.from_angle(a) * 43, Pop.INK, 3.0, true)
	draw_line(p, p + Vector2.from_angle(-PI * 0.5 + t * 1.6) * 34, Pop.PINK, 6.0, true)
	draw_circle(p, 7, Pop.INK, true, -1.0, true)
