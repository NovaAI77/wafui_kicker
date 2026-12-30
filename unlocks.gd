extends Control
# Tokens and what they unlock: balls, pins, kick streaks and arcade machines. Also the screen where they are picked.

const Pop = preload("res://pop.gd")
const TABS := [["type", "BALL TYPE"], ["ball", "COLORS"], ["ball", "SPECIAL"], ["pin", "PINS"], ["streak", "STREAKS"], ["machine", "MACHINES"]]
const START := 10
# id, name, price, then the colours
const ITEMS := {
	# how the ball plays (ball_physics.gd has the numbers), a color for the picture, and what to say about it
	"type": [
		["own", "Power Ball", 0, [], ["Heavy and true.", "Made for strikes."]],
		["beach", "Beach Ball", 15, ["ff4f9e", "3a0420", "ffd0e8", "aee9ff"], ["Light and floaty.", "Huge curves, few pins."]],
		["cannon", "Cannonball", 30, ["2a2a34", "050507", "8f8fa8", "55556a"], ["Slow and massive.", "Barely curls or hops."]],
		["real", "Real Soccer Ball", 0, ["17171d", "050507", "ffffff", "fbfaff"], ["Real weight, bounce,", "swerve and dip."]],
		["custom", "Custom Ball", 100, ["ff2f7d", "2a0420", "ffe0f0", "ffb8dc"], ["Tune everything:", "make it your own."]],
	],
	# colours, then which surface it has (see ball.gdshader)
	"ball": [
		["own", "Her Own", 0, [], 1],
		["classic", "Black", 5, ["17171d", "050507", "ffffff", "fbfaff"], 0],
		["red", "Red", 5, ["d81e1e", "1a0606", "ffffff", "fbfaff"], 0],
		["blue", "Blue", 5, ["1450d8", "060c1e", "ffffff", "fbfaff"], 0],
		["green", "Green", 5, ["12913c", "05180b", "ffffff", "fbfaff"], 0],
		["yellow", "Yellow", 5, ["ffc60a", "1e1604", "ffffff", "fbfaff"], 0],
		["amber", "Orange", 5, ["ff6f0f", "1e0c04", "ffffff", "fbfaff"], 0],
		["pink", "Pink", 5, ["ff4f9e", "220714", "ffffff", "fbfaff"], 0],
		["purple", "Purple", 5, ["7327d6", "10061e", "ffffff", "fbfaff"], 0],
		["sky", "Sky Blue", 5, ["2fb4f0", "06161e", "ffffff", "fbfaff"], 0],
		["lime", "Lime", 10, ["6fdc1e", "0c2a05", "e8ffb0", "fbfaff"], 2],
		["ocean", "Ocean", 10, ["0a74e8", "031030", "9fe0ff", "fbfaff"], 3],
		["grape", "Grape", 10, ["7a22e0", "150430", "dcb0ff", "5a18b8"], 4],
		["orange", "Fireball", 15, ["ff5a0a", "300a02", "ffd24a", "2a1008"], 5],
		["bubble", "Bubblegum", 20, ["ff4f9e", "7a0f46", "ffd0e8", "ffd9ec"], 6],
		["mint", "Mint Chip", 20, ["4a2a1c", "2a140c", "d8fff0", "a8f0d4"], 7],
		["night", "Midnight", 30, ["ffc02e", "080414", "8f8aff", "2b2478"], 8],
		["bronze", "Bronze Ball", 40, ["b8672c", "3a1206", "ffd2a0", "c9793a"], 9],
		["silver", "Silver Ball", 70, ["b9c2ce", "1c2430", "ffffff", "dfe5ec"], 9],
		["golden", "Golden Ball", 150, ["f2a500", "8e0f02", "fff0b0", "ffbd12"], 9],
	],
	"pin": [
		["own", "Her Own", 0, []],
		["classic", "Classic", 5, ["f2f0f5", "f2f0f5", "e01030", "e01030"]],
		["ocean", "Ocean", 10, ["eef4fa", "0a62d8", "18c0e8", "ffffff"]],
		["lime", "Lime", 10, ["f4f8ec", "58c814", "ffd21e", "2a8a2a"]],
		["grape", "Grape", 10, ["f3eefc", "7422d8", "ff5fb0", "ffc83a"]],
		["candy", "Candy", 15, ["ffd6e8", "ff4f9a", "ffffff", "8fe0ff"]],
		["mint", "Mint Chip", 20, ["b4f0d8", "5a3322", "ffffff", "5a3322"]],
		["fire", "Fire", 20, ["ffe8c0", "ff4a0a", "ffb010", "d01010"]],
		["night", "Midnight", 30, ["3a3080", "ffc02e", "8a7cff", "ffc02e"]],
		["gold", "Champion", 40, ["ffd35c", "b86a08", "fff4c8", "ffffff"]],
	],
	"streak": [
		["own", "Pink and Blue", 0, ["ff2980", "1fc7ff"]],
		["ice", "Ice", 5, ["e8fbff", "38b6ff"]],
		["lime", "Slime", 10, ["9dff1f", "10d890"]],
		["fire", "Fire", 15, ["ff3a0a", "ffc21a"]],
		["grape", "Galaxy", 20, ["8a3cff", "ff4fd8"]],
		["gold", "Champion", 30, ["ffb300", "fff2b0"]],
	],
	"machine": [
		["keepy", "Keepy Uppy", 15, []],
		["penalty", "Penalty Rush", 20, []],
		["pins", "Pin Panic", 25, []],
	],
}

