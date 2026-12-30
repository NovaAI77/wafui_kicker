extends RefCounted
# A wire net over the lane, so a super bouncy ball stays in the game. It is always there for the ball, but the
# wire only shows when the ball in play could reach it. Also: what happens when the ball comes all the way back.

const FRONT := -0.7           # leaves room to kick
const TOP := 2.7              # height over the bowling lane
const SKEE_TOP := 3.7         # and over the skee-ball lane, where the board has to stay in view
const BODY := 0.42            # how near the ball has to come to the player to knock them down
const KNOCK := 1.6            # and how fast it has to be going

var g
var nets := {}                # "bowl" / "nine" -> Node3D with the walls the ball feels
var wires := {}               # the same two -> what you see
var mats: Array = []
var hit_t := 99.0
var ouch := 0.0               # seconds since the ball flattened somebody, 0 = it hasn't
var last := 0


func build() -> void:
	var night: float = lerpf(1.0, 0.72, float(g.ST.get("stars", 0.0)))
	var post: Material = load("res://kit.gd").panel(g, (g.ST.get("frame", Color(0.4, 0.3, 0.6)) as Color).darkened(0.1), 2.0)
	var half: float = g.PITCH * 0.5
	for k in ["bowl", "nine"]:
		nets[k] = Node3D.new()
		wires[k] = Node3D.new()
		g.add_child(nets[k])
		g.add_child(wires[k])
	# ---- bowling: straight down to the barn door. The ball's own walls carry on over the pins
	var back: float = g.DECK_END + 1.15
	for sd in [-1.0, 1.0]:
		_sheet("bowl", Vector3(sd * half, 0.2, FRONT), Vector3(sd * half, 0.2, back), TOP - 0.2)
		_wall("bowl", Vector3(sd * half, 0, FRONT), Vector3(sd * half, 0, g.DECK_END - 1.6), 0.3, TOP + 0.4, g.PITCH - g.LANE_W)
		_frame("bowl", Vector3(sd * half, 0, FRONT), Vector3(sd * half, 0, back), TOP, post)
	_roof("bowl", [Vector2(half, FRONT), Vector2(half, back)], TOP)
	_lid("bowl", FRONT, g.DECK_END - 1.6, half * 2.0, TOP)
	_box("bowl", Vector3(0, 1.9, g.DECK_END - 1.55), Vector3(half * 2.0 + 0.4, 3.0, 0.1))
	# ---- skee-ball: follows the V to the ramp, then up to the board's own roof
	var far: float = g.skee.LIP_Z + 0.1
	var a: float = half + g.skee.FLARE * (-FRONT / 5.7)
	var b: float = half + g.skee.FLARE + 0.06
	for sd in [-1.0, 1.0]:
		_sheet("nine", Vector3(sd * a, 0.2, FRONT), Vector3(sd * b, 0.2, far), SKEE_TOP - 0.2)
		_wall("nine", Vector3(sd * a, 0, FRONT), Vector3(sd * b, 0, far), 2.2, SKEE_TOP + 0.4, g.PITCH - g.LANE_W)
		_frame("nine", Vector3(sd * a, 0, FRONT), Vector3(sd * b, 0, far), SKEE_TOP, post)
	_roof("nine", [Vector2(a, FRONT), Vector2(b, far)], SKEE_TOP)
	_lid("nine", FRONT, far, b * 2.0, SKEE_TOP)
	_box("nine", Vector3(0, (SKEE_TOP + 6.0) * 0.5, far), Vector3(b * 2.0 + 0.4, 6.0 - SKEE_TOP, 0.1))
	refresh()


func _wire() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://wire.gdshader")
	m.set_shader_parameter("cell", 0.11)
	m.set_shader_parameter("near", 1.0)
	m.set_shader_parameter("col", (g.ST["b"] as Color).lerp(Color(1, 1, 1), 0.4))
	mats.append(m)
	return m


func _patch(k: String, c: Array) -> void:
	# four corners, cut fine enough to ripple
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nn: Vector3 = ((c[1] - c[0]) as Vector3).cross(c[3] - c[0]).normalized()
	var nu := 40
	var nv := 8
	for i in nu + 1:
		for j in nv + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			s.set_normal(nn)
			s.add_vertex((c[0] as Vector3).lerp(c[1], u).lerp((c[3] as Vector3).lerp(c[2], u), v))
	for i in nu:
		for j in nv:
			var o := i * (nv + 1) + j
			for ix in [o, o + nv + 1, o + 1, o + 1, o + nv + 1, o + nv + 2]:
				s.add_index(ix)
	var m := MeshInstance3D.new()
	m.mesh = s.commit()
	m.material_override = _wire()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wires[k].add_child(m)


func _sheet(k: String, from: Vector3, to: Vector3, tall: float) -> void:
	_patch(k, [from, to, to + Vector3(0, tall, 0), from + Vector3(0, tall, 0)])


func _roof(k: String, edge: Array, y: float) -> void:
	_patch(k, [Vector3(-edge[0].x, y, edge[0].y), Vector3(-edge[1].x, y, edge[1].y), Vector3(edge[1].x, y, edge[1].y), Vector3(edge[0].x, y, edge[0].y)])


