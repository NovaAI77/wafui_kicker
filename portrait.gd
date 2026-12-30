extends RefCounted
# The photo studio in the locker room. Every figure shown there goes through dress(): the built-in one, a pack's locker
# model, or a pack's player model standing in for a missing one.

const LAYER := 4               # figures have a light layer of their own, so the sun in the yard never reaches them
const FINE := 110000           # low-detail models are smoothed up to about this many triangles

var g
var env: Environment
var shader: Shader = _shader()
var alive: Array = []          # rigged figures: [skeleton, {bone: rest rotation}]


## Light inside skin makes the engine compile extra shaders mid-frame, and with only two worker threads that locks up for good.
## Small processors get the same material without it.
func _shader() -> Shader:
	var s: Shader = load("res://portrait.gdshader")
	var workers := int(ProjectSettings.get_setting("threading/worker_pool/max_threads", -1))
	if workers < 1: workers = OS.get_processor_count()
	if workers > 4: return s
	var plain := Shader.new()
	var keep := PackedStringArray()
	for line in s.code.split("\n"):
		if not line.strip_edges().begins_with("SSS_STRENGTH"): keep.append(line)
	plain.code = "\n".join(keep).replace(", sss_mode_skin", "")
	return plain

func build(room: Node3D, fp: Vector3) -> void:
	# a big soft key from the lit stall, a weak fill, two edge lights, and a little green up from the grass
	var mid := fp + Vector3(0, 0.62, 0)
	for d in [[Vector3(-1.25, 1.0, 1.75), 1.18, Color(1.0, 0.97, 0.96), 0.32, true], [Vector3(1.7, 0.15, 1.7), 0.1, Color(0.8, 0.9, 1.0), 0.6, false],
			[Vector3(-1.35, 0.75, -1.25), 2.1, Color(1.0, 0.52, 0.78), 0.15, false], [Vector3(1.4, 0.9, -1.35), 1.8, Color(0.5, 0.82, 1.0), 0.15, false],
			[Vector3(0.1, -1.2, 1.0), 0.18, Color(0.8, 0.75, 1.0), 0.6, false]]:
		var s := SpotLight3D.new()
		room.add_child(s)
		s.position = mid + d[0]
		s.look_at(room.global_position + mid)
		s.spot_range = 6.0
		s.spot_angle = 36.0
		s.spot_attenuation = 0.8
		s.light_energy = d[1]
		s.light_color = d[2]
		s.light_size = d[3]
		s.light_specular = 0.7 if d[4] else 0.2
		s.shadow_enabled = d[4]
		s.shadow_blur = 1.2
		s.shadow_bias = 0.02
		s.shadow_normal_bias = 0.6
		s.light_cull_mask = LAYER
	for l in g.find_children("*", "Light3D", true, false):
		if l.get_parent() != room:
			l.light_cull_mask &= ~LAYER
	# arenas bring their own sun when they load, long after this
	g.get_tree().node_added.connect(func(n: Node) -> void:
		if n is Light3D and n.get_parent() != room:
			_off.call_deferred(n))


func _off(l: Variant) -> void:
	if is_instance_valid(l):
		l.light_cull_mask &= ~LAYER


func environment() -> Environment:
	# the hall's settings, with bounced light and reflections from this room
	if env == null:
		env = g.hall_env.duplicate()
		var sky := Sky.new()
		var sm := ShaderMaterial.new()
		sm.shader = load("res://locker_sky.gdshader")
		sm.set_shader_parameter("art", load("res://ui/locker_soccer.png"))
		sky.sky_material = sm
		sky.radiance_size = Sky.RADIANCE_SIZE_128
		sky.process_mode = Sky.PROCESS_MODE_QUALITY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = 1.0
		env.ambient_light_energy = 0.15
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		env.ssao_radius = 0.16
		env.ssao_intensity = 2.6
		env.ssao_power = 1.5
		env.ssao_light_affect = 0.25
		env.ssil_enabled = true
		env.ssil_radius = 0.5
		env.ssil_intensity = 0.8
	env.adjustment_saturation = g.hall_env.adjustment_saturation
	env.adjustment_brightness = g.hall_env.adjustment_brightness
	env.adjustment_contrast = g.hall_env.adjustment_contrast
	return env


