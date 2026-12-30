extends RefCounted
# The Zen Pond: one lane floating on still water. No walls, no arcade, no score.

const WATER := -0.42


static func build(g: Node3D) -> void:
	var st: Dictionary = g.ST
	var sky := {"sky_top": st["sky"][0], "sky_mid": st["sky"][1], "sky_low": st["sky"][2], "hill": st["sky"][3], "sun_col": st["sky"][4], "stars": st["stars"]}
	var dome := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 90.0
	sp.height = 180.0
	dome.mesh = sp
	dome.position = Vector3(0, 0, -8)
	var dm := ShaderMaterial.new()
	dm.shader = load("res://zen_dome.gdshader")
	dome.material_override = dm
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(dome)
	var water := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(180, 180)
	water.mesh = pl
	water.position = Vector3(0, WATER, -8)
	var wm := ShaderMaterial.new()
	wm.shader = load("res://zen_water.gdshader")
	wm.set_shader_parameter("deep", st["deep"])
	water.material_override = wm
	g.add_child(water)
	g.zen_far.append_array([dome, water])
	for k in sky:
		dm.set_shader_parameter(k, sky[k])
		wm.set_shader_parameter(k, sky[k])
	# light: a low soft sun ahead, and a gentle fill so she is never a silhouette
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -24, 0)
	sun.light_color = st["sky"][4]
	sun.light_energy = st["sun"]
	sun.shadow_enabled = true
	sun.shadow_blur = 1.8
	sun.shadow_opacity = 0.9
	sun.directional_shadow_max_distance = 34.0
	g.add_child(sun)
	for l in [[Vector3(1.6, 2.6, 6.2), 1.0], [Vector3(-2.2, 2.2, -0.6), 0.7], [Vector3(0.6, 2.0, -16.6), 0.7]]:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.omni_range = 6.5
		o.light_energy = l[1]
		o.light_color = (st["sky"][4] as Color).lerp(Color(1, 1, 1), 0.4)
		o.light_specular = 0.1
		g.add_child(o)
	var wood: StandardMaterial3D = g._mat(st["wood"], 0.9)
	var wood2: StandardMaterial3D = g._mat((st["wood"] as Color).darkened(0.28), 0.9)
	# the floating deck: a wide platform to run on, and a slim pier for the lane
	g._round(Vector3(0, -0.1, 3.35), Vector3(6.3, 0.18, 6.9), 0.07, wood, null)
	g._round(Vector3(0, -0.1, -9.9), Vector3(2.62, 0.18, 20.4), 0.07, wood, null)
	for x in [-2.7, 2.7]:
		for z in [0.4, 3.3, 6.2]:
			_post(g, Vector3(x, 0, z), wood2)
	for k in 7:
		for x in [-1.1, 1.1]:
			_post(g, Vector3(x, 0, -2.6 - k * 2.9), wood2)
	_torii(g, Vector3(0, 0, -20.3), st)
	for k in 4:
		for sd in [-1.0, 1.0]:
			_lantern(g, Vector3(sd * (2.1 + 0.25 * (k % 2)), WATER, -2.4 - k * 4.6), st)
	for t in [[Vector3(-5.6, WATER, -8.5), 1.25, 2], [Vector3(6.2, WATER, -13.5), 1.4, 5], [Vector3(-7.4, WATER, 3.5), 1.35, 8], [Vector3(6.4, WATER, 8.6), 1.2, 11], [Vector3(-4.2, WATER, 13.0), 1.1, 14]]:
		_tree(g, t[0], t[1], t[2], st)
	_pads(g, st)
	_koi(g)
	_petals(g, st)


