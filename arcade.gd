extends RefCounted
# The arcade machines, and walking her over to them. The games themselves are not in yet: the screens show what is coming.

const Pop = preload("res://pop.gd")
const KINDS := ["keepy", "penalty", "pins"]
const NAMES := {"keepy": "Keepy Uppy", "penalty": "Penalty Rush", "pins": "Pin Panic"}
const COLS := {"keepy": Color(1.0, 0.24, 0.55), "penalty": Color(0.1, 0.72, 1.0), "pins": Color(1.0, 0.6, 0.12)}
const LEAN := 0.1974           # how far the screens tip back
const STAND := 0.76            # how far from the middle of the machine she stands
const PACE := 1.45

var g                          # main.gd
var meshes := {}
var spots: Array = []          # the three machines by the run-up: {kind, at, screen, sign, sub}
var idx := 1
var p := Vector3.ZERO          # where her hips are, on the floor
var zoom := false
var reach := 0.0
var there := false
var info: Control
var bye := false


func _metal(c: Color, r := 0.25) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.75
	m.roughness = r
	m.metallic_specular = 0.8
	return m


func _lit_quad(tex: String, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(tex)
	m.albedo_color = Color(0.35, 0.35, 0.35)
	m.emission_enabled = true
	m.emission_texture = m.albedo_texture
	m.emission_energy_multiplier = e
	m.roughness = 0.9              # no hot spots of light on the glass
	m.metallic_specular = 0.1
	return m


func mesh(k: String) -> ArrayMesh:
	# built once per machine, then merged so that each one costs very little to draw
	if meshes.has(k):
		return meshes[k]
	var col: Color = COLS[k]
	var n := Node3D.new()
	g.add_child(n)
	var dark: Material = g._mat(Color(0.035, 0.025, 0.07), 0.45)
	var black: Material = g._mat(Color(0.06, 0.05, 0.1), 0.5)
	var chrome := _metal(Color(0.9, 0.9, 1.0), 0.2)
	var gun := _metal(Color(0.22, 0.22, 0.29), 0.35)
	var trim: Material = g._glow(col, 1.5)
	var cur := Curve2D.new()
	for q in [[-0.40, 0.0, 0], [-0.40, 1.9, 0], [-0.34, 1.98, 0], [0.2, 2.02, 0], [0.27, 1.97, 0], [0.24, 1.72, 0], [0.17, 1.62, 0.04], [0.02, 1.5, 0.05], [0.05, 1.16, 0.05], [0.13, 1.04, 0.03], [0.42, 0.95, 0], [0.45, 0.88, 0], [0.38, 0.78, 0.03], [0.28, 0.66, 0.05], [0.27, 0.16, 0], [0.33, 0.06, 0], [0.33, 0.0, 0]]:
		var t := Vector2(0, -1) * float(q[2])
		cur.add_point(Vector2(q[0], q[1]), -t, t)
	var side := cur.tessellate(4, 3)
	var art := ShaderMaterial.new()
	art.shader = load("res://arcade_side.gdshader")
	art.set_shader_parameter("art", load("res://arcade/side_%s.png" % k))
	for e in [-1.0, 1.0]:
		g._extrude(side, e * 0.37 - 0.02, e * 0.37 + 0.02, art, n)
		var edge: Array = []
		for q in range(1, side.size()):
			edge.append(Vector3(e * 0.37, side[q].y, side[q].x))
		g._tube_on(edge, 0.026, chrome, n)
		g._tube_on(edge.map(func(v: Vector3) -> Vector3: return v + Vector3(e * 0.024, 0, 0)), 0.011, trim, n)
	g._extrude(PackedVector2Array([Vector2(-0.38, 0.0), Vector2(-0.38, 1.95), Vector2(0.16, 1.98), Vector2(0.16, 1.68), Vector2(-0.12, 1.55), Vector2(-0.03, 1.1), Vector2(0.06, 1.02),
		Vector2(0.4, 0.92), Vector2(0.4, 0.86), Vector2(0.24, 0.68), Vector2(0.23, 0.08), Vector2(0.26, 0.0)]), -0.35, 0.35, dark, n)
	# deep bezel round the screen
	for b in [[Vector3(0, 1.565, -0.02), Vector3(0.7, 0.05, 0.16)], [Vector3(0, 1.10, 0.035), Vector3(0.7, 0.035, 0.12)], [Vector3(-0.322, 1.33, -0.02), Vector3(0.06, 0.46, 0.12)], [Vector3(0.322, 1.33, -0.02), Vector3(0.06, 0.46, 0.12)]]:
		g._round(b[0], b[1], 0.018, dark, n).rotation.x = -LEAN
	# marquee
	g._round(Vector3(0, 1.845, 0.19), Vector3(0.71, 0.27, 0.1), 0.03, dark, n)
	var mq := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.68, 0.225)
	mq.mesh = qm
	mq.material_override = _lit_quad("res://arcade/marq_%s.png" % k, 0.8)
	mq.position = Vector3(0, 1.845, 0.2435)
	n.add_child(mq)
	for y in [1.985, 1.705]:
		g._round(Vector3(0, y, 0.24), Vector3(0.72, 0.02, 0.035), 0.009, chrome, n)
	for i in 7:
		g._round(Vector3(-0.12 + i * 0.04, 1.655, 0.135), Vector3(0.012, 0.05, 0.02), 0.005, gun, n)
	# controls: a stick, a ball to spin and six buttons
	var deck := Node3D.new()
	deck.position = Vector3(0, 0.985, 0.235)
	deck.rotation.x = 0.29
	n.add_child(deck)
	g._round(Vector3(0, -0.004, 0), Vector3(0.7, 0.036, 0.35), 0.014, g._mat(col.darkened(0.45), 0.4), deck)
	g._round(Vector3(0, -0.004, 0.178), Vector3(0.7, 0.04, 0.02), 0.009, chrome, deck)
	var cyl := func(r1: float, r2: float, h: float, at: Vector3, m: Material) -> void:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = r1
		c.bottom_radius = r2
		c.height = h
		c.radial_segments = 24
		mi.mesh = c
		mi.material_override = m
		mi.position = at
		deck.add_child(mi)
	cyl.call(0.045, 0.05, 0.012, Vector3(-0.21, 0.02, 0), gun)
	cyl.call(0.008, 0.01, 0.1, Vector3(-0.21, 0.07, 0), chrome)
	cyl.call(0.066, 0.07, 0.014, Vector3(0, 0.018, 0.03), chrome)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.95, 0.08, 0.2)
	red.roughness = 0.12
	for b in [[Vector3(-0.21, 0.13, 0), 0.032, red], [Vector3(0.0, 0.028, 0.03), 0.055, g._ball_mat(col, Color(0.05, 0.02, 0.1), Color(1, 1, 1))]]:
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = b[1]
		s.height = b[1] * 2
		s.radial_segments = 32
		s.rings = 16
		mi.mesh = s
		mi.position = b[0]
		mi.material_override = b[2]
		deck.add_child(mi)
	for i in 6:
		var at := Vector3(0.14 + (i % 3) * 0.068, 0.02, (-0.045 if i < 3 else 0.03) - (0.016 if i % 3 == 1 else 0.0))
		cyl.call(0.027, 0.029, 0.012, at, gun)
		cyl.call(0.019, 0.021, 0.024, at + Vector3(0, 0.006, 0), g._glow([Color(1, 0.2, 0.35), Color(1, 0.8, 0.15), Color(0.25, 1, 0.45), Color(0.2, 0.7, 1), Color(0.75, 0.35, 1), Color(1, 1, 1)][i], 0.75))
	# coin door
	g._round(Vector3(0, 0.4, 0.236), Vector3(0.38, 0.46, 0.03), 0.014, gun, n)
	g._round(Vector3(0, 0.4, 0.246), Vector3(0.34, 0.42, 0.02), 0.01, black, n)
	var slot: Material = g._glow(Color(1.0, 0.3, 0.12), 1.3)
	for e in [-0.075, 0.075]:
		g._round(Vector3(e, 0.5, 0.262), Vector3(0.1, 0.13, 0.02), 0.009, chrome, n)
		g._round(Vector3(e, 0.5, 0.272), Vector3(0.07, 0.09, 0.012), 0.006, slot, n)
		g._round(Vector3(e, 0.5, 0.279), Vector3(0.01, 0.05, 0.006), 0.002, dark, n)
		g._round(Vector3(e, 0.3, 0.262), Vector3(0.08, 0.07, 0.02), 0.008, dark, n)
	g._round(Vector3(0, 0.03, 0.3), Vector3(0.68, 0.02, 0.02), 0.008, trim, n)
	var out := merge(n)
	n.free()
	meshes[k] = out
	return out