func dress(c: String, kind: String, model: Node3D, tall: float) -> void:
	# tall: how high the figure stands in the room per model unit
	var ours: bool = not g.packs.has(c) and g._find_model(c, kind) == ""
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var looks: Array = []
		for s in m.mesh.get_surface_count():
			looks.append(m.get_active_material(s))
		if m.has_meta("own_look"):
			looks = m.get_meta("own_look")
		# more triangles than smoothing would ever make: a sculpted, lifelike model
		var dense := 0
		for s in m.mesh.get_surface_count():
			dense += maxi(m.mesh.surface_get_array_index_len(s), m.mesh.surface_get_array_len(s))
		m.mesh = _finer(m.mesh, c, kind, m.name, ours)
		m.material_override = null
		for s in m.mesh.get_surface_count():
			m.set_surface_override_material(s, _look(looks[mini(s, looks.size() - 1)], c if ours else "", tall, dense > 1200000))
		m.layers = LAYER
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func skin_of(m: MeshInstance3D) -> Texture2D:
	var a := m.get_active_material(0)
	if a is ShaderMaterial:
		return (a as ShaderMaterial).get_shader_parameter("albedo_tex")
	return (a as BaseMaterial3D).albedo_texture if a is BaseMaterial3D else null


func _look(old: Material, own: String, tall: float, fine := false) -> Material:
	var b := old as BaseMaterial3D
	# see-through parts (glasses, hair cut-outs), cel-shaded and vertex-painted models keep the look they came with
	if b == null or b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or b.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or b.vertex_color_use_as_albedo:
		return old
	var m := ShaderMaterial.new()
	m.shader = shader
	var ch := [Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1), Vector4(0.333, 0.333, 0.333, 0)]
	m.set_shader_parameter("albedo_tex", b.albedo_texture)
	m.set_shader_parameter("tint", b.albedo_color)
	m.set_shader_parameter("rough_mul", b.roughness)
	m.set_shader_parameter("metal_mul", b.metallic)
	m.set_shader_parameter("per_metre", tall)
	m.set_shader_parameter("real", 1.0 if fine else 0.0)
	m.set_shader_parameter("relief", 0.12 if fine else 1.0)
	if b.roughness_texture != null:
		m.set_shader_parameter("rough_tex", b.roughness_texture)
		m.set_shader_parameter("rough_ch", ch[b.roughness_texture_channel])
	if b.metallic_texture != null:
		m.set_shader_parameter("metal_tex", b.metallic_texture)
		m.set_shader_parameter("metal_ch", ch[b.metallic_texture_channel])
	if b.normal_enabled and b.normal_texture != null:
		m.set_shader_parameter("normal_tex", b.normal_texture)
		m.set_shader_parameter("has_normal", 1.0)
	var wet := "res://characters/%s_gloss.png" % own
	if own != "" and ResourceLoader.exists(wet):
		m.set_shader_parameter("gloss_tex", load(wet))
	return m


# ---------------------------------------------------------------- smoothing low-detail models

func _finer(src: Mesh, c: String, kind: String, part: String, ours: bool) -> Mesh:
	var tris := 0
	for s in src.get_surface_count():
		tris += src.surface_get_array_index_len(s) / 3 if src.surface_get_array_index_len(s) > 0 else src.surface_get_array_len(s) / 3
	if tris * 3 > FINE:
		return src
	# done once: ours is in the game, a pack's is kept beside its unpacked files
	var at := "res://characters/%s_fine.res" % c
	if not ours:
		at = "%s/fine_%s_%s.res" % [g.packs[c], kind, part.validate_filename()] if g.packs.has(c) else ""
	if at != "" and ResourceLoader.exists(at):
		return load(at)
	var out := refine(src)
	while out.surface_get_array_index_len(0) / 3 * 3 < FINE:
		out = refine(out)
	if at != "" and not at.begins_with("res://"):
		ResourceSaver.save(out, at, ResourceSaver.FLAG_COMPRESS)
	return out