var g
var tokens := START
var owned := {}
var worn := {"type": "own", "ball": "own", "pin": "own", "streak": "own"}
var open := false
var tab := 0
var tab_btns: Array = []
var grids: Array = []
var chip: Control
var say := ""
var spin_nodes: Array = []
var body: Control
var lab                         # ball_lab.gd: the custom ball's sliders


func load_save() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://settings.cfg") != OK:
		return
	tokens = maxi(int(cf.get_value("unlocks", "tokens", START)), 0)
	var o: Variant = cf.get_value("unlocks", "owned", {})
	if o is Dictionary:
		owned = o
	var w: Variant = cf.get_value("unlocks", "worn", {})
	if w is Dictionary:
		for k in worn:
			if w.has(k) and has(k, str(w[k])) and fits(k, str(w[k])):
				worn[k] = str(w[k])


func keep() -> void:
	var cf := ConfigFile.new()
	cf.load("user://settings.cfg")
	cf.set_value("unlocks", "tokens", tokens)
	cf.set_value("unlocks", "owned", owned)
	cf.set_value("unlocks", "worn", worn)
	cf.save("user://settings.cfg")


func item(kind: String, id: String) -> Array:
	for i in ITEMS[kind]:
		if i[0] == id:
			return i
	return ITEMS[kind][0]


func price(kind: String, id: String) -> int:
	return item(kind, id)[2]


func fits(kind: String, id: String) -> bool:
	# the real soccer ball weighs far less than a pin, so it is only for skee-ball, where every ball plays like it
	return kind != "type" or id != "real"


func has(kind: String, id: String) -> bool:
	return item(kind, id)[0] == id and (price(kind, id) == 0 or owned.has(kind + ":" + id))


func colors(kind: String) -> Array:
	return colors_of(kind, worn[kind])


func colors_of(kind: String, id: String) -> Array:
	return (item(kind, id)[3] as Array).map(func(c: String) -> Color: return Color(c))


func finish() -> int:
	return item("ball", worn["ball"])[4]


func earn(n: int) -> void:
	if n <= 0:
		return
	tokens += n
	keep()
	if g.coin_chip != null:
		g.coin_chip.gain(n, tokens)


