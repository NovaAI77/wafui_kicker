extends RefCounted
# Faces made of lights, for characters with a smooth black face. The black patch is found by itself, a sheet of 32 x 32
# lights is laid over it, and it reacts to the game. How the lights are drawn is in led_face.gdshader.
#
# In a character pack:  pack.json  "face": "led" (always), "none" (never) or left out (looks for a black face)
#                       pack.json  "face": "blank"   plain skin, for a face the player makes (see own_face.gd). "skin": "#ffe0cc" helps find it
#                       pack.json  "face_colors": ["#4fd0ff", "#ff3d8b", "#ffb726"]   lights, hearts and cheeks, stars
#                       pack.json  "face_fit": [right, up, size, tilt]   only for the locker room model, if the face sits wrong there
#                       pack.json  "glow": "#1552d8"   everything painted in this colour lights up, in the colour of the mood
#                       or, finer: glow_player.png, glow_locker.png   white where it lights up
#                       face_happy.png, face_sad.png ...  your own 32 x 32 picture for any mood below. Black = off

#             left eye, right eye, mouth, cheeks
# eyes:   0 open  1 happy  2 squeezed  3 X  4 heart  5 star  6 closed  7 determined  8 sad  9 dizzy  10 wide
# mouths: 0 smile  1 big grin  2 o  3 flat  4 wobbly  5 frown  6 cat  7 music bars  8 none
const MOODS := {
	"calm": [0, 0, 0, 0], "happy": [1, 1, 1, 1], "wink": [0, 1, 6, 1], "cat": [0, 0, 6, 1], "music": [1, 1, 7, 0],
	"love": [4, 4, 1, 1], "stars": [5, 5, 1, 0], "ready": [7, 7, 0, 0], "focus": [7, 7, 3, 0], "kick": [2, 2, 1, 0],
	"watch": [10, 10, 2, 0], "sad": [8, 8, 5, 0], "ouch": [3, 3, 4, 0], "dizzy": [9, 9, 4, 0], "sleepy": [6, 6, 0, 0],
	"words": [20, 20, 8, 0]}
const LOCKER := ["calm", "calm", "happy", "wink", "cat", "music", "love", "calm"]   # what goes by in the locker room
const ACROSS := 32.0

# 5 x 7 letters, a column at a time
const FONT := {"0": "3E5149453E", "1": "427F40", "2": "4261514946", "3": "2141454B31", "4": "1814127F10", "5": "2745454539", "6": "3C4A494930",
	"7": "0171090503", "8": "3649494936", "9": "064949291E", "A": "7E1111117E", "B": "7F49494936", "C": "3E41414122", "D": "7F4141221C",
	"E": "7F49494941", "F": "7F09090901", "G": "3E4149497A", "H": "7F0808087F", "I": "417F41", "J": "2040413F01", "K": "7F08142241",
	"L": "7F40404040", "M": "7F020C027F", "N": "7F0408107F", "O": "3E4141413E", "P": "7F09090906", "Q": "3E4151215E", "R": "7F09192946",
	"S": "4649494931", "T": "01017F0101", "U": "3F4040403F", "V": "1F2040201F", "W": "3F4038403F", "X": "6314081463", "Y": "0708700807",
	"Z": "6151494543", "!": "5F", "+": "08083E0808", "-": "080808", " ": "0000"}

var g
var mat := ShaderMaterial.new()
var found := {}                # model -> its sheet of lights, or null when it has no black face
var faces: Array = []          # every sheet that has been put on
var who := ""
var mood := ""
var base := "calm"
var hold := 0.0
var queue: Array = []          # what comes after the mood on now: [mood or "=TEXT", seconds]
var turn := 1.0
var clock := 0.0
var next_blink := 2.0
var blink := -1.0
var next_look := 1.0
var look := Vector2.ZERO
var look_to := Vector2.ZERO
var next_idle := 4.0
var words_w := 0
var words_t := 0.0
var was := -1
var art := {}
var glows: Array = []          # materials with trim that lights up
var glow_tex := {}
var tone := Color("1f8bff")
var bright := 0.0
var swap := 0.0
var felt := ""                  # the last mood that wasn't words, so the colours stay while text goes by