static func refine(src: Mesh) -> ArrayMesh:
	# Every triangle becomes four. New corners are lifted onto the curve the surface was meant to have; sharp folds stay sharp.
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		# corners at the same place are one corner, whatever their texture position
		var box := src.get_aabb()
		var q := 60000.0 / maxf(box.get_longest_axis_size(), 0.000001)
		var ids := {}
		var w := PackedInt32Array()
		w.resize(v.size())
		for i in v.size():
			var k := Vector3i(((v[i] - box.position) * q).round())
			if not ids.has(k):
				ids[k] = ids.size()
			w[i] = ids[k]
		var tn := PackedVector3Array()          # face directions, longer for bigger faces
		var avg := PackedVector3Array()
		avg.resize(ids.size())
		var fold := {}                           # edge -> the direction of the first face, then how well the two agree
		for t in range(0, ix.size(), 3):
			var n := (v[ix[t + 2]] - v[ix[t]]).cross(v[ix[t + 1]] - v[ix[t]])
			tn.append(n)
			var u := n.normalized()
			for e in 3:
				avg[w[ix[t + e]]] += n
				var p := w[ix[t + e]]
				var r := w[ix[t + (e + 1) % 3]]
				var key := mini(p, r) * 1048576 + maxi(p, r)
				fold[key] = u.dot(fold[key]) if fold.has(key) and fold[key] is Vector3 else (u if not fold.has(key) else -1.0)
		for i in avg.size():
			avg[i] = avg[i].normalized()
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var bo: PackedInt32Array = a[Mesh.ARRAY_BONES] if a[Mesh.ARRAY_BONES] != null else PackedInt32Array()
		var we: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS] if a[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
		var per := bo.size() / maxi(v.size(), 1)
		var made := {}
		var mids := PackedInt32Array([0, 0, 0])
		var nx := PackedInt32Array()
		for t in range(0, ix.size(), 3):
			for e in 3:
				var i := ix[t + e]
				var j := ix[t + (e + 1) % 3]
				var key := mini(i, j) * 1048576 + maxi(i, j)
				if not made.has(key):
					var p := w[i]
					var r := w[j]
					var f: Variant = fold[mini(p, r) * 1048576 + maxi(p, r)]
					var soft := smoothstep(0.1, 0.7, f) if f is float else 0.0
					var d := v[j] - v[i]
					made[key] = v.size()
					v.append((v[i] + v[j]) * 0.5 + (avg[r] * d.dot(avg[r]) - avg[p] * d.dot(avg[p])) * 0.125 * soft)
					if not uv.is_empty():
						uv.append((uv[i] + uv[j]) * 0.5)
					if per > 0:
						_blend(bo, we, i, j, per)
				mids[e] = made[key]
			nx.append_array([ix[t], mids[0], mids[2], mids[0], ix[t + 1], mids[1], mids[2], mids[1], ix[t + 2], mids[0], mids[1], mids[2]])
		a = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_INDEX] = nx
		a[Mesh.ARRAY_NORMAL] = _normals(v, nx, box, q)
		if not uv.is_empty():
			a[Mesh.ARRAY_TEX_UV] = uv
		if per > 0:
			a[Mesh.ARRAY_BONES] = bo
			a[Mesh.ARRAY_WEIGHTS] = we
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	return out


static func _normals(v: PackedVector3Array, ix: PackedInt32Array, box: AABB, q: float) -> PackedVector3Array:
	var ids := {}
	var w := PackedInt32Array()
	w.resize(v.size())
	for i in v.size():
		var k := Vector3i(((v[i] - box.position) * q).round())
		if not ids.has(k):
			ids[k] = ids.size()
		w[i] = ids[k]
	var sum := PackedVector3Array()
	sum.resize(ids.size())
	for t in range(0, ix.size(), 3):
		var n := (v[ix[t + 2]] - v[ix[t]]).cross(v[ix[t + 1]] - v[ix[t]])
		for e in 3:
			sum[w[ix[t + e]]] += n
	var out := PackedVector3Array()
	out.resize(v.size())
	for i in v.size():
		out[i] = sum[w[i]].normalized()
	return out


