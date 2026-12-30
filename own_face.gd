extends Control
# Faces for characters with plain skin where a face should be ("face": "blank" in pack.json): drawn from parts.
# This is the screen where it is made, and it keeps the faces up to date. The drawing itself is in own_face.gdshaderinc.
#
# Each player's faces are kept in user://faces.cfg. A pack can come with one: pack.json "look", from the COPY button.

const Pop = preload("res://pop.gd")
const PANEL := Color("4b1a9e")
const SOFT := Color("d9c4ff")

#            name        half width, half height, open, iris    tilt, lash, kind, brow gap
const EYES := [["BIG", [4.2, 5.0, 0.9, 1.0], [0.0, 0.75, 0.0]], ["CAT", [4.6, 3.9, 0.74, 1.0], [-0.24, 1.0, 0.0]], ["DOE", [4.5, 5.3, 0.95, 1.14], [0.1, 0.8, 0.0]], ["SHARP", [4.5, 3.5, 0.62, 1.0], [-0.16, 0.95, 0.0]],
	["SLEEPY", [4.2, 4.3, 0.3, 0.95], [0.05, 0.5, 0.0]], ["DROOPY", [4.3, 4.2, 0.7, 1.0], [0.2, 0.6, 0.0]], ["SOFT", [3.6, 3.3, 0.8, 0.95], [0.04, 0.35, 0.0]], ["COOL", [4.7, 3.2, 0.36, 0.86], [-0.06, 0.85, 0.0]],
	["DOLL", [4.4, 5.6, 1.05, 0.82], [0.0, 1.0, 0.0]], ["ROUND", [3.7, 4.0, 1.1, 0.8], [0.0, 0.1, 1.0]], ["GOOFY", [4.4, 5.2, 1.2, 0.5], [0.0, 0.0, 1.0]], ["DOTS", [1.35, 2.1, 1.0, 1.0], [0.0, 0.0, 2.0]]]
const IRIS := ["3a86ff", "20b8c8", "3fa66b", "7a4a24", "e0982a", "8a94a6", "8e4dff", "e03a5c", "ff5cb0"]
#            name      thickness, arch, seen, angle
const BROWS := [["NONE", [0.5, 1.0, 0.0, 0.0]], ["THIN", [0.38, 1.3, 1.0, 0.0]], ["SOFT", [0.6, 1.1, 1.0, -0.04]], ["ARCHED", [0.55, 2.1, 1.0, 0.1]], ["THICK", [1.05, 0.9, 1.0, 0.0]], ["STRAIGHT", [0.75, 0.2, 1.0, 0.0]], ["BOLD", [0.95, 1.0, 1.0, 0.2]]]
const HAIR := ["17110f", "4a2c18", "8a5427", "d9a441", "b5451f", "9a9a9e", "ece6da", "3a62d8", "d84a9a"]
const SKIN := ["", "ffe3d3", "f3c6a5", "d9a07a", "b5774f", "84513a", "573226", "c9b6ff", "9fd8f0", "a6dca0"]      # the first is the model's own
const NOSE := ["NONE", "TINY", "BUTTON", "SHADED"]
const MOUTH := ["SIMPLE", "LIPS", "SMIRK", "BUCK TEETH"]
const LIPS := ["c2464f", "e0567a", "ff5fa2", "a8242f", "e23b2e", "d98a78", "a65a48", "7a2c5a", "3a1626"]
const CHEEKS := ["NONE", "BLUSH", "FRECKLES", "BLUSH + FRECKLES", "EYE BLACK"]
const BEARD := ["NONE", "MUSTACHE", "GOATEE", "STUBBLE", "BIG MUSTACHE"]
const LINER := [["NONE", 0.0], ["THIN", 0.22], ["WINGED", 0.5], ["DRAMATIC", 0.8]]
const SHADOW := ["", "e35a9b", "8a3fd1", "2f7fe0", "1fae9a", "d98b2b", "8a4a34", "1c1a22", "f2d9c4"]
const MARK := ["NONE", "MOLE BY EYE", "MOLE BY LIP", "GEMS", "LITTLE STARS", "LITTLE HEARTS"]
const GLASSES := ["NONE", "ROUND", "SQUARE", "CAT EYE", "SUNGLASSES", "HEARTS"]
const PAINT := ["NONE", "WHISKERS", "STRIPES", "LIGHTNING", "MASK", "CHEEK HEARTS", "STAR EYE"]
const BRIGHT := ["17131a", "f4f0f6", "ff2f8a", "ff4a2b", "ffb51f", "35c759", "19c3e6", "3d6bff", "9a45ff"]
const START := {"eyes": 0, "iris": 0, "brows": 1, "hair": 1, "nose": 1, "mouth": 0, "lips": 1, "cheeks": 1, "beard": 0, "size": 1.0, "up": 0.0, "apart": 0.0,
	"skin": 0, "liner": 0, "shadow": 0, "deep": 0.6, "mark": 0, "glasses": 0, "frame": 0, "paint": 0, "ink": 2}
