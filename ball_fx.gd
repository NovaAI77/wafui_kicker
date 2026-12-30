extends Node3D
# What each special ball leaves behind it and throws up when it reaches the pins. Looks only: the ball rolls the same.
# Nothing here blinks: glows are steady and every glint swells and fades once.

enum { SMOKE, FLAME, DROP, BUBBLE, GLINT, STAR, SPARK }
const TAILS := {
	# core, edge, then the shader's settings, how wide (in ball radii) and how long it lasts
	"orange": {"core": "ffb52a", "edge": "e8330a", "rough": 0.95, "flow": 7.0, "wide": 1.75, "long": 1.5},
	"ocean": {"core": "bdf0ff", "edge": "1c86e6", "rough": 0.8, "flow": 4.0, "grain": 6.0, "wide": 1.25, "long": 1.3, "opacity": 0.72, "hot": 0.8},
	"lime": {"core": "d8ff7a", "edge": "5cc41a", "rough": 0.95, "flow": 3.0, "grain": 7.0, "wide": 0.95, "long": 1.1, "opacity": 0.75, "hot": 0.4},
	"grape": {"core": "c58cff", "edge": "6a22c8", "rough": 0.7, "crisp": 0.0, "flow": 2.0, "grain": 2.6, "wide": 1.7, "long": 1.7, "opacity": 0.75, "hot": 0.0},
	"bubble": {"core": "ffd3ea", "edge": "ff7dbb", "rough": 0.5, "crisp": 0.0, "flow": 2.0, "grain": 2.5, "wide": 1.1, "long": 1.1, "opacity": 0.5, "hot": 0.3},
	"mint": {"core": "f2fffb", "edge": "8fe6cf", "rough": 0.7, "crisp": 0.0, "flow": 2.4, "grain": 3.0, "wide": 1.55, "long": 1.5, "opacity": 0.75, "hot": 0.3, "sparkle": 0.7},
	"night": {"core": "a59cff", "edge": "3a2fb0", "rough": 0.45, "crisp": 0.0, "flow": 1.2, "grain": 2.2, "wide": 1.5, "long": 2.2, "opacity": 0.85, "hot": 0.4, "sparkle": 1.0},
	"bronze": {"core": "ffc27a", "edge": "c0611c", "rough": 0.35, "crisp": 0.0, "flow": 3.0, "wide": 0.8, "long": 1.1, "opacity": 0.65, "hot": 0.7},
	"silver": {"core": "ffffff", "edge": "a9bfdc", "rough": 0.3, "crisp": 0.0, "flow": 3.0, "wide": 0.95, "long": 1.4, "opacity": 0.75, "hot": 1.0, "sparkle": 0.8},
	"golden": {"core": "ffe07a", "edge": "f09a05", "rough": 0.35, "crisp": 0.0, "flow": 2.0, "wide": 1.45, "long": 2.2, "opacity": 0.9, "hot": 1.0, "sparkle": 1.0},
}
const GLOWS := {"orange": ["ff7a1f", 1.5], "night": ["8a7dff", 0.7], "golden": ["ffc040", 1.2], "silver": ["dfeaff", 0.5]}
# n = how many, life in seconds, size in metres [from, to], speed [from, to], cols over its life, pick = one colour each instead
const ROLL := {
	"orange": [
		{"shape": FLAME, "n": 54, "life": 0.42, "size": [0.13, 0.27], "speed": [0.2, 0.9], "spread": 50.0, "grav": 2.4, "cols": ["ff7a14", "f03c08", "8a1606"], "grow": [0.7, 1.0, 0.35]},
		{"shape": SMOKE, "n": 26, "life": 1.0, "size": [0.12, 0.24], "speed": [0.1, 0.4], "spread": 60.0, "grav": 0.7, "cols": ["5a3a2c", "3a302c", "2c2828"], "fade": [0.0, 0.5, 0.0], "grow": [0.4, 0.8, 1.3], "back": 0.25},
		{"shape": SPARK, "n": 44, "life": 0.8, "size": [0.0168, 0.0336], "speed": [0.6, 2.2], "spread": 70.0, "grav": -0.6, "cols": ["ffe08a", "ff8a1f", "e03a08"], "stretch": 1.8}],
	"ocean": [
		{"shape": DROP, "n": 90, "life": 0.6, "size": [0.014, 0.036], "speed": [1.0, 2.6], "spread": 48.0, "grav": -7.0, "pick": ["e8fbff", "8fdcff", "3fa8f4", "ffffff"], "stretch": 1.35},
		{"shape": SMOKE, "n": 26, "life": 0.5, "size": [0.07, 0.15], "speed": [0.2, 0.7], "spread": 70.0, "grav": -0.5, "cols": ["f4fdff", "d2f2ff", "bfeaff"], "fade": [0.8, 0.5, 0.0], "low": true}],
	"lime": [
		{"shape": DROP, "n": 70, "life": 0.6, "size": [0.013, 0.032], "speed": [0.9, 2.3], "spread": 52.0, "grav": -7.0, "pick": ["c8f53a", "8ee01e", "eaff9a", "6cc414"], "stretch": 1.4}],
	"grape": [
		{"shape": SMOKE, "n": 40, "life": 0.9, "size": [0.1, 0.22], "speed": [0.1, 0.5], "spread": 80.0, "grav": 0.25, "cols": ["c79bff", "8a45e0", "5a22a8"], "fade": [0.0, 0.62, 0.0], "grow": [0.5, 0.9, 1.3]},
		{"shape": DROP, "n": 22, "life": 0.6, "size": [0.012, 0.024], "speed": [0.8, 1.8], "spread": 50.0, "grav": -6.0, "pick": ["7a22e0", "a860ff", "d6b0ff"], "stretch": 1.2}],
	"bubble": [
		{"shape": BUBBLE, "n": 46, "life": 1.5, "size": [0.0435, 0.138], "speed": [0.15, 0.8], "spread": 75.0, "grav": 0.42, "pick": ["ff9fd0", "ffd0e8", "ffffff", "d8b0ff"], "grow": [0.3, 1.0, 1.0], "damp": 0.8}],
	"mint": [
		{"shape": SMOKE, "n": 40, "life": 0.8, "size": [0.09, 0.2], "speed": [0.1, 0.4], "spread": 80.0, "grav": -0.15, "cols": ["ffffff", "d4fff2", "a8f0dc"], "fade": [0.0, 0.6, 0.0], "grow": [0.5, 0.9, 1.3], "low": true},
		{"shape": GLINT, "n": 26, "life": 0.8, "size": [0.04, 0.085], "speed": [0.1, 0.5], "spread": 90.0, "grav": -0.2, "pick": ["ffffff", "c8fff0"]}],
	"night": [
		{"shape": STAR, "n": 26, "life": 1.1, "size": [0.028, 0.0672], "speed": [0.2, 0.9], "spread": 80.0, "grav": -0.5, "pick": ["ffd24a", "ffefb0", "ffffff"], "grow": [0.4, 1.0, 0.0]},
		{"shape": GLINT, "n": 44, "life": 1.2, "size": [0.04, 0.11], "speed": [0.05, 0.4], "spread": 90.0, "grav": 0.0, "pick": ["b8b0ff", "ffffff", "8fc8ff"]}],
	"bronze": [
		{"shape": SPARK, "n": 34, "life": 0.5, "size": [0.014, 0.0266], "speed": [1.2, 3.0], "spread": 45.0, "grav": -6.0, "cols": ["fff0c8", "ffa648", "c8501a"], "stretch": 2.4, "low": true}],
	"silver": [
		{"shape": GLINT, "n": 34, "life": 0.7, "size": [0.05, 0.13], "speed": [0.05, 0.4], "spread": 90.0, "grav": 0.0, "pick": ["ffffff", "d8e6ff"]},
		{"shape": SPARK, "n": 18, "life": 0.45, "size": [0.0126, 0.0224], "speed": [1.0, 2.4], "spread": 45.0, "grav": -5.0, "cols": ["ffffff", "cfe0ff", "8fa8c8"], "stretch": 2.2, "low": true}],
	"golden": [
		{"shape": GLINT, "n": 80, "life": 1.1, "size": [0.05, 0.15], "speed": [0.05, 0.6], "spread": 90.0, "grav": -0.25, "pick": ["fff2b0", "ffd24a", "ffffff", "ffb81e"]},
		{"shape": SPARK, "n": 40, "life": 0.9, "size": [0.014, 0.0252], "speed": [0.5, 1.8], "spread": 60.0, "grav": -1.6, "cols": ["fff6d0", "ffc832", "e08a08"], "stretch": 1.5}],
}
const HIT := {
	"orange": [
		{"shape": FLAME, "n": 34, "life": 0.75, "size": [0.28, 0.66], "speed": [0.8, 4.4], "spread": 80.0, "grav": 1.8, "cols": ["ff7a14", "f03c08", "7a1405"], "grow": [0.5, 1.0, 0.3], "damp": 3.0},
		{"shape": SMOKE, "n": 24, "life": 1.5, "size": [0.3, 0.6], "speed": [0.5, 1.6], "spread": 80.0, "grav": 0.6, "cols": ["6a4432", "40342f", "2c2828"], "fade": [0.0, 0.5, 0.0], "grow": [0.4, 0.9, 1.3], "damp": 1.5},
		{"shape": SPARK, "n": 70, "life": 1.1, "size": [0.0196, 0.042], "speed": [2.0, 5.5], "spread": 75.0, "grav": -4.0, "cols": ["fff0b0", "ff9a1f", "d03008"], "stretch": 2.2}],
	"ocean": [
		{"shape": DROP, "n": 170, "life": 0.95, "size": [0.02, 0.06], "speed": [1.6, 4.6], "spread": 58.0, "grav": -8.0, "pick": ["f0fcff", "9fe2ff", "3fa8f4", "1c78dc"], "stretch": 1.5},
		{"shape": SMOKE, "n": 30, "life": 0.8, "size": [0.18, 0.42], "speed": [0.6, 2.4], "spread": 80.0, "grav": -1.0, "cols": ["ffffff", "d8f4ff", "bfeaff"], "fade": [0.85, 0.5, 0.0], "damp": 3.0}],
	"lime": [
		{"shape": DROP, "n": 130, "life": 0.9, "size": [0.018, 0.055], "speed": [1.4, 4.2], "spread": 68.0, "grav": -8.0, "pick": ["c8f53a", "8ee01e", "f0ffb0", "5cb80e"], "stretch": 1.5},
		{"solid": "slice", "n": 12, "life": 1.6, "size": [0.8, 1.3], "speed": [1.4, 3.2], "spread": 60.0, "grav": -6.0, "pick": ["9ce02a", "c8f56a"]}],
	"grape": [
		{"solid": "grape", "n": 46, "life": 1.7, "size": [0.7, 1.3], "speed": [1.4, 3.8], "spread": 65.0, "grav": -7.0, "pick": ["6a1fc8", "8a3cf0", "4c1296", "a860ff"]},
		{"shape": SMOKE, "n": 22, "life": 0.9, "size": [0.18, 0.4], "speed": [0.5, 1.8], "spread": 85.0, "grav": 0.2, "cols": ["d2acff", "9a5cf0", "6a2cc0"], "fade": [0.7, 0.5, 0.0], "damp": 3.0}],
	"bubble": [
		{"shape": BUBBLE, "n": 80, "life": 1.7, "size": [0.0725, 0.246], "speed": [0.6, 2.6], "spread": 85.0, "grav": 0.5, "pick": ["ff9fd0", "ffd0e8", "ffffff", "d8b0ff"], "grow": [0.3, 1.0, 1.0], "damp": 1.8},
		{"shape": SMOKE, "n": 16, "life": 0.6, "size": [0.18, 0.36], "speed": [0.5, 1.8], "spread": 85.0, "grav": 0.0, "cols": ["ffffff", "ffd0e8", "ff9fd0"], "fade": [0.75, 0.5, 0.0], "damp": 3.5}],
	"mint": [
		{"solid": "chip", "n": 60, "life": 1.6, "size": [0.6, 1.4], "speed": [1.4, 4.0], "spread": 65.0, "grav": -7.5, "pick": ["3e2114", "54301e", "2c160c"]},
		{"shape": SMOKE, "n": 28, "life": 1.0, "size": [0.2, 0.44], "speed": [0.5, 2.0], "spread": 85.0, "grav": -0.2, "cols": ["ffffff", "cffff0", "a0ecd6"], "fade": [0.8, 0.5, 0.0], "damp": 3.0}],
	"night": [
		{"shape": STAR, "n": 60, "life": 1.5, "size": [0.049, 0.14], "speed": [1.2, 3.8], "spread": 85.0, "grav": -1.4, "pick": ["ffd24a", "ffefb0", "ffffff", "b8b0ff"], "grow": [0.5, 1.0, 0.0], "damp": 1.4},
		{"shape": GLINT, "n": 50, "life": 1.5, "size": [0.08, 0.26], "speed": [0.4, 2.4], "spread": 90.0, "grav": 0.0, "pick": ["b8b0ff", "ffffff", "8fc8ff"], "damp": 1.6}],
	"bronze": [
		{"shape": SPARK, "n": 110, "life": 0.8, "size": [0.0196, 0.0392], "speed": [2.0, 5.6], "spread": 70.0, "grav": -6.5, "cols": ["fff2d0", "ffa648", "c04a14"], "stretch": 2.6}],
	"silver": [
		{"shape": GLINT, "n": 50, "life": 1.0, "size": [0.12, 0.34], "speed": [0.4, 2.8], "spread": 90.0, "grav": -0.2, "pick": ["ffffff", "d8e6ff", "b4cdf4"], "damp": 1.8},
		{"shape": SPARK, "n": 80, "life": 0.8, "size": [0.0182, 0.035], "speed": [1.8, 5.0], "spread": 75.0, "grav": -6.0, "cols": ["ffffff", "d4e4ff", "8fa8c8"], "stretch": 2.4}],
	"golden": [
		{"solid": "coin", "n": 80, "life": 2.1, "size": [0.8, 1.3], "speed": [2.0, 5.0], "spread": 48.0, "grav": -7.0, "pick": ["ffc21e", "ffd65a", "f0a80a"]},
		{"solid": "paper", "n": 120, "life": 2.8, "size": [0.7, 1.3], "speed": [1.6, 4.4], "spread": 60.0, "grav": -1.6, "pick": ["ffd23a", "fff0b0", "dc4a22", "2f7f4d", "ffffff"], "damp": 1.6},
		{"shape": GLINT, "n": 60, "life": 1.4, "size": [0.1, 0.32], "speed": [0.4, 2.6], "spread": 90.0, "grav": -0.2, "pick": ["fff2b0", "ffd24a", "ffffff"], "damp": 1.6}],
}

