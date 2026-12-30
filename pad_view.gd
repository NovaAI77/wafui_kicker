extends Control
# Drawing of the controller with a line and a label for every button.

var ctl: RefCounted
var f_ui: Font
var line := Color(1.0, 0.184, 0.49)
var gold := Color(1.0, 0.88, 0.23)
const O := Vector2(158, 90)


func _bez(p: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, p.size() - 1, 3):
		for k in 14:
			out.append((p[i] as Vector2).bezier_interpolate(p[i + 1], p[i + 2], p[i + 3], k / 14.0) + O)
	return out


func _does(btn: int) -> String:
	for a in ctl.LIST:
		if ctl.pads[a[0]] == btn:
			return a[1]
	return "Not used"


func _tag(at: Vector2, t: String, s: String, right := false) -> void:
	var w := 250.0
	var al := HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	var o := Vector2(w if right else 0.0, 0)
	draw_string(f_ui, at - o, t, al, w, 20, gold)
	draw_string(f_ui, at - o + Vector2(0, 20), s, al, w, 15, Color(1, 1, 1))


func _draw() -> void:
	var v := func(x: float, y: float) -> Vector2: return Vector2(x, y) * 0.78
	for x in [[196, 280], [480, 564]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.45, 0.18, 0.42)
		sb.set_corner_radius_all(14)
		draw_style_box(sb, Rect2(O + v.call(x[0], 66), v.call(x[1] - x[0], 34)))
	var body := _bez([v.call(196, 88), v.call(140, 98), v.call(112, 190), v.call(98, 284), v.call(88, 356), v.call(118, 404), v.call(158, 398), v.call(204, 390), v.call(226, 306), v.call(268, 306),
		v.call(340, 306), v.call(420, 306), v.call(492, 306), v.call(534, 306), v.call(556, 390), v.call(602, 398), v.call(642, 404), v.call(672, 356), v.call(662, 284), v.call(648, 190), v.call(620, 98), v.call(564, 88),
		v.call(520, 80), v.call(500, 96), v.call(470, 96), v.call(410, 96), v.call(350, 96), v.call(290, 96), v.call(260, 96), v.call(240, 80), v.call(196, 88)])
	draw_colored_polygon(body, Color(0.42, 0.2, 0.8))
	body.append(body[0])
	draw_polyline(body, line, 4, true)
	for s in [[216, 168, Color(0.6, 0.35, 0.63)], [462, 248, gold]]:
		draw_circle(O + v.call(s[0], s[1]), 36, Color(0.07, 0.02, 0.09))
		draw_arc(O + v.call(s[0], s[1]), 36, 0, TAU, 50, s[2], 4, true)
		draw_circle(O + v.call(s[0], s[1]), 21, (s[2] as Color).darkened(0.55))
	var dp := StyleBoxFlat.new()
	dp.bg_color = Color(0.07, 0.02, 0.09)
	dp.border_color = Color(0.6, 0.35, 0.63)
	dp.set_border_width_all(3)
	dp.set_corner_radius_all(4)
	draw_style_box(dp, Rect2(O + v.call(280, 212), v.call(28, 76)))
	draw_style_box(dp, Rect2(O + v.call(256, 236), v.call(76, 28)))
	for b in [["A", 546, 210, Color(0.44, 0.85, 0.54)], ["B", 592, 166, Color(1, 0.36, 0.45)], ["X", 500, 166, Color(0.36, 0.72, 1)], ["Y", 546, 122, Color(1, 0.83, 0.36)]]:
		var c: Vector2 = O + v.call(b[1], b[2])
		draw_circle(c, 19, b[3])
		draw_string(f_ui, c + Vector2(-20, 8), b[0], HORIZONTAL_ALIGNMENT_CENTER, 40, 22, Color(0.07, 0.02, 0.09))
	for x in [338, 392]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.6, 0.35, 0.63)
		sb.set_corner_radius_all(8)
		draw_style_box(sb, Rect2(O + v.call(x, 150), v.call(32, 18)))
	var W := size.x
	# line start on the pad, elbow, label position, right aligned?
	for t in [[v.call(230, 74), Vector2(230, 66), Vector2(16, 60), "LB", _does(JOY_BUTTON_LEFT_SHOULDER), false], [v.call(530, 74), Vector2(W - 256, 60), Vector2(W - 250, 60), "RB", _does(JOY_BUTTON_RIGHT_SHOULDER), false],
			[v.call(190, 160), Vector2(150, 180), Vector2(16, 178), "Left stick", "Move, curl", false], [v.call(270, 250), Vector2(150, 380), Vector2(16, 384), "D-pad", "Quick shots, menus", false],
			[v.call(462, 268), Vector2(560, 440), Vector2(566, 444), "Right stick", "Pick the kick spot", false],
			[v.call(560, 222), Vector2(W - 256, 318), Vector2(W - 250, 318), "A", _does(JOY_BUTTON_A), false], [v.call(612, 166), Vector2(W - 256, 216), Vector2(W - 250, 216), "B", _does(JOY_BUTTON_B), false],
			[v.call(562, 112), Vector2(W - 256, 134), Vector2(W - 250, 134), "Y", _does(JOY_BUTTON_Y), false], [v.call(492, 148), Vector2(478, 48), Vector2(430, 24), "X", _does(JOY_BUTTON_X), false],
			[v.call(354, 168), Vector2(330, 440), Vector2(290, 462), "Back", _does(JOY_BUTTON_BACK), false], [v.call(408, 150), Vector2(330, 48), Vector2(260, 24), "Start", _does(JOY_BUTTON_START), false]]:
		draw_polyline(PackedVector2Array([O + t[0], t[1]]), line, 2.2, true)
		draw_circle(O + t[0], 4, line)
		_tag(t[2], t[3], t[4], t[5])