#              tab, then [key, words] for choices and colours, [key, words, from, to] for sliders
const TABS := [["EYES", [["eyes", "EYES"], ["iris", "EYE COLOR"], ["brows", "BROWS"], ["hair", "BROW COLOR"], ["size", "SIZE", 0.7, 1.35], ["up", "UP / DOWN", -5.0, 5.0], ["apart", "APART", -2.0, 2.5]]],
	["FACE", [["skin", "SKIN"], ["nose", "NOSE"], ["mouth", "MOUTH"], ["lips", "LIP COLOR"], ["cheeks", "CHEEKS"], ["beard", "BEARD"]]],
	["MAKEUP", [["liner", "EYELINER"], ["shadow", "EYESHADOW"], ["deep", "SHADOW DEPTH", 0.2, 1.0], ["mark", "MARKS"]]],
	["EXTRAS", [["glasses", "GLASSES"], ["frame", "FRAME COLOR"], ["paint", "FACE PAINT"], ["ink", "PAINT COLOR"]]]]
const COLOURS := {"iris": IRIS, "hair": HAIR, "lips": LIPS, "skin": SKIN, "shadow": SHADOW, "frame": BRIGHT, "ink": BRIGHT}
const NAMES := {"nose": NOSE, "mouth": MOUTH, "cheeks": CHEEKS, "beard": BEARD, "mark": MARK, "glasses": GLASSES, "paint": PAINT, "eyes": EYES, "brows": BROWS, "liner": LINER}
const SLOTS := 4

var g
var open := false
var who := ""
var look := {}
var mats: Array = []
var bodies: Array = []         # the rest of the skin, so the neck and arms match
var slot := 0
var tab := 0
var shaders := {}
var now := Vector2i.ZERO
var want := Vector2i.ZERO
var shut_t := -1.0
var note := ""
var button: Button


# ---------------------------------------------------------------- the faces

func material_for(src: Material, skin: Color) -> Material:
	# the skin's own material, with a face drawn in before the light falls on it
	var s := src as ShaderMaterial
	if s == null:
		return null
	s.set_shader_parameter("skin_from", skin)
	s.set_shader_parameter("skin_to", skin)
	if not shaders.has(s.shader):
		var re := RegEx.create_from_string("\\bUV\\b")
		var code := re.sub(s.shader.code, "UV2", true)
		var at := code.find("base = reskin(base)")
		at = code.find(";", at) + 1
		code = code.insert(at, "\n\tbase = own_face(base, UV);")
		var f := code.find("void vertex()")
		if f < 0:
			f = code.find("void fragment()")
		code = code.insert(f, "#include \"res://own_face.gdshaderinc\"\n\n")
		var sh := Shader.new()
		sh.code = code
		shaders[s.shader] = sh
	var m := ShaderMaterial.new()
	m.shader = shaders[s.shader]
	for u in s.shader.get_shader_uniform_list():
		var v: Variant = s.get_shader_parameter(u["name"])
		if v != null:
			m.set_shader_parameter(u["name"], v)
	mats = mats.filter(func(x: ShaderMaterial) -> bool: return x.get_reference_count() > 1)
	mats.append(m)
	bodies = bodies.filter(func(x: ShaderMaterial) -> bool: return x.get_reference_count() > 1)
	bodies.append(s)
	if look.is_empty():
		pick(g.CHARS[g.char_index])
	_apply()
	return m


