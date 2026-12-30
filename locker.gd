extends RefCounted
# The locker room: the painted room as the backdrop, with the live things in front of it at the right spots: her name,
# shirt number, gallery picture, the ball and pins in use, the unlocked machines, and the other girls' lockers.

const Pop = preload("res://pop.gd")
const PX := 7.3 / 960.0        # one pixel of the picture in metres
const Z := -4.0
# blank name plates in the picture: middle and width, nearest to her stall first
const PLATES := [[360.0, 348.0, 60.0], [1410.0, 392.0, 54.0], [1530.0, 392.0, 52.0], [1289.0, 392.0, 54.0]]

var g
var room: Node3D
var art: ShaderMaterial
var ball: MeshInstance3D
var trophies := {}
var sign_text: Label3D
var shirt_name: Label3D
var shirt_no: Label3D
var doors: Array = []


func at(x: float, y: float, z := 0.02) -> Vector3:
	# a pixel of the picture -> its place in the room, seen from the fixed camera even when it stands forward a little
	var p := Vector3((x - 840.0) * PX, 1.2 + (480.0 - y) * PX, Z)
	var eye := Vector3(0, 1.2, 3.0)
	return eye + (p - eye) * ((7.0 - z) / 7.0)


func _label(t: String, px: int, m: float, pos: Vector3, col := Color.WHITE, edge := 0.3) -> Label3D:
	var l := Label3D.new()
	l.font = Pop.f()
	l.text = t
	l.font_size = px
	l.pixel_size = m / px
	l.outline_size = int(px * edge)
	l.outline_modulate = Pop.INK
	l.modulate = col
	l.position = pos
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	room.add_child(l)
	return l


func _fit(l: Label3D, most: float, wide: float) -> void:
	# as big as the space allows, in pixels of the picture
	l.pixel_size = minf(most * PX / l.font_size, wide * PX / maxf(Pop.width(l.text, l.font_size) + l.outline_size, 1.0))


func build(parent: Node3D) -> void:
	room = parent
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1680, 960) * PX
	mi.mesh = q
	art = ShaderMaterial.new()
	art.shader = load("res://locker.gdshader")
	art.set_shader_parameter("art", load("res://ui/locker_soccer.png"))
	mi.material_override = art
	mi.position = Vector3(0, 1.2, Z)
	room.add_child(mi)
	sign_text = _label("", 160, 0.2, at(589, 207), Color.WHITE, 0.2)
	shirt_name = _label("", 90, 0.1, at(525, 437), Color.WHITE, 0.16)
	shirt_no = _label("", 200, 0.4, at(525, 494), Color.WHITE, 0.12)
	# soft shadows where the ball and pins touch the seat
	var live: Array = []
	for s in [[592.0, 706.0, 100.0, 15.0], [676.0, 704.0, 132.0, 13.0]]:
		var sh := MeshInstance3D.new()
		var sq := QuadMesh.new()
		sq.size = Vector2(s[2], s[3]) * PX
		sh.mesh = sq
		var gr := GradientTexture2D.new()
		gr.fill = GradientTexture2D.FILL_RADIAL
		gr.fill_from = Vector2(0.5, 0.5)
		gr.fill_to = Vector2(1.0, 0.5)
		gr.gradient = Gradient.new()
		gr.gradient.colors = PackedColorArray([Color(0.12, 0.03, 0.02, 0.75), Color(0.12, 0.03, 0.02, 0.0)])
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.albedo_texture = gr
		sh.material_override = sm
		sh.position = at(s[0], s[1], 0.01)
		room.add_child(sh)
	ball = MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 42.0 * PX
	sp.height = sp.radius * 2.0
	ball.mesh = sp
	ball.rotation = Vector3(0.35, 0.5, 0.15)
	ball.position = at(593, 665, 0.7)
	room.add_child(ball)
	live.append(ball)
	var bb: AABB = g.pin_mesh.get_aabb()
	var k := 146.0 * PX * 0.93 / bb.size.y
	for x in [647.0, 684.0, 719.0]:
		var pin := MeshInstance3D.new()
		pin.mesh = g.pin_mesh
		pin.material_override = g.pin_mat
		pin.scale = Vector3.ONE * k
		pin.rotation.y = x * 0.03
		pin.position = at(x, 705.0, 0.3 if x != 684.0 else 0.42) - Vector3(0, bb.position.y * k, 0)
		room.add_child(pin)
		live.append(pin)
	# little machines on the top shelf, once they are unlocked
	for i in 3:
		var kind: String = g.arcade.KINDS[i]
		var c: Node3D = g.arcade.cabinet(kind, at([492.0, 597.0, 700.0][i], 298.0, 0.25), 0.0, room)
		# tipped towards the camera, which is well below the shelf
		c.rotation = Vector3(0.2, atan2(-c.position.x, 7.0) + 0.28, 0)
		c.scale = Vector3.ONE * 61.0 * PX / 2.02
		trophies[kind] = c
		live.append_array(c.find_children("*", "VisualInstance3D", true, false))
	for v: VisualInstance3D in live:
		v.layers = 2
		if v is GeometryInstance3D:
			v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the warm lamp in the stall, for those things only
	var o := OmniLight3D.new()
	o.position = at(560, 380, 1.9)
	o.omni_range = 4.5
	o.light_energy = 1.1
	o.light_color = Color(1.0, 0.88, 0.76)
	o.light_cull_mask = 2
	room.add_child(o)
	# the other girls' lockers
	for p in PLATES:
		var d := {"x": p[0], "y": p[1], "w": p[2], "who": -1, "name": _label("", 80, 0.1, at(p[0], p[1]), Color("4b1a9e"), 0.0)}
		var frame := MeshInstance3D.new()
		var fm := QuadMesh.new()
		fm.size = Vector2(66, 84) * PX
		frame.mesh = fm
		var white := StandardMaterial3D.new()
		white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		white.albedo_color = Color(0.86, 0.82, 0.88)
		frame.material_override = white
		frame.position = at(p[0] + 6.0, p[1] + 66.0, 0.02)
		room.add_child(frame)
		var pic := MeshInstance3D.new()
		var pq := QuadMesh.new()
		pq.size = Vector2(58, 76) * PX
		pic.mesh = pq
		var pm := StandardMaterial3D.new()
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pic.material_override = pm
		pic.position = at(p[0] + 6.0, p[1] + 66.0, 0.03)
		room.add_child(pic)
		d["frame"] = frame
		d["pic"] = pic
		doors.append(d)


