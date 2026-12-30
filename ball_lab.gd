extends Control
# Unlocks > Ball type > Custom Ball: a slider for everything in ball_physics.gd, and a little preview that plays them.

const Pop = preload("res://pop.gd")

var g
var shop
var sliders := {}
var nums := {}
var view: Control


func build() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	size = Vector2(1360, 600)
	var y := 78.0
	for d in g.phys.DIALS:
		var sl := HSlider.new()
		sl.min_value = d[2]
		sl.max_value = d[3]
		sl.step = d[4]
		sl.value = g.phys.custom[d[0]]
		sl.position = Vector2(306, y + 3)
		sl.size = Vector2(300, 34)
		sl.focus_mode = Control.FOCUS_NONE
		for st in [["slider", Pop.INK], ["grabber_area", Pop.AMBER], ["grabber_area_highlight", Pop.YELLOW]]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = st[1]
			sb.set_corner_radius_all(8)
			sb.content_margin_top = 8
			sb.content_margin_bottom = 8
			sl.add_theme_stylebox_override(st[0], sb)
		var key: String = d[0]
		sl.value_changed.connect(func(v: float) -> void:
			g.phys.custom[key] = v
			g._apply_ball()
			queue_redraw())
		sl.drag_ended.connect(func(_c: bool) -> void: g.phys.save_custom())
		add_child(sl)
		sliders[key] = sl
		y += 54.0
	view = Preview.new()
	view.g = g
	view.position = Vector2(850, 20)
	view.size = Vector2(490, 330)
	add_child(view)
	var x := 850.0
	for b in [["own", "POWER"], ["beach", "BEACH"], ["cannon", "CANNON"], ["real", "REAL"]]:
		var bt: Button = g._btn(b[1], 17, Pop.PURPLE)
		bt.position = Vector2(x, 418)
		bt.size = Vector2(114, 54)
		bt.pressed.connect(copy.bind(b[0]))
		add_child(bt)
		x += 125.0
	var done: Button = g._btn("DONE", 32, Pop.PINK)
	done.position = Vector2(850, 502)
	done.size = Vector2(489, 74)
	done.pressed.connect(close)
	add_child(done)


func copy(id: String) -> void:
	# start again from one of the ready-made balls
	for k in g.phys.BALLS[id]:
		g.phys.custom[k] = g.phys.BALLS[id][k]
		sliders[k].set_value_no_signal(g.phys.custom[k])
	g._apply_ball()
	g.phys.save_custom()
	g._sfx("knock", -14.0, 1.2)
	queue_redraw()


func open() -> void:
	for k in sliders:
		sliders[k].set_value_no_signal(g.phys.custom[k])
	visible = true
	shop.grids[shop.tab].visible = false
	g._menu_focus()
	queue_redraw()


func close() -> void:
	g.phys.save_custom()
	visible = false
	shop.show_tab(shop.tab)


func _draw() -> void:
	Pop.box(self, Rect2(0, 0, 820, 592), 30, Color("4b1a9e"), Color.WHITE, 6, 8)
	Pop.text(self, "CUSTOM BALL", Vector2(28, 54), 42, Pop.YELLOW, 0.22, 1)
	Pop.text(self, "Plays in bowling and skee-ball", Vector2(796 - Pop.width("Plays in bowling and skee-ball", 21), 50), 21, Color.WHITE, 0.26, 1)
	var y := 78.0
	for d in g.phys.DIALS:
		var v: float = g.phys.custom[d[0]]
		Pop.text(self, d[1], Vector2(28, y + 30), 28, Color.WHITE, 0.22, 1)
		Pop.text(self, d[5], Vector2(294 - Pop.width(d[5], 17), y + 28), 17, Color("d9c4ff"), 0.0, 1)
		Pop.text(self, d[6], Vector2(618, y + 28), 17, Color("d9c4ff"), 0.0, 1)
		var t := "%d%%" % roundi(v * 100.0) if d[7] == "%" else ("%.1f kg" % v if d[7] == " kg" else ("%d" % roundi(v / d[3] * 100.0) if d[7] == "" else "%.2fx" % v))
		Pop.text(self, t, Vector2(796 - Pop.width(t, 26), y + 30), 26, Pop.YELLOW, 0.24, 1)
		y += 54.0
	Pop.text(self, "START FROM", Vector2(852, 402), 26, Color.WHITE, 0.24, 1)


class Preview extends Control:
	# the ball dropped in front of you on the left, and a curling kick seen from above on the right
	const Pop = preload("res://pop.gd")
	var g
	var h := 1.6
	var v := 0.0
	var sq := 0.0
	var rest := 0.0
	var run := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	func _process(d: float) -> void:
		if not is_visible_in_tree():
			return
		d = minf(d, 0.05)
		var c: Dictionary = g.phys.custom
		v -= 9.8 * float(c["gravity"]) * d
		v -= v * absf(v) * float(c["air"]) * d
		h += v * d
		sq = move_toward(sq, 0.0, d * 3.0)
		if h <= 0.0:
			h = 0.0
			sq = clampf(-v * 0.07, 0.0, 0.4)
			v = -v * float(c["bounce"])
			if v < 0.35:
				v = 0.0
				rest += d
				if rest > 0.55:
					rest = 0.0
					h = 1.6
		run = fmod(run + d * float(c["speed"]) * 0.75, 1.5)
		queue_redraw()

	func _dot(p: Vector2, r: float, s := 0.0) -> void:
		draw_set_transform(p, 0.0, Vector2(1.0 + s * 0.6, 1.0 - s))
		draw_circle(Vector2.ZERO, r + 4, Pop.INK, true, -1.0, true)
		draw_circle(Vector2.ZERO, r, Color.WHITE, true, -1.0, true)
		draw_circle(Vector2.ZERO, r * 0.4, g.kick_panel.ball_col, true, -1.0, true)
		draw_set_transform(Vector2.ZERO)

	func _draw() -> void:
		var c: Dictionary = g.phys.custom
		Pop.box(self, Rect2(0, 0, 236, 322), 26, Color("bfe6f2"), Color.WHITE, 6, 0)
		draw_rect(Rect2(6, 268, 224, 48), Color("4e9a4a"))
		Pop.text(self, "BOUNCE", Vector2(118, 42), 24, Pop.INK)
		var r := 17.0 + float(c["weight"]) * 0.55
		_dot(Vector2(118, 268 - r * (1.0 - sq) - h * 105.0), r, sq)
		Pop.box(self, Rect2(254, 0, 236, 322), 26, Color("4e9a4a"), Color.WHITE, 6, 0)
		for i in 4:
			draw_rect(Rect2(260, 54 + i * 66, 224, 33), Color("5aa955"))
		Pop.text(self, "CURL", Vector2(372, 42), 24, Color.WHITE, 0.24)
		# the same sum as the real kick, with the ball struck well to one side
		var pts := PackedVector2Array()
		var x := 0.0
		var vx := 0.0
		for i in 61:
			pts.append(Vector2(372 - 42 + x * 74.0, 300 - i * 4.0))
			vx += 0.88 * float(c["curl"]) * g.phys.BEND * 0.3
			x += vx * 0.3
		draw_polyline(pts, Color(1, 1, 1, 0.75), 5.0, true)
		var at := clampf(run, 0.0, 1.0) * 60.0
		var i0 := mini(int(at), 59)
		_dot(pts[i0].lerp(pts[i0 + 1], at - i0), 14.0)
