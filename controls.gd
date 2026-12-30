extends RefCounted
# Every action, its default key and controller button, saving, and the names shown on screen.

# id, what it says on the controls screen, key, controller button (-1 = none)
const LIST := [
	["move_left", "Move left / curl left", KEY_A, -1],
	["move_right", "Move right / curl right", KEY_D, -1],
	["aim_left", "Aim left / previous girl", KEY_Q, JOY_BUTTON_LEFT_SHOULDER],
	["aim_right", "Aim right / next girl", KEY_E, JOY_BUTTON_RIGHT_SHOULDER],
	["kick", "Hold for power, let go to kick", KEY_SPACE, JOY_BUTTON_A],
	["pose", "Next pose / skip", KEY_TAB, JOY_BUTTON_X],
	["gallery", "Gallery", KEY_G, JOY_BUTTON_Y],
	["lockers", "Back to the lockers", KEY_L, JOY_BUTTON_B],
	["arcade", "Walk to the arcade machines", KEY_C, JOY_BUTTON_DPAD_UP],
	["shop", "Unlocks", KEY_U, JOY_BUTTON_LEFT_STICK],
	["flop", "Flop (ragdoll)", KEY_R, JOY_BUTTON_RIGHT_STICK],
	["settings", "Settings", KEY_F1, JOY_BUTTON_START],
	["controls", "This screen", KEY_F2, JOY_BUTTON_BACK],
	["full", "Full screen", KEY_F11, -1],
]
const PAD := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_BACK: "BACK", JOY_BUTTON_START: "START",
	JOY_BUTTON_DPAD_UP: "D-UP", JOY_BUTTON_DPAD_DOWN: "D-DOWN", JOY_BUTTON_DPAD_LEFT: "D-LEFT", JOY_BUTTON_DPAD_RIGHT: "D-RIGHT"}

var keys := {}
var pads := {}


func _init() -> void:
	reset()
	var cf := ConfigFile.new()
	if cf.load("user://settings.cfg") == OK:
		for a in LIST:
			keys[a[0]] = int(cf.get_value("keys", a[0], keys[a[0]]))
			pads[a[0]] = int(cf.get_value("pad", a[0], pads[a[0]]))
	apply()


func reset() -> void:
	for a in LIST:
		keys[a[0]] = a[2]
		pads[a[0]] = a[3]


func apply() -> void:
	for a in LIST:
		var n := "wb_" + str(a[0])
		if InputMap.has_action(n):
			InputMap.action_erase_events(n)
		else:
			InputMap.add_action(n, 0.3)
		var k := InputEventKey.new()
		k.physical_keycode = keys[a[0]]
		InputMap.action_add_event(n, k)
		if pads[a[0]] >= 0:
			var b := InputEventJoypadButton.new()
			b.button_index = pads[a[0]]
			b.device = -1
			InputMap.action_add_event(n, b)
	# menus on a controller: A picks, B goes back, D-pad and left stick move
	for m in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B], ["ui_left", JOY_BUTTON_DPAD_LEFT], ["ui_right", JOY_BUTTON_DPAD_RIGHT], ["ui_up", JOY_BUTTON_DPAD_UP], ["ui_down", JOY_BUTTON_DPAD_DOWN]]:
		var mb := InputEventJoypadButton.new()
		mb.button_index = m[1]
		mb.device = -1
		if not InputMap.action_has_event(m[0], mb):
			InputMap.action_add_event(m[0], mb)
	# sticks are fixed: left moves, right picks the kick spot
	for ax in [["wb_move_left", JOY_AXIS_LEFT_X, -1.0], ["wb_move_right", JOY_AXIS_LEFT_X, 1.0]]:
		var m := InputEventJoypadMotion.new()
		m.axis = ax[1]
		m.axis_value = ax[2]
		m.device = -1
		InputMap.action_add_event(ax[0], m)


func save() -> void:
	var cf := ConfigFile.new()
	cf.load("user://settings.cfg")
	for a in LIST:
		cf.set_value("keys", a[0], keys[a[0]])
		cf.set_value("pad", a[0], pads[a[0]])
	cf.save("user://settings.cfg")


func bind(id: String, value: int, pad: bool) -> void:
	# if something else already uses it, the two swap, so nothing is ever left without a button
	var t: Dictionary = pads if pad else keys
	for o in t:
		if o != id and t[o] == value:
			t[o] = t[id]
	t[id] = value
	apply()
	save()


func label(id: String, pad: bool) -> String:
	if pad:
		return PAD.get(pads[id], "B%d" % pads[id]) if pads[id] >= 0 else "-"
	return key_name(keys[id])


static func key_name(k: int) -> String:
	return "SPACE" if k == KEY_SPACE else OS.get_keycode_string(k).to_upper()