func dress() -> void:
	# what is equipped and unlocked right now
	if ball == null:
		return
	ball.material_override = g._ball_look(g.shop.colors("ball"))
	for k in trophies:
		trophies[k].visible = g.shop.has("machine", k)


func show_girl(i: int) -> void:
	var c: String = g.CHARS[i]
	var nm: String = g._disp(c).to_upper()
	art.set_shader_parameter("team", g.CHAR_INFO.get(c, g.CHAR_INFO["alley"])["locker"])
	art.set_shader_parameter("own", 0.0 if c == "alley" else 1.0)
	sign_text.text = nm
	_fit(sign_text, 30.0, 112.0)
	shirt_name.text = nm
	_fit(shirt_name, 19.0, 74.0)
	shirt_no.text = str(i + 1 if i > 0 else 10)
	_fit(shirt_no, 66.0, 78.0)
	for n in doors.size():
		var d: Dictionary = doors[n]
		var other: bool = n < g.CHARS.size() - 1
		d["who"] = posmod(i + 1 + n, g.CHARS.size()) if other else -1
		d["name"].text = "SOON"
		if other:
			var o: String = g.CHARS[d["who"]]
			d["name"].text = g._disp(o).to_upper()
			var pics: Array = g.galleries.get(o, [])
			var tx: Texture2D = pics[0] if not pics.is_empty() else g.placeholder_tex
			var m: StandardMaterial3D = d["pic"].material_override
			m.albedo_texture = tx
			# fill the frame without squashing the picture
			var asp := float(tx.get_width()) / maxf(tx.get_height(), 1.0) / (58.0 / 76.0)
			var sc := Vector2(minf(1.0 / asp, 1.0), minf(asp, 1.0))
			m.uv1_scale = Vector3(sc.x, sc.y, 1)
			m.uv1_offset = Vector3((1.0 - sc.x) * 0.5, (1.0 - sc.y) * 0.5, 0)
		_fit(d["name"], 21.0, d["w"] - 6.0)
		d["pic"].visible = other
		d["frame"].visible = other
	dress()


func door_at(p: Vector2) -> int:
	# which girl's locker is under the mouse (-1 = none)
	for d in doors:
		if d["who"] < 0:
			continue
		var a: Vector2 = g.cam.unproject_position(room.to_global(at(d["x"] - 50.0, d["y"] - 110.0, 0.0)))
		var b: Vector2 = g.cam.unproject_position(room.to_global(at(d["x"] + 50.0, d["y"] + 440.0, 0.0)))
		if Rect2(a, b - a).abs().has_point(p):
			return d["who"]
	return -1


class Plate extends Control:
	# her name, above her head
	const Pop = preload("res://pop.gd")
	var who := ""
	var sub := ""

	func _draw() -> void:
		var fs := 84
		while fs > 30 and Pop.width(who, fs) > 420.0:
			fs -= 2
		var w := maxf(maxf(Pop.width(who, fs), Pop.width(sub, 24)) + 70.0, 230.0)
		Pop.box(self, Rect2(-w * 0.5, 0, w, 146), 32, Pop.PINK, Color.WHITE, 6, 0, 13)
		var gl := StyleBoxFlat.new()
		gl.bg_color = Color(1, 1, 1, 0.18)
		gl.corner_radius_top_left = 25
		gl.corner_radius_top_right = 25
		draw_style_box(gl, Rect2(7 - w * 0.5, 7, w - 14, 48))
		Pop.text(self, who, Vector2(0, 86), fs, Color.WHITE, 0.18)
		Pop.text(self, sub, Vector2(0, 124), 24, Pop.YELLOW, 0.28)