static func _blend(bo: PackedInt32Array, we: PackedFloat32Array, i: int, j: int, per: int) -> void:
	# half of each neighbour's bones, the strongest ones kept
	var mix := {}
	for k in per:
		for q in [i, j]:
			var x := we[q * per + k]
			if x > 0.0:
				var b := bo[q * per + k]
				mix[b] = float(mix.get(b, 0.0)) + x * 0.5
	var keys := mix.keys()
	if keys.size() > per:
		keys.sort_custom(func(p: int, r: int) -> bool: return mix[p] > mix[r])
		keys.resize(per)
	var total := 0.0
	for b in keys:
		total += mix[b]
	for k in per:
		bo.append(keys[k] if k < keys.size() else 0)
		we.append(mix[keys[k]] / maxf(total, 0.0001) if k < keys.size() else 0.0)


# ---------------------------------------------------------------- a natural stance for rigged figures

func pose(sk: Skeleton3D, widths: Array) -> void:
	# hands on the hips, elbows out, weight on one leg
	var pre := ""
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).ends_with("Hips"):
			pre = sk.get_bone_name(i).trim_suffix("Hips")
	var at := func(b: String) -> Vector3: return sk.get_bone_global_pose(sk.find_bone(pre + b)).origin
	if sk.find_bone(pre + "LeftHand") < 0 or sk.find_bone(pre + "LeftUpLeg") < 0:
		return
	_turn(sk, pre + "Spine1", Vector3(1, 0, 0), -4.0)
	_turn(sk, pre + "Spine", Vector3(0, 0, 1), 2.0)
	_turn(sk, pre + "Head", Vector3(0, 0, 1), -4.0)
	var hip: Vector3 = at.call("Hips")
	var chest: Vector3 = at.call("Neck")
	var h := chest.y - hip.y
	for s in [["Left", 1.0], ["Right", -1.0]]:
		var a: Vector3 = at.call(s[0] + "Arm")
		var b: Vector3 = at.call(s[0] + "ForeArm")
		var hd: Vector3 = at.call(s[0] + "Hand")
		var l1 := a.distance_to(b)
		var l2 := b.distance_to(hd)
		var side: float = signf(a.x - hip.x)
		var y := hip.y + h * 0.16
		var to := Vector3(hip.x + side * (_width(widths, y) + l2 * 0.12), y, hip.z + h * 0.04)
		var v := to - a
		var dist := clampf(v.length(), absf(l1 - l2) + 0.001, (l1 + l2) * 0.985)
		v = v.normalized()
		var out := Vector3(side, 0.0, -0.45)
		out = (out - v * out.dot(v)).normalized()
		var ca := clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
		var elbow := a + (v * ca + out * sqrt(1.0 - ca * ca)) * l1
		_aim(sk, pre + s[0] + "Arm", b - a, elbow - a)
		b = at.call(s[0] + "ForeArm")
		_aim(sk, pre + s[0] + "ForeArm", at.call(s[0] + "Hand") - b, a + v * dist - b)
		# knuckles against the belt, fingers curled
		var fore := ((at.call(s[0] + "Hand") as Vector3) - (at.call(s[0] + "ForeArm") as Vector3)).normalized()
		var mid := sk.find_bone(pre + s[0] + "HandMiddle1")
		if mid >= 0:
			_aim(sk, pre + s[0] + "Hand", sk.get_bone_global_pose(mid).origin - (at.call(s[0] + "Hand") as Vector3), (fore + Vector3(-side * 0.1, -0.25, 0.75)).normalized())
		for i in sk.get_bone_count():
			var bn := sk.get_bone_name(i)
			if bn.begins_with(pre + s[0] + "Hand") and bn != pre + s[0] + "Hand" and not bn.contains("Thumb") and bn[-1] in "123":
				sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion(Vector3(1, 0, 0), deg_to_rad(58.0 if bn[-1] == "1" else 70.0)))
	var kept := {}
	for b in ["Spine1", "Spine2", "Neck", "Head", "LeftShoulder", "RightShoulder"]:
		var i := sk.find_bone(pre + b)
		if i >= 0:
			kept[b] = [i, sk.get_bone_pose_rotation(i)]
	alive.append([sk, kept])