func merge(n: Node3D) -> ArrayMesh:
	# one mesh with a surface per material, so a busy object costs very little to draw
	var by := {}
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D()
		var nd: Node3D = mi
		while nd != n:
			xf = nd.transform * xf
			nd = nd.get_parent()
		var m: Material = mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(0)
		if not by.has(m):
			by[m] = SurfaceTool.new()
		for s in mi.mesh.get_surface_count():
			var src: Mesh = mi.mesh
			var at := s
			if (src.surface_get_arrays(s)[Mesh.ARRAY_INDEX] == null):
				# a mix of indexed and plain triangles would lose the plain ones
				var st := SurfaceTool.new()
				st.create_from(src, s)
				st.index()
				src = st.commit()
				at = 0
			(by[m] as SurfaceTool).append_from(src, at, xf)
	var out := ArrayMesh.new()
	for m in by:
		(by[m] as SurfaceTool).commit(out)
		out.surface_set_material(out.get_surface_count() - 1, m)
	return out


func screen_mesh() -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(0.58, 0.435)
	return q


func cabinet(k: String, at: Vector3, turn: float, parent: Node = null) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = turn
	(parent if parent != null else g).add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(k)
	n.add_child(mi)
	var sc := MeshInstance3D.new()
	sc.name = "Screen"
	sc.mesh = screen_mesh()
	sc.material_override = _lit_quad("res://arcade/game_%s.png" % k, 0.62)
	sc.position = Vector3(0, 1.33, -0.055)
	sc.rotation.x = -LEAN
	n.add_child(sc)
	return n