func buy(kind: String, id: String) -> bool:
	if has(kind, id):
		return true
	if tokens < price(kind, id):
		return false
	tokens -= price(kind, id)
	owned[kind + ":" + id] = true
	if worn.has(kind):
		worn[kind] = id
	_changed()
	return true


func give_all(on: bool) -> void:
	# for testing: everything open, or back to the very start
	owned = {}
	if on:
		for k in ITEMS:
			for i in ITEMS[k]:
				if i[2] > 0:
					owned[k + ":" + i[0]] = true
	else:
		tokens = START
		for k in worn:
			worn[k] = "own"
	_changed()


func _changed() -> void:
	keep()
	g._dress()
	if g.arcade != null:
		g.arcade.refresh()
	_refresh()


# ---------------------------------------------------------------- the screen

func build(root: Control) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	root.add_child(self)
	body = Control.new()
	body.set_anchors_preset(Control.PRESET_CENTER)
	body.offset_left = -700
	body.offset_right = 700
	body.offset_top = -430
	body.offset_bottom = 430
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(body)
	for i in TABS.size():
		var b := Cell.new()
		b.shop = self
		b.is_tab = true
		b.id = TABS[i][1]
		b.position = Vector2(20 + i * 151, 110)
		b.size = Vector2(144, 56)
		b.pressed.connect(show_tab.bind(i))
		body.add_child(b)
		tab_btns.append(b)
	var x := Cell.new()
	x.shop = self
	x.is_tab = true
	x.id = "BACK"
	x.position = Vector2(1216, 24)
	x.size = Vector2(164, 56)
	x.pressed.connect(close)
	body.add_child(x)
	tab_btns.append(x)


func _fill() -> void:
	# the little 3D previews are only made the first time this screen is opened
	for t in TABS.size():
		var kind: String = TABS[t][0]
		var page := Control.new()
		page.position = Vector2(20, 190)
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(page)
		grids.append(page)
		var big := kind == "machine"
		var per := 5 if not big else 3
		if kind == "streak":
			per = 3
		elif kind == "type":
			per = 5
			big = true
		var sz := Vector2(1360.0 / per - 16.0, 588 if big else 286)
		# plain colours and special balls are the same kind of thing on two pages
		var shelf: Array = ITEMS[kind] if kind != "ball" else ITEMS[kind].filter(func(x: Array) -> bool: return (x[4] >= 2) == (TABS[t][1] == "SPECIAL"))
		for i in shelf.size():
			var c := Cell.new()
			c.shop = self
			c.kind = kind
			c.id = shelf[i][0]
			c.position = Vector2((i % per) * (sz.x + 16), floorf(float(i) / per) * (sz.y + 16))
			c.size = sz
			c.pressed.connect(_press.bind(c))
			page.add_child(c)
			if kind == "streak":
				continue
			var vp := SubViewport.new()
			vp.own_world_3d = true
			vp.transparent_bg = true
			vp.msaa_3d = Viewport.MSAA_4X
			vp.size = Vector2i(int(sz.x) - 24, int(sz.y) - 104)
			vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
			c.add_child(vp)
			_stage(vp, kind, shelf[i])
			var tr := TextureRect.new()
			tr.texture = vp.get_texture()
			tr.position = Vector2(12, 14)
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.add_child(tr)
			c.pic = tr