func _init() -> void:
	mat.shader = load("res://led_face.gdshader")


## Puts the lights on a model, if it has a face for them. key: which model this is, so the search is done once.
func wear(model: Node3D, c: String, key: String, tex_of: Callable) -> bool:
	var info: Dictionary = g.CHAR_INFO.get(c, {})
	var want := str(info.get("face", ""))
	if want == "none" or not (g.packs.has(c) or want == "led"):
		return false
	var on := false
	_trim(model, c, "player" if key.ends_with("_player") or model.has_meta("stand_in") else "locker")
	var fit: Array = info.get("face_fit", []) if key.contains("_locker") and not model.has_meta("stand_in") else []
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var k := key + "/" + str(m.name)
		if not found.has(k):
			# worked out once and kept beside the unpacked pack
			var at := "%s/%s_%s_%s.res" % [g.packs[c], "skin2" if want == "blank" else "face", key, str(m.name).validate_filename()] if g.packs.has(c) else ""
			if at != "" and FileAccess.file_exists(at):
				found[k] = load(at)
			else:
				found[k] = _find(m, model, tex_of.call(m), want != "", fit, want == "blank", info.get("skin", Color.BLACK))
				if at != "" and found[k] != null:
					ResourceSaver.save(found[k], at, ResourceSaver.FLAG_COMPRESS)
		if found[k] == null:
			continue
		var f := MeshInstance3D.new()
		f.name = "LedFace"
		f.mesh = found[k]
		f.material_override = g.own.material_for(m.get_active_material(0), found[k].get_meta("paint", Color.BLACK)) if want == "blank" else mat
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.extra_cull_margin = 3.0
		f.layers = m.layers
		m.get_parent().add_child(f)
		f.transform = m.transform
		f.skin = m.skin
		if m.skin != null:
			f.skeleton = f.get_path_to(m.get_node(m.skeleton))
		faces.append(f)
		on = true
	return on


