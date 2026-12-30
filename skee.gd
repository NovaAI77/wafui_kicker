extends RefCounted
# Skee-ball: a neon arcade rig that takes over the middle lane in place of the pins. Kick up the ramp and
# drop the ball in a tub, a tire, a barrel, a pail or one of the two gold buckets.

const Yard = preload("res://kit.gd")
const START_Z := -5.6                  # where the ramp leaves the turf
const RAMP_R := 1.25
const RAMP_A := 1.0472                 # 60 degrees at the lip
const LIP_Z := -6.6825
const FOOT := Vector3(0, 0.55, -7.7)   # bottom edge of the board
const TILT := PI * 0.25
const WIDE := 1.75                     # half the width of the board at the bottom
const FAN := 3.75                      # and at the top
const LONG := 4.3
const LEAN := 0.1
const HALF := 1.57                     # half the width of the ramp
const PAINT := {20: Color("3d9dff"), 30: Color("7ed957"), 40: Color("ff9226"), 50: Color("f0321e"), 100: Color("ffc21a")}
const CUP_H := 0.125
const RIM := 0.08                      # how thick the rim is
const SPOT := 0.58                     # how far the ball can be moved either side of the middle
const DEEP := 1.1                      # and how far back from the line
const FLARE := 0.8                     # how much each side of the lane opens out by the time it reaches the ramp
const BALLS := 9
const SECS := 60.0
# what it is, points, how far across, how far up the board, inside radius. All the same cup; only size and color change
const HOLES := [
	["20", 20, 0.0, 0.75, 0.54], ["30", 30, 0.0, 2.0, 0.41], ["40", 40, 0.0, 3.03, 0.32], ["50", 50, 0.0, 3.9, 0.27],
	["100", 100, -1.95, 3.68, 0.215], ["100", 100, 1.95, 3.68, 0.215],
]
const SLIDE := {"20": [0.5, 0.62], "30": [0.85, -0.75], "40": [1.05, 0.9], "50": [1.05, -1.1]}      # how far each one slides, and how fast

var g
var on := false
var timed := false
var rig: Node3D
var board: Node3D
var holes: Array = []                  # {kind, pts, u, v, r, h, node, amp}
var walls: Array = []                  # the bowling lane's own walls, switched off while the rig is here
var back := 0.0                        # how far behind the line the ball is now
var dragging := false                  # the mouse has hold of the ball
var spot_ring: MeshInstance3D
var swirl: MeshInstance3D
var swirl_mat: ShaderMaterial
var shock: MeshInstance3D
var shock_mat: ShaderMaterial
var burst_lamp: OmniLight3D
var burst := {}
var burst_t := 1.0
var chance := {}                       # the 100 this ball is about to drop near
var zoom := 0.0
var bounced := false
var in_front: Array = []               # strings of bulbs that would hang across the board
var straight: Array = []               # the two bumpers of the bowling lane
var pads: Array = []                   # their padding
var hud: Control
var hud_pins: Control
var pick: Control
var bulbs_mat: StandardMaterial3D
var lamp: SpotLight3D
var chalk: Label3D
var chalk_small: Label3D
var results: Array = []                # points for each ball, doubles already counted
var score := 0
var left := SECS
var ticking := false
var over := false
var gold := false                      # the ball being played counts double
var got := -1                          # -1 while the ball is still live
var got_t := 0.0
var alive := 0.0                       # seconds since the kick
var ramp_v := 0.0                      # speed at the foot of the ramp
var on_board := false
var still := 0.0
var was_at := Vector3.ZERO             # where it was half a second ago
var was_t := 0.0
var flash := 0.0
var best := {"nine": 0, "clock": 0}
var new_best := false
var tick_s := 99
var note := ""
var note_t := 0.0


func load_best() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://settings.cfg") == OK:
		for k in best:
			best[k] = maxi(int(cf.get_value("skee", k, 0)), 0)


func key() -> String:
	return "clock" if timed else "nine"


# ---------------------------------------------------------------- building it