var g
var id := ""
var roll: Array = []
var hit: Array = []
var tail: ShaderMaterial
var tail_wide := 1.0
var tail_long := 1.0
var lamp: OmniLight3D
var lamp_to := 0.0


func setup(ball_id: String, plain: Color) -> void:
	# made fresh when another ball is picked, so only the one in use costs anything
	if id == ball_id + plain.to_html():
		return
	id = ball_id + plain.to_html()
	for p in roll + hit:
		p.queue_free()
	roll.clear()
	hit.clear()
	tail = null
	for c in ROLL.get(ball_id, []):
		roll.append(_emitter(c, false))
	var burst: Array = HIT.get(ball_id, [])
	if burst.is_empty():
		# an ordinary ball: a small puff in its own colour
		var a := plain.lightened(0.25).to_html(false)
		burst = [{"shape": SMOKE, "n": 20, "life": 0.6, "size": [0.1, 0.24], "speed": [0.6, 2.2], "spread": 88.0, "grav": 0.0, "cols": [a, a, plain.to_html(false)], "fade": [0.85, 0.6, 0.0], "damp": 3.5}]
	for c in burst:
		hit.append(_emitter(c, true))
	if TAILS.has(ball_id):
		var t: Dictionary = TAILS[ball_id]
		tail = ShaderMaterial.new()
		tail.shader = load("res://fx_tail.gdshader")
		for k in t:
			if k in ["core", "edge"]:
				tail.set_shader_parameter(k, Color(t[k]))
			elif k == "wide":
				tail_wide = t[k]
			elif k == "long":
				tail_long = t[k]
			else:
				tail.set_shader_parameter(k, t[k])
	if lamp == null:
		lamp = OmniLight3D.new()
		lamp.omni_range = 1.9
		lamp.light_specular = 0.2
		lamp.light_energy = 0.0
		lamp.visible = false
		add_child(lamp)
	lamp_to = GLOWS[ball_id][1] if GLOWS.has(ball_id) else 0.0
	if GLOWS.has(ball_id):
		lamp.light_color = Color(GLOWS[ball_id][0])