func _find(m: MeshInstance3D, model: Node3D, tex: Texture2D, sure: bool, fit: Array, skin: bool, paint: Color) -> ArrayMesh:
	# the biggest patch of plain black (or plain skin) on the front of the head
	if tex == null:
		return null
	var img := tex.get_image()
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	var rel := model.global_transform.affine_inverse() * m.global_transform if m.is_inside_tree() else m.transform
	var head := {}
	if m.skin != null:
		var sk := m.get_node_or_null(m.skeleton) as Skeleton3D
		for i in m.skin.get_bind_count():
			var bn := String(m.skin.get_bind_name(i))
			if bn == "" and sk != null:
				bn = sk.get_bone_name(m.skin.get_bind_bone(i))
			if bn.ends_with("Head"):
				head[i] = true
	var whole := rel * m.get_aabb()
	var best: Dictionary = {}
	for s in m.mesh.get_surface_count():
		var a := m.mesh.surface_get_arrays(s)
		if a[Mesh.ARRAY_TEX_UV] == null:
			continue
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var bo: PackedInt32Array = a[Mesh.ARRAY_BONES] if a[Mesh.ARRAY_BONES] != null else PackedInt32Array()
		var we: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS] if a[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
		var per := bo.size() / maxi(v.size(), 1)
		var ok := PackedByteArray()
		ok.resize(v.size())
		for i in v.size():
			if per > 0 and not head.is_empty():
				var w := 0.0
				for q in per:
					if head.has(bo[i * per + q]):
						w += we[i * per + q]
				ok[i] = 1 if w > 0.5 else 0
			else:
				# no bones: the top of the figure, or the top half of a bust
				ok[i] = 1 if (rel * v[i]).y > whole.position.y + whole.size.y * (0.72 if whole.size.y > whole.size.x * 2.0 else 0.5) else 0
		var seeds: Array = [paint] if paint != Color.BLACK else (_seeds(img, v, uv, ix, ok, rel) if skin else [Color.BLACK])
		for seed: Color in seeds:
			_patches(best, a, v, uv, ix, ok, per, rel, img, whole, m, skin, seed)
	if best.is_empty() or not (sure or best["good"]):
		return null
	var made := _sheet(best, rel, fit)
	made.set_meta("paint", best["paint"])
	return made


func _seeds(img: Image, v: PackedVector3Array, uv: PackedVector2Array, ix: PackedInt32Array, ok: PackedByteArray, rel: Transform3D) -> Array:
	# the colours that cover the most of the front of the head
	var area := {}
	var sum := {}
	for t in range(0, ix.size(), 3):
		if ok[ix[t]] + ok[ix[t + 1]] + ok[ix[t + 2]] < 3:
			continue
		var n := rel.basis * (v[ix[t + 2]] - v[ix[t]]).cross(v[ix[t + 1]] - v[ix[t]])
		if n.normalized().z < 0.12:
			continue
		var c := _at(img, (uv[ix[t]] + uv[ix[t + 1]] + uv[ix[t + 2]]) / 3.0)
		var k := Vector3i(int(c.r * 7.99), int(c.g * 7.99), int(c.b * 7.99))
		area[k] = float(area.get(k, 0.0)) + n.z
		sum[k] = sum.get(k, Vector3.ZERO) + Vector3(c.r, c.g, c.b) * n.z
	var keys := area.keys()
	keys.sort_custom(func(p: Vector3i, q: Vector3i) -> bool: return area[p] > area[q])
	return keys.slice(0, 6).map(func(k: Vector3i) -> Color: return Color(sum[k].x / area[k], sum[k].y / area[k], sum[k].z / area[k]))


func _patches(best: Dictionary, a: Array, v: PackedVector3Array, uv: PackedVector2Array, ix: PackedInt32Array, ok: PackedByteArray, per: int, rel: Transform3D, img: Image, whole: AABB, m: MeshInstance3D, skin: bool, seed: Color) -> void:
		var tris := PackedInt32Array()
		var ids := {}
		var up := PackedInt32Array()                 # joined-up patches (each points at the one it belongs to)
		var at := PackedInt32Array()
		var q := 40000.0 / maxf(m.get_aabb().get_longest_axis_size(), 0.000001)
		for t in range(0, ix.size(), 3):
			if ok[ix[t]] + ok[ix[t + 1]] + ok[ix[t + 2]] < 3:
				continue
			var mid := (uv[ix[t]] + uv[ix[t + 1]] + uv[ix[t + 2]]) / 3.0
			if skin:
				var c := _at(img, mid)
				if Vector3(c.r - seed.r, c.g - seed.g, c.b - seed.b).length() > 0.17:
					continue
			elif not _black(img, mid):
				continue
			var n := rel.basis * (v[ix[t + 2]] - v[ix[t]]).cross(v[ix[t + 1]] - v[ix[t]])
			if n.normalized().z < 0.12:
				continue
			tris.append(t)
			for e in 3:
				var k := Vector3i((v[ix[t + e]] * q).round())
				if not ids.has(k):
					ids[k] = up.size()
					up.append(up.size())
				at.append(ids[k])
			var r := _top(up, at[-1])
			up[_top(up, at[-2])] = r
			up[_top(up, at[-3])] = r
		var size := {}
		for i in tris.size():
			var t := tris[i]
			var n := rel.basis * (v[ix[t + 2]] - v[ix[t]]).cross(v[ix[t + 1]] - v[ix[t]])
			var r := _top(up, at[i * 3])
			size[r] = float(size.get(r, 0.0)) + n.z * 0.5
		# the patches worth a closer look, measured as seen from straight in front of each one
		for r in size:
			if size[r] < whole.size.y * whole.size.y * 0.0012:
				continue
			var keep := PackedInt32Array()
			for i in tris.size():
				if _top(up, at[i * 3]) == r:
					keep.append(tris[i])
			var one := {"a": a, "ix": ix, "t": keep, "per": per}
			_measure(one, rel)
			var wide: float = one["wide"] / maxf(one["high"], 0.000001)
			# a face is about as wide as tall, filled in, and not tiny. A shirt is none of those
			var good: bool = wide > 0.5 and wide < 1.7 and one["full"] > 0.6
			one["score"] = size[r] * (10.0 if good else 1.0) * (1.0 + (one["mid"] as Vector3).y / whole.size.y)
			one["good"] = good
			one["skin"] = skin
			one["paint"] = seed
			if skin and seed.r >= seed.g and seed.g >= seed.b * 0.95 and seed.s > 0.06 and seed.s < 0.75:
				one["score"] *= 3.0                    # looks like skin, not white hair or a hat
			if best.is_empty() or one["score"] > best["score"]:
				best.clear()
				best.merge(one)


func _measure(b: Dictionary, rel: Transform3D) -> void:
	# which way the patch looks (heads turn), then its middle, width and height
	var v: PackedVector3Array = b["a"][Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = b["ix"]
	var sum := Vector3.ZERO
	for t in b["t"]:
		sum += rel.basis * (v[ix[t + 2]] - v[ix[t]]).cross(v[ix[t + 1]] - v[ix[t]])
	var out := sum.normalized()
	var side := Vector3.UP.cross(out).normalized()
	var fr := Basis(side, out.cross(side), out)
	var back := fr.inverse()
	var lo := Vector3.INF
	var hi := -Vector3.INF
	var area := 0.0
	for t in b["t"]:
		for e in 3:
			var p := back * (rel * v[ix[t + e]])
			lo = lo.min(p)
			hi = hi.max(p)
		area += (back * (rel.basis * (v[ix[t + 2]] - v[ix[t]]).cross(v[ix[t + 1]] - v[ix[t]]))).z * 0.5
	b["frame"] = fr
	b["wide"] = hi.x - lo.x
	b["high"] = hi.y - lo.y
	b["full"] = area / maxf(b["wide"] * b["high"], 0.0000001)
	b["mid"] = fr * ((lo + hi) * 0.5)


func _top(up: PackedInt32Array, i: int) -> int:
	while up[i] != i:
		i = up[i]
	return i


func _at(img: Image, uv: Vector2) -> Color:
	return img.get_pixel(clampi(int(fposmod(uv.x, 1.0) * img.get_width()), 0, img.get_width() - 1), clampi(int(fposmod(uv.y, 1.0) * img.get_height()), 0, img.get_height() - 1))


func _black(img: Image, uv: Vector2) -> bool:
	var c := _at(img, uv)
	return maxf(c.r, maxf(c.g, c.b)) < 0.16


func _sheet(b: Dictionary, rel: Transform3D, fit: Array) -> ArrayMesh:
	var v: PackedVector3Array = b["a"][Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = b["ix"]
	var per: int = b["per"]
	var f := [0.0, 0.0, 1.0, 0.0]
	for i in mini(4, fit.size()):
		f[i] = fit[i]
	var fr: Basis = (b["frame"] as Basis) * Basis(Vector3(0, 0, 1), deg_to_rad(f[3]))
	var back := fr.inverse()
	var half: float = b["wide"] * 0.5 * f[2]
	var mid: Vector3 = back * (b["mid"] as Vector3) + Vector3(f[0], f[1], 0.0) * half
	var bend := half * 1.2
	var cell := asin(half / bend) * bend * 2.0 / ACROSS
	var lo: Vector3 = b["mid"]
	var q := 40000.0 / maxf(b["high"], 0.000001)
	var ids := {}
	var nv := PackedVector3Array()
	var nn := PackedVector3Array()
	var nu := PackedVector2Array()
	var n2 := PackedVector2Array()
	var uv: PackedVector2Array = b["a"][Mesh.ARRAY_TEX_UV]
	var sn: PackedVector3Array = b["a"][Mesh.ARRAY_NORMAL]
	var skin: bool = b.get("skin", false)
	var sum := {}
	var at: Array = []
	var nb := PackedInt32Array()
	var nw := PackedFloat32Array()
	var ni := PackedInt32Array()
	for t in b["t"]:
		var n := (v[ix[t + 2]] - v[ix[t]]).cross(v[ix[t + 1]] - v[ix[t]])
		for e in 3:
			var i := ix[t + e]
			var spot := Vector3i(((rel * v[i] - lo) * q).round())
			sum[spot] = sum.get(spot, Vector3.ZERO) + n
			var k := [spot, Vector2i((uv[i] * 8192.0).round())]
			if not ids.has(k):
				at.append(spot)
				n2.append(uv[i])
				ids[k] = nv.size()
				nv.append(v[i])
				nn.append(sn[i])
				var p := back * (rel * v[i])
				# wrapped round the head, so the lights at the sides aren't stretched
				nu.append(Vector2(asin(clampf((p.x - mid.x) / bend, -0.98, 0.98)) * bend, p.y - mid.y) / cell)
				for w in per:
					nb.append(b["a"][Mesh.ARRAY_BONES][i * per + w])
					nw.append(b["a"][Mesh.ARRAY_WEIGHTS][i * per + w])
			ni.append(ids[k])
	var lift: float = b["high"] * 0.006 / maxf(rel.basis.get_scale().y, 0.000001)
	for i in nv.size():
		var o: Vector3 = (sum[at[i]] as Vector3).normalized()
		if not skin:
			nn[i] = o                            # smooth glass; skin keeps the light it had
		nv[i] += o * lift * (0.4 if skin else 1.0)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = nv
	out[Mesh.ARRAY_NORMAL] = nn
	out[Mesh.ARRAY_TEX_UV] = nu
	out[Mesh.ARRAY_TEX_UV2] = n2
	out[Mesh.ARRAY_INDEX] = ni
	if per > 0:
		out[Mesh.ARRAY_BONES] = nb
		out[Mesh.ARRAY_WEIGHTS] = nw
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	return am


# ---------------------------------------------------------------- moods

## Show a list of moods, one after the other. "=TEXT" scrolls words, or holds them still when they fit.
func play(list: Array) -> void:
	queue = list.duplicate()
	hold = 0.0


func _put_on(m: String) -> void:
	if m == mood and not m.begins_with("="):
		return
	var was_mood := mood
	mood = m
	var a := Vector4i(-1, -1, 8, 0)
	var old: Variant = mat.get_shader_parameter("to_face")
	if old != null and was_mood != "":
		a = old
		mat.set_shader_parameter("art_a", mat.get_shader_parameter("art_b"))
	if m.begins_with("="):
		_write(m.substr(1))
		m = "words"
	var f: Array = MOODS.get(m, MOODS["calm"])
	var b := Vector4i(f[0], f[1], f[2], f[3])
	var own := _own(m)
	if own != null:
		b = Vector4i(21, 21, 8, 0)
		mat.set_shader_parameter("art_b", own)
	mat.set_shader_parameter("from_face", a)
	mat.set_shader_parameter("to_face", b)
	turn = 0.0


func _own(m: String) -> Texture2D:
	var k := who + "/" + m
	if not art.has(k):
		art[k] = null
		if g.packs.has(who):
			var at := str(g.packs[who]).path_join("face_%s.png" % m)
			if FileAccess.file_exists(at):
				var im := Image.load_from_file(at)
				if im != null and not im.is_empty():
					im.convert(Image.FORMAT_RGBA8)
					if im.get_width() != 32 or im.get_height() != 32:
						im.resize(32, 32, Image.INTERPOLATE_LANCZOS)
					art[k] = ImageTexture.create_from_image(im)
	return art[k]


func _write(t: String) -> void:
	var cols := PackedInt32Array()
	for ch in t.to_upper():
		var hex: String = FONT.get(ch, "")
		for i in range(0, hex.length(), 2):
			cols.append(hex.substr(i, 2).hex_to_int())
		if hex != "":
			cols.append(0)
	var im := Image.create(maxi(cols.size(), 1), 7, false, Image.FORMAT_L8)
	for x in cols.size():
		for y in 7:
			if cols[x] >> y & 1:
				im.set_pixel(x, y, Color.WHITE)
	mat.set_shader_parameter("words", ImageTexture.create_from_image(im))
	words_w = (cols.size() - 1) * 2
	words_t = 0.0


func _words_secs() -> float:
	return 1.5 if words_w <= 30 else (words_w + 30.0) / 34.0


func _trim(model: Node3D, c: String, kind: String) -> void:
	# the pack's glow map goes on every material of the figure
	var k := c + "/" + kind
	if not glow_tex.has(k):
		glow_tex[k] = null
		var at := str(g.packs.get(c, "")).path_join("glow_%s.png" % kind)
		if g.packs.has(c) and FileAccess.file_exists(at):
			var im := Image.load_from_file(at)
			if im != null and not im.is_empty():
				im.generate_mipmaps()
				glow_tex[k] = ImageTexture.create_from_image(im)
	var paint: Color = g.CHAR_INFO.get(c, {}).get("glow", Color.BLACK)
	if glow_tex[k] == null and paint == Color.BLACK:
		return
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for x in [m.material_override] + range(m.get_surface_override_material_count()).map(func(i: int) -> Material: return m.get_surface_override_material(i)):
			if x is ShaderMaterial and not x in glows:
				if glow_tex[k] != null:
					x.set_shader_parameter("glow_tex", glow_tex[k])
				x.set_shader_parameter("glow_key", paint)
				glows.append(x)


func _glow(d: float) -> void:
	# the trim takes the colour of the mood and breathes with it
	if not mood.begins_with("="):
		felt = mood
	var to: Color = {"love": Color("ff2a7f"), "stars": Color("ffa51e"), "dizzy": Color("b04cff"), "ouch": Color("ff3a3a")}.get(felt, Color("1f8bff") if g.CHAR_INFO.get(who, {}).get("face_colors", []).is_empty() else (g.CHAR_INFO[who]["face_colors"][0] as Color).lerp(Color("0a50ff"), 0.45))
	tone = tone.lerp(to, 1.0 - exp(-d * 7.0))
	var on := 1.15 + 0.2 * sin(clock * 2.2)
	if felt in ["music", "love", "stars"]:
		on = 1.2 + 1.3 * pow(absf(sin(clock * 4.2)), 5.0)
	elif felt in ["sad", "sleepy"]:
		on = 0.35
	bright = lerpf(bright, on, 1.0 - exp(-d * 14.0))
	swap = lerpf(swap, 1.0 if felt in ["love", "stars", "dizzy", "ouch"] else 0.0, 1.0 - exp(-d * 7.0))
	for x: ShaderMaterial in glows:
		x.set_shader_parameter("glow_swap", swap)
		x.set_shader_parameter("glow_col", tone)
		x.set_shader_parameter("glow_amt", bright)


func middle() -> Vector3:
	# where the face on show is, for the camera
	for f: MeshInstance3D in faces:
		if is_instance_valid(f) and f.is_visible_in_tree():
			var sk := f.get_node_or_null(f.skeleton) as Skeleton3D
			if sk != null:
				for i in sk.get_bone_count():
					if sk.get_bone_name(i).ends_with("Head"):
						var rest := sk.get_bone_global_rest(i).affine_inverse()
						return sk.global_transform * (sk.get_bone_global_pose(i) * (rest * (sk.global_transform.affine_inverse() * f.global_transform * f.mesh.get_aabb().get_center())))
			return f.global_transform * f.mesh.get_aabb().get_center()
	return g.CARD_POS + Vector3(0, 0.8, 0)


func frame(d: float) -> void:
	faces = faces.filter(func(f: Variant) -> bool: return is_instance_valid(f) and not f.is_queued_for_deletion())
	if not faces.any(func(f: MeshInstance3D) -> bool: return f.is_visible_in_tree()):
		return
	var c: String = g.CHARS[g.char_index]
	if c != who:
		who = c
		var cols: Array = g.CHAR_INFO.get(c, {}).get("face_colors", [])
		var std := [Color("4fd0ff"), Color("ff3d8b"), Color("ffb726")]
		for i in 3:
			mat.set_shader_parameter(["main_col", "love_col", "gold_col"][i], cols[i] if i < cols.size() else std[i])
		mood = ""
		g.own.pick(c)
		glows = glows.filter(func(x: ShaderMaterial) -> bool: return x.get_reference_count() > 1)
		queue.clear()
		hold = 0.0
	clock += d
	_follow()
	hold -= d
	if hold <= 0.0:
		if queue.is_empty():
			_put_on(base)
		else:
			var q: Array = queue.pop_front()
			_put_on(q[0])
			hold = q[1] if not str(q[0]).begins_with("=") else _words_secs()
	turn = minf(turn + d / 0.32, 1.0)
	words_t += d
	# blinking, twice in a row now and then
	next_blink -= d
	if next_blink <= 0.0:
		blink = 0.0
		next_blink = 0.28 if randf() < 0.18 else randf_range(1.8, 5.0)
	var shut := 0.0
	if blink >= 0.0:
		blink += d / 0.17
		shut = sin(clampf(blink, 0.0, 1.0) * PI)
		if blink >= 1.0:
			blink = -1.0
	next_look -= d
	if g.state == g.State.CARD:
		# in the locker room the eyes follow the pointer
		var vp: Vector2 = g.get_viewport().get_visible_rect().size
		var mp: Vector2 = g.get_viewport().get_mouse_position() / vp - Vector2(0.5, 0.42)
		look_to = Vector2(clampf(mp.x * 5.0, -1.7, 1.7), clampf(-mp.y * 4.0, -1.3, 1.3))
	elif next_look <= 0.0:
		next_look = randf_range(0.8, 2.6)
		look_to = Vector2(randf_range(-1.3, 1.3), randf_range(-0.5, 0.7)) if randf() < 0.6 else Vector2.ZERO
	look = look.lerp(look_to, 1.0 - exp(-d * 11.0))
	if g.CHAR_INFO.get(who, {}).get("face", "") == "blank":
		var now: Array = MOODS.get(felt, MOODS["calm"])
		g.own.move(12 if felt == "wink" else now[0], now[2], shut, look, clock, d)
	_glow(d)
	mat.set_shader_parameter("turn", turn)
	mat.set_shader_parameter("clock", clock)
	mat.set_shader_parameter("blink", shut)
	mat.set_shader_parameter("look", look)
	mat.set_shader_parameter("words_at", words_w * 0.5 if words_w <= 30 else words_t * 34.0 - 16.0)


func _follow() -> void:
	# the everyday face for what's going on; play() goes on top of it
	var s: int = g.state
	if s == g.State.CARD:
		if s != was:
			queue = [["happy", 1.8], ["=" + g._disp(who), 0.0], ["wink", 1.6]]
			hold = 0.0
			next_idle = 9.0
		if queue.is_empty():
			next_idle -= g.get_process_delta_time()
			if next_idle <= 0.0:
				next_idle = randf_range(3.0, 6.5)
				base = LOCKER.pick_random()
	elif s != was and s != g.State.WAIT:
		if s in [g.State.POSITION, g.State.AIM]: base = "sleepy" if g.zen else "ready"
		elif s == g.State.POWER: base = "focus"
		elif s == g.State.THROW: base = "kick"
		elif s in [g.State.ROLLING, g.State.SETTLING]: base = "watch"
		elif s in [g.State.CELEBRATE, g.State.GAME_OVER]: base = "music"
		if s in [g.State.POSITION, g.State.THROW] and queue.is_empty(): hold = 0.0
	was = s