func build_trio(x: float) -> void:
	for i in 3:
		var k: String = KINDS[i]
		var n := cabinet(k, Vector3(x, 0, 2.67 - i * 0.87), PI * 0.5)
		var sc: MeshInstance3D = n.get_node("Screen")
		var s := {"kind": k, "at": n.position, "screen": sc.material_override}
		for q in [["sign", 0.01, 130], ["sub", -0.06, 64]]:
			var l := Label3D.new()
			l.font = Pop.f()
			l.font_size = q[2]
			l.outline_size = int(q[2] * 0.3)
			l.outline_modulate = Pop.INK
			l.pixel_size = 0.00055
			l.position = Vector3(0, q[1], 0.004)
			l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
			l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			l.modulate = Pop.YELLOW if q[0] == "sign" else Color.WHITE
			sc.add_child(l)
			s[q[0]] = l
		spots.append(s)
		var o := OmniLight3D.new()
		o.position = n.position + Vector3(0.5, 1.2, 0)
		o.omni_range = 1.6
		o.light_energy = 0.5
		o.light_color = COLS[k]
		g.add_child(o)
	refresh()


func refresh() -> void:
	for s in spots:
		var own: bool = g.shop.has("machine", s["kind"])
		s["screen"].emission_energy_multiplier = 0.62 if own else 0.07
		s["screen"].albedo_color = Color(0.35, 0.35, 0.35) if own else Color(0.05, 0.05, 0.06)
		s["sign"].text = "COMING SOON" if own else "LOCKED"
		s["sub"].text = "" if own else "%d tokens" % g.shop.price("machine", s["kind"])
	if info != null:
		info.queue_redraw()


# ---------------------------------------------------------------- walking over

func enter() -> void:
	g.state = g.State.ARCADE
	idx = 1
	zoom = false
	there = false
	bye = false
	reach = 0.0
	p = g._flat(g._char_pos())
	g.kick_panel.visible = false
	g.aim_arrow.visible = false
	g.score_ui.visible = false
	info.visible = true
	refresh()
	g._hints()


func goal() -> Vector3:
	return Vector3(spots[idx]["at"].x + STAND, 0, spots[idx]["at"].z)