func _curve(v: Array) -> CurveTexture:
	var c := Curve.new()
	for i in v.size():
		c.add_point(Vector2(float(i) / (v.size() - 1), v[i]))
	c.max_value = 1.5
	var t := CurveTexture.new()
	t.curve = c
	return t


func _ramp(cols: Array, fade: Array, hard: bool) -> GradientTexture1D:
	var gr := Gradient.new()
	var n := cols.size()
	if hard:
		gr.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	gr.offsets = PackedFloat32Array(range(n).map(func(i: int) -> float: return float(i) / (n if hard else maxi(n - 1, 1))))
	gr.colors = PackedColorArray(range(n).map(func(i: int) -> Color: return Color(Color(cols[i]), 1.0 if fade.is_empty() else float(fade[mini(i, fade.size() - 1)]))))
	var t := GradientTexture1D.new()
	t.gradient = gr
	return t


func _emitter(c: Dictionary, once: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.emitting = false
	p.one_shot = once
	p.explosiveness = 0.95 if once else 0.0
	p.amount = c["n"]
	p.lifetime = c["life"]
	p.randomness = 0.4
	p.fixed_fps = 60
	p.interpolate = true
	p.visibility_aabb = AABB(Vector3(-5, -3, -26), Vector3(10, 9, 52))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1.0, 0.15) if once else Vector3(0, 0.75, 0.45)
	pm.spread = c["spread"]
	pm.initial_velocity_min = c["speed"][0]
	pm.initial_velocity_max = c["speed"][1]
	pm.gravity = Vector3(0, c["grav"], 0)
	pm.damping_min = c.get("damp", 0.3)
	pm.damping_max = float(c.get("damp", 0.3)) * 1.4
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.28, 0.1, 0.12) if once else Vector3(0.075, 0.02 if c.get("low", false) else 0.07, 0.1)
	pm.scale_min = c["size"][0]
	pm.scale_max = c["size"][1]
	pm.scale_curve = _curve(c.get("grow", [1.0, 1.0, 0.25] if c.has("solid") or c.get("shape", 0) in [DROP, SPARK] else [0.6, 1.0, 1.0]))
	pm.anim_speed_min = 1.0
	pm.anim_speed_max = 1.0
	if c.has("pick"):
		pm.color_initial_ramp = _ramp(c["pick"], [], true)
	else:
		pm.color_ramp = _ramp(c["cols"], c.get("fade", []), false)
	var mat := ShaderMaterial.new()
	if c.has("solid"):
		mat.shader = load("res://fx_tumble.gdshader")
		var kind: String = c["solid"]
		mat.set_shader_parameter("shiny", 1.0 if kind == "coin" else (0.35 if kind == "grape" else 0.0))
		mat.set_shader_parameter("spin", 16.0 if kind in ["coin", "paper"] else 9.0)
		p.draw_pass_1 = _solid(kind)
	else:
		var sh: int = c["shape"]
		mat.shader = load("res://fx_sprite.gdshader")
		mat.set_shader_parameter("shape", sh)
		mat.set_shader_parameter("bright", 1.5 if sh in [GLINT, SPARK] else 1.0)
		if sh in [DROP, SPARK]:
			pm.particle_flag_align_y = true
			mat.set_shader_parameter("along", true)
			mat.set_shader_parameter("stretch", c.get("stretch", 1.0))
		elif sh in [SMOKE, STAR]:
			pm.angle_min = -180.0 if sh == STAR else -25.0
			pm.angle_max = 180.0 if sh == STAR else 25.0
			pm.angular_velocity_min = -90.0 if sh == STAR else -20.0
			pm.angular_velocity_max = 90.0 if sh == STAR else 20.0
		var q := QuadMesh.new()
		q.size = Vector2(2, 2) if sh in [DROP, SPARK] else Vector2(1, 1)
		p.draw_pass_1 = q
	p.process_material = pm
	p.material_override = mat
	p.set_meta("back", c.get("back", 0.0))
	p.set_meta("low", c.get("low", false))
	add_child(p)
	return p