func _stage(vp: SubViewport, kind: String, it: Array) -> void:
	var cm := Camera3D.new()
	cm.fov = 30.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.84, 1.0)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	cm.environment = env
	vp.add_child(cm)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -34, 0)
	sun.light_energy = 1.25
	vp.add_child(sun)
	var n: Node3D
	if kind == "machine":
		n = g.arcade.cabinet(it[0], Vector3.ZERO, 0.0, vp)
		cm.position = Vector3(0, 1.28, 4.25)
		cm.rotation_degrees.x = -4.0
		n.set_meta("sway", true)
	else:
		n = Node3D.new()
		vp.add_child(n)
		var mi := MeshInstance3D.new()
		n.add_child(mi)
		if kind in ["ball", "type"]:
			mi.mesh = g.ball_mesh(0.5)
			mi.material_override = g._ball_look(it[3], it[4] if kind == "ball" else (1 if it[3].is_empty() else 0))
			(mi.material_override.next_pass as ShaderMaterial).set_shader_parameter("width", 0.014)
			cm.position = Vector3(0, 0, 2.3) if kind == "ball" else Vector3(0, -0.12, 4.4)
			n.rotation.x = 0.35
		else:
			mi.mesh = g.pin_mesh
			var pm: ShaderMaterial = g.pin_mat.duplicate()
			g._paint_pins(pm, it[3])
			mi.material_override = pm
			var bb: AABB = g.pin_mesh.get_aabb()
			mi.position.y = -bb.get_center().y
			cm.position = Vector3(0, 0, bb.size.y * 2.05)
	spin_nodes.append(n)


func _process(d: float) -> void:
	if not open:
		return
	for n in spin_nodes:
		if n.has_meta("sway"):
			n.rotation.y = 0.5 * sin(Time.get_ticks_msec() * 0.0007)
		else:
			n.rotate_object_local(Vector3.UP, d * 0.7)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.075, 0.03, 0.15, 0.97))
	var o := body.position
	Pop.text(self, "UNLOCKS", o + Vector2(20, 78), 74, Color.WHITE, 0.18, 1)
	Pop.box(self, Rect2(o + Vector2(400, 28), Vector2(76 + Pop.width(str(tokens), 34), 48)), 24, Pop.PURPLE, Color.WHITE, 4, 6)
	Pop.coin(self, o + Vector2(420, 52), 27)
	Pop.text(self, str(tokens), o + Vector2(456, 64), 34, Color.WHITE, 0.22, 1)
	var line := say if say != "" else "Strike 3, spare 2, perfect kick 1, plus a score bonus"
	Pop.text(self, line, o + Vector2(938, 146), 20, Pop.YELLOW, 0.26, 1)


func show_tab(i: int) -> void:
	tab = posmod(i, TABS.size())
	say = ""
	lab.visible = false
	for k in grids.size():
		grids[k].visible = k == tab
	_refresh()
	if g.use_pad:
		grids[tab].get_child(0).grab_focus()


func _press(c: Cell) -> void:
	say = ""
	if not fits(c.kind, c.id):
		say = "Too light for pins. In skee-ball you always get this one, in your own colors."
		_refresh()
		return
	if has(c.kind, c.id):
		if worn.has(c.kind):
			worn[c.kind] = c.id
			g._sfx("knock", -14.0, 1.2)
			_changed()
			if c.id == "custom" and c.kind == "type":
				lab.open()
				return
		else:
			say = "It's yours. Walk over to it from the lane."
	elif buy(c.kind, c.id):
		g._sfx("perfect", -8.0)
		say = "Unlocked!"
		if c.id == "custom" and c.kind == "type":
			lab.open()
			return
	else:
		say = "%d more tokens and it's yours." % (price(c.kind, c.id) - tokens)
	_refresh()


func _refresh() -> void:
	queue_redraw()
	for b in tab_btns:
		b.queue_redraw()
	for p in grids:
		for c in p.get_children():
			c.dress()
	if g.coin_chip != null:
		g.coin_chip.n = tokens
		g.coin_chip.queue_redraw()
	if g.shop_button != null:
		g.shop_button.text = "UNLOCKS   %d" % tokens


func start() -> void:
	if grids.is_empty():
		_fill()
		lab = load("res://ball_lab.gd").new()
		lab.g = g
		lab.shop = self
		lab.position = Vector2(20, 190)
		body.add_child(lab)
		lab.build()
	open = true
	visible = true
	show_tab(tab)
	g._menu_focus()
	g._hints()


func close() -> void:
	open = false
	visible = false
	g._hints()