func input(e: InputEvent) -> void:
	if bye:
		return
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("wb_lockers") or e.is_action_pressed("wb_arcade"):
		if zoom:
			_look(false)
		else:
			leave()
	elif not zoom and (e.is_action_pressed("wb_move_left") or e.is_action_pressed("ui_left") or e.is_action_pressed("wb_aim_left")):
		_pick(idx - 1)
	elif not zoom and (e.is_action_pressed("wb_move_right") or e.is_action_pressed("ui_right") or e.is_action_pressed("wb_aim_right")):
		_pick(idx + 1)
	elif there and (e.is_action_pressed("wb_kick") and not e.is_echo() or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		var k: String = spots[idx]["kind"]
		if g.shop.has("machine", k):
			_look(not zoom)
		elif g.shop.buy("machine", k):
			g._sfx("perfect", -8.0)
			info.say = ""
			refresh()
			g._hints()
		else:
			info.say = "You need %d more tokens. Strikes and spares earn them." % (g.shop.price("machine", k) - g.shop.tokens)
			info.queue_redraw()


func _pick(i: int) -> void:
	i = clampi(i, 0, 2)
	if i != idx:
		idx = i
		there = false
		info.say = ""
		refresh()
		g._hints()


func _look(on: bool) -> void:
	zoom = on
	g.bowler.visible = not on
	info.visible = not on
	g._hints()


func leave() -> void:
	# a quick fade back to the ball
	bye = true
	var tw: Tween = g.create_tween()
	tw.tween_property(g.fade, "color:a", 1.0, 0.22)
	await tw.finished
	info.visible = false
	info.say = ""
	g.bowler.visible = true
	g._enter_position()
	g.create_tween().tween_property(g.fade, "color:a", 0.0, 0.35)


func root() -> Vector3:
	return p - g._stance() - Basis(Vector3.UP, g.yaw) * (g.anims[g.cur_anim]["h0"] as Vector3)


func step(d: float) -> void:
	var to: Vector3 = goal() - p
	var dist := to.length()
	if dist > 0.02:
		there = false
		var dir := to / dist
		if g.cur_anim != "walk":
			g._switch_anim("walk", 0.0, true, 0.3)
		g.yaw = lerp_angle(g.yaw, atan2(-dir.x, -dir.z), 1.0 - exp(-d * 8.0))
		var mv := minf(PACE * clampf(dist * 3.0, 0.3, 1.0) * d, dist)
		p += dir * mv
		g.blend_root += dir * mv
		# the stride follows the ground covered, so her feet don't slide
		g.pose_t = fmod(g.pose_t + mv / g.WALK_STRIDE * g.anim_len, g.anim_len)
	else:
		if g.cur_anim != "idle":
			g._switch_anim("idle", 0.0, true, 0.35)
		g.yaw = lerp_angle(g.yaw, PI * 0.5, 1.0 - exp(-d * 9.0))
		g.pose_t = fmod(g.pose_t + d, g.anim_len)
		if not there and absf(angle_difference(g.yaw, PI * 0.5)) < 0.12:
			there = true
			g._hints()
	reach = move_toward(reach, 1.0 if there else 0.0, d * 2.6)


func hands() -> void:
	# both hands on the controls: left on the stick, right over the buttons
	var w := smoothstep(0.0, 1.0, reach)
	if w <= 0.0:
		return
	var at: Vector3 = spots[idx]["at"]
	_arm("Left", at + Vector3(0.30, 1.16, 0.215), w)
	_arm("Right", at + Vector3(0.33, 1.06, -0.2), w)


func _arm(s: String, to: Vector3, w: float) -> void:
	var a: Vector3 = g._bpos(s + "Arm")
	var b: Vector3 = g._bpos(s + "ForeArm")
	var c: Vector3 = g._bpos(s + "Hand")
	to = c.lerp(to, w)
	var l1 := a.distance_to(b)
	var l2 := b.distance_to(c)
	var v := to - a
	var dist := clampf(v.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.01)
	v = v.normalized()
	# elbows hang down and a little out
	var out := Vector3(0.25, -1.0, 0.45 if s == "Left" else -0.45)
	out = (out - v * out.dot(v)).normalized()
	var ca := clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
	var elbow := a + (v * ca + out * sqrt(1.0 - ca * ca)) * l1
	_aim(s + "Arm", a, b, b.lerp(elbow, w))
	b = g._bpos(s + "ForeArm")
	_aim(s + "ForeArm", b, g._bpos(s + "Hand"), to)


func _aim(bone: String, from: Vector3, now: Vector3, to: Vector3) -> void:
	var x := (now - from).normalized()
	var y := (to - from).normalized()
	var ax := x.cross(y)
	if ax.length() > 0.0005:
		g._lean(bone, ax.normalized(), rad_to_deg(x.angle_to(y)))


func camera() -> Array:
	# where to look from, what at, how quickly to get there
	var at: Vector3 = spots[idx]["at"]
	if zoom:
		var n := Vector3(cos(LEAN), sin(LEAN), 0)
		var c := at + Vector3(-0.055, 1.33, 0)
		return [c + n * 0.62, c, 5.0]
	if p.distance_to(goal()) > 1.0:
		return [Vector3(maxf(p.x + 2.0, -0.6), 1.65, at.z - 1.7), Vector3(p.x - 0.7, 1.05, at.z), 2.2]
	return [at + Vector3(1.75, 1.66, -0.88), at + Vector3(0.0, 1.3, 0.05), 2.6]


class Info extends Control:
	# the name of the machine she is at, and what it costs
	const Pop = preload("res://pop.gd")
	var arc
	var say := ""

	func _draw() -> void:
		if arc == null or arc.spots.is_empty():
			return
		var k: String = arc.spots[arc.idx]["kind"]
		var own: bool = arc.g.shop.has("machine", k)
		var mid := size.x * 0.5
		var line: String = say if say != "" else ("Coming soon. You can take a look at the screen." if own else "Locked. %d tokens to unlock." % arc.g.shop.price("machine", k))
		var nm: String = arc.NAMES[k].to_upper()
		var w := maxf(Pop.width(nm, 58), Pop.width(line, 25)) + 90.0
		Pop.box(self, Rect2(mid - w * 0.5, 0, w, 126), 30, (arc.COLS[k] as Color).darkened(0.12), Color.WHITE, 6, 0, 13)
		Pop.text(self, nm, Vector2(mid, 66), 58, Color.WHITE, 0.2)
		Pop.text(self, line, Vector2(mid, 104), 25, Pop.YELLOW, 0.28)