func _solid(kind: String) -> Mesh:
	match kind:
		"coin":
			var c := CylinderMesh.new()
			c.top_radius = 0.042
			c.bottom_radius = 0.042
			c.height = 0.01
			c.radial_segments = 20
			c.rings = 1
			return c
		"slice":
			var c := CylinderMesh.new()
			c.top_radius = 0.06
			c.bottom_radius = 0.06
			c.height = 0.014
			c.radial_segments = 20
			c.rings = 1
			return c
		"grape":
			var s := SphereMesh.new()
			s.radius = 0.034
			s.height = 0.076
			s.radial_segments = 14
			s.rings = 8
			return s
		"chip":
			var c := CylinderMesh.new()
			c.top_radius = 0.004
			c.bottom_radius = 0.028
			c.height = 0.034
			c.radial_segments = 12
			c.rings = 1
			return c
	var q := QuadMesh.new()
	q.size = Vector2(0.04, 0.062)
	return q


func follow(at: Vector3, vel: Vector3, on: bool, delta: float) -> void:
	# keep up with the ball; the spot they come from is as long as the ball's last step, so a fast one leaves no gaps
	var v := vel.length()
	on = on and v > 0.6
	var back := -vel.normalized() if v > 0.05 else Vector3(0, 0, 1)
	var flat := Vector3(back.x, 0.0, back.z)
	var turn := Basis.looking_at(-flat.normalized(), Vector3.UP) if flat.length() > 0.1 else Basis()
	var step := v * clampf(delta, 0.008, 0.05)
	for p in roll:
		p.emitting = on
		if not on:
			continue
		p.global_transform = Transform3D(turn, at + back * (step * 0.5 + 0.04 + float(p.get_meta("back"))) - Vector3(0, 0.09 if p.get_meta("low") else 0.0, 0))
		var pm: ParticleProcessMaterial = p.process_material
		pm.emission_box_extents.z = step * 0.5 + 0.03
		p.amount_ratio = clampf(v / 6.0, 0.35, 1.0)
	lamp.light_energy = move_toward(lamp.light_energy, lamp_to if on else 0.0, delta * 5.0)
	lamp.visible = lamp.light_energy > 0.01
	lamp.global_position = at + Vector3(0, 0.22, 0)


func strike(at: Vector3) -> void:
	for p in hit:
		p.global_position = at + Vector3(0, 0.12, -0.1)
		p.restart()