func build() -> void:
	rig = Node3D.new()
	g.add_child(rig)
	var st: Dictionary = g.ST
	var night := 1.0
	var a_col: Color = st["a"]
	var b_col: Color = st["b"]
	# always deep and rich, even in the pastel arena
	var wall: Color = st.get("wall_high", Color(0.2, 0.1, 0.4))
	var dark_col := Color.from_hsv(wall.h, maxf(wall.s, 0.72), clampf(wall.v * 0.65, 0.08, 0.3))
	var ply := Yard.panel(g, Color.from_hsv(wall.h, 0.7, clampf(wall.v * 0.9, 0.3, 0.55)).lerp(a_col, 0.18), 0.4)
	var frame := Yard.panel(g, (st.get("frame", Color(0.4, 0.3, 0.6)) as Color).darkened(0.15), 2.0)
	var red := Yard.panel(g, a_col.darkened(0.25), 0.5)
	var teal := Yard.panel(g, dark_col.lerp((st["c"] as Color), 0.12), 0.86, true)
	var cream: StandardMaterial3D = g._glow(b_col, 0.9)
	var wire := ShaderMaterial.new()
	wire.shader = load("res://wire.gdshader")
	wire.set_shader_parameter("col", b_col.lerp(Color(1, 1, 1), 0.35))
	# ---- the ramp: one smooth curve, so the ball never trips on a joint
	var arc: Array = []
	for i in 25:
		var a := RAMP_A * i / 24.0
		arc.append(Vector2(START_Z - RAMP_R * sin(a), RAMP_R * (1.0 - cos(a)) + g.TURF_H * 0.3))
	var lip: Vector2 = arc[-1]
	var prof := PackedVector2Array(arc)
	prof.append(Vector2(lip.x, -0.05))
	prof.append(Vector2(START_Z, -0.05))
	g._extrude(prof, -HALF, HALF, ply, rig)
	_solid(rig.get_child(rig.get_child_count() - 1), 0.5, 0.0)
	for sd in [-1.0, 1.0]:
		var curb := PackedVector2Array()
		for p in arc:
			curb.append(p + Vector2(0, 0.13 * smoothstep(START_Z, START_Z - 0.3, p.x) + 0.004))
		curb.append(Vector2(lip.x, -0.05))
		curb.append(Vector2(START_Z, -0.05))
		g._extrude(curb, sd * (HALF + 0.04) - 0.045, sd * (HALF + 0.04) + 0.045, red, rig)
		_solid(rig.get_child(rig.get_child_count() - 1), 0.2, 0.3)
	# the sides of the lane: a flare by the player, a round bend, and a V opening out towards the ramp
	# solid ground under the whole V: the bowling lane's own floor is only as wide as that lane
	var floor_n := Node3D.new()
	floor_n.position = Vector3(0, -0.05 + g.TURF_H * 0.3, -2.75)
	rig.add_child(floor_n)
	_box_body(floor_n, Vector3(4.0, 0.1, 6.2), 1.0, 0.0)
	for sd in [-1.0, 1.0]:
		_bend(sd)
	_start_box()
	# painted arrows up the ramp
	for i in 3:
		var a := RAMP_A * (0.3 + 0.24 * i)
		var at := Vector3(0, RAMP_R * (1.0 - cos(a)) + 0.012, START_Z - RAMP_R * sin(a))
		var arrow := MeshInstance3D.new()
		arrow.mesh = _arrow()
		arrow.material_override = cream
		arrow.position = at
		arrow.rotation.x = a
		arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rig.add_child(arrow)
	# ---- the trough, a pit full of little balls: anything that ends up here is worth ten
	var tz := (lip.x + FOOT.z) * 0.5
	_block(Vector3(0, 0.1, tz), Vector3(WIDE * 2.0, 0.12, absf(FOOT.z - lip.x) + 0.1), frame, 0.9, 0.0)
	_block(Vector3(0, 0.3, lip.x - 0.03), Vector3(WIDE * 2.0 + 0.1, 0.58, 0.05), red, 0.5, 0.1)
	_block(Vector3(0, 0.25, FOOT.z - 0.03), Vector3(WIDE * 2.0 + 0.1, 0.58, 0.06), red, 0.5, 0.1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var pit := MultiMesh.new()
	pit.transform_format = MultiMesh.TRANSFORM_3D
	pit.use_colors = true
	pit.mesh = Yard._ball(0.06)
	pit.instance_count = 260
	for i in 260:
		pit.set_instance_transform(i, Transform3D(Basis(), Vector3(rng.randf_range(-1.68, 1.68), rng.randf_range(0.15, 0.24), tz + rng.randf_range(-0.42, 0.42))))
		pit.set_instance_color(i, ([a_col, b_col, st["c"], Color(1, 1, 1), Color("ffd42e")][i % 5] as Color).lerp(Color(1, 1, 1), 0.1))
	var pit_mi := MultiMeshInstance3D.new()
	pit_mi.multimesh = pit
	var pit_mat: StandardMaterial3D = g._mat(Color(1, 1, 1), 0.35)
	pit_mat.vertex_color_use_as_albedo = true
	pit_mi.material_override = pit_mat
	rig.add_child(pit_mi)
	# ---- the board
	board = Node3D.new()
	board.position = FOOT
	board.rotation.x = TILT
	rig.add_child(board)
	var flat := Node3D.new()
	flat.rotation.z = PI * 0.5
	board.add_child(flat)
	g._extrude(PackedVector2Array([Vector2(0, -WIDE), Vector2(-LONG, -FAN), Vector2(-LONG, FAN), Vector2(0, WIDE)]), -0.08, 0.0, teal, flat)
	var bed := Node3D.new()
	bed.position = Vector3(0, -0.04, -LONG * 0.5)
	board.add_child(bed)
	_box_body(bed, Vector3(FAN * 2.0, 0.08, LONG), 0.35, 0.0)
	var run := Vector2(FAN - WIDE, LONG).length()
	for sd in [-1.0, 1.0]:
		# rails along the slanted sides, chicken wire standing on them, and an unseen wall that keeps the ball in
		var edge := Node3D.new()
		edge.position = Vector3(sd * ((WIDE + FAN) * 0.5 + 0.045), 0, -LONG * 0.5)
		edge.rotation.y = -sd * atan2(FAN - WIDE, LONG)
		board.add_child(edge)
		_box_body(g._round(Vector3(0, 0.1, 0), Vector3(0.09, 0.4, run + 0.1), 0.02, red, edge), Vector3(0.09, 0.4, run + 0.1), 0.2, 0.3)
		g._round(Vector3(0, 0.31, 0), Vector3(0.12, 0.03, run + 0.12), 0.012, cream, edge)
		g._round(Vector3(-sd * 0.05, 0.02, 0), Vector3(0.03, 0.03, run), 0.012, g._glow(a_col if sd < 0.0 else b_col, 1.3), edge)
		var mesh := QuadMesh.new()
		mesh.size = Vector2(run, 0.62)
		Yard._part(g, mesh, wire, Vector3(0, 0.63, 0), Vector3(0, PI * 0.5, 0), edge)
		g._round(Vector3(0, 0.94, 0), Vector3(0.035, 0.035, run + 0.05), 0.012, frame, edge)
		var tall := Node3D.new()
		tall.position = Vector3(sd * 0.01, 2.6, 0)
		edge.add_child(tall)
		_box_body(tall, Vector3(0.1, 5.2, run + 0.6), 0.1, 0.15)
	for h in HOLES:
		_hole(h, night)
	_build_burst()
	# ---- the frame, wire sides and backstop
	var top := FOOT + Vector3(0, sin(TILT), -cos(TILT)) * LONG
	var high: float = g.CEIL_Y - 0.06        # right up to the ceiling
	for sd in [-1.0, 1.0]:
		var x0: float = sd * (WIDE + 0.16)
		var x1: float = sd * (FAN + 0.18)
		g._round(Vector3(x1, high * 0.5, top.z - 0.1), Vector3(0.14, high, 0.14), 0.02, frame, rig)
		g._round(Vector3(x0, 0.55, FOOT.z + 0.02), Vector3(0.12, 1.1, 0.12), 0.02, frame, rig)
		Yard._beam(g, Vector3(x0, 0.16, FOOT.z), Vector3(x1, 2.3, top.z), 0.1, 0.05, frame, rig)
		Yard._beam(g, Vector3(x0, 0.42, FOOT.z), Vector3(x1, top.y - 0.12, top.z), 0.13, 0.06, frame, rig)
		_wall(Vector3(sd * (WIDE + 0.06), 2.0, -7.2), Vector3(0.1, 4.2, 1.2))
	var navy := Yard.panel(g, dark_col.darkened(0.3), 0.5)
	g._round(Vector3(0, (high + top.y) * 0.5 - 0.1, top.z - 0.08), Vector3(FAN * 2.0 + 0.25, high - top.y + 0.2, 0.05), 0.01, navy, rig)
	# the big prize painted on the wall right above each gold cup
	for sd in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = "100"
		l.font = load("res://fonts/LilitaOne.ttf")
		l.font_size = 200
		l.pixel_size = 0.0029
		l.outline_size = 0
		l.modulate = PAINT[100]
		l.position = Vector3(sd * 2.25, 4.08, top.z - 0.045)
		rig.add_child(l)
	_wall(Vector3(0, 4.7, top.z - 0.1), Vector3(FAN * 2.0 + 0.3, 3.0, 0.1))
	_wall(Vector3(0, g.CEIL_Y + 0.02, -8.7), Vector3(FAN * 2.0 + 0.3, 0.1, 4.6))
	_sign(Vector3(0, 4.1, top.z + 0.02), red, cream, night)
	_chalkboard(Vector3(3.15, 1.75, -6.2), frame, night)
	# ---- light cubes stacked at both sides
	for q in [[Vector3(-2.2, 0.21, -7.0), 0.1, a_col], [Vector3(-2.24, 0.21, -7.55), -0.12, st["c"]], [Vector3(-2.2, 0.61, -7.25), 0.3, b_col], [Vector3(2.2, 0.21, -7.05), -0.1, b_col], [Vector3(2.24, 0.21, -7.6), 0.15, a_col]]:
		var n := Node3D.new()
		n.position = q[0]
		n.rotation.y = q[1]
		rig.add_child(n)
		g._round(Vector3.ZERO, Vector3(0.4, 0.4, 0.4), 0.06, g._glow(q[2], 0.42), n)
	# ---- light
	lamp = SpotLight3D.new()
	lamp.look_at_from_position(Vector3(0.7, 4.3, -3.4), Vector3(0, 1.9, -8.9))
	lamp.spot_range = 10.0
	lamp.spot_angle = 42.0
	lamp.light_energy = 1.35
	lamp.light_color = Color(1.0, 0.93, 0.97)
	lamp.light_specular = 0.3
	lamp.light_size = 0.2
	lamp.shadow_enabled = true
	lamp.shadow_blur = 1.4
	rig.add_child(lamp)
	for sd in [-1.0, 1.0]:
		var o := OmniLight3D.new()
		o.position = Vector3(sd * 1.9, 3.9, -9.4)
		o.omni_range = 3.2
		o.light_energy = 0.22
		o.light_color = a_col if sd < 0.0 else b_col
		o.light_specular = 0.1
		rig.add_child(o)
	# the rig has lighting of its own; the hall's many lamps would only bleach the cups
	for m in rig.find_children("*", "GeometryInstance3D", true, false):
		if m.global_position.z < -5.5:      # not the bumpers up by the player
			m.layers = 16
	for l in g.find_children("*", "Light3D", true, false):
		if rig.is_ancestor_of(l):
			l.light_cull_mask = 1 | 16
		else:
			l.light_cull_mask &= ~16
	_show_rig(false)


func _bend(sd: float) -> void:
	var w: float = g.PITCH - g.LANE_W
	var neck: float = g.PITCH * 0.5
	var a := Vector2(neck + 0.7, 1.6)
	var b := Vector2(neck - 0.09, 0.1)
	var c := Vector2(neck + FLARE, START_Z - 0.05)
	var q0 := b.move_toward(a, 1.2)
	var q1 := b.move_toward(c, 1.7)
	var line: Array = [a]
	for i in 29:
		var t := i / 28.0
		line.append(q0.lerp(b, t).lerp(b.lerp(q1, t), t))
	line.append(q1.lerp(c, 0.5))
	line.append(c)
	# the same padded outline as the straight bumpers, swept along that line
	var h: float = g.WALL_H + 0.02
	var ww := w - 0.02
	var prof: Array = [Vector2(-ww * 0.5, 0.0), Vector2(-ww * 0.5, h * 0.5)]
	for i in range(1, 9):
		var an := PI * 0.5 * i / 8.0
		prof.append(Vector2(-0.04 - (ww * 0.5 - 0.04) * cos(an), h * 0.5 + h * 0.5 * sin(an)))
	prof.append(Vector2(-0.03, h - 0.012))
	for i in range(prof.size() - 1, -1, -1):
		prof.append(Vector2(-prof[i].x, prof[i].y))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 0
	var gone := 0.0
	var first: Vector2 = ((line[1] as Vector2) - line[0]).normalized()
	for i in 10:
		# the rounded nose facing the player
		var an := PI * 0.5 * i / 10.0
		_row(st, prof, (line[0] as Vector2) - first * 0.17 * cos(an), first, maxf(sin(an), 0.001), lerpf(0.25, 1.0, sin(an)), -0.17 * (1.0 - cos(an)), sd)
		rows += 1
	for i in line.size():
		var here: Vector2 = line[i]
		var d := ((line[mini(i + 1, line.size() - 1)] as Vector2) - (line[maxi(i - 1, 0)] as Vector2)).normalized()
		if i > 0:
			gone += here.distance_to(line[i - 1])
		_row(st, prof, here, d, 1.0, 1.0, -0.17 - gone, sd)
		rows += 1
	var n := prof.size()
	for i in rows - 1:
		for k in n - 1:
			var o := i * n + k
			var ids := [o, o + n, o + 1, o + 1, o + n, o + n + 1]
			if sd < 0.0:
				ids.reverse()
			for ix in ids:
				st.add_index(ix)
	st.generate_normals()
	var skin: ShaderMaterial = (pads[0 if sd < 0.0 else 1] as ShaderMaterial).duplicate()
	skin.set_shader_parameter("bent", 1.0)
	Yard._part(g, st.commit(), skin, Vector3.ZERO, Vector3.ZERO, rig)
	# what the ball feels: tall smooth walls behind the padding
	for i in line.size() - 1:
		var p0: Vector2 = line[i]
		var p1: Vector2 = line[i + 1]
		if p0.y < -5.6:
			continue
		var wall := Node3D.new()
		var m := (p0 + p1) * 0.5
		wall.position = Vector3(sd * m.x, 1.1, m.y)
		wall.rotation.y = atan2(-sd * (p1.x - p0.x), -(p1.y - p0.y))
		rig.add_child(wall)
		_box_body(wall, Vector3(w, 2.4, p0.distance_to(p1) + 0.02), 0.1, 0.35)


func _row(st: SurfaceTool, prof: Array, at: Vector2, d: Vector2, wide: float, tall: float, along: float, sd: float) -> void:
	var out := Vector2(-d.y, d.x)
	for q in prof:
		var p: Vector2 = at + out * float(q.x) * wide
		st.set_uv(Vector2(q.x, along))
		st.add_vertex(Vector3(sd * p.x, float(q.y) * tall, p.y))


func _start_box() -> void:
	# painted on the turf: slide the ball anywhere along it
	var chalk_mat := StandardMaterial3D.new()
	chalk_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chalk_mat.albedo_color = Color(1.0, 0.95, 1.0, 0.92)
	chalk_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	chalk_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var y: float = g.TURF_H + 0.006
	var z: float = g.BALL_Z
	var w := SPOT + 0.13
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bar := func(a: Vector2, b: Vector2) -> void:
		for q in [a, Vector2(b.x, a.y), b, a, b, Vector2(a.x, b.y)]:
			s.set_normal(Vector3.UP)
			s.add_vertex(Vector3(q.x, y, z + q.y))
	var far := DEEP + 0.19
	for e in [-0.19, far - 0.02]:
		bar.call(Vector2(-w, e), Vector2(w, e + 0.02))
	for e in [-w, w - 0.02]:
		bar.call(Vector2(e, -0.19), Vector2(e + 0.02, far))
	for i in 7:
		var x := lerpf(-SPOT, SPOT, i / 6.0)
		bar.call(Vector2(x - 0.006, far - 0.07 if i != 3 else far - 0.1), Vector2(x + 0.006, far - 0.02))
	for sd in [-1.0, 1.0]:
		for q in [Vector2(w + 0.12, 0.0), Vector2(w + 0.035, -0.09), Vector2(w + 0.035, 0.09)]:
			s.set_normal(Vector3.UP)
			s.add_vertex(Vector3(sd * q.x, y, z + DEEP * 0.5 + q.y))
	for q in [Vector2(0.0, far + 0.12), Vector2(-0.09, far + 0.035), Vector2(0.09, far + 0.035)]:
		s.set_normal(Vector3.UP)
		s.add_vertex(Vector3(q.x, y, z + q.y))
	var m := Yard._part(g, s.commit(), chalk_mat, Vector3.ZERO, Vector3.ZERO, rig)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := Label3D.new()
	l.text = "BALL START"
	l.font = load("res://fonts/LilitaOne.ttf")
	l.font_size = 120
	l.pixel_size = 0.0014
	l.outline_size = 0
	l.modulate = Color(1.0, 0.97, 0.86, 0.95)
	l.position = Vector3(0, y, z + far - 0.2)
	l.rotation.x = -PI * 0.5
	rig.add_child(l)
	# a bright ring under the ball, so it is clear that it moves
	var t := TorusMesh.new()
	t.inner_radius = 0.15
	t.outer_radius = 0.17
	t.rings = 40
	t.ring_segments = 6
	var amber := chalk_mat.duplicate() as StandardMaterial3D
	amber.albedo_color = Color("ffb300")
	spot_ring = Yard._part(g, t, amber, Vector3(0, y, z), Vector3.ZERO, rig)
	spot_ring.scale.y = 0.2
	spot_ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	spot_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func slide(delta: float) -> void:
	# W and S, or the left stick, bring the ball back off the line and up to it again
	var mv := Input.get_joy_axis(g.pad_id, JOY_AXIS_LEFT_Y)
	if absf(mv) < 0.25:
		mv = 0.0
	mv += float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	back = clampf(back + clampf(mv, -1.0, 1.0) * 0.8 * delta, 0.0, DEEP)


func grab(e: InputEvent) -> bool:
	# pick the ball up with the mouse and slide it along its box. True when the mouse was used for that
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if not e.pressed:
			var had := dragging
			dragging = false
			return had
		var on_screen: Vector2 = g.cam.unproject_position(g.ball.global_position)
		var edge: Vector2 = g.cam.unproject_position(g.ball.global_position + g.cam.global_basis.x * g.BALL_R)
		if e.position.distance_to(on_screen) < maxf(on_screen.distance_to(edge) * 1.7, 34.0):
			dragging = true
			return true
	elif e is InputEventMouseMotion and dragging:
		var from: Vector3 = g.cam.project_ray_origin(e.position)
		var dir: Vector3 = g.cam.project_ray_normal(e.position)
		var hit: Variant = Plane(Vector3.UP, g.BALL_R).intersects_ray(from, dir)
		if hit != null:
			g.bowler_x = clampf((hit as Vector3).x, -SPOT, SPOT)
			back = clampf((hit as Vector3).z - g.BALL_Z, 0.0, DEEP)
		return true
	return false


func _solid(m: MeshInstance3D, friction: float, bounce: float) -> void:
	var b := StaticBody3D.new()
	b.physics_material_override = _pm(friction, bounce)
	var cs := CollisionShape3D.new()
	var sh: ConcavePolygonShape3D = m.mesh.create_trimesh_shape()
	sh.backface_collision = true
	cs.shape = sh
	b.add_child(cs)
	m.add_child(b)


func _pm(friction: float, bounce: float) -> PhysicsMaterial:
	var pm := PhysicsMaterial.new()
	pm.friction = friction
	pm.bounce = bounce
	return pm


func _box_body(parent: Node3D, size: Vector3, friction: float, bounce: float) -> void:
	var b := StaticBody3D.new()
	b.physics_material_override = _pm(friction, bounce)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	parent.add_child(b)


func _block(at: Vector3, size: Vector3, mat: Material, friction: float, bounce: float) -> void:
	_box_body(g._round(at, size, 0.015, mat, rig), size, friction, bounce)


func _wall(at: Vector3, size: Vector3) -> void:
	var n := Node3D.new()
	n.position = at
	rig.add_child(n)
	_box_body(n, size, 0.1, 0.15)


func _arrow() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sd in [-1.0, 1.0]:
		for v in [Vector3(0, 0, -0.12), Vector3(sd * 0.17, 0, 0.02), Vector3(sd * 0.17, 0, 0.09), Vector3(0, 0, -0.12), Vector3(sd * 0.17, 0, 0.09), Vector3(0, 0, -0.05)]:
			s.set_normal(Vector3.UP)
			s.add_vertex(v)
	return s.commit()


func _star(r: float) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		for k in [-1, i + 1, i]:
			var a: float = TAU * float(k) / 10.0
			s.set_normal(Vector3(0, 0, 1))
			s.add_vertex(Vector3.ZERO if k < 0 else Vector3(sin(a), cos(a), 0) * r * (1.0 if k % 2 == 0 else 0.42))
	return s.commit()


func _hole(d: Array, night: float) -> void:
	var b := AnimatableBody3D.new()
	b.sync_to_physics = true
	b.physics_material_override = _pm(0.3, 0.05)
	var pts: int = d[1]
	var r: float = d[4]
	var col: Color = PAINT[pts]
	b.position = Vector3(d[2], 0, -float(d[3]))
	board.add_child(b)
	var n := 18
	for i in n:
		var a := TAU * i / n
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(TAU * (r + RIM) / n * 1.03, CUP_H, RIM)
		cs.shape = bs
		cs.position = Vector3(sin(a) * (r + RIM * 0.5), CUP_H * 0.5, cos(a) * (r + RIM * 0.5))
		cs.rotation.y = a
		b.add_child(cs)
	# the rim: straight inside wall, a fat rounded lip, a skirt that spreads onto the board
	var prof: Array = [[Vector2(0.0, 0.0), 0.0], [Vector2(0.0, 0.088), 0.25]]
	for i in range(1, 12):
		var a := PI * (1.0 - i / 12.0)
		prof.append([Vector2(0.036 + cos(a) * 0.036, 0.088 + sin(a) * 0.036), 0.25 + 0.5 * i / 12.0])
	prof.append_array([[Vector2(0.072, 0.088), 0.75], [Vector2(0.073, 0.04), 0.88], [Vector2(0.082, 0.012), 0.95], [Vector2(0.1, 0.002), 1.0]])
	var rim := ShaderMaterial.new()
	rim.shader = load("res://cup_rim.gdshader")
	rim.set_shader_parameter("col", col)
	rim.set_shader_parameter("around", TAU * (r + 0.036))
	rim.set_shader_parameter("bulbs", float(roundi(TAU * (r + 0.036) / 0.115)))
	rim.set_shader_parameter("power", 1.5 if pts == 100 else 1.0)
	_turned(prof, r, rim, b)
	var disc := MeshInstance3D.new()
	disc.mesh = Yard._cyl(r + 0.004, r + 0.004, 0.004, 48)
	var deep := ShaderMaterial.new()
	deep.shader = load("res://cup_floor.gdshader")
	deep.set_shader_parameter("col", col)
	deep.set_shader_parameter("radius", r)
	disc.material_override = deep
	disc.position.y = 0.004
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(disc)
	# the number glows at the bottom of the cup, set back a touch so the near rim never covers it
	var num := Label3D.new()
	num.text = str(pts)
	num.font = load("res://fonts/LilitaOne.ttf")
	num.font_size = 220
	num.pixel_size = r * (1.02 if pts < 100 else 0.86) / 220.0
	num.modulate = col.lerp(Color(1, 1, 1), 0.72)
	num.outline_size = 0
	num.position = Vector3(0, 0.012, -r * 0.12)
	num.rotation.x = -PI * 0.5
	b.add_child(num)
	holes.append({"kind": d[0], "pts": pts, "u": d[2], "v": d[3], "r": r, "h": CUP_H, "node": b, "amp": 0.0, "phase": randf() * TAU, "rim": rim, "deep": deep, "num": num, "hit": 99.0})


func _turned(prof: Array, r: float, mat: Material, parent: Node3D) -> void:
	# a profile spun round the middle; UV.x goes round, UV.y follows the profile
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 64
	var m := prof.size()
	for i in n + 1:
		var a := TAU * i / n
		for k in m:
			var p: Vector2 = prof[k][0]
			var t: Vector2 = ((prof[mini(k + 1, m - 1)][0] as Vector2) - (prof[maxi(k - 1, 0)][0] as Vector2)).normalized()
			var nn := Vector2(-t.y, t.x)
			s.set_uv(Vector2(float(i) / n, prof[k][1]))
			s.set_normal(Vector3(sin(a) * nn.x, nn.y, cos(a) * nn.x))
			s.add_vertex(Vector3(sin(a) * (r + p.x), p.y, cos(a) * (r + p.x)))
	for i in n:
		for k in m - 1:
			var o := i * m + k
			for ix in [o, o + m, o + 1, o + 1, o + m, o + m + 1]:
				s.add_index(ix)
	Yard._part(g, s.commit(), mat, Vector3.ZERO, Vector3.ZERO, parent)


func _build_burst() -> void:
	# one swirl and one shockwave, moved to whichever cup was hit
	swirl = MeshInstance3D.new()
	var tube := Yard._cyl(1.25, 1.0, 1.0, 64)
	tube.cap_top = false
	tube.cap_bottom = false
	swirl.mesh = tube
	swirl_mat = ShaderMaterial.new()
	swirl_mat.shader = load("res://swirl.gdshader")
	swirl.material_override = swirl_mat
	shock = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(2, 2)
	shock.mesh = q
	shock_mat = ShaderMaterial.new()
	shock_mat.shader = load("res://shock.gdshader")
	shock.material_override = shock_mat
	burst_lamp = OmniLight3D.new()
	burst_lamp.omni_range = 2.6
	burst_lamp.light_specular = 0.3
	burst_lamp.light_energy = 0.0
	for m in [swirl, shock, burst_lamp]:
		board.add_child(m)
		m.visible = false
	for m in [swirl, shock]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _celebrate_cup(h: Dictionary) -> void:
	h["hit"] = 0.0
	burst = h
	burst_t = 0.0
	var big: bool = h["pts"] == 100
	var col: Color = PAINT[h["pts"]]
	var r: float = float(h["r"]) + RIM
	var tall := 1.9 if big else 0.55 + float(h["pts"]) * 0.012
	swirl.scale = Vector3(r * 1.12, tall, r * 1.12)
	swirl_mat.set_shader_parameter("col", col)
	swirl_mat.set_shader_parameter("arms", 4.0 if big else 3.0)
	var reach := r + (1.5 if big else 0.75)
	shock.scale = Vector3(reach, 1.0, reach)
	shock_mat.set_shader_parameter("col", col)
	shock_mat.set_shader_parameter("inner", r / reach)
	burst_lamp.light_color = col
	for m in [swirl, shock, burst_lamp]:
		m.visible = true


func _burst_step(d: float) -> void:
	# drawn every frame, so it stays smooth in slow motion
	for h in holes:
		if h["hit"] < 9.0:
			h["hit"] = float(h["hit"]) + d
			h["rim"].set_shader_parameter("hit", h["hit"])
			h["deep"].set_shader_parameter("hit", h["hit"])
			var hop := exp(-float(h["hit"]) * 4.0) * absf(sin(float(h["hit"]) * 16.0))
			h["num"].scale = Vector3.ONE * (1.0 + hop * 0.35)
	if burst.is_empty():
		return
	var big: bool = burst["pts"] == 100
	burst_t += d / (1.7 if big else 1.15)
	if burst_t >= 1.0:
		burst = {}
		for m in [swirl, shock, burst_lamp]:
			m.visible = false
		return
	var at: Vector3 = (burst["node"] as Node3D).get_global_transform_interpolated().origin
	swirl.global_position = at + board.global_basis.y * (swirl.scale.y * 0.5 + 0.06)
	shock.global_position = at + board.global_basis.y * 0.03
	burst_lamp.global_position = at + board.global_basis.y * 0.5
	burst_lamp.light_energy = (3.0 if big else 1.6) * (1.0 - burst_t) * (0.8 + 0.2 * sin(burst_t * 60.0))
	swirl_mat.set_shader_parameter("t", burst_t)
	shock_mat.set_shader_parameter("t", minf(burst_t * 1.5, 1.0))


func _sign(at: Vector3, red: Material, cream: Material, night: float) -> void:
	var n := Node3D.new()
	n.position = at
	rig.add_child(n)
	g._round(Vector3.ZERO, Vector3(3.3, 0.72, 0.07), 0.05, cream, n)
	g._round(Vector3(0, 0, 0.02), Vector3(3.12, 0.56, 0.07), 0.04, red, n)
	var l := Label3D.new()
	l.text = "SKEE-BALL"
	l.font = load("res://fonts/LilitaOne.ttf")
	l.font_size = 220
	l.pixel_size = 0.0024
	l.outline_size = 30
	l.outline_modulate = Color("1b0b33")
	l.position = Vector3(0, 0, 0.066)
	n.add_child(l)
	# bulbs all round it, and down both posts
	bulbs_mat = g._glow(Color(1.0, 0.82, 0.6), 1.3)
	var spots: Array = []
	for i in 21:
		for y in [-0.32, 0.32]:
			spots.append(at + Vector3(lerpf(-1.6, 1.6, i / 20.0), y, 0.05))
	for i in 9:
		for sd in [-1.0, 1.0]:
			spots.append(Vector3(sd * (FAN + 0.18), lerpf(1.2, 4.3, i / 8.0), at.z - 0.02))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Yard._ball(0.024)
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, Transform3D(Basis(), spots[i]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = bulbs_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(mi)


func _chalkboard(at: Vector3, frame: Material, night: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = -0.16
	rig.add_child(n)
	g._round(Vector3.ZERO, Vector3(0.98, 0.78, 0.05), 0.02, frame, n)
	g._round(Vector3(0, 0, 0.012), Vector3(0.86, 0.66, 0.05), 0.01, g._mat(Color(0.03, 0.01, 0.07), 0.6), n)
	for x in [-0.36, 0.36]:
		g._round(Vector3(x, -1.15, -0.05), Vector3(0.07, 1.75, 0.05), 0.015, frame, n)
	chalk = _write(n, Vector3(0, -0.04, 0.041), 230, Color(0.97, 0.95, 0.88) * night)
	chalk_small = _write(n, Vector3(0, 0.24, 0.041), 78, Color(1.0, 0.84, 0.45) * night)


func _write(n: Node3D, at: Vector3, fs: int, col: Color) -> Label3D:
	var l := Label3D.new()
	l.font = load("res://fonts/LilitaOne.ttf")
	l.font_size = fs
	l.pixel_size = 0.0013
	l.outline_size = 0
	l.modulate = Color(col, 1.0)
	l.position = at
	n.add_child(l)
	return l


func build_ui(root: Control) -> void:
	hud_pins = g.score_ui
	hud = load("res://skee_board.gd").new()
	hud.sk = self
	root.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hud.offset_left = -672
	hud.offset_right = 672
	hud.offset_top = 15
	hud.offset_bottom = 165
	hud.visible = false
	pick = load("res://game_pick.gd").new()
	pick.g = g
	pick.sk = self
	root.add_child(pick)


# ---------------------------------------------------------------- switching games

func _show_rig(yes: bool) -> void:
	rig.visible = yes
	rig.process_mode = Node.PROCESS_MODE_INHERIT if yes else Node.PROCESS_MODE_DISABLED      # also takes its walls out of the physics
	for b in straight + in_front:
		b.visible = not yes
	for w in walls:
		w.process_mode = Node.PROCESS_MODE_DISABLED if yes else Node.PROCESS_MODE_INHERIT


func enter(game: String) -> void:
	# game: "bowl", "nine" or "clock". Called behind the black screen
	var was := on
	on = game != "bowl"
	timed = game == "clock"
	_show_rig(on)
	g.cage.refresh()
	g.score_ui.visible = false
	g.score_ui = hud if on else hud_pins
	if on:
		reset()
	elif was:
		g.rolls.clear()
		g.frame10.clear()
		g.frame = 1
		g.roll_in_frame = 0
		g._rack_pins([])


func reset() -> void:
	results.clear()
	score = 0
	left = SECS
	ticking = false
	over = false
	new_best = false
	tick_s = 99
	note = ""
	for h in holes:
		h["amp"] = 0.0
	g._rack_pins([])
	refresh()


func again() -> void:
	reset()
	g._enter_position()


func refresh() -> void:
	chalk.text = str(score)
	chalk_small.text = "%d SEC" % ceili(left) if timed else ("BALL %d OF %d" % [mini(results.size() + 1, BALLS), BALLS] if not over else "BEST %d" % best[key()])
	hud.queue_redraw()


func new_ball() -> void:
	# called every time the player steps up to a fresh ball
	gold = (timed and ticking and left <= 10.0) or (not timed and results.size() == BALLS - 1)
	got = -1
	dragging = false
	refresh()
	if gold and not over:
		tell("Golden ball: double points!")
	elif not timed and results.size() in [3, 6]:
		tell("The targets are speeding up!")


func tell(t: String) -> void:
	note = t
	note_t = 2.6
	hud.queue_redraw()


func ball_id() -> String:
	return "golden" if on and gold else str(g.shop.worn["ball"])


# ---------------------------------------------------------------- the shot

func kicked() -> void:
	alive = 0.0
	still = 0.0
	was_t = 0.0
	was_at = Vector3.ZERO
	on_board = false
	ramp_v = 0.0
	bounced = false
	chance = {}
	got = -1
	if timed:
		ticking = true


func step(delta: float) -> void:
	# every physics tick, whatever the player is doing
	# everything but the two 100s slides from the first ball, wider and quicker as the game goes on
	var along: float = clampf((SECS - left) / SECS if timed else results.size() / 8.0, 0.0, 1.0)
	for h in holes:
		if not SLIDE.has(h["kind"]):
			continue
		h["amp"] = move_toward(h["amp"], 0.0 if over else lerpf(0.55, 1.0, along), delta * 0.35)
		var s: Array = SLIDE[h["kind"]]
		var n: Node3D = h["node"]
		h["phase"] = fposmod(float(h["phase"]) + delta * float(s[1]) * lerpf(0.8, 1.35, along), TAU)
		var x: float = float(h["u"]) + sin(float(h["phase"])) * float(s[0]) * float(h["amp"])
		if absf(n.position.x - x) > 0.00001:
			n.position.x = x
	spot_ring.position.x = g.bowler_x
	spot_ring.position.z = g.BALL_Z + back
	spot_ring.visible = g.state in [g.State.POSITION, g.State.POWER]
	if note_t > 0.0:
		note_t -= delta
		if note_t <= 0.0:
			note = ""
			hud.queue_redraw()
	flash = maxf(flash - delta * 1.1, 0.0)
	var blink := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.03)
	bulbs_mat.emission_energy_multiplier = 1.3 + flash * 3.0 * blink
	lamp.light_energy = 1.35 + flash * 0.7 * blink
	if ticking and not over and not g.state in [g.State.CARD, g.State.GAME_OVER] and not (g.settings_open or g.controls_open or g.shop.open):
		left = maxf(left - delta / maxf(Engine.time_scale, 0.01), 0.0)
		var s := ceili(left)
		if s != tick_s:
			tick_s = s
			refresh()
			if s <= 5 and s > 0:
				g._sfx("knock", -8.0, 1.5)
		if left <= 0.0 and g.state in [g.State.POSITION, g.State.POWER]:
			game_over()


func roll(delta: float) -> void:
	# while the ball is live
	var b: RigidBody3D = g.ball
	if got >= 0:
		got_t += delta
		if got_t > ((1.5 if timed else 2.3) if got == 100 else (0.75 if timed else 1.25)):
			_next()
		return
	alive += delta
	var p := b.global_position
	if p.z > START_Z:
		var hook: float = g._hook_input()
		if hook != 0.0 and p.z < -0.5:
			b.apply_central_force(Vector3(hook * g.phys.SKEE_STEER * b.mass, 0, 0))
	var flying: bool = p.z < LIP_Z + 0.05
	g.phys.skee_surface(b, flying)
	_climb(b, p, delta)
	if p.z < LIP_Z - 0.15:
		on_board = true
	if flying:
		_nudge(b, p)
		_watch(b, p)
	for h in holes:
		var q: Vector3 = (h["node"] as Node3D).to_local(p)
		if Vector2(q.x, q.z).length() < float(h["r"]) and q.y < float(h["h"]) + 0.03 and q.y > -0.2:
			_land(h["pts"], h["node"])
			_celebrate_cup(h)
			return
	if p.z < LIP_Z - 0.01 and p.z > FOOT.z - 0.05 and p.y < 0.42:
		_land(10, null)
		return
	# a lively ball that comes flying back off the board gets to go all the way to the player
	if g.cage.ouch > 0.0 or (p.z > LIP_Z + 0.4 and b.linear_velocity.z > 1.6 and g.cage.coming_back()):
		if g.cage.ouch > 1.6:
			_land(0, null)
		return
	still = still + delta if b.linear_velocity.length() < 0.25 else 0.0
	was_t += delta
	if was_t > 0.5:
		was_t = 0.0
		if on_board and was_at.distance_to(p) < 0.1:
			still = 9.0
		was_at = p
	if on_board and (still > 0.5 or alive > 7.0):
		_land(10, null)          # wedged between two tubs: call it a ten and move on
	elif p.y < -0.6 or absf(p.x) > 4.1 or alive > 7.0 or still > 0.6 or (not on_board and alive > 0.8 and b.linear_velocity.z > 0.25):
		_land(0, null)           # not enough to get up the ramp


func _climb(b: RigidBody3D, p: Vector3, delta: float) -> void:
	# up the curve by the book: speed is only traded for height, never lost on the joints of the ramp
	var v := b.linear_velocity
	if p.z > START_Z:
		if p.z > START_Z + 0.25:      # before it touches the foot of the ramp
			ramp_v = -v.z
		return
	if ramp_v <= 0.0:
		return
	if p.z < LIP_Z:
		# leaves the lip at exactly the speed the height has left it
		var out: float = ramp_v * ramp_v - 2.0 * g.phys.gravity() * (RAMP_R - g.BALL_R) * (1.0 - cos(RAMP_A))
		if out > 0.4 and p.y < RAMP_R * (1.0 - cos(RAMP_A)) + g.BALL_R + 0.12:
			b.linear_velocity = Vector3(v.x, sin(RAMP_A) * sqrt(out), -cos(RAMP_A) * sqrt(out))
		ramp_v = 0.0
		return
	var c := Vector2(p.z - START_Z, p.y - RAMP_R - g.TURF_H * 0.3)      # from the middle of the curve
	var reach := RAMP_R - c.length()
	if reach > g.BALL_R + 0.05 or v.z > 0.0:
		return                     # hopping over it, or on the way back down
	var a := atan2(-c.x, -c.y)
	var sq: float = ramp_v * ramp_v - 2.0 * g.phys.gravity() * (RAMP_R - g.BALL_R) * (1.0 - cos(a))
	if sq < 0.4:
		return
	var sp := sqrt(sq)
	var fix: float = (g.BALL_R + 0.004 - reach) / maxf(delta, 0.001) * 0.25        # keep it just off the wood
	b.linear_velocity = Vector3(v.x, sin(a) * sp + cos(a) * fix, -cos(a) * sp + sin(a) * fix)


func _watch(b: RigidBody3D, p: Vector3) -> void:
	# will it come down by one of the 100s? In the air: work out where it lands. After that: is it still close?
	var here := board.to_local(p)
	var spot := here
	if here.y < 0.35 or (b.linear_velocity.z > 0.0):
		bounced = true
	if not bounced:
		var v := b.linear_velocity
		var q := p
		for i in 90:
			v.y -= g.phys.gravity() / 45.0
			q += v / 45.0
			spot = board.to_local(q)
			if spot.y < 0.2:
				break
	chance = {}
	for h in holes:
		if h["pts"] == 100 and Vector2(spot.x - float(h["u"]), spot.z + float(h["v"])).length() < (0.75 if not bounced else 0.6) and here.y < 2.6:
			chance = h


func pace() -> float:
	# time stretches while a ball hangs over a 100
	return lerpf(1.0, 0.38 if got < 0 else 0.8, zoom)


func frame(d: float) -> void:
	# every drawn frame. d is real seconds, untouched by slow motion
	_burst_step(d)
	var want := 0.0
	if g.state == g.State.ROLLING and not chance.is_empty() and (got < 0 or got == 100):
		want = 1.0
	zoom = move_toward(zoom, want, d * (3.2 if want > zoom else 2.2))


func _nudge(b: RigidBody3D, p: Vector3) -> void:
	# a little help: a ball teetering on a rim tips in more often than out
	for h in holes:
		var q: Vector3 = (h["node"] as Node3D).to_local(p)
		var d := Vector2(q.x, q.z).length()
		var r: float = h["r"]
		if d < r + (g.phys.RIM_REACH.y if h["pts"] >= 50 else g.phys.RIM_REACH.x) and d > 0.03 and q.y > float(h["h"]) - 0.02 and q.y < float(h["h"]) + 0.2:
			var to: Vector3 = (h["node"] as Node3D).global_basis * Vector3(-q.x / d, -0.6, -q.z / d)
			b.apply_central_force(to * (g.phys.RIM_PULL.y if h["pts"] >= 50 else g.phys.RIM_PULL.x) * b.mass)
			return


func _land(pts: int, into: Node3D) -> void:
	var b: RigidBody3D = g.ball
	got = pts
	got_t = 0.0
	var n := pts * (2 if gold else 1)
	results.append(n)
	score += n
	var at := b.global_position
	g.led.play([["stars", 1.0], ["=%d" % n, 0], ["love", 1.4]] if pts >= 100 else ([["=%d" % n, 0], ["happy", 1.2]] if pts > 0 else [["sad", 1.8]]))
	if pts > 0:
		b.freeze = true
		b.linear_velocity = Vector3.ZERO
		var tw: Tween = g.create_tween()
		if into != null:
			# drops through the bottom
			tw.tween_property(b, "global_position", into.to_global(Vector3(0, -0.16, 0)), 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		else:
			tw.tween_property(b, "global_position", Vector3(at.x, 0.2, at.z), 0.12)
			tw.tween_interval(0.2)
		tw.tween_callback(func() -> void: b.visible = false)
		g._cut_trail()
		g.ball_fx.strike(at)
		flash = clampf(pts / 50.0, 0.2, 2.0)
		g._sfx("knock", -3.0, 0.8)
		g._sfx("chime", -16.0 + minf(pts, 50) * 0.16, 0.8 + pts * 0.006)
		_float("+%d" % n, at)
		g.shake = clampf(pts / 120.0, 0.1, 0.6)
		g._rumble(0.3, 0.3 + pts / 160.0, 0.2)
		g.shop.earn({50: 1, 100: 3}.get(pts, 0))
		if pts == 100:
			g._sfx("perfect", -6.0)
			g._show_banner("%d!" % n)
			g.fx_confetti.global_position = Vector3(0, 4.8, -7.6)
			g.fx_confetti.restart()
	else:
		if g.cage.ouch == 0.0:
			tell("Too soft! Give it more power" if not on_board else "It got away!")
		g._sfx("wall", -8.0, 0.7)
	refresh()


func _float(t: String, at: Vector3) -> void:
	# the points pop up out of the hole
	var l := Label3D.new()
	l.text = t
	l.font = load("res://fonts/LilitaOne.ttf")
	l.font_size = 200
	l.pixel_size = 0.0021
	l.outline_size = 46
	l.outline_modulate = Color("1b0b33")
	l.modulate = Color("ffe03b")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 6
	l.outline_render_priority = 5
	l.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	l.position = at + Vector3(0, 0.2, 0.3)
	l.scale = Vector3.ONE * 0.3
	g.add_child(l)
	var tw: Tween = g.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "position", at + Vector3(0, 0.75, 0.3), 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.25)
	tw.tween_callback(l.queue_free)


func _next() -> void:
	if (timed and left <= 0.0) or (not timed and results.size() >= BALLS):
		game_over()
		return
	if timed:
		# no waiting about: straight back to the line
		g.state = g.State.WAIT
		var tw: Tween = g.create_tween()
		tw.tween_property(g.fade, "color:a", 1.0, 0.1)
		await tw.finished
		g.ball.visible = true
		g._enter_position()
		g.create_tween().tween_property(g.fade, "color:a", 0.0, 0.16)
		return
	if got >= 50 or (got == 0 and g.ragdoll_on):
		g.state = g.State.CELEBRATE
		g.cam_snap = true
		g.ball.visible = false
		if got == 0:
			g._flop(Vector3(randf_range(-0.3, 0.3), 1.5, 0.5), Vector3(randf_range(-0.6, 0.6), 2.3, -3.4))
		else:
			g._cheer()
		g._hints()
		return
	g._after_celebrate()


func game_over() -> void:
	over = true
	ticking = false
	g.state = g.State.GAME_OVER
	g.kick_panel.visible = false
	g.aim_arrow.visible = false
	g.ball.freeze = true
	new_best = score > int(best[key()])
	g.led.play([["stars" if new_best else "happy", 1.8], ["=%d" % score, 0], ["cat", 2.5]])
	if new_best:
		best[key()] = score
		var cf := ConfigFile.new()
		cf.load("user://settings.cfg")
		cf.set_value("skee", key(), score)
		cf.save("user://settings.cfg")
	g.shop.earn(score / 60)
	g._show_banner("New best! %d" % score if new_best else "Score %d" % score)
	if new_best:
		flash = 2.5
		g._sfx("perfect", -6.0)
	refresh()
	g._hints()


func camera(bp: Vector3) -> Array:
	# stays behind for the strike, then runs up the lane and stops where the whole board fits the picture
	var t := smoothstep(-0.5, -5.0, bp.z)
	if got >= 0:
		t = 1.0
	var at := Vector3(0.45, lerpf(1.05, 2.7, t), lerpf(2.4, -1.5, t))
	var to := Vector3(0, lerpf(0.5, 2.6, t), lerpf(-5.0, -8.9, t))
	if chance.is_empty() or g.state != g.State.ROLLING:
		return [at, to, 4.2]
	# push in on the 100, from the open side so the board fills the picture
	var c: Vector3 = (chance["node"] as Node3D).global_position
	var z := smoothstep(0.0, 1.0, zoom)
	var sd := signf(c.x)
	var drift := got_t * 0.35 if got == 100 else 0.0
	return [at.lerp(c + Vector3(-sd * (0.75 - drift), 1.15, 2.35), z), to.lerp(c + Vector3(0, 0.12, 0), z), lerpf(4.2, 9.0, z)]