static func _post(g: Node3D, at: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.09
	c.bottom_radius = 0.1
	c.height = 1.0
	m.mesh = c
	m.material_override = mat
	m.position = at + Vector3(0, -0.62, 0)
	g.add_child(m)


static func _torii(g: Node3D, at: Vector3, st: Dictionary) -> void:
	var red: StandardMaterial3D = g._mat(st["gate"], 0.7)
	var dark: StandardMaterial3D = g._mat(Color(0.13, 0.1, 0.13), 0.8)
	for sd in [-1.0, 1.0]:
		g._tube([at + Vector3(sd * 1.95, WATER - 0.3, 0), at + Vector3(sd * 1.78, 3.1, 0)], 0.125, red)
		g._tube([at + Vector3(sd * 1.96, WATER - 0.3, 0), at + Vector3(sd * 1.93, 0.05, 0)], 0.17, dark)
	g._round(at + Vector3(0, 2.5, 0), Vector3(4.5, 0.2, 0.2), 0.04, red, null)
	g._round(at + Vector3(0, 2.8, 0), Vector3(0.3, 0.44, 0.12), 0.03, red, null)
	for row in [[3.12, 0.12, red], [3.32, 0.115, dark]]:
		var pts: Array = []
		for i in 25:
			var x := lerpf(-1.0, 1.0, i / 24.0)
			pts.append(at + Vector3(x * 2.75, float(row[0]) + x * x * 0.26, 0))
		g._tube(pts, row[1], row[2])


static func _lantern(g: Node3D, at: Vector3, st: Dictionary) -> void:
	var stone: StandardMaterial3D = g._mat(st["stone"], 0.95)
	var rock := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.34
	s.height = 0.4
	rock.mesh = s
	rock.material_override = g._mat((st["stone"] as Color).darkened(0.2), 0.95)
	rock.position = at
	g.add_child(rock)
	g._round(at + Vector3(0, 0.24, 0), Vector3(0.34, 0.1, 0.34), 0.03, stone, null)
	g._round(at + Vector3(0, 0.47, 0), Vector3(0.15, 0.42, 0.15), 0.03, stone, null)
	g._round(at + Vector3(0, 0.71, 0), Vector3(0.36, 0.08, 0.36), 0.03, stone, null)
	g._round(at + Vector3(0, 0.86, 0), Vector3(0.22, 0.24, 0.22), 0.03, g._glow(Color(1.0, 0.78, 0.45), st["lamp"]), null)
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		g._round(at + Vector3(c.x * 0.115, 0.86, c.y * 0.115), Vector3(0.05, 0.25, 0.05), 0.012, stone, null)
	var roof := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.05
	cy.bottom_radius = 0.34
	cy.height = 0.17
	cy.radial_segments = 4
	roof.mesh = cy
	roof.material_override = stone
	roof.position = at + Vector3(0, 1.07, 0)
	roof.rotation.y = PI * 0.25
	g.add_child(roof)
	var o := OmniLight3D.new()
	o.position = at + Vector3(0, 0.95, 0)
	o.omni_range = 2.4
	o.light_energy = float(st["lamp"]) * 0.55
	o.light_color = Color(1.0, 0.72, 0.4)
	o.light_specular = 0.0
	g.add_child(o)


static func _tree(g: Node3D, at: Vector3, h: float, seed_n: int, st: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	var isle := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.5 * h
	s.height = 0.75 * h
	isle.mesh = s
	isle.material_override = g._mat(st["moss"], 0.95)
	isle.position = at
	g.add_child(isle)
	var bark: StandardMaterial3D = g._mat(Color(0.26, 0.17, 0.2), 0.95)
	var lean := Vector3(rng.randf_range(-0.3, 0.3) - signf(at.x) * 0.35, 0, rng.randf_range(-0.3, 0.3))
	var trunk: Array = []
	for i in 9:
		var t := i / 8.0
		trunk.append(at + Vector3(0, 0.25, 0) + (lean * t * t + Vector3(sin(t * 5.0 + seed_n) * 0.09, t * 1.9, 0)) * h)
	g._tube(trunk, 0.13 * h, bark)
	var puffs: Array = []
	for b in 7:
		var a := TAU * b / 7.0 + rng.randf() * 0.6
		var from: Vector3 = trunk[5 + b % 4]
		var to := from + Vector3(cos(a) * rng.randf_range(0.7, 1.35), rng.randf_range(0.35, 0.95), sin(a) * rng.randf_range(0.7, 1.35)) * h
		g._tube([from, from.lerp(to, 0.5) + Vector3(0, 0.12 * h, 0), to], 0.05 * h, bark)
		for k in 9:
			puffs.append([to + Vector3(rng.randfn(0, 0.34), rng.randfn(0.1, 0.2), rng.randfn(0, 0.34)) * h, rng.randf_range(0.2, 0.44) * h])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 1.7
	ball.radial_segments = 14
	ball.rings = 8
	mm.mesh = ball
	mm.instance_count = puffs.size()
	for i in puffs.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(puffs[i][1])), puffs[i][0]))
		mm.set_instance_color(i, (st["bloom"] as Color).lerp(Color(1, 1, 1), rng.randf_range(0.0, 0.35)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mat: StandardMaterial3D = g._mat(Color(1, 1, 1), 1.0)
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = st["bloom"]
	mat.emission_energy_multiplier = 0.16
	mi.material_override = mat
	g.add_child(mi)


static func _pads(g: Node3D, st: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 34:
		var sd := -1.0 if i % 2 == 0 else 1.0
		var at := Vector3(sd * rng.randf_range(2.6, 6.5), WATER + 0.012, rng.randf_range(-19.0, -0.8))
		var r := rng.randf_range(0.16, 0.36)
		var sf := SurfaceTool.new()
		sf.begin(Mesh.PRIMITIVE_TRIANGLES)
		var gap := 0.35
		for k in 22:
			var a := gap + (TAU - gap * 2.0) * k / 22.0
			var b := gap + (TAU - gap * 2.0) * (k + 1) / 22.0
			for v in [Vector3.ZERO, Vector3(cos(a), 0, sin(a)) * r, Vector3(cos(b), 0, sin(b)) * r]:
				sf.set_normal(Vector3.UP)
				sf.add_vertex(v)
		var m := MeshInstance3D.new()
		m.mesh = sf.commit()
		var mt: StandardMaterial3D = g._mat((st["moss"] as Color).lightened(rng.randf_range(0.0, 0.18)), 0.9)
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.material_override = mt
		m.position = at
		m.rotation.y = rng.randf() * TAU
		g.add_child(m)
		if i % 5 == 0:
			# a lotus
			for ring in 2:
				for k in 7:
					var pt := MeshInstance3D.new()
					var ps := SphereMesh.new()
					ps.radius = 0.05
					ps.height = 0.1
					pt.mesh = ps
					pt.material_override = g._mat((st["bloom"] as Color).lerp(Color(1, 1, 1), 0.25 + ring * 0.35), 0.9)
					var a := TAU * k / 7.0 + ring * 0.4
					pt.scale = Vector3(0.55, 1.5, 0.3)
					pt.position = at + Vector3(cos(a), 0, sin(a)) * (0.1 - ring * 0.045) + Vector3(0, 0.07 + ring * 0.02, 0)
					pt.rotation = Vector3(0, -a + PI * 0.5, 0)
					pt.rotate_object_local(Vector3.RIGHT, 0.6 - ring * 0.35)
					g.add_child(pt)


static func _koi(g: Node3D) -> void:
	for i in 7:
		var pivot := Node3D.new()
		pivot.position = Vector3([-3.6, 3.7, -3.9, 4.1, -4.4, 3.6, -3.2][i], WATER + 0.006, [-3.0, -5.5, -11.0, -10.5, 1.5, 1.0, -16.0][i])
		g.add_child(pivot)
		g.spinners.append(pivot)
		pivot.rotation.y = i * 1.3
		var r := 0.6 + 0.12 * (i % 3)
		var col: Color = [Color(1.0, 0.45, 0.16), Color(0.98, 0.94, 0.9), Color(1.0, 0.62, 0.2)][i % 3]
		var fish := Node3D.new()
		fish.position = Vector3(r, 0, 0)
		pivot.add_child(fish)
		for part in [[Vector3(0, 0, 0), Vector3(0.075, 0.012, 0.2), col], [Vector3(0, 0.002, -0.07), Vector3(0.05, 0.012, 0.07), Color(0.98, 0.94, 0.9)], [Vector3(0, 0, 0.24), Vector3(0.06, 0.006, 0.075), col.lightened(0.25)],
				[Vector3(-0.09, 0, -0.05), Vector3(0.05, 0.005, 0.03), col.lightened(0.3)], [Vector3(0.09, 0, -0.05), Vector3(0.05, 0.005, 0.03), col.lightened(0.3)]]:
			var m := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 1.0
			s.height = 2.0
			s.radial_segments = 16
			s.rings = 8
			m.mesh = s
			m.scale = part[1]
			m.position = part[0]
			m.material_override = g._mat(part[2], 0.7)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fish.add_child(m)


static func _petals(g: Node3D, st: Dictionary) -> void:
	var p := GPUParticles3D.new()
	p.amount = 300
	p.lifetime = 13.0
	p.preprocess = 13.0
	p.position = Vector3(0, 5.2, -6)
	p.visibility_aabb = AABB(Vector3(-14, -8, -20), Vector3(28, 12, 40))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(9, 0.8, 15)
	pm.direction = Vector3(1, -0.6, 0.2)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.15
	pm.initial_velocity_max = 0.4
	pm.gravity = Vector3(0.012, -0.045, 0)
	pm.angle_max = 360.0
	pm.angular_velocity_min = -70.0
	pm.angular_velocity_max = 70.0
	pm.particle_flag_rotate_y = true
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	pm.turbulence_noise_scale = 2.5
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.034)
	q.orientation = PlaneMesh.FACE_Y
	p.draw_pass_1 = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = (st["bloom"] as Color).lerp(Color(1, 1, 1), 0.3)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	p.material_override = m
	g.add_child(p)
	g.zen_far.append(p)