func _frame(k: String, from: Vector3, to: Vector3, y: float, mat: Material) -> void:
	var n := maxi(int(from.distance_to(to) / 3.2), 1)
	for i in n + 1:
		var p := from.lerp(to, float(i) / n)
		g._round(p + Vector3(0, y * 0.5, 0), Vector3(0.06, y, 0.06), 0.015, mat, wires[k])
		if from.x > 0.0:
			g._round(Vector3(0, y, p.z), Vector3(p.x * 2.0 + 0.06, 0.045, 0.045), 0.012, mat, wires[k])
	load("res://kit.gd")._beam(g, from + Vector3(0, y, 0), to + Vector3(0, y, 0), 0.05, 0.05, mat, wires[k])


func _body(k: String, at: Transform3D, size: Vector3) -> void:
	# on a layer of its own that only the ball looks at, so flying pins behave as they always have
	var b := StaticBody3D.new()
	b.collision_layer = 2
	b.collision_mask = 0
	b.physics_material_override = g.phys.surface(g.phys.NET.x, g.phys.NET.y)
	b.set_meta("net", true)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	b.transform = at
	nets[k].add_child(b)


func _box(k: String, at: Vector3, size: Vector3) -> void:
	_body(k, Transform3D(Basis(), at), size)


func _wall(k: String, from: Vector3, to: Vector3, low: float, high: float, thick: float) -> void:
	var d := to - from
	_body(k, Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), (from + to) * 0.5 + Vector3(0, (low + high) * 0.5, 0)), Vector3(thick, high - low, d.length()))


func _lid(k: String, z0: float, z1: float, w: float, y: float) -> void:
	_box(k, Vector3(0, y + 0.1, (z0 + z1) * 0.5), Vector3(w + 0.3, 0.2, absf(z1 - z0)))


func refresh() -> void:
	# which net is up, and whether this ball is lively enough to need seeing it
	if nets.is_empty():
		return
	var now := "nine" if g.skee.on else "bowl"
	var see: bool = g.phys.wants_net() and not g.zen
	for k in nets:
		nets[k].process_mode = Node.PROCESS_MODE_INHERIT if k == now and not g.zen else Node.PROCESS_MODE_DISABLED
		wires[k].visible = k == now and see


func kicked() -> void:
	ouch = 0.0


func rattle(at: Vector3, speed: float) -> void:
	hit_t = 0.0
	for m in mats:
		m.set_shader_parameter("hit_at", at)
		m.set_shader_parameter("hit_big", clampf(speed / 9.0, 0.25, 1.2))
	if Time.get_ticks_msec() - last > 70:
		last = Time.get_ticks_msec()
		g._sfx("knock", lerpf(-15.0, -4.0, clampf(speed / 9.0, 0.0, 1.0)), randf_range(1.5, 1.9))


func frame(d: float) -> void:
	if hit_t < 3.0:
		hit_t += d
		for m in mats:
			m.set_shader_parameter("hit_t", hit_t)


func coming_back() -> bool:
	# still worth watching: on its way to the player, or they have only just been hit
	if ouch > 0.0:
		return ouch < 1.7
	var v: Vector3 = g.ball.linear_velocity
	var z: float = g.ball.global_position.z
	return v.z > KNOCK * 0.6 and z > -15.0 and z < 2.2 and g.roll_time < 16.0


func step(delta: float) -> void:
	# while the ball is live
	if ouch > 0.0:
		ouch += delta
		return
	var b: RigidBody3D = g.ball
	var v := b.linear_velocity
	if v.z < 0.4 or v.length() < KNOCK or g.roll_time < 0.5 or b.freeze:
		return
	var p := b.global_position
	var c: Vector3 = g._char_pos()
	if p.z > -9.0 and p.z < c.z:
		# it has their name on it: bends gently towards wherever they are standing
		var due := (c.z - p.z) / v.z
		var want := clampf((c.x - p.x) / maxf(due, 0.05), -4.0, 4.0)
		b.linear_velocity.x = move_toward(v.x, want, delta * 9.0)
	if Vector2(p.x - c.x, p.z - c.z).length() > BODY or p.y > g.CHAR_HEIGHT + g.BALL_R:
		return
	# got them
	ouch = 0.001
	g.led.play([["ouch", 0.7], ["dizzy", 3.2]])
	var push := clampf(v.length() / 8.0, 0.35, 1.3)
	var low: bool = p.y < 0.75
	if g.ragdoll_on:
		# a low ball takes the legs away, a high one bowls them over backwards
		g._flop(Vector3(v.x * 0.25, 1.1 * push, (0.4 if low else 2.6) * push), Vector3(v.x * 0.2, 1.7 * push, 3.4 * push) if low else Vector3.ZERO)
	else:
		g._switch_anim("miss", 1.0)
	b.linear_velocity = Vector3(v.x * 0.3 + randf_range(-0.8, 0.8), 1.6 + absf(v.y) * 0.2, -absf(v.z) * 0.35)
	g.shake = 0.8
	g._rumble(0.7, 1.0, 0.3)
	g._sfx("wall", 0.0, 0.6)
	g._sfx("kick", -4.0, 0.7)
	g.skee._float(["OUCH!", "OOF!", "BONK!", "RETURN TO SENDER!"].pick_random(), Vector3(c.x, g.CHAR_HEIGHT * 0.8, c.z - 0.3))


func camera() -> Array:
	# in front of the player, looking back at them with the ball flying in from behind the lens
	var c: Vector3 = g._char_pos() if g.rag == null else g.party_at
	return [Vector3(c.x + 0.75, 1.15, minf(c.z, 2.5) - 2.9), Vector3(c.x, 0.85, c.z), 7.0]