func pick(c: String) -> void:
	who = c
	look = START.duplicate()
	var ship: Variant = g.CHAR_INFO.get(c, {}).get("look", {})
	if ship is Dictionary:
		_take(ship)
	var cf := ConfigFile.new()
	if cf.load("user://faces.cfg") == OK:
		slot = clampi(int(cf.get_value("slots", c, 0)), 0, SLOTS - 1)
		if cf.has_section(_page()):
			var d := {}
			for k in cf.get_section_keys(_page()):
				d[k] = cf.get_value(_page(), k)
			_take(d)
	else:
		slot = 0
	_apply()
	_refresh()


func _take(d: Dictionary) -> void:
	# only known things, and only numbers in range
	for k in START:
		if d.has(k) and (d[k] is float or d[k] is int):
			look[k] = clampi(int(d[k]), 0, _count(k) - 1) if START[k] is int else clampf(float(d[k]), -5.0, 5.0)


func _page() -> String:
	return who if slot == 0 else "%s_face%d" % [who, slot + 1]


func _count(k: String) -> int:
	return (COLOURS[k] if COLOURS.has(k) else NAMES[k]).size()


func _save() -> void:
	var cf := ConfigFile.new()
	cf.load("user://faces.cfg")
	for k in look:
		cf.set_value(_page(), k, look[k])
	cf.set_value("slots", who, slot)
	cf.save("user://faces.cfg")


func _apply() -> void:
	var e: Array = EYES[look["eyes"]]
	var b: Array = BROWS[look["brows"]][1]
	var v := {"of_eye": Vector4(e[1][0], e[1][1], e[1][2], e[1][3]), "of_eye2": Vector4(e[2][0], e[2][1] + float(LINER[look["liner"]][1]) if e[2][2] < 1.5 else 0.0, e[2][2], 0.0),
		"of_place": Vector4(6.9 + look["apart"], 0.4 + look["up"], -9.6 + look["up"] * 0.6, look["size"]), "of_iris": Color(IRIS[look["iris"]]), "of_hair": Color(HAIR[look["hair"]]),
		"of_lips": Color(LIPS[look["lips"]]), "of_brow": Vector4(b[0], b[1], b[2], b[3]), "of_nose": look["nose"], "of_mouth_style": look["mouth"], "of_cheeks": look["cheeks"], "of_beard": look["beard"],
		"of_shadow": Color(Color(SHADOW[look["shadow"]]), look["deep"]) if look["shadow"] > 0 else Color(0, 0, 0, 0), "of_mark": look["mark"], "of_glasses": look["glasses"],
		"of_frame": Color(BRIGHT[look["frame"]]), "of_paint": look["paint"], "of_paint_col": Color(BRIGHT[look["ink"]])}
	for m: ShaderMaterial in mats:
		for k in v:
			m.set_shader_parameter(k, v[k])
	for m: ShaderMaterial in mats + bodies:
		m.set_shader_parameter("skin_to", Color(SKIN[look["skin"]]) if look["skin"] > 0 else m.get_shader_parameter("skin_from"))


func move(eyes: int, mouth: int, shut: float, at: Vector2, clock: float, d: float) -> void:
	# moods change behind a blink
	want = Vector2i(eyes, mouth)
	if want != now and shut_t < 0.0:
		shut_t = 0.0
	if shut_t >= 0.0:
		shut_t += d / 0.16
		if shut_t >= 0.5:
			now = want
		shut = maxf(shut, sin(clampf(shut_t, 0.0, 1.0) * PI))
		if shut_t >= 1.0:
			shut_t = -1.0
	for m: ShaderMaterial in mats:
		m.set_shader_parameter("of_mood", now)
		m.set_shader_parameter("of_shut", shut)
		m.set_shader_parameter("of_look", at)
		m.set_shader_parameter("of_clock", clock)