func input(e: InputEvent) -> void:
	if lab.visible and e.is_action_pressed("ui_cancel"):
		lab.close()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("ui_cancel") or e.is_action_pressed("wb_shop"):
		close()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("wb_aim_left"):
		show_tab(tab - 1)
	elif e.is_action_pressed("wb_aim_right"):
		show_tab(tab + 1)


class Cell extends Button:
	# one thing on the shelf (or one of the tabs along the top)
	const Pop = preload("res://pop.gd")
	var shop
	var kind := ""
	var id := ""
	var is_tab := false
	var pic: TextureRect

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		for s in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func dress() -> void:
		if pic != null:
			pic.modulate = Color.WHITE if shop.has(kind, id) and shop.fits(kind, id) else Color(0.9, 0.9, 0.88)
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var hot := is_hovered() or has_focus()
		if is_tab:
			var on: bool = id == shop.TABS[shop.tab][1]
			Pop.box(self, r, 20, Pop.AMBER if on else (Pop.PINK if id == "BACK" else Pop.PURPLE), Color.WHITE if hot else Pop.INK, 5, 6)
			Pop.shine(self, r)
			Pop.text(self, id, Vector2(size.x * 0.5, 38), 22 if id != "BACK" else 26, Color.WHITE)
			return
		var it: Array = shop.item(kind, id)
		var fit: bool = shop.fits(kind, id)
		var mine: bool = shop.has(kind, id) and fit
		var on: bool = shop.worn.get(kind, "") == id
		Pop.box(self, r, 24, Color("fff6d6") if on else (Color("f3ead4") if mine else Color("3a6b4c")), Pop.AMBER if on else (Pop.PINK if hot else Color("4b1a9e")), 6, 7)
		if kind == "streak":
			for q in 2:
				var pts := PackedVector2Array()
				var cols := PackedColorArray()
				for i in 40:
					var t := i / 39.0
					pts.append(Vector2(lerpf(36, size.x - 60, t), size.y * 0.36 + sin(t * 3.4 + 0.4) * 34.0 + (q * 2 - 1) * lerpf(5, 15, t)))
					cols.append(Color(Color(it[3][q]), t * (1.0 if mine else 0.88)))
				draw_polyline_colors(pts, cols, 15.0, true)
				draw_circle(pts[-1], 7.5, cols[-1], true, -1.0, true)
		var y := size.y - 58.0
		if kind == "type":
			for q in 2:
				Pop.text(self, it[4][q], Vector2(size.x * 0.5, y - 14.0 + q * 0.0 - (1 - q) * 28.0), 22, Color.WHITE, 0.26)
			y -= 88.0
		Pop.text(self, it[1], Vector2(size.x * 0.5, y), 27, Color.WHITE, 0.24)
		var lab := Rect2(size.x * 0.5 - 66, size.y - 46, 132, 34)
		if not fit:
			lab = Rect2(size.x * 0.5 - 96, size.y - 46, 192, 34)
			Pop.box(self, lab, 17, Pop.INK, Pop.INK, 4, 0)
			Pop.text(self, "SKEE-BALL ONLY", lab.position + Vector2(96, 24), 20, Pop.YELLOW)
		elif on:
			Pop.box(self, lab, 17, Pop.AMBER, Pop.INK, 4, 0)
			Pop.text(self, "TUNE IT" if id == "custom" and kind == "type" else "IN USE", lab.position + Vector2(66, 24), 20, Color.WHITE)
		elif mine:
			Pop.box(self, lab, 17, Color("2fb86a"), Pop.INK, 4, 0)
			Pop.text(self, "UNLOCKED" if kind == "machine" else "USE", lab.position + Vector2(66, 24), 20, Color.WHITE)
		else:
			Pop.box(self, lab, 17, Pop.INK, Pop.INK, 4, 0)
			Pop.coin(self, lab.position + Vector2(40, 16), 14)
			Pop.text(self, str(it[2]), lab.position + Vector2(62, 25), 23, Pop.YELLOW, 0.0, 1)