func _width(widths: Array, y: float) -> float:
	# half the body's width at this height: widths = [[y, half width], ...]
	var best := 0.0
	var near := INF
	for w in widths:
		if absf(w[0] - y) < near:
			near = absf(w[0] - y)
			best = w[1]
	return best


static func body_widths(sk: Skeleton3D, mi: MeshInstance3D) -> Array:
	# the trunk only: points that follow the hips, spine or thighs
	var trunk := {}
	var arr := mi.mesh.surface_get_arrays(0)
	if arr[Mesh.ARRAY_BONES] == null or mi.skin == null:
		return []
	for i in mi.skin.get_bind_count():
		var bn := mi.skin.get_bind_name(i)
		if bn == &"":
			bn = sk.get_bone_name(mi.skin.get_bind_bone(i))
		for t in ["Hips", "Spine", "Spine1", "UpLeg"]:
			if String(bn).ends_with(t):
				trunk[i] = true
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var per := bo.size() / v.size()
	var rows := {}
	var to := sk.global_transform.affine_inverse() * mi.global_transform
	var h := 0.0
	for i in range(0, v.size(), 2):
		if trunk.has(bo[i * per]):
			var p := to * v[i]
			h = maxf(h, p.y)
	for i in range(0, v.size(), 2):
		if trunk.has(bo[i * per]):
			var p := to * v[i]
			var k := int(p.y / h * 40.0)
			if absf(p.x) > float(rows.get(k, 0.0)):
				rows[k] = absf(p.x)
	return rows.keys().map(func(k: int) -> Array: return [(k + 0.5) / 40.0 * h, rows[k]])


func _aim(sk: Skeleton3D, bone: String, now: Vector3, to: Vector3) -> void:
	var i := sk.find_bone(bone)
	if i < 0 or now.length() < 0.0001 or to.length() < 0.0001:
		return
	var gp := sk.get_bone_global_pose(i)
	gp.basis = Basis(Quaternion(now.normalized(), to.normalized())) * gp.basis
	sk.set_bone_global_pose(i, gp)


func _turn(sk: Skeleton3D, bone: String, axis: Vector3, deg: float) -> void:
	var i := sk.find_bone(bone)
	if i < 0:
		return
	var gp := sk.get_bone_global_pose(i)
	gp.basis = Basis(axis, deg_to_rad(deg)) * gp.basis
	sk.set_bone_global_pose(i, gp)


func breathe() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var b := sin(t * 1.5)
	alive = alive.filter(func(x: Array) -> bool: return is_instance_valid(x[0]))
	for x in alive:
		var sk: Skeleton3D = x[0]
		if not sk.is_visible_in_tree():
			continue
		for k in x[1]:
			var r := Vector3.ZERO
			match k:
				"Spine1": r = Vector3(-0.5 * b, 0, 0)
				"Spine2": r = Vector3(-0.8 * b, 0, 0)
				"Neck": r = Vector3(0.7 * b, 2.0 * sin(t * 0.37), 0)
				"Head": r = Vector3(0.6 * b + 1.2 * sin(t * 0.53), 3.0 * sin(t * 0.37), 1.4 * sin(t * 0.29))
				"LeftShoulder", "RightShoulder": r = Vector3(0, 0, 0.7 * b * (1.0 if k == "LeftShoulder" else -1.0))
			sk.set_bone_pose_rotation(x[1][k][0], (x[1][k][1] as Quaternion) * Quaternion.from_euler(r * PI / 180.0))