# ---------------------------------------------------------------- the screen

func build(root: Control) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	root.add_child(self)
	button = g._btn("FACE", 23, Pop.PINK)
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	button.offset_left = -304
	button.offset_right = -36
	button.offset_top = -388
	button.offset_bottom = -334
	button.pressed.connect(start)
	g.card_ui.add_child(button)


func start() -> void:
	if g.state != g.State.CARD or g.gallery_open or g.pose_busy:
		return
	if g.CHAR_INFO.get(g.CHARS[g.char_index], {}).get("face", "") != "blank":
		# only characters with plain skin can have one: go to the first, or say how to get one
		var at: int = g.CHARS.find_custom(func(c: String) -> bool: return g.CHAR_INFO.get(c, {}).get("face", "") == "blank")
		if at < 0:
			g._open_settings()
			g.settings_status.text = "MAKE A FACE needs a blank-face character. Press ADD PACK and choose one, like blank.zip"
			return
		g._show_card(at, false)
		pick(g.CHARS[at])
	open = true
	visible = true
	note = ""
	g.card_drag = false
	g.card_ui.visible = false
	_build_rows()
	g._menu_focus()
	g._hints()


func close() -> void:
	_save()
	open = false
	visible = false
	g.card_ui.visible = true
	g.led.play([["happy", 1.6], ["wink", 1.2]])
	g._menu_focus()
	g._hints()


func input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _changed() -> void:
	_apply()
	_save()
	_refresh()


func _refresh() -> void:
	queue_redraw()
	for b in find_children("*", "Swatch", true, false):
		b.queue_redraw()


func _add(t: String, fs: int, col: Color, r: Rect2, act: Callable) -> void:
	var b: Button = g._btn(t, fs, col)
	b.position = r.position
	b.size = r.size
	b.pressed.connect(act)
	add_child(b)


func _step(k: String, by: int) -> void:
	look[k] = posmod(int(look[k]) + by, _count(k))
	g._sfx("knock", -18.0, 1.3)
	_changed()


func _build_rows() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	for i in TABS.size():
		_add(TABS[i][0], 22, Pop.PINK if i == tab else Pop.PURPLE, Rect2(66 + i * 161, 124, 153, 54), func() -> void:
			tab = i
			g._sfx("knock", -18.0, 1.3)
			_build_rows())
	var y := 206.0
	for r in TABS[tab][1]:
		var k: String = r[0]
		if r.size() > 2:
			_slider(r, y + 6)
		elif COLOURS.has(k):
			var cols: Array = COLOURS[k]
			for i in cols.size():
				var s := Swatch.new()
				s.none = cols[i] == ""
				s.col = Color(cols[i]) if cols[i] != "" else Color("3a1680")
				s.on = func() -> bool: return look[k] == i
				s.position = Vector2(262 + i * 45, y + 4)
				s.size = Vector2(42, 46)
				s.pressed.connect(func() -> void:
					look[k] = i
					_changed())
				add_child(s)
		else:
			_add("◀", 24, Pop.PURPLE, Rect2(262, y, 58, 52), _step.bind(k, -1))
			_add("▶", 24, Pop.PURPLE, Rect2(644, y, 58, 52), _step.bind(k, 1))
		y += 66.0
	for i in SLOTS:
		_add(str(i + 1), 24, Pop.PINK if i == slot else Pop.PURPLE, Rect2(262 + i * 112, 686, 104, 54), _use_slot.bind(i))
	_add("RANDOM", 19, Pop.PURPLE, Rect2(66, 758, 152, 52), _random)
	_add("TRY MOODS", 19, Pop.PURPLE, Rect2(228, 758, 152, 52), func() -> void: g.led.play([["happy", 1.3], ["love", 1.3], ["stars", 1.3], ["watch", 1.2], ["focus", 1.2], ["sad", 1.6], ["dizzy", 1.6], ["wink", 1.2]]))
	_add("START OVER", 19, Pop.PURPLE, Rect2(390, 758, 152, 52), func() -> void:
		look = START.duplicate()
		_changed()
		_build_rows())
	_add("COPY", 19, Pop.PURPLE, Rect2(552, 758, 150, 52), func() -> void:
		DisplayServer.clipboard_set("\"look\": " + JSON.stringify(look))
		note = "Copied. Paste it into pack.json to ship this face"
		_refresh())
	_add("DONE", 32, Pop.PINK, Rect2(66, 818, 636, 58), close)
	_refresh()


func _use_slot(i: int) -> void:
	# each character keeps a few faces; the one picked here is the one that plays
	if i == slot:
		return
	_save()
	slot = i
	var cf := ConfigFile.new()
	cf.load("user://faces.cfg")
	cf.set_value("slots", who, slot)
	cf.save("user://faces.cfg")
	pick(who)
	g._sfx("knock", -14.0, 1.2)
	g.led.play([["happy", 1.0]])
	_build_rows()


func _random() -> void:
	# a whole new face. The louder things turn up now and then, not every time
	for k in START:
		if START[k] is int:
			look[k] = randi() % _count(k)
	for q in [["beard", 0.95], ["glasses", 0.7], ["paint", 0.8], ["mark", 0.5], ["shadow", 0.4]]:
		if randf() < q[1]:
			look[q[0]] = 0
	if look["skin"] >= 7 and randf() < 0.6:
		look["skin"] = randi() % 7
	look["size"] = randf_range(0.88, 1.12)
	look["apart"] = randf_range(-0.6, 0.9)
	look["up"] = randf_range(-1.0, 1.0)
	look["deep"] = randf_range(0.4, 0.8)
	g._sfx("knock", -14.0, 1.2)
	_changed()
	_build_rows()


func _slider(d: Array, y: float) -> void:
	var sl := HSlider.new()
	sl.min_value = d[2]
	sl.max_value = d[3]
	sl.step = 0.01
	sl.value = look[d[0]]
	sl.position = Vector2(262, y + 5)
	sl.size = Vector2(440, 34)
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
		look[key] = v
		_apply())
	sl.drag_ended.connect(func(_c: bool) -> void: _save())
	add_child(sl)


func _draw() -> void:
	Pop.box(self, Rect2(36, 28, 696, 860), 30, PANEL, Color.WHITE, 6, 8)
	Pop.text(self, "MAKE A FACE", Vector2(66, 94), 48, Pop.YELLOW, 0.22, 1)
	Pop.text(self, g._disp(who), Vector2(702 - Pop.width(g._disp(who), 28), 90), 28, Color.WHITE, 0.24, 1)
	var y := 206.0
	for r in TABS[tab][1]:
		Pop.text(self, r[1], Vector2(66, y + 36), 25, Color.WHITE, 0.22, 1)
		if NAMES.has(r[0]):
			var n: Variant = NAMES[r[0]][look[r[0]]]
			Pop.text(self, n[0] if n is Array else n, Vector2(482, y + 37), 29, Pop.YELLOW, 0.24)
		y += 66.0
	if note != "":
		Pop.text(self, note, Vector2(66, 672), 20, SOFT, 0.0, 1)
	Pop.text(self, "SAVED FACES", Vector2(66, 722), 25, Color.WHITE, 0.22, 1)


class Swatch extends Button:
	const Pop = preload("res://pop.gd")
	var col := Color.WHITE
	var on: Callable
	var none := false

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		for s in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _draw() -> void:
		var hot := is_hovered() or has_focus()
		Pop.box(self, Rect2(Vector2(2, 2), size - Vector2(4, 4)), 14, col, Color.WHITE if on.call() else (Pop.YELLOW if hot else Pop.INK), 5 if on.call() or hot else 3, 0)
		if none:
			draw_line(Vector2(12, size.y - 13), Vector2(size.x - 12, 13), Color.WHITE, 4.0, true)
