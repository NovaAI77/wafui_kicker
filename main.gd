extends Node3D
# Soccer bowling: she runs up and kicks a heavy ball down a walled turf lane into ten pins. Everything is built in code so the project stays tiny.
# Lane runs along -Z. Foul line at z = 0, head pin at z = -18.29.

const LANE_W := 1.5
const LANE_LEN := 18.0
const DECK_END := -19.45
const WALL_H := 0.2           # low padded walls keep the ball on the turf
const TURF_H := 0.022
const TURF_LAYERS := 12
const PITCH := 1.84          # lane-to-lane spacing
var N_SIDE := 1              # neighbouring lanes on each side (3 lanes in all)
const HALL_W := 3.95
const CEIL_Y := 4.6
const BALL_R := 0.125
const PIN_H := 0.55
const PIN_COM := 0.2310
const PIN_PROFILE := [Vector2(0.0660, 0.0000), Vector2(0.0726, 0.0275), Vector2(0.0891, 0.0550), Vector2(0.1056, 0.0825), Vector2(0.1133, 0.1100), Vector2(0.1194, 0.1375), Vector2(0.1205, 0.1650), Vector2(0.1188, 0.1925), Vector2(0.1122, 0.2200), Vector2(0.1018, 0.2475), Vector2(0.0847, 0.2750), Vector2(0.0633, 0.3025), Vector2(0.0501, 0.3300), Vector2(0.0440, 0.3575), Vector2(0.0468, 0.3850), Vector2(0.0534, 0.4125), Vector2(0.0611, 0.4400), Vector2(0.0715, 0.4675), Vector2(0.0704, 0.4950), Vector2(0.0578, 0.5225), Vector2(0.0248, 0.5500)]   # outline of props/pin.fbx, used for its collision shape

var CHARS: Array = ["alley"]       # built-in players; character packs are added at start-up
# per player: realistic or cartoon shading for the bowler, and her ball colours (swirl A, swirl B, pearl)
var CHAR_INFO := {
	"bre": {"realistic": false, "ball": [Color(0.62, 0.03, 0.26), Color(0.07, 0.01, 0.16), Color(0.6, 0.8, 1.0)], "locker": Color(0.86, 0.36, 0.6)},
	"rei": {"realistic": false, "ball": [Color(0.04, 0.22, 0.7), Color(0.01, 0.015, 0.08), Color(0.55, 0.85, 1.0)], "locker": Color(0.16, 0.42, 0.78)},
	"alley": {"realistic": false, "ball": [Color(0.72, 0.03, 0.05), Color(0.14, 0.005, 0.01), Color(1.0, 0.85, 0.6)], "locker": Color(0.85, 0.2, 0.2)},
}
const SIZE := 0.9                 # how big the players on the lanes are; 1.0 = the first builds. Steps and close cameras follow it
const CHAR_HEIGHT := 1.68 * SIZE
const ANIMS := {"roll": "res://characters/kick_big.scn", "tap": "res://characters/kick.fbx", "rally": "res://characters/rallying.fbx",
	"idle": "res://characters/moves.glb#Idle_7", "idle_hand": "res://characters/moves.glb#Idle_15", "idle_stretch": "res://characters/moves.glb#Idle_03", "walk": "res://characters/moves.glb#Walking", "run": "res://characters/moves.glb#Running",
	"miss": "res://characters/miss.fbx", "victory": "res://characters/victory.fbx",
	"twerk": "res://characters/party_twerk.scn", "hiphop": "res://characters/party_hiphop.scn", "excited": "res://characters/party_excited.scn"}
# celebrations: name on the button, and the seconds of the clip to show
const PARTIES := {"rally": ["Cheer", 0.3, 5.4], "victory": ["Victory", 1.0, 5.4], "twerk": ["Twerk", 4.6, 12.2], "hiphop": ["Hip Hop", 0.0, 7.4], "excited": ["Excited", 0.0, 6.4]}
const RUN_D := 2.7            # metres of run before the kick clip takes over
const SOFT := 0.35             # below this she walks up to the ball
const HARD := 0.7              # above this she sprints, the camera cuts to the side and the streaks are full
# her two kicks: where the run-up joins the clip (right foot planted, left leg swinging through) and when the boot meets the ball
const KICKS := {"roll": [1.06, 1.478], "tap": [0.35, 0.72]}
const RUN_MATCH := 0.555      # the same moment in the running clip
const RUN_STRIDE := 3.0 * SIZE       # metres covered by one loop of the running clip
const WALK_MATCH := 0.913     # the same two numbers for the walking clip
const WALK_STRIDE := 1.61 * SIZE
const BALL_Z := 0.05          # the ball waits just behind the kick line
# limbs whose rest direction differs between her A-pose rig and the animation's T-pose rig
const DIR_FIX := {"LeftShoulder": "LeftArm", "LeftArm": "LeftForeArm", "LeftForeArm": "LeftHand",
	"RightShoulder": "RightArm", "RightArm": "RightForeArm", "RightForeArm": "RightHand",
	"LeftUpLeg": "LeftLeg", "LeftLeg": "LeftFoot", "LeftFoot": "LeftToeBase",
	"RightUpLeg": "RightLeg", "RightLeg": "RightFoot", "RightFoot": "RightToeBase", "Neck": "Head"}

const Pop = preload("res://pop.gd")
enum State { POSITION, AIM, POWER, THROW, ROLLING, SETTLING, CELEBRATE, WAIT, GAME_OVER, CARD, ARCADE }

var state: int = State.POSITION
var ball: RigidBody3D
var bowler: Node3D
var model_root: Node3D
var skel: Skeleton3D
var bone_prefix := "mixamorig_"
var pose_t := 0.0
var char_index := 0
var realistic := false
var model: Node3D
var anims := {}               # name -> {skel, player, len, rt, ta, k}
var cur_anim := "roll"
var anim_len := 0.0
var rt_rm_inv := Basis()
var rt_skel_rel_inv := Transform3D()
var rt_hips := -1
var root_off := Vector3.ZERO
var model_cache := {}            # "bre_player" etc -> loaded file from the models folder, or null
var smooth_cache := {}
var model_note := ""
var fx_grass: GPUParticles3D
var fx_puff: GPUParticles3D
var ball_fx                     # ball_fx.gd: tails and bursts of the special balls
var fx_confetti: GPUParticles3D
var trail: MeshInstance3D
var trail_mesh: ImmediateMesh
var trail_pts: Array = []       # [where, when] for the ball
var foot_pts: Array = []        # and for her kicking foot
var fx_clock := 0.0
var trail_s := 0.0               # metres of streak laid down so far: fixes its twist in the world
var blur_quad: MeshInstance3D
var blur_mat: ShaderMaterial
var blur_level := 2             # Settings: 0 off, 1 low, 2 high
var blur_button: Button
var focus_level := 1            # Settings: background blur, 0 off, 1 soft, 2 strong
var focus_amt := 1.0
var hip_fit: Array = []         # how wide her hips and thighs are at each height: see _measure_hips
var arm_out := {"Left": 0.0, "Right": 0.0}
var swing: Array = []           # [when, knee, toe] while she kicks
var gait := "run"               # soft kicks walk up, the rest jog or sprint
var gait_v := 3.0
var side_cam := false           # the hard-kick camera
var perfect := false
var perfect_tag: Label
var kick_h0 := Vector3.ZERO    # her hips at the first frame of the run-up, relative to her starting spot
var blend_root := Vector3.ZERO
var blend_len := 0.35
var blend_vel := Vector3.ZERO
var kick_dir := Vector3(0, 0, -1)
var kick_hk := Vector3.ZERO    # her hips where the run joins the kick
var roll_h: Array = []         # hips through the kick clip, 60 per second
var k_in := 1.06
var t_hit := 1.478
var kick_sets := {}            # everything measured from each kick clip
var party: Array = []          # celebration clips: the built-in ones and your own
var party_cache := {}
var party_label: Label
var last_party := ""
var party_names := {}
var party_off: Array = []      # names of the celebrations switched off in Settings
var party_from := 0.0
var party_at := Vector3.ZERO
var party_to := 5.4
var party_flow: HFlowContainer
var run_left := 0.0
var run_v := 0.0
var yaw := 0.0
var idle_wait := 4.0
var fingers: Array = []        # [bone, relaxed rotation, fist rotation]
var shake := 0.0
var punch := 0.0
var ctl: RefCounted                  # controls.gd: every action, key and button
var use_pad := false                # the last thing touched was a controller
var pad_id := 0
var kick_panel: Control
var path_dots: MultiMeshInstance3D
var path_pts := PackedVector3Array()
var kick_curl := 0.0
var controls_ui: Control
var controls_open := false
var controls_note: Label
var pad_view: Control
var rebinding: Array = []           # [action, is_pad, button] while waiting for a press
var rebind_rows: Array = []
var fullscreen := false
var full_button: Button
var ragdoll_on := true
var rag: RefCounted
var rag_button: Button
var prop_nodes: Array = []          # locker-room props on the page: {key, node, body, ap}
var prop_places := {}               # key -> [x, y, size, spinning]
var prop_held := {}
var prop_label: Label
var pose_i := 0                     # which of her locker-room poses is showing
var pose_wait := 8.0
var pose_busy := false
var pose_holders := {}
var pose_job := {}                  # a model file being read in the background
var fx_pose: GPUParticles3D
var pose_ring: MeshInstance3D
var pose_tag: Button
var spinners: Array = []
# Arena styles. a/b/c = the three neon colours; everything else in the hall is tinted from these.
const STYLES := [
	{"name": "Neon Arcade", "a": Color(1.0, 0.18, 0.62), "b": Color(0.12, 0.8, 1.0), "c": Color(0.55, 0.3, 1.0),
		"wall_low": Color(0.45, 0.16, 0.62), "wall_high": Color(0.13, 0.08, 0.38), "wall_accent": Color(0.95, 0.25, 0.65), "ceil": Color(0.2, 0.1, 0.42), "frame": Color(0.3, 0.12, 0.5),
		"pad_a": Color(0.96, 0.2, 0.55), "pad_b": Color(0.08, 0.6, 0.88), "turf_a": Color(0.36, 0.78, 0.26), "turf_b": Color(0.17, 0.58, 0.22),
		"cabs": [Color(0.98, 0.25, 0.55), Color(0.15, 0.65, 0.95), Color(0.98, 0.65, 0.15), Color(0.5, 0.28, 0.92)], "rack": Color(0.5, 0.2, 0.85), "seat": Color(0.95, 0.2, 0.52),
		"board": Color(0.1, 0.03, 0.24), "score": "boxes", "ambient": 0.42, "sun": 0.9},
	{"name": "Candy Pop", "a": Color(1.0, 0.42, 0.68), "b": Color(0.3, 0.88, 0.8), "c": Color(1.0, 0.78, 0.35),
		"wall_low": Color(1.0, 0.66, 0.8), "wall_high": Color(0.66, 0.58, 0.98), "wall_accent": Color(1.0, 0.42, 0.66), "ceil": Color(0.74, 0.66, 1.0), "frame": Color(1.0, 0.92, 0.97),
		"pad_a": Color(1.0, 0.48, 0.7), "pad_b": Color(0.4, 0.88, 0.8), "turf_a": Color(0.6, 0.9, 0.42), "turf_b": Color(0.42, 0.8, 0.42),
		"cabs": [Color(1.0, 0.55, 0.74), Color(0.45, 0.85, 0.9), Color(1.0, 0.8, 0.4), Color(0.74, 0.6, 1.0)], "rack": Color(1.0, 0.62, 0.8), "seat": Color(0.5, 0.85, 0.85),
		"board": Color(0.96, 0.24, 0.52), "score": "bubbles", "ambient": 0.55, "sun": 0.85},
	{"name": "VIP Room", "vip": true, "a": Color(1.0, 0.2, 0.52), "b": Color(1.0, 0.7, 0.28), "c": Color(0.6, 0.28, 1.0),
		"wall_low": Color(0.34, 0.03, 0.17), "wall_high": Color(0.09, 0.015, 0.1), "wall_accent": Color(0.95, 0.66, 0.28), "ceil": Color(0.035, 0.012, 0.045), "frame": Color(0.62, 0.42, 0.16),
		"pad_a": Color(0.34, 0.02, 0.14), "pad_b": Color(0.1, 0.06, 0.12), "turf_a": Color(0.075, 0.25, 0.17), "turf_b": Color(0.035, 0.16, 0.115),
		"cabs": [Color(0.62, 0.05, 0.28), Color(0.13, 0.08, 0.17), Color(0.75, 0.5, 0.18), Color(0.3, 0.1, 0.5)], "rack": Color(0.13, 0.05, 0.12), "seat": Color(0.42, 0.02, 0.15),
		"board": Color(0.03, 0.008, 0.03), "score": "slim", "ambient": 0.2, "sun": 0.5},
	{"name": "Midnight", "a": Color(0.3, 0.5, 1.0), "b": Color(0.8, 0.9, 1.0), "c": Color(0.25, 0.85, 0.9),
		"wall_low": Color(0.08, 0.14, 0.38), "wall_high": Color(0.03, 0.04, 0.16), "wall_accent": Color(0.4, 0.62, 1.0), "ceil": Color(0.03, 0.04, 0.13), "frame": Color(0.4, 0.48, 0.66),
		"pad_a": Color(0.14, 0.26, 0.72), "pad_b": Color(0.62, 0.72, 0.88), "turf_a": Color(0.14, 0.46, 0.44), "turf_b": Color(0.07, 0.32, 0.35),
		"cabs": [Color(0.2, 0.36, 0.9), Color(0.6, 0.72, 0.92), Color(0.16, 0.62, 0.72), Color(0.34, 0.26, 0.78)], "rack": Color(0.13, 0.2, 0.5), "seat": Color(0.2, 0.34, 0.8),
		"board": Color(0.02, 0.035, 0.13), "score": "boxes", "ambient": 0.34, "sun": 0.7},
	{"name": "Sunset", "a": Color(1.0, 0.36, 0.3), "b": Color(1.0, 0.72, 0.28), "c": Color(0.86, 0.3, 0.66),
		"wall_low": Color(0.98, 0.42, 0.3), "wall_high": Color(0.36, 0.13, 0.4), "wall_accent": Color(1.0, 0.72, 0.36), "ceil": Color(0.24, 0.1, 0.3), "frame": Color(0.98, 0.76, 0.52),
		"pad_a": Color(0.96, 0.36, 0.28), "pad_b": Color(1.0, 0.7, 0.3), "turf_a": Color(0.6, 0.72, 0.26), "turf_b": Color(0.4, 0.56, 0.22),
		"cabs": [Color(0.96, 0.4, 0.3), Color(1.0, 0.7, 0.32), Color(0.8, 0.3, 0.6), Color(0.42, 0.22, 0.6)], "rack": Color(0.62, 0.2, 0.42), "seat": Color(0.95, 0.42, 0.3),
		"board": Color(0.2, 0.05, 0.16), "score": "boxes", "ambient": 0.42, "sun": 0.9},
	{"name": "Emerald", "a": Color(0.2, 0.9, 0.62), "b": Color(0.98, 0.82, 0.42), "c": Color(0.2, 0.7, 0.85),
		"wall_low": Color(0.06, 0.36, 0.3), "wall_high": Color(0.02, 0.13, 0.16), "wall_accent": Color(0.96, 0.8, 0.4), "ceil": Color(0.02, 0.1, 0.12), "frame": Color(0.8, 0.62, 0.3),
		"pad_a": Color(0.05, 0.5, 0.4), "pad_b": Color(0.86, 0.68, 0.34), "turf_a": Color(0.34, 0.7, 0.3), "turf_b": Color(0.18, 0.52, 0.25),
		"cabs": [Color(0.08, 0.58, 0.46), Color(0.9, 0.7, 0.32), Color(0.12, 0.44, 0.6), Color(0.5, 0.18, 0.4)], "rack": Color(0.05, 0.3, 0.27), "seat": Color(0.07, 0.46, 0.38),
		"board": Color(0.01, 0.09, 0.09), "score": "boxes", "ambient": 0.38, "sun": 0.8},
	{"name": "Zen Dawn", "zen": true, "a": Color(0.96, 0.6, 0.66), "b": Color(1.0, 0.86, 0.62), "c": Color(0.6, 0.72, 0.88),
		"sky": [Color(0.3, 0.52, 0.86), Color(1.0, 0.6, 0.62), Color(1.0, 0.82, 0.56), Color(0.36, 0.38, 0.66), Color(1.0, 0.9, 0.66)], "stars": 0.0, "deep": Color(0.2, 0.36, 0.46),
		"wood": Color(0.62, 0.46, 0.35), "gate": Color(0.82, 0.22, 0.16), "stone": Color(0.6, 0.6, 0.63), "moss": Color(0.36, 0.52, 0.3), "bloom": Color(1.0, 0.56, 0.7), "lamp": 1.6,
		"pad_a": Color(0.56, 0.4, 0.3), "pad_b": Color(0.56, 0.4, 0.3), "turf_a": Color(0.56, 0.72, 0.4), "turf_b": Color(0.46, 0.63, 0.35),
		"board": Color(0.1, 0.07, 0.1), "score": "slim", "ambient": 0.6, "sun": 0.75},
	{"name": "Zen Night", "zen": true, "a": Color(0.72, 0.6, 0.96), "b": Color(1.0, 0.8, 0.5), "c": Color(0.45, 0.65, 0.95),
		"sky": [Color(0.03, 0.045, 0.15), Color(0.14, 0.15, 0.36), Color(0.36, 0.3, 0.52), Color(0.05, 0.06, 0.17), Color(0.92, 0.93, 1.0)], "stars": 1.0, "deep": Color(0.02, 0.05, 0.12),
		"wood": Color(0.34, 0.26, 0.27), "gate": Color(0.62, 0.15, 0.16), "stone": Color(0.34, 0.36, 0.45), "moss": Color(0.14, 0.27, 0.23), "bloom": Color(0.82, 0.6, 0.86), "lamp": 3.0,
		"pad_a": Color(0.3, 0.22, 0.25), "pad_b": Color(0.3, 0.22, 0.25), "turf_a": Color(0.24, 0.42, 0.33), "turf_b": Color(0.18, 0.35, 0.29),
		"board": Color(0.03, 0.03, 0.08), "score": "slim", "ambient": 0.42, "sun": 0.45}]
var zen := false              # the Zen Pond maps: one lane on the water, no arcade, no score
var zen_far: Array = []       # sky, water and petals: switched off while the locker room is on screen
var zen_music := 0.6
var sound_vol := 0.7          # Settings: overall sound
var last_knock := 0
var all_chars: Array = []     # every girl found, shown or hidden
var hidden_chars: Array = []
var hide_changed := false
var hide_rows := {}
var ST: Dictionary = STYLES[0]
var hall_env: Environment
var color_amt := 0.5          # Settings slider: 0 = muted, 1 = vivid


func _calm(st: Dictionary) -> Dictionary:
	# take the edge off a style: softer, slightly deeper colours for the hall, so the players and the ball stand out
	if st.has("vip") or st.has("zen"):
		return st.duplicate(true)      # already dark; muting it would only make it grey
	var out := st.duplicate(true)
	for k in out:
		var amt := 0.3 if str(k).begins_with("wall") or k in ["ceil", "turf_a", "turf_b"] else 0.2
		if out[k] is Color:
			out[k] = _soft(out[k], amt)
		elif k == "cabs":
			out[k] = (out[k] as Array).map(func(c: Color) -> Color: return _soft(c, 0.28))
	return out


func _soft(c: Color, amt: float) -> Color:
	return Color.from_hsv(c.h, c.s * (1.0 - amt), c.v * (1.0 - amt * 0.45), c.a)


func _apply_color() -> void:
	if hall_env != null:
		hall_env.adjustment_saturation = lerpf(0.6, 1.3, color_amt)
var packs := {}                # player id -> folder her pack was unpacked to
var pack_note := ""
var pack_files := {}           # player id -> the .zip she came in
var pack_dialog: FileDialog
var card_drag := false
var ball_meshes := {}
var studio                      # portrait.gd: lights, materials and stance of the locker-room figures
var ribbon_mat: ShaderMaterial
var card_spin := 0.4            # radians per second
var card_rest := 0.0            # seconds since she was last touched
var card_moved := 0.0
var model_dialog: FileDialog
var model_rows := {}
var model_target := ""
var model_add := false
var kick_off := Vector3.ZERO   # where her boot is at the strike, relative to her starting spot
var snds := {}
var pins_hit := false
var slow_until := 0
var blend_from: Array = []
var blend_t := 1.0
var celebrate_next: Array = []
var cam_snap := true
var roll_cam := 0
var card_root: Node3D
var card_ui: Control
var score_ui: Control
const LOCKER_POS := Vector3(0.0, 0.0, 60.0)      # the locker-room page sits away from the alley
const CAM_CARD := Vector3(0.0, 1.2, 63.0)        # fixed camera for the page, looking straight at the artwork
const CARD_POS := Vector3(0.5, 0.5, 61.75)       # base of the waist-up figure (below the bottom of the screen)
var gallery_node: Node3D
var gallery_ui: Control
var gallery_open := false
var gal_list: Array = []
var gal_idx := -1
var gal_auto := 0.0
var gal_imgs: Array = []
var gal_title: Label
var gal_count: Label
var gal_empty: Label
var gal_thumbs: HBoxContainer
var bowl_button: Button
var gallery_hint: Label3D
var font_neon: Font            # Neonderthaw: glowing sign script for titles
var font_ui: Font              # Quicksand semi-bold for everything else
const HOT := Color(1.0, 0.22, 0.56)
const GOLD := Color(1.0, 0.8, 0.43)
var settings_ui: Control
var settings_button: Button
var settings_open := false
var settings_rows := {}
var settings_status: Label
var file_dialog: FileDialog
var pick_target := ""
var card_models := {}
var card_plate: Control
var locker                      # locker.gd: the room behind her
var locker_frame := {}
var frames: Array = []          # every picture frame in the game: {mat, texs, idx, t, period}
var galleries := {}             # player name -> Array of textures
var placeholder_tex: Texture2D
var built_char := -1
const CARD_FIG_H := 0.97
const CARD_PLINTH := 0.74
var fade: ColorRect
var hand: Node3D
var cam: Camera3D
var aim_arrow: MeshInstance3D
var pins: Array = []            # RigidBody3D or null per spot
var pin_spots: Array = []
var pin_mesh: ArrayMesh
var pin_shapes: Array = []
var pin_mat: ShaderMaterial

var spin := 0.0
var bowler_x := 0.0
var aim_angle := 0.0
var power := 0.5
var t_osc := 0.0
var roll_time := 0.0
var settle_time := 0.0
var standing_before := 10

var rolls: Array = []
var frame := 1
var roll_in_frame := 0
var frame10: Array = []

var prompt: Control             # the row of key hints along the bottom
var shop                        # unlocks.gd: tokens and what they open
var cage                        # cage.gd: the wire net over the lane, and the ball coming back at the player
var led                         # led_face.gd: faces made of lights, for characters with a blank black face
var own                         # own_face.gd: faces the player makes, for characters with plain skin
var skee                        # skee.gd: the skee-ball rig and its rules
var arcade                      # arcade.gd: the machines and walking over to them
var coin_chip: Control
var shop_button: Button
var banner: Label
var power_bar: ProgressBar
var phys                        # ball_physics.gd: every number about how the ball behaves
var last_vy := 0.0
var hit_at := 0.0
var squash := 0.0
var squash_v := 0.0


func _ready() -> void:
	var opt := ConfigFile.new()
	if opt.load("user://settings.cfg") == OK:
		ST = STYLES[clampi(int(opt.get_value("look", "arena", 0)), 0, STYLES.size() - 1)]
	if OS.get_environment("WB_STYLE") != "":
		ST = STYLES[clampi(int(OS.get_environment("WB_STYLE")), 0, STYLES.size() - 1)]
	ST = _calm(ST)
	color_amt = clampf(float(opt.get_value("look", "color", 0.5)), 0.0, 1.0)
	zen = ST.has("zen")
	N_SIDE = 0 if zen else 1
	_prepare_models_dir()
	_scan_packs()
	all_chars = CHARS.duplicate()
	hidden_chars = Array(opt.get_value("players", "hidden", [])).filter(func(c: Variant) -> bool: return c in all_chars)
	if hidden_chars.size() >= all_chars.size():
		hidden_chars = []
	CHARS = all_chars.filter(func(c: String) -> bool: return not c in hidden_chars)
	DisplayServer.window_set_title("Waifu Strikers")      # the project name stays as it was, or saves and patches would be lost
	_setup_input()
	_load_fonts()
	shop = load("res://unlocks.gd").new()
	shop.g = self
	shop.load_save()
	phys = load("res://ball_physics.gd").new()
	phys.g = self
	phys.load_custom()
	arcade = load("res://arcade.gd").new()
	arcade.g = self
	skee = load("res://skee.gd").new()
	skee.g = self
	skee.load_best()
	_load_galleries()
	if OS.get_environment("WB_CHAR") != "":
		char_index = int(OS.get_environment("WB_CHAR"))
	_build_environment()
	_build_pin_resources()
	_build_lane()
	if zen:
		load("res://zen.gd").build(self)
	else:
		_build_alley()
		_build_decor()
		_room_no_shadow()
	skee.build()
	led = load("res://led_face.gd").new()
	led.g = self
	own = load("res://own_face.gd").new()
	own.g = self
	cage = load("res://cage.gd").new()
	cage.g = self
	cage.build()
	_build_ball()
	_build_effects()
	_build_bowler()
	_build_camera()
	_build_hud()
	_rack_pins([])
	_enter_position()
	_build_locker_room()
	_enter_card()
	get_tree().create_timer(2.0).timeout.connect(func() -> void:
		if FileAccess.file_exists("user://patches/starting.txt"):
			DirAccess.remove_absolute("user://patches/starting.txt"))


func _setup_input() -> void:
	ctl = load("res://controls.gd").new()


# ---------------------------------------------------------------- world

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.008, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.58, 0.66)
	env.ambient_light_color = Color(0.8, 0.7, 0.95)
	env.ambient_light_energy = float(ST["ambient"]) * (0.86 if ST.has("zen") else (0.85 if ST.has("vip") else 0.68))
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 4.0
	env.glow_enabled = true
	env.glow_intensity = 0.24
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.2
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	# cartoon look: no mirror reflections or traced bounce light, just soft contact shading
	env.ssao_enabled = true
	env.ssao_radius = 0.9
	env.ssao_intensity = 2.4
	env.ssao_power = 1.4
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.0
	hall_env = env
	_apply_color()
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _mat(color: Color, rough := 0.5, metal := 0.0, emit := Color(0, 0, 0), emit_energy := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal * 0.3
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_energy
	return m


func _box(pos: Vector3, size: Vector3, mat: Material, collide := true, friction := 0.3, bounce := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	if collide:
		var sb := StaticBody3D.new()
		var pm := PhysicsMaterial.new()
		pm.friction = friction
		pm.bounce = bounce
		sb.physics_material_override = pm
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func _neon(pos: Vector3, size: Vector3, col: Color, energy := 4.0) -> void:
	# accent LED strips, kept gentle so they glow instead of glaring
	var soft := col.lerp(Color(1, 1, 1), 0.25)
	_box(pos, size, _mat(soft, 0.3, 0.0, soft, energy * 0.3), false)


func _tex_mat(tex_name: String, metres_per_tile: float, tint: Color, rough: float, has_rough := false) -> StandardMaterial3D:
	# real texture maps tiled in world space (triplanar), with mipmaps + anisotropic filtering
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	if ResourceLoader.exists("res://tex/%s_albedo.png" % tex_name):
		m.albedo_texture = load("res://tex/%s_albedo.png" % tex_name)
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = maxf(rough, 0.55)
	if has_rough:
		m.roughness = 0.9
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / metres_per_tile
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func ball_mesh(radius: float) -> ArrayMesh:
	# the golden ball model, cut to its panels (props/ball.res, radius 1) and made once for each size
	if not ball_meshes.has(radius):
		var a: Array = (load("res://props/ball.res") as ArrayMesh).surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in v.size():
			v[i] *= radius
		a[Mesh.ARRAY_VERTEX] = v
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		ball_meshes[radius] = am
	return ball_meshes[radius]


func _ball_mat(a: Color, b: Color, c: Color, finish := 0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://ball.gdshader")
	m.set_shader_parameter("finish", finish)
	m.set_shader_parameter("color_a", a)
	m.set_shader_parameter("color_b", b)
	m.set_shader_parameter("color_c", c)
	m.next_pass = _ink(0.0035)
	return m


func _ink(width: float) -> ShaderMaterial:
	var o := ShaderMaterial.new()
	o.shader = load("res://prop_outline.gdshader")
	o.set_shader_parameter("width", width)
	return o


func _turf(pos: Vector3, size: Vector2, marks: bool) -> void:
	# stacked shells give the turf real depth: see turf.gdshader
	for i in range(TURF_LAYERS):
		var mi := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = size
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = load("res://turf.gdshader")
		m.set_shader_parameter("light_a", ST["turf_a"])
		m.set_shader_parameter("light_b", ST["turf_b"])
		m.set_shader_parameter("layer", float(i) / float(TURF_LAYERS - 1))
		m.set_shader_parameter("height", TURF_H)
		m.set_shader_parameter("lane_w", LANE_W)
		m.set_shader_parameter("pitch", PITCH)
		m.set_shader_parameter("lanes", float(N_SIDE))
		m.set_shader_parameter("marks", 1.0 if marks else 0.0)
		mi.material_override = m
		mi.position = pos
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _bumper(x: float, w: float, length: float, mat: Material) -> MeshInstance3D:
	# a D-shaped cushion swept down the lane; the front end closes in a smooth rounded nose
	var h := WALL_H + 0.02
	var prof: Array = [Vector2(-w * 0.5, 0.0), Vector2(-w * 0.5, h * 0.5)]
	for i in range(1, 9):
		var a := PI * 0.5 * i / 8.0
		prof.append(Vector2(-0.04 - (w * 0.5 - 0.04) * cos(a), h * 0.5 + h * 0.5 * sin(a)))
	prof.append(Vector2(-0.03, h - 0.012))
	for i in range(prof.size() - 1, -1, -1):
		prof.append(Vector2(-prof[i].x, prof[i].y))
	var rows: Array = []
	for i in range(11):
		var a := PI * 0.5 * i / 10.0
		rows.append([-0.17 * (1.0 - cos(a)), maxf(sin(a), 0.001)])
	rows.append([-length, 1.0])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rows:
		for q in prof:
			st.add_vertex(Vector3(q.x * r[1], q.y * lerpf(0.25, 1.0, r[1]), r[0]))
	var m := prof.size()
	for r in range(rows.size() - 1):
		for q in range(m - 1):
			var b := r * m + q
			for ix in [b, b + m, b + 1, b + 1, b + m, b + m + 1]:
				st.add_index(ix)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = Vector3(x, 0, 0.06)
	add_child(mi)
	return mi


func _static_box(pos: Vector3, size: Vector3, friction: float, bounce: float) -> MeshInstance3D:
	var b := _box(pos, size, _mat(Color(0, 0, 0)), true, friction, bounce)
	b.mesh = null
	return b


func _build_lane() -> void:
	var lane_len := -DECK_END
	var mid_z := DECK_END * 0.5
	var pink: Color = ST["a"]
	var cyan: Color = ST["b"]
	var pad_pink := _mat(Color(0.95, 0.2, 0.55), 0.8)
	var pad_cyan := _mat(Color(0.1, 0.62, 0.85), 0.8)
	var cap_mat := _mat(Color(0.16, 0.09, 0.34), 0.8)
	var gap := PITCH - LANE_W
	# one seamless collider for our lane (seams kick the ball); the ball changes its own grip per zone.
	# The ball rides a little way down into the turf blades.
	_static_box(Vector3(0, -0.05 + TURF_H * 0.3, (1.0 + DECK_END) * 0.5), Vector3(LANE_W + 0.1, 0.1, 1.0 - DECK_END), 1.0, 0.0)
	_turf(Vector3(0, 0, mid_z), Vector2(PITCH * (2 * N_SIDE + 1), lane_len), true)
	# static pin racks for the other lanes
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = pin_mesh
	mm.instance_count = maxi(N_SIDE * 2 * 10, 1)
	var mi_n := 0
	for i in range(-N_SIDE, N_SIDE + 1):
		if i != 0:
			for sp in pin_spots:
				mm.set_instance_transform(mi_n, Transform3D(Basis(), Vector3(i * PITCH + sp.x, sp.y, sp.z)))
				mi_n += 1
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = pin_mat
	mmi.visible = N_SIDE > 0
	add_child(mmi)
	# padded bumpers between the lanes, with rounded noses facing the player
	for i in range(2 * N_SIDE + 2):
		var bm := ShaderMaterial.new()
		bm.shader = load("res://bumper.gdshader")
		bm.set_shader_parameter("base", ST["pad_a"] if i % 2 == 0 else ST["pad_b"])
		bm.set_shader_parameter("glow", (ST["a"] as Color).lerp(Color(1, 1, 1), 0.35) if i % 2 == 0 else (ST["b"] as Color).lerp(Color(1, 1, 1), 0.35))
		var bump := _bumper((i - N_SIDE - 0.5) * PITCH, gap - 0.02, lane_len, bm)
		if i == N_SIDE or i == N_SIDE + 1:
			skee.straight.append(bump)       # our own two: swapped for the V on the skee-ball lane
			skee.pads.append(bm)
	# our lane's wall colliders: springy, and taller than they look up to the pins so a hot kick can't hop out
	for sd in [-1.0, 1.0]:
		skee.walls.append(_static_box(Vector3(sd * (LANE_W * 0.5 + gap * 0.5), 1.1, -2.75), Vector3(gap, 2.4, 7.5), 0.1, 0.35))
		skee.walls.append(_static_box(Vector3(sd * (LANE_W * 0.5 + gap * 0.5), 1.1, -11.75), Vector3(gap, 2.4, 10.5), 0.1, 0.35))
		_static_box(Vector3(sd * (LANE_W * 0.5 + gap * 0.5), WALL_H * 0.5 - 0.05, -18.6), Vector3(gap, WALL_H + 0.1, 3.2), 0.3, 0.3)
	# turf run-up shared by every lane
	_static_box(Vector3(0, -0.05, 3.7), Vector3(HALL_W * 2.0, 0.1, 5.4), 0.6, 0.0)
	_turf(Vector3(0, 0, 3.2), Vector2(4.6 if zen else HALL_W * 2.0, 5.9 if zen else 6.4), false)
	if zen:
		# pins and the ball drop off the end of the pier; nothing here is visible
		_static_box(Vector3(0, -0.6, DECK_END - 2.2), Vector3(9.0, 0.1, 4.4), 0.8, 0.0)
		_static_box(Vector3(0, 0.6, DECK_END - 4.0), Vector3(9.0, 3.0, 0.2), 0.6, 0.0)
		return
	# carpeted walkways between the outer lanes and the side walls
	var walk_in := (N_SIDE + 0.5) * PITCH + gap * 0.5
	for sd in [-1.0, 1.0]:
		_box(Vector3(sd * (walk_in + HALL_W) * 0.5, 0.05, mid_z), Vector3(HALL_W - walk_in, 0.12, lane_len), _tex_mat("carpet5", 1.5, Color(1.5, 0.16, 0.42) if ST.has("vip") else Color(1, 1, 1), 0.95), false)
	# patterned carpet in the lounge behind the run-up
	_box(Vector3(0, -0.04, 7.5), Vector3(HALL_W * 2.0, 0.1, 2.2), _tex_mat("carpet5", 1.5, Color(1.5, 0.16, 0.42) if ST.has("vip") else Color(1, 1, 1), 0.95), true, 0.8)
	# pit behind our deck
	var pit_mat := _mat(Color(0.05, 0.03, 0.1), 0.9)
	_box(Vector3(0, -0.55, DECK_END - 0.75), Vector3(HALL_W * 2.0, 0.1, 1.5), pit_mat, true, 0.8)
	_box(Vector3(0, 0.3, DECK_END - 1.5), Vector3(HALL_W * 2.0, 1.8, 0.1), pit_mat, true, 0.6, 0.05)   # cushion


func _build_alley() -> void:
	var pink: Color = ST["a"]
	var cyan: Color = ST["b"]
	var violet: Color = ST["c"]
	var wall_mat := ShaderMaterial.new()
	wall_mat.shader = load("res://wall.gdshader")
	wall_mat.set_shader_parameter("low", ST["wall_low"])
	wall_mat.set_shader_parameter("high", ST["wall_high"])
	wall_mat.set_shader_parameter("accent", ST["wall_accent"])
	wall_mat.set_shader_parameter("second", ST["b"])
	wall_mat.set_shader_parameter("quilt", 1.0 if ST.has("vip") else 0.0)
	var trim_mat := _tex_mat("plastic", 1.0, Color(0.06, 0.055, 0.085), 0.35)
	var hall_len := 30.0
	var hall_z := -6.5
	# shell: sub-floor, side walls, rear wall, ceiling
	_box(Vector3(0, -0.3, hall_z), Vector3(HALL_W * 2.0 + 1.0, 0.1, hall_len), trim_mat, false)
	for s in [-1.0, 1.0]:
		_box(Vector3(s * (HALL_W + 0.1), CEIL_Y * 0.5, hall_z), Vector3(0.2, CEIL_Y, hall_len), wall_mat, false)
		# glowing wall art: a long stripe and tall light panels
		_neon(Vector3(s * (HALL_W - 0.02), 0.7, hall_z), Vector3(0.03, 0.05, hall_len), pink if s < 0 else cyan, 3.0)
		_neon(Vector3(s * (HALL_W - 0.02), 3.3, hall_z), Vector3(0.03, 0.03, hall_len), violet, 2.5)
		# framed pictures down each side wall (they cycle through the gallery images)
		for k in range(6):
			var pz := 3.6 - k * 3.6
			var fr := _make_frame(Vector2(1.5, 2.0), _all_pictures(), 9.0, k * 1.7 + (0.0 if s < 0 else 4.0), pink if (k % 2 == 0) == (s < 0) else cyan)
			fr.position = Vector3(s * (HALL_W - 0.06), 2.05, pz)
			fr.rotation.y = -s * PI * 0.5
			add_child(fr)
			var pl := SpotLight3D.new()
			pl.look_at_from_position(Vector3(s * (HALL_W - 1.3), 3.9, pz), Vector3(s * HALL_W, 2.0, pz))
			pl.spot_range = 4.5
			pl.spot_angle = 38.0
			pl.light_energy = 0.55
			pl.light_color = Color(1.0, 0.94, 0.86)
			pl.light_specular = 0.1
			add_child(pl)
	_box(Vector3(0, CEIL_Y * 0.5, DECK_END - 1.75), Vector3(HALL_W * 2.0 + 1.0, CEIL_Y, 0.2), wall_mat, false)
	_box(Vector3(0, CEIL_Y * 0.5, 8.6), Vector3(HALL_W * 2.0 + 1.0, CEIL_Y, 0.2), wall_mat, false)
	_box(Vector3(0, CEIL_Y + 0.1, hall_z), Vector3(HALL_W * 2.0 + 1.0, 0.2, hall_len), _mat(ST["ceil"], 0.9), false)
	# neon tubes running down the hall above every divider
	for i in range(-N_SIDE - 1, N_SIDE + 1):
		var tx := (i + 0.5) * PITCH
		_neon(Vector3(tx, CEIL_Y - 0.12, -8.0), Vector3(0.05, 0.05, 20.0), pink if i % 2 == 0 else cyan, 5.0)
	# masking unit above the pins: one long glowing mural with the sign on top
	var mask_z := DECK_END + 1.0
	var mural := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(HALL_W * 2.0, 1.75)
	mural.mesh = qm
	var mm := ShaderMaterial.new()
	mm.shader = load("res://night.gdshader" if ST.has("vip") else "res://mask.gdshader")
	mm.set_shader_parameter("aspect", HALL_W * 2.0 / 1.75)
	mural.material_override = mm
	mural.position = Vector3(0, 0.72 + 0.875, mask_z + 0.08)
	add_child(mural)
	_box(Vector3(0, 1.6, mask_z), Vector3(HALL_W * 2.0, 1.76, 0.15), trim_mat, false)
	_box(Vector3(0, 3.55, mask_z), Vector3(HALL_W * 2.0, 2.15, 0.15), wall_mat, false)
	_neon(Vector3(0, 0.71, mask_z + 0.09), Vector3(HALL_W * 2.0, 0.035, 0.03), Color(1, 0.8, 0.9), 1.4)
	_neon(Vector3(0, 2.49, mask_z + 0.09), Vector3(HALL_W * 2.0, 0.035, 0.03), cyan, 4.0)
	_build_sign(Vector3(0, 3.36, mask_z + 0.16))
	for i in range(-N_SIDE, N_SIDE + 1):
		var num := Label3D.new()
		num.text = str(i + N_SIDE + 1)
		num.font_size = 96
		num.pixel_size = 0.003
		num.modulate = Color(1, 1, 1)
		num.outline_size = 12
		num.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		num.outline_modulate = Color(0.1, 0.02, 0.2)
		num.position = Vector3(i * PITCH, 2.3, mask_z + 0.1)
		add_child(num)
		# deck light per lane (cheap, no shadows) and soft white lights down each lane
		var dl := OmniLight3D.new()
		dl.position = Vector3(i * PITCH, 0.62, -18.2)
		dl.omni_range = 2.6
		dl.light_energy = 0.12
		dl.light_color = Color(1.0, 0.96, 0.9)
		add_child(dl)
		for z in [-3.5, -10.0]:
			var ol := OmniLight3D.new()
			ol.position = Vector3(i * PITCH, 3.6, z)
			ol.omni_range = 8.0
			ol.omni_attenuation = 1.4
			ol.light_energy = 0.17 if i != 0 else 0.3
			ol.light_color = Color(1.0, 0.93, 0.86)
			ol.light_specular = 0.25
			ol.light_size = 0.6
			add_child(ol)
	# coloured wash on the walls and ceiling
	for k in range(4):
		for s in [-1.0, 1.0]:
			var wl := OmniLight3D.new()
			wl.position = Vector3(s * (HALL_W - 1.2), 2.4, 4.0 - k * 6.5)
			wl.omni_range = 6.0
			wl.light_energy = 0.4
			wl.light_color = pink if (k % 2 == 0) == (s < 0) else cyan
			wl.light_specular = 0.2
			add_child(wl)
	# one big soft shadow-casting light for the whole room, so the ball, pins, walls and Alley all sit on the turf
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -28, 0)
	sun.light_energy = ST["sun"]
	sun.light_color = Color(1.0, 0.95, 0.92)
	sun.light_specular = 0.2
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.shadow_opacity = 1.0
	sun.directional_shadow_max_distance = 30.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	add_child(sun)
	# key light on our pins
	var spot := SpotLight3D.new()
	spot.look_at_from_position(Vector3(0, 2.4, -16.6), Vector3(0, 0, -18.8))
	spot.spot_range = 7.0
	spot.spot_angle = 30.0
	spot.light_energy = 0.35
	spot.light_size = 0.3
	spot.light_color = Color(1.0, 0.97, 0.92)
	spot.shadow_enabled = true
	spot.shadow_blur = 1.5
	add_child(spot)
	# approach lighting: warm overheads, a shadowed key on the bowler, cool rim from the lane side, soft face fill
	for x in [-2.2, 0.0, 2.2]:
		var al := OmniLight3D.new()
		al.position = Vector3(x, 3.7, 3.2)
		al.omni_range = 8.0
		al.light_energy = 0.25
		al.light_color = Color(1.0, 0.9, 0.82)
		al.light_specular = 0.2
		al.light_size = 0.7
		add_child(al)
	var key := SpotLight3D.new()
	key.look_at_from_position(Vector3(1.4, 3.9, 4.8), Vector3(-0.5, 0.7, 1.6))
	key.spot_range = 10.0
	key.spot_angle = 44.0
	key.light_energy = 1.2
	key.light_size = 0.35
	key.light_color = Color(1.0, 0.95, 0.9)
	key.light_specular = 0.2
	key.shadow_enabled = true
	key.shadow_blur = 2.0
	add_child(key)
	var rim := SpotLight3D.new()
	rim.look_at_from_position(Vector3(-2.0, 2.6, -2.8), Vector3(-0.5, 1.0, 1.8))
	rim.spot_range = 9.0
	rim.spot_angle = 32.0
	rim.light_energy = 1.8
	rim.light_color = Color(0.55, 0.8, 1.0)
	add_child(rim)
	var face := SpotLight3D.new()
	face.look_at_from_position(Vector3(0.9, 2.2, -3.0), Vector3(-0.5, 1.1, 1.8))
	face.spot_range = 9.0
	face.spot_angle = 30.0
	face.light_energy = 1.7
	face.light_color = Color(1.0, 0.93, 0.88)
	face.light_specular = 0.1
	add_child(face)
	# ball rack with spare balls, off to the right of the run-up
	var rx := 2.75
	_ball_rack(rx + 0.05, 2.35)
	# lounge wall behind the approach (seen during celebrations): second mural, neon, benches, tables
	var back := MeshInstance3D.new()
	var bq := QuadMesh.new()
	bq.size = Vector2(HALL_W * 2.0, 2.0)
	back.mesh = bq
	var bmat := ShaderMaterial.new()
	bmat.shader = load("res://night.gdshader" if ST.has("vip") else "res://mask.gdshader")
	bmat.set_shader_parameter("aspect", HALL_W * 2.0 / 2.0)
	bmat.set_shader_parameter("energy", 0.8)
	back.material_override = bmat
	back.rotation.y = PI
	back.position = Vector3(0, 2.6, 8.48)
	add_child(back)
	_neon(Vector3(0, 1.55, 8.47), Vector3(HALL_W * 2.0, 0.04, 0.03), pink, 4.0)
	_neon(Vector3(0, 3.65, 8.47), Vector3(HALL_W * 2.0, 0.04, 0.03), cyan, 4.0)
	_box(Vector3(0, 0.75, 8.2), Vector3(HALL_W * 2.0, 1.5, 0.5), _mat((ST["wall_low"] as Color).lerp(ST["wall_high"], 0.35), 0.9), false)
	var seat_mat := _mat(ST["seat"], 0.8)
	var seat_dark := _mat((ST["seat"] as Color).darkened(0.25), 0.8)
	for k in range(-1, 2):
		var sx := k * 2.4
		# plump rounded sofas with cushions, and a little table in front
		_round(Vector3(sx, 0.2, 7.25), Vector3(1.9, 0.3, 0.75), 0.1, seat_dark)
		_round(Vector3(sx, 0.55, 7.6), Vector3(1.9, 0.75, 0.24), 0.11, seat_mat)
		for q in [-0.42, 0.42]:
			_round(Vector3(sx + q, 0.4, 7.2), Vector3(0.8, 0.2, 0.66), 0.09, seat_mat)
		for q in [-0.95, 0.95]:
			_round(Vector3(sx + q, 0.38, 7.28), Vector3(0.2, 0.52, 0.76), 0.09, seat_dark)
		_neon(Vector3(sx, 0.05, 6.87), Vector3(1.7, 0.02, 0.02), cyan if k % 2 == 0 else pink, 3.0)
		var bl := OmniLight3D.new()
		bl.position = Vector3(sx, 2.2, 7.2)
		bl.omni_range = 4.5
		bl.light_energy = 0.4
		bl.light_color = pink if k % 2 == 0 else violet
		bl.light_specular = 0.1
		add_child(bl)
	# off-screen reflections for the lanes, ball and pins
	var probe := ReflectionProbe.new()
	probe.position = Vector3(0, 1.6, -6.0)
	probe.size = Vector3(HALL_W * 2.0, CEIL_Y, 30.0)
	probe.box_projection = true
	probe.interior = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.intensity = 0.6
	add_child(probe)


# ---------------------------------------------------------------- pins

func _build_pin_resources() -> void:
	# the custom soccer pin: baked to game size with its balance point at the origin
	var src: Node3D = load("res://props/pin.fbx").instantiate()
	var pmi: MeshInstance3D = src.find_children("*", "MeshInstance3D", true, false)[0]
	var xf := Transform3D()
	var nd: Node = pmi
	while nd != null and nd is Node3D:
		xf = (nd as Node3D).transform * xf
		nd = nd.get_parent()
	var box: AABB = xf * pmi.mesh.get_aabb()
	var k := PIN_H / box.size.y
	xf = Transform3D(Basis().scaled(Vector3.ONE * k), Vector3(0, -box.position.y * k - PIN_COM, 0)) * xf
	var smooth := _smooth_mesh(pmi.mesh)
	var arr := smooth.surface_get_arrays(0)
	var pv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var pn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in pv.size():
		pv[i] = xf * pv[i]
		pn[i] = (xf.basis * pn[i]).normalized()
	arr[Mesh.ARRAY_VERTEX] = pv
	arr[Mesh.ARRAY_NORMAL] = pn
	arr[Mesh.ARRAY_CUSTOM0] = null
	pin_mesh = ArrayMesh.new()
	pin_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	pin_mat = ShaderMaterial.new()
	pin_mat.shader = load("res://pin.gdshader")
	pin_mat.set_shader_parameter("tex", (pmi.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
	src.free()
	# collision: two convex hulls (belly and head) so the neck stays thin like a real pin
	pin_shapes.clear()
	for part in [[0.0, 0.36], [0.35, 0.6]]:
		var pts := PackedVector3Array()
		for p in PIN_PROFILE:
			if p.y < part[0] or p.y > part[1]:
				continue
			for sgm in range(12):
				var ang := TAU * sgm / 12.0
				pts.append(Vector3(cos(ang) * p.x, p.y - PIN_COM, sin(ang) * p.x))
		if part[1] > PIN_H:
			pts.append(Vector3(0, PIN_H - PIN_COM, 0))
		var hull := ConvexPolygonShape3D.new()
		hull.points = pts
		pin_shapes.append(hull)
	# spots
	for r in range(4):
		for i in range(r + 1):
			pin_spots.append(Vector3((i - r * 0.5) * 0.4, PIN_COM + TURF_H * 0.3 + 0.002, -LANE_LEN - r * 0.346))
	pins.resize(10)


func _rack_pins(keep_down: Array) -> void:
	# keep_down: spot indexes that stay removed (second ball of a frame)
	for i in range(10):
		if pins[i] != null and is_instance_valid(pins[i]):
			pins[i].queue_free()
		pins[i] = null
		if i in keep_down or skee.on:
			continue
		var rb := RigidBody3D.new()
		rb.mass = 3.6 if zen else 6.6      # heavy enough that a soft kick leaves some standing
		var pm := PhysicsMaterial.new()
		pm.friction = 0.45
		pm.bounce = 0.3
		rb.physics_material_override = pm
		rb.angular_damp = 0.12
		rb.linear_damp = 0.03
		rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		rb.center_of_mass = Vector3.ZERO
		rb.continuous_cd = true
		var mi := MeshInstance3D.new()
		mi.mesh = pin_mesh
		mi.material_override = pin_mat
		rb.add_child(mi)
		for sh in pin_shapes:
			var cs := CollisionShape3D.new()
			cs.shape = sh
			rb.add_child(cs)
		rb.position = pin_spots[i]
		add_child(rb)
		pins[i] = rb


func _pin_standing(i: int) -> bool:
	var p = pins[i]
	if p == null or not is_instance_valid(p):
		return false
	if p.global_position.y < 0.05:
		return false
	return p.global_transform.basis.y.dot(Vector3.UP) > 0.82


func _standing_list() -> Array:
	var out := []
	for i in range(10):
		if _pin_standing(i):
			out.append(i)
	return out


# ---------------------------------------------------------------- ball + bowler

func _round(pos: Vector3, size: Vector3, r: float, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	# box with properly rounded edges
	r = minf(r, minf(size.x, minf(size.y, size.z)) * 0.499)
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * 2.0
	bm.subdivide_width = 9
	bm.subdivide_height = 9
	bm.subdivide_depth = 9
	var arr := bm.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var inner := size * 0.5 - Vector3.ONE * r
	for i in v.size():
		# spend the subdivisions on the corners
		var p := v[i]
		var c := Vector3(signf(p.x), signf(p.y), signf(p.z)) * inner
		var e := Vector3.ZERO
		for ax in 3:
			var m := absf(p[ax])
			if m <= 0.2:
				c[ax] = p[ax] / 0.2 * inner[ax]
			else:
				e[ax] = signf(p[ax]) * tan((m - 0.2) / 0.8 * PI * 0.25)
		var nn := e.normalized() if e.length() > 0.0001 else n[i]
		v[i] = c + nn * r
		n[i] = nn
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TANGENT] = null
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = mat
	mi.position = pos
	(parent if parent != null else self as Node3D).add_child(mi)
	return mi


func _tube(pts: Array, r: float, mat: Material) -> void:
	# round tube along a line of points (neon arches)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 10
	for i in range(pts.size()):
		var d: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var a := Vector3(0, 0, 1) if absf(d.z) < 0.9 else Vector3(1, 0, 0)
		var u := d.cross(a).normalized()
		var w := d.cross(u).normalized()
		for q in range(sides + 1):
			var ang := TAU * q / sides
			var nn := u * cos(ang) + w * sin(ang)
			st.set_normal(nn)
			st.add_vertex((pts[i] as Vector3) + nn * r)
	for i in range(pts.size() - 1):
		for q in range(sides):
			var b := i * (sides + 1) + q
			for ix in [b, b + 1, b + sides + 1, b + 1, b + sides + 2, b + sides + 1]:
				st.add_index(ix)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _glow(col: Color, energy: float) -> StandardMaterial3D:
	var soft := col.lerp(Color(1, 1, 1), 0.25)
	var m := _mat(soft, 0.4, 0.0, soft, energy)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _extrude(prof: PackedVector2Array, x0: float, x1: float, mat: Material, parent: Node3D) -> void:
	# a flat outline in the z/y plane given thickness along x
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := Geometry2D.triangulate_polygon(prof)
	for sd in [[x0, -1.0], [x1, 1.0]]:
		for i in range(0, tri.size(), 3):
			var ids := [tri[i], tri[i + 1], tri[i + 2]]
			var pa := prof[ids[0]]
			var turn := (prof[ids[1]] - pa).cross(prof[ids[2]] - pa)
			if (turn > 0.0) != (sd[1] > 0.0):
				ids.reverse()
			for k in ids:
				st.set_normal(Vector3(sd[1], 0, 0))
				st.add_vertex(Vector3(sd[0], prof[k].y, prof[k].x))
	var area := 0.0
	for i in prof.size():
		area += prof[i].cross(prof[(i + 1) % prof.size()])
	for i in prof.size():
		var a := prof[i]
		var b := prof[(i + 1) % prof.size()]
		var t := (b - a).normalized()
		var nn := Vector3(0, -t.x, t.y) if area > 0.0 else Vector3(0, t.x, -t.y)
		var quad := [Vector3(x0, a.y, a.x), Vector3(x1, a.y, a.x), Vector3(x1, b.y, b.x), Vector3(x0, b.y, b.x)]
		var order := [0, 1, 2, 0, 2, 3]
		if ((quad[1] - quad[0]) as Vector3).cross(quad[2] - quad[0]).dot(nn) > 0.0:
			order.reverse()
		for k in order:
			st.set_normal(nn)
			st.add_vertex(quad[k])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)


func _ball_rack(x: float, z: float) -> void:
	# two-tier rack: chrome rails between shaped end panels, five balls on each tier
	var n := Node3D.new()
	n.position = Vector3(x, 0, z)
	add_child(n)
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color(0.86, 0.86, 0.95)
	chrome.metallic = 0.55
	chrome.roughness = 0.28
	chrome.emission_enabled = true
	chrome.emission = Color(0.5, 0.45, 0.65)
	chrome.emission_energy_multiplier = 0.35
	var half := 0.86
	# end panels lean back like a shop display; built along x, so turn them to face down the hall
	for e in [-1.0, 1.0]:
		var holder := Node3D.new()
		holder.position = Vector3(0, 0, e * half)
		holder.rotation.y = PI * 0.5
		n.add_child(holder)
		var prof := PackedVector2Array([Vector2(-0.30, 0.05), Vector2(-0.30, 0.36), Vector2(-0.27, 0.45), Vector2(-0.12, 0.56), Vector2(-0.06, 0.66), Vector2(-0.04, 0.86),
			Vector2(0.0, 0.95), Vector2(0.10, 1.0), Vector2(0.22, 0.99), Vector2(0.29, 0.92), Vector2(0.30, 0.8), Vector2(0.30, 0.05)])
		if e > 0.0:
			pass
		_extrude(prof, -0.03, 0.03, _mat(ST["rack"], 0.8), holder)
		for f in [-0.034, 0.034]:
			var edge: Array = []
			for q in range(prof.size() + 1):
				var v := prof[q % prof.size()]
				edge.append(Vector3(f, v.y, v.x))
			_tube_on(edge, 0.011, _glow(ST["a"], 1.1), holder)
			# soccer-ball badge
			var badge := MeshInstance3D.new()
			badge.mesh = ball_mesh(0.12)
			badge.material_override = _ball_mat(Color(1.0, 0.25, 0.6), Color(0.1, 0.02, 0.2), Color(1, 1, 1))
			badge.scale = Vector3(0.16, 1, 1)
			badge.position = Vector3(f, 0.3, 0.03)
			holder.add_child(badge)
	_round(Vector3(0, 0.05, 0), Vector3(0.64, 0.1, half * 2.0 + 0.1), 0.045, _mat(Color(0.14, 0.07, 0.3), 0.8), n)
	var cols := [Color(0.98, 0.22, 0.5), Color(0.1, 0.65, 0.95), Color(1.0, 0.7, 0.12), Color(0.5, 0.25, 0.95), Color(0.12, 0.75, 0.42)]
	for tier in 2:
		var tx := -0.13 if tier == 0 else 0.12
		var ty := 0.38 if tier == 0 else 0.76
		for off in [-0.085, 0.085]:
			_tube_on([Vector3(tx + off, ty, -half), Vector3(tx + off, ty, half)], 0.016, chrome, n)
		_tube_on([Vector3(tx - 0.15, ty + 0.05, -half), Vector3(tx - 0.15, ty + 0.05, half)], 0.012, chrome, n)
		for k in 5:
			var b := MeshInstance3D.new()
			b.mesh = ball_mesh(BALL_R)
			b.material_override = _ball_mat(cols[(k + tier * 2) % 5], Color(0.06, 0.02, 0.12), Color(1, 1, 1))
			b.position = Vector3(tx, ty + 0.108, -0.64 + k * 0.32)
			b.rotation = Vector3(k * 1.3 + tier, k * 0.7, 0.4 + tier)
			n.add_child(b)
	_tube_on([Vector3(-0.325, 0.05, -half), Vector3(-0.325, 0.05, half)], 0.012, _glow(Color(0.2, 0.85, 1.0), 1.1), n)


func _vip_extras() -> void:
	# strings of warm bulbs, velvet ropes on gold posts, champagne tables, and pools of coloured light
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.74, 0.32)
	gold.metallic = 0.5
	gold.roughness = 0.3
	gold.emission_enabled = true
	gold.emission = Color(0.55, 0.32, 0.08)
	gold.emission_energy_multiplier = 0.5
	var velvet := _mat(Color(0.62, 0.02, 0.18), 0.9)
	var bulb := SphereMesh.new()
	bulb.radius = 0.034
	bulb.height = 0.068
	bulb.radial_segments = 10
	bulb.rings = 5
	for k in 4:
		var z := 1.0 - k * 3.6
		var line: Array = []
		var y := func(x: float) -> float: return 4.12 - 0.36 * (1.0 - pow(x / HALL_W, 2.0)) - 0.1 * absf(sin(x * 1.6))
		for i in 41:
			var x := lerpf(-HALL_W, HALL_W, i / 40.0)
			line.append(Vector3(x, y.call(x), z))
		_tube(line, 0.007, _mat(Color(0.05, 0.03, 0.05), 0.9))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = bulb
		mm.instance_count = 19
		for i in 19:
			var x := lerpf(-HALL_W + 0.25, HALL_W - 0.25, i / 18.0)
			mm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, y.call(x) - 0.05, z)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _glow(Color(1.0, 0.72, 0.36), 1.9)
		add_child(mi)
	# velvet ropes along both walkways
	var rx := (N_SIDE + 0.5) * PITCH + 0.24
	for sd in [-1.0, 1.0]:
		var prev := Vector3.ZERO
		for k in 9:
			var at := Vector3(sd * rx, 0.1, -0.35 - k * 1.8)
			for part in [[0.11, 0.03, 0.015], [0.018, 0.66, 0.35], [0.034, 0.05, 0.68]]:
				var pm := MeshInstance3D.new()
				var cy := CylinderMesh.new()
				cy.top_radius = part[0]
				cy.bottom_radius = part[0]
				cy.height = part[1]
				pm.mesh = cy
				pm.material_override = gold
				pm.position = at + Vector3(0, part[2], 0)
				add_child(pm)
			var ball_top := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.042
			sp.height = 0.084
			ball_top.mesh = sp
			ball_top.material_override = gold
			ball_top.position = at + Vector3(0, 0.74, 0)
			add_child(ball_top)
			if k > 0:
				var rope: Array = []
				for i in 15:
					var t := i / 14.0
					rope.append(prev.lerp(at, t) + Vector3(0, 0.66 - 0.2 * sin(PI * t), 0))
				_tube(rope, 0.024, velvet)
			prev = at
	# champagne tables in the lounge
	for x in [-1.2, 1.2]:
		for part in [[0.36, 0.03, 0.62, gold], [0.34, 0.032, 0.625, _mat(Color(0.05, 0.02, 0.05), 0.5)], [0.03, 0.6, 0.31, gold], [0.2, 0.03, 0.03, gold]]:
			var pm := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = part[0]
			cy.bottom_radius = part[0]
			cy.height = part[1]
			pm.mesh = cy
			pm.material_override = part[3]
			pm.position = Vector3(x, part[2], 6.45)
			add_child(pm)
		# ice bucket with a bottle, two glasses, a candle
		for part in [[0.09, 0.07, 0.17, 0.725, -0.1, gold], [0.036, 0.036, 0.16, 0.85, -0.1, _mat(Color(0.04, 0.2, 0.1), 0.4)], [0.013, 0.03, 0.09, 0.97, -0.1, _mat(Color(0.04, 0.2, 0.1), 0.4)], [0.017, 0.017, 0.05, 1.03, -0.1, gold],
				[0.028, 0.02, 0.08, 0.76, 0.1, _glow(Color(1.0, 0.8, 0.45), 0.6)], [0.028, 0.02, 0.08, 0.76, 0.2, _glow(Color(1.0, 0.8, 0.45), 0.6)], [0.03, 0.03, 0.05, 0.665, 0.02, _glow(Color(1.0, 0.35, 0.5), 1.2)]]:
			var pm := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = part[0]
			cy.bottom_radius = part[1]
			cy.height = part[2]
			pm.mesh = cy
			pm.material_override = part[5]
			pm.position = Vector3(x + part[4], part[3], 6.45 + (0.12 if part[4] > 0.0 else 0.0))
			add_child(pm)
	# pools of pink, violet and amber along the walls
	for k in 5:
		for sd in [-1.0, 1.0]:
			var ol := OmniLight3D.new()
			ol.position = Vector3(sd * (HALL_W - 0.7), 1.1, 3.6 - k * 4.2)
			ol.omni_range = 3.4
			ol.light_energy = 1.5
			ol.light_color = [ST["a"], ST["c"], ST["b"]][(k + int(sd > 0.0)) % 3]
			ol.light_specular = 0.2
			add_child(ol)


func _sign_text(n: Node3D, t: String, f: Font, em: float, at: Vector3, face: Color, glow: Color, edge: float) -> void:
	# a soft colored glow on the board, with solid raised letters in front of it (em = letter size in metres)
	var halo := Label3D.new()
	halo.text = t
	halo.font = f
	halo.font_size = 240
	halo.pixel_size = em / 240.0
	halo.modulate = glow.darkened(0.25)
	halo.outline_size = int(240 * edge)
	halo.outline_modulate = glow.darkened(0.35)
	halo.position = at + Vector3(0, 0, 0.045)
	halo.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	n.add_child(halo)
	var tm := TextMesh.new()
	tm.curve_step = 0.6
	tm.text = t
	tm.font = f
	tm.font_size = 120
	tm.pixel_size = em / 120.0
	tm.depth = 0.05
	var letters := MeshInstance3D.new()
	letters.mesh = tm
	letters.material_override = _glow(face, 1.0)
	letters.position = at + Vector3(0, 0, 0.1)
	n.add_child(letters)


func _build_sign(at: Vector3) -> void:
	# a proper built sign: board, neon frame, chasing bulbs, solid raised letters with a glow behind them
	var n := Node3D.new()
	n.position = at
	add_child(n)
	var bw := 7.1
	var bh := 1.78
	_round(Vector3(0, 0, -0.05), Vector3(bw, bh, 0.12), 0.055, _mat(ST["board"], 0.9), n)
	_round(Vector3(0, 0, 0.0), Vector3(bw - 0.34, bh - 0.34, 0.06), 0.028, _mat((ST["board"] as Color).lightened(0.08), 0.9), n)
	var ring := func(w: float, h: float, r: float, z: float, count: int) -> Array:
		# points spaced evenly round a rounded rectangle
		var out: Array = []
		for c in [[w * 0.5 - r, h * 0.5 - r, 0.0], [-w * 0.5 + r, h * 0.5 - r, 90.0], [-w * 0.5 + r, -h * 0.5 + r, 180.0], [w * 0.5 - r, -h * 0.5 + r, 270.0]]:
			for i in 9:
				var a := deg_to_rad(float(c[2]) + i * 90.0 / 8.0)
				out.append(Vector3(c[0] + cos(a) * r, c[1] + sin(a) * r, z))
		out.append(out[0])
		if count <= 0:
			return out
		var total := 0.0
		for i in out.size() - 1:
			total += (out[i] as Vector3).distance_to(out[i + 1])
		var even: Array = []
		for k in count:
			var want := total * k / count
			for i in out.size() - 1:
				var seg: float = (out[i] as Vector3).distance_to(out[i + 1])
				if want <= seg:
					even.append((out[i] as Vector3).lerp(out[i + 1], want / maxf(seg, 0.0001)))
					break
				want -= seg
		return even
	_tube_on(ring.call(bw - 0.36, bh - 0.36, 0.16, 0.05, 0), 0.026, _glow(ST["b"], 1.5), n)
	var spots: Array = ring.call(bw - 0.15, bh - 0.15, 0.14, 0.03, 120)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bulb := SphereMesh.new()
	bulb.radius = 0.034
	bulb.height = 0.068
	bulb.radial_segments = 12
	bulb.rings = 6
	mm.mesh = bulb
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, Transform3D(Basis(), spots[i]))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var bmat := ShaderMaterial.new()
	bmat.shader = load("res://bulbs.gdshader")
	mmi.material_override = bmat
	n.add_child(mmi)
	# lettering: "Waifu" in neon script, STRIKERS in chunky letters, "kick bowling" in Japanese underneath
	var jp: FontFile = load("res://fonts/DelaGothic-Kick.ttf")
	var a: Color = ST["a"]
	var b: Color = ST["b"]
	var em := 0.86
	var w1 := font_neon.get_string_size("Waifu", HORIZONTAL_ALIGNMENT_LEFT, -1, 200).x / 200.0 * em * 1.22
	var w2 := Pop.width("STRIKERS", 200) / 200.0 * em
	var gap := 0.1
	var fit := minf(5.05 / (w1 + gap + w2), 1.0)
	var left := -(w1 + gap + w2) * 0.5 * fit
	_sign_text(n, "Waifu", font_neon, em * 1.22 * fit, Vector3(left + w1 * 0.5 * fit, 0.2, 0.0), a.lerp(Color(1, 1, 1), 0.6), a, 0.15)
	_sign_text(n, "STRIKERS", Pop.f(), em * fit, Vector3(left + (w1 + gap + w2 * 0.5) * fit, 0.2, 0.0), Color(1.0, 0.66, 0.08), a, 0.2)
	_sign_text(n, "キックボウリング", jp, 0.38, Vector3(0.62, -0.46, 0.0), b.lerp(Color(1, 1, 1), 0.45), b, 0.16)
	for e in [-1.0, 1.0]:
		var pn := MeshInstance3D.new()
		pn.mesh = pin_mesh
		pn.material_override = pin_mat
		pn.scale = Vector3.ONE * 1.35
		pn.position = Vector3(e * 2.95, -0.02, 0.14)
		pn.rotation.z = -e * 0.22
		n.add_child(pn)


func _tube_on(pts: Array, r: float, mat: Material, parent: Node3D) -> void:
	_tube(pts, r, mat)
	var t := get_child(get_child_count() - 1)
	remove_child(t)
	parent.add_child(t)


func _palm(pos: Vector3, h: float, rot: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot
	add_child(n)
	var pot := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.2
	cy.bottom_radius = 0.14
	cy.height = 0.34
	pot.mesh = cy
	pot.material_override = _mat(Color(0.98, 0.72, 0.25), 0.8)
	pot.position.y = 0.17
	n.add_child(pot)
	_round(Vector3(0, 0.34, 0), Vector3(0.46, 0.06, 0.46), 0.03, _mat(Color(0.98, 0.72, 0.25), 0.8), n)
	var leaf := StandardMaterial3D.new()
	leaf.albedo_color = Color(1, 1, 1)
	leaf.vertex_color_use_as_albedo = true
	leaf.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	leaf.roughness = 0.9
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(13):
		var ang := TAU * k / 13.0 + 0.3 * sin(k * 2.3)
		var out := Vector3(cos(ang), 0, sin(ang))
		var side := Vector3(-sin(ang), 0, cos(ang))
		var ln := h * (0.55 + 0.25 * fmod(k * 0.37, 1.0))
		var rise := h * (0.75 if k % 2 == 0 else 0.45)
		var col := Color(0.16, 0.62, 0.36) if k % 3 else Color(0.35, 0.82, 0.42)
		var prev := []
		for i in range(9):
			var t := i / 8.0
			var c := Vector3(0, 0.36, 0) + out * ln * t + Vector3(0, rise * (1.6 * t - 1.35 * t * t), 0)
			var w := 0.085 * sin(PI * minf(t * 0.93 + 0.07, 1.0)) * (h / 0.9)
			var row := [c - side * w - Vector3(0, w * 0.35, 0), c, c + side * w - Vector3(0, w * 0.35, 0)]
			if i > 0:
				for q in range(2):
					for vx in [prev[q], row[q], row[q + 1], prev[q], row[q + 1], prev[q + 1]]:
						st.set_color(col.darkened(0.25 if q == 0 else 0.0))
						st.add_vertex(vx)
			prev = row
	st.generate_normals()
	var lm := MeshInstance3D.new()
	lm.mesh = st.commit()
	lm.material_override = leaf
	n.add_child(lm)


func _build_decor() -> void:
	var pink: Color = ST["a"]
	var cyan: Color = ST["b"]
	var violet: Color = ST["c"]
	# glowing arches marching down the hall
	for k in range(7):
		var az := 5.4 - k * 3.6
		var pts := []
		for i in range(25):
			var t := PI * i / 24.0
			# rounded-square arch hugging the walls and ceiling
			var cx := signf(cos(t)) * pow(absf(cos(t)), 0.38)
			var sy := pow(maxf(sin(t), 0.0), 0.38)
			pts.append(Vector3(cx * (HALL_W - 0.09), 0.7 + sy * (CEIL_Y - 0.85), az))
		_tube(pts, 0.075, _mat(ST["frame"], 0.7))
		var inner := pts.map(func(p: Vector3) -> Vector3: return Vector3(p.x * 0.978, p.y - 0.07, p.z + 0.05))
		_tube(inner, 0.024, _glow([pink, cyan, violet][k % 3], 1.3))
	# strings of pennants across the hall
	var cols := [Color(1, 0.3, 0.6), Color(0.25, 0.8, 1.0), Color(1.0, 0.8, 0.3), Color(0.65, 0.4, 1.0), Color(0.95, 0.95, 1.0)]
	var fm := StandardMaterial3D.new()
	fm.vertex_color_use_as_albedo = true
	fm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	fm.roughness = 1.0
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	if ST.has("vip"):
		_vip_extras()
	for k in (0 if ST.has("vip") else 2):
		var z := -0.6 - k * 3.6
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var line := []
		var y := func(x: float) -> float: return 3.98 - 0.42 * (1.0 - pow(x / HALL_W, 2.0))
		for i in range(31):
			var x := lerpf(-HALL_W, HALL_W, i / 30.0)
			line.append(Vector3(x, y.call(x), z))
		for i in range(20):
			var x0 := lerpf(-HALL_W + 0.1, HALL_W - 0.1, i / 20.0)
			var x1 := x0 + 0.33
			for v in [Vector3(x0, y.call(x0), z), Vector3(x1, y.call(x1), z), Vector3((x0 + x1) * 0.5, y.call((x0 + x1) * 0.5) - 0.36, z + 0.05)]:
				st.set_color(cols[(i + k) % 5])
				st.set_normal(Vector3(0, 0.3, 1).normalized())
				st.add_vertex(v)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = fm
		add_child(mi)
		_tube(line, 0.01, _mat(Color(0.95, 0.9, 1.0), 0.8))
	# mirror balls with coloured stage beams
	for z in ([-2.6, -7.5] if ST.has("vip") else [-2.6]):
		var db := MeshInstance3D.new()
		var ds := SphereMesh.new()
		ds.radius = 0.34
		ds.height = 0.68
		db.mesh = ds
		var dm := ShaderMaterial.new()
		dm.shader = load("res://disco.gdshader")
		db.material_override = dm
		db.position = Vector3(0, 3.9, z)
		add_child(db)
		_tube([Vector3(0, CEIL_Y, z), Vector3(0, 4.2, z)], 0.012, _mat(Color(0.8, 0.8, 0.9), 0.6))
		if z < -5.0:
			skee.in_front.append_array([db, get_child(get_child_count() - 1)])      # it hangs right in front of the skee-ball sign
	# arcade machines and palms between the wall pictures
	for k in range(5):
		for s in [-1.0, 1.0]:
			var z := 1.8 - k * 3.6
			var floor_y := 0.0 if z > 0.0 else 0.11
			var x: float = s * (HALL_W - 0.4)
			if (k + int(s > 0)) % 2 == 0:
				if k == 0:
					arcade.build_trio(x)       # the three she can walk over to
					continue
				for q in [-0.42, 0.42]:
					arcade.cabinet(arcade.KINDS[(k + int(q > 0) + int(s > 0)) % 3], Vector3(x, floor_y, z + q), -s * PI * 0.5 + s * 0.12)
			else:
				_palm(Vector3(x, floor_y, z), 1.15, k * 1.3 + s)
	# a lit arch around every pin deck
	for i in range(-N_SIDE, N_SIDE + 1):
		var ap := []
		var hw := LANE_W * 0.5 + 0.09
		for q in range(17):
			var t := PI * q / 16.0
			ap.append(Vector3(i * PITCH + cos(t) * hw, 0.74 + sin(t) * 0.3, DECK_END + 1.22))
		ap.push_front(Vector3(i * PITCH + hw, WALL_H, DECK_END + 1.22))
		ap.append(Vector3(i * PITCH - hw, WALL_H, DECK_END + 1.22))
		_tube(ap, 0.035, _glow(cyan if i % 2 == 0 else pink, 1.0))


func _room_no_shadow() -> void:
	# walls, ceiling, beams and tubes are above the light's path: don't let them shade the room
	for c in get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var bb: AABB = c.transform * c.get_aabb()
			if bb.end.y > 1.2:
				c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif c is Node3D and c.has_meta("frame"):
			for m in c.find_children("*", "MeshInstance3D", true, false):
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_ball() -> void:
	ball = RigidBody3D.new()
	ball.mass = 6.5
	var pm := PhysicsMaterial.new()
	pm.friction = 0.6      # Godot uses the lower of two frictions, so the lane segments decide the grip
	pm.bounce = 0.1
	ball.physics_material_override = pm
	ball.continuous_cd = true
	ball.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	ball.angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	ball.angular_damp = 0.01
	ball.linear_damp = 0.0
	ball.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	ball.freeze = true
	var mi := MeshInstance3D.new()
	mi.mesh = ball_mesh(BALL_R)
	mi.material_override = _ball_mat(Color(0.62, 0.03, 0.26), Color(0.07, 0.01, 0.16), Color(0.6, 0.8, 1.0))
	ball.add_child(mi)
	var cs := CollisionShape3D.new()
	var ss := SphereShape3D.new()
	ss.radius = BALL_R
	cs.shape = ss
	ball.add_child(cs)
	ball.contact_monitor = true
	ball.max_contacts_reported = 6
	ball.body_entered.connect(_ball_touched)
	ball.collision_mask = 3        # the world, and the net
	add_child(ball)
	_load_options()
	_setup_sound()
	_apply_ball()
	for n in ["kick.wav", "pins.wav", "knock.wav", "wall.wav", "chime.ogg", "zen.ogg", "perfect.wav"]:
		var ap := AudioStreamPlayer.new()
		ap.stream = load("res://snd/" + n)
		ap.max_polyphony = 3
		add_child(ap)
		snds[n.get_basename()] = ap
	if zen:
		snds["zen"].stream.loop = true
		snds["zen"].max_polyphony = 1
		_apply_ball()
		snds["zen"].play()


func _burst(amount: int, life: float, mesh: Mesh, vel: Vector2, spread: float, grav: float, colors: Array, box := Vector3.ZERO, damping := 0.0) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.emitting = false
	g.one_shot = true
	g.explosiveness = 0.95
	g.amount = amount
	g.lifetime = life
	g.visibility_aabb = AABB(Vector3(-5, -3, -5), Vector3(10, 8, 10))
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = spread
	pm.initial_velocity_min = vel.x
	pm.initial_velocity_max = vel.y
	pm.gravity = Vector3(0, grav, 0)
	pm.damping_min = damping
	pm.damping_max = damping * 1.5
	pm.particle_flag_rotate_y = true
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.angular_velocity_min = -400.0
	pm.angular_velocity_max = 400.0
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	if box != Vector3.ZERO:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = box
	var gr := Gradient.new()
	gr.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	gr.offsets = PackedFloat32Array(range(colors.size()).map(func(i: int) -> float: return float(i) / colors.size()))
	gr.colors = PackedColorArray(colors)
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	pm.color_initial_ramp = gt
	var fade_c := Curve.new()
	fade_c.add_point(Vector2(0, 1))
	fade_c.add_point(Vector2(0.7, 1))
	fade_c.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = fade_c
	pm.scale_curve = ct
	g.process_material = pm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	g.draw_pass_1 = mesh
	g.material_override = mat
	add_child(g)
	return g


func _build_effects() -> void:
	var blade := BoxMesh.new()
	blade.size = Vector3(0.006, 0.03, 0.003)
	fx_grass = _burst(70, 0.8, blade, Vector2(0.8, 3.0), 60.0, -7.0, [Color(0.3, 0.85, 0.3), Color(0.15, 0.6, 0.2), Color(0.55, 0.95, 0.4)])
	var puff := SphereMesh.new()
	puff.radius = 0.024
	puff.height = 0.048
	puff.radial_segments = 12
	puff.rings = 6
	fx_puff = _burst(16, 0.45, puff, Vector2(0.4, 1.3), 80.0, 0.3, [Color(1, 1, 1), Color(0.92, 0.95, 1.0)], Vector3.ZERO, 2.5)
	ball_fx = load("res://ball_fx.gd").new()
	ball_fx.g = self
	add_child(ball_fx)
	var paper := QuadMesh.new()
	paper.size = Vector2(0.035, 0.055)
	fx_confetti = _burst(420, 4.0, paper, Vector2(0.2, 1.4), 180.0, -0.9, [HOT, Color(0.2, 0.85, 1.0), GOLD, Color(0.65, 0.35, 1.0), Color(1, 1, 1)], Vector3(2.2, 0.5, 1.8), 0.4)
	# speed ribbon behind the ball
	trail = MeshInstance3D.new()
	trail_mesh = ImmediateMesh.new()
	trail.mesh = trail_mesh
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tm := ShaderMaterial.new()
	tm.shader = load("res://ribbon.gdshader")
	trail.material_override = tm
	ribbon_mat = tm
	_dress_fx()
	trail.custom_aabb = AABB(Vector3(-6, -2, -24), Vector3(12, 8, 34))
	add_child(trail)
	# motion blur is one screen-sized sheet drawn before the glowing things, which stay crisp on top
	blur_quad = MeshInstance3D.new()
	var bq := QuadMesh.new()
	bq.size = Vector2(2, 2)
	blur_quad.mesh = bq
	blur_quad.custom_aabb = AABB(Vector3(-500, -500, -500), Vector3(1000, 1000, 1000))
	blur_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blur_mat = ShaderMaterial.new()
	blur_mat.shader = load("res://blur.gdshader")
	blur_mat.render_priority = -100
	blur_quad.material_override = blur_mat
	blur_quad.visible = false
	add_child(blur_quad)


func _track_kick() -> void:
	# remember where her kicking leg has been, for the smear and the streaks
	if cur_anim != "roll" or not state in [State.THROW, State.ROLLING] or power < SOFT:
		return
	if state == State.THROW and foot_pts.size() > 0 and fx_clock - float(foot_pts[-1][1]) > 0.5:
		foot_pts.clear()
	if _kt() > 0.9:
		return
	var knee := _bpos("RightLeg")
	var toe := _bpos("RightFoot").lerp(_bpos("RightToeBase"), 1.35)
	swing.push_front([pose_t, knee, toe])
	if swing.size() > 40:
		swing.pop_back()
	# the streaks start with the forward swing and hand over to the ball at the strike
	if state == State.THROW and _kt() > 0.53:
		_lay(foot_pts, _bpos("RightFoot").lerp(_bpos("RightToeBase"), 0.6), 0.045)


func _lay(to: Array, p: Vector3, off: float) -> void:
	# one more point of the streak: where, when, how far apart its two strands are, and how far along it is
	if not to.is_empty():
		var gap := (to[-1][0] as Vector3).distance_to(p)
		if gap < 0.04:
			return
		trail_s += gap
	to.append([p, fx_clock, off, trail_s])


func _cut_trail() -> void:
	# a new camera shot starts with a fresh streak
	trail_pts.clear()
	foot_pts.clear()


func _soften(pts: Array) -> Array:
	# rounds the corners between the points (Chaikin), keeping both ends where they are
	if pts.size() < 3:
		return pts
	var out: Array = [pts[0]]
	for i in pts.size() - 1:
		var a: Array = pts[i]
		var b: Array = pts[i + 1]
		for t in [0.25, 0.75]:
			out.append([(a[0] as Vector3).lerp(b[0], t), lerpf(a[1], b[1], t), lerpf(a[2], b[2], t), lerpf(a[3], b[3], t)])
	out.append(pts[-1])
	return out


func _strand(pts: Array, sgn: float, wide: float, col: Color, strong: float, life: float) -> void:
	# One of the two strands. They wind slowly round the path like a cord, and the winding is fixed to the ground they
	# passed over, so nothing slides, flips or shimmers while the camera moves. Each strand turns its flat side to the eye.
	var n := pts.size()
	if n < 3:
		return
	var eye := cam.global_position
	var side := Vector3.RIGHT
	var last := Vector3.ZERO
	trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in n:
		var p: Vector3 = pts[i][0]
		var along := ((pts[mini(i + 1, n - 1)][0] as Vector3) - (pts[maxi(i - 1, 0)][0] as Vector3)).normalized()
		var flat := along.cross(Vector3.UP)
		if flat.length() > 0.25:
			side = flat.normalized()
		var turn: float = float(pts[i][3]) * 1.3
		var c := p + (side * cos(turn) + side.cross(along) * sin(turn)) * float(pts[i][2]) * sgn
		var see := (eye - c).normalized()
		var across := along.cross(see)
		# looking straight down the streak there is no "across" to speak of: lean on the sideways direction there
		across = (across + side * signf(across.dot(side) + 0.0001) * maxf(0.3 - across.length(), 0.0)).normalized()
		if last != Vector3.ZERO and across.dot(last) < 0.0:
			across = -across
		last = across
		var f := clampf(1.0 - (fx_clock - float(pts[i][1])) / life, 0.0, 1.0)
		var w := across * wide * (sqrt(f) if ball_fx.tail == null else lerpf(0.45, 1.0, f))
		var a := strong * smoothstep(0.0, 0.7, f) * smoothstep(0.5, 1.5, eye.distance_to(c))
		for sd in [1.0, -1.0]:
			trail_mesh.surface_set_color(Color(col, a))
			trail_mesh.surface_set_uv(Vector2(f, 0.5 + 0.5 * sd))
			trail_mesh.surface_set_uv2(Vector2(pts[i][3], 0.0))
			trail_mesh.surface_add_vertex(c + w * sd)
	trail_mesh.surface_end()


func _update_trail(delta: float) -> void:
	fx_clock += delta
	trail_mesh.clear_surfaces()
	var hard := smoothstep(SOFT, HARD, power)
	var life: float = lerpf(0.34, 0.24, hard) * (ball_fx.tail_long if ball_fx.tail != null else 1.0)
	var rolling := state == State.ROLLING or state == State.SETTLING
	var head := ball.get_global_transform_interpolated().origin
	if not rolling:
		trail_pts.clear()
	ball_fx.follow(head, ball.linear_velocity, state == State.ROLLING and ball.visible and head.y > 0.0 and head.z > DECK_END - 0.1, delta)
	if state == State.ROLLING and ball.visible and head.y > 0.0:
		if trail_pts.is_empty() and not foot_pts.is_empty():
			trail_s += (foot_pts[-1][0] as Vector3).distance_to(head)
		_lay(trail_pts, head, BALL_R * 0.6)
	for l in [trail_pts, foot_pts]:
		while not l.is_empty() and fx_clock - float(l[0][1]) > life:
			l.pop_front()
	# her boot's path runs straight on into the ball's: one streak from the swing to the pins
	var pts: Array = foot_pts + trail_pts
	if state == State.ROLLING and not trail_pts.is_empty() and head.y > 0.0:
		# always reaches the ball itself, not the last point laid
		var gap := (trail_pts[-1][0] as Vector3).distance_to(head)
		if gap > 0.002:
			pts.append([head, fx_clock, BALL_R * 0.6, trail_s + gap])
	if pts.size() < 3:
		return
	pts = _soften(_soften(pts))
	if ball_fx.tail != null:
		# a special ball brings its own tail instead of the streaks
		for p in pts:
			p[2] = 0.0
		_strand(pts, 1.0, BALL_R * ball_fx.tail_wide, Color(1, 1, 1), 1.0 if power >= SOFT else 0.5, life)
		return
	if power < SOFT:
		# just a faint glow behind a slow ball
		for p in pts:
			p[2] = 0.0
		_strand(pts, 1.0, BALL_R * 1.1, Color(0.13, 0.9, 0.75), 0.22, life)
		return
	var sc: Array = shop.colors("streak")
	var wide := lerpf(0.035, 0.066, hard)
	var strong := lerpf(0.4, 0.85, hard)
	_strand(pts, 1.0, wide, sc[0], strong, life)
	_strand(pts, -1.0, wide, sc[1], strong, life)


func _update_blur() -> void:
	var lv: float = [0.0, 0.5, 1.0][blur_level] * (0.5 if zen else 1.0)
	var hard := smoothstep(SOFT, HARD, power)
	var drift := Vector3.ZERO
	var leg := 0.0
	var body := Vector4.ZERO
	if lv > 0.0 and state in [State.THROW, State.ROLLING] and power >= SOFT:
		if side_cam:
			drift = Vector3(0, 0, 0.34)
		elif state == State.THROW:
			# rushing forward behind her: the edges of the picture stretch
			drift = Vector3(0, 0, 0.022 * run_v * hard) if cur_anim == "run" else Vector3(0, 0, 0.08 * hard)
		elif roll_cam <= 1:
			drift = Vector3(0, 0, absf(ball.linear_velocity.z) * 0.021 * (0.25 if roll_cam == 0 else 1.0))
		if cur_anim == "roll" and _kt() > 0.5 and _kt() < 0.95 and swing.size() > 3 and hard > 0.2:
			leg = 0.4 * hard * minf(1.0, lv * 1.4) * (1.0 - smoothstep(0.84, 0.95, _kt()))
		if bowler.visible:
			var h := _char_pos()
			body = Vector4(h.x, 0, h.z, 0.72 if side_cam else 0.6)
	if body == Vector4.ZERO and bowler.visible:
		var hp := _char_pos()
		body = Vector4(hp.x, 0, hp.z, 0.6)
	# at the machines the room is what they are looking at, so it comes into focus
	focus_amt = move_toward(focus_amt, 0.0 if state == State.ARCADE or (skee.on and state >= State.THROW) else (0.3 if skee.on else 1.0), get_process_delta_time() * 2.0)
	var on_card := card_root != null and card_root.visible
	var focus := 0.0 if on_card else focus_amt
	blur_quad.visible = (drift != Vector3.ZERO or leg > 0.0 or focus > 0.0) and not on_card
	if not blur_quad.visible:
		return
	blur_mat.set_shader_parameter("soft", [0.0, 6.5, 11.0][focus_level] * focus)
	blur_mat.set_shader_parameter("dim", 0.38 * focus)
	blur_mat.set_shader_parameter("drift", drift * lv)
	blur_mat.set_shader_parameter("body", body)
	var bp := ball.get_global_transform_interpolated().origin
	blur_mat.set_shader_parameter("ball", Vector4(bp.x, bp.y, bp.z, BALL_R))
	blur_mat.set_shader_parameter("leg", leg)
	if leg > 0.0:
		blur_mat.set_shader_parameter("knee", swing[0][1])
		blur_mat.set_shader_parameter("toe", swing[0][2])
		var size := get_viewport().get_visible_rect().size
		var out := PackedVector4Array()
		var k := 0
		for i in 12:
			var t: float = float(swing[0][0]) - 0.095 * i / 11.0
			while k < swing.size() - 2 and float(swing[k + 1][0]) > t:
				k += 1
			var f := clampf((float(swing[k][0]) - t) / maxf(float(swing[k][0]) - float(swing[k + 1][0]), 0.0001), 0.0, 1.0)
			var a := cam.unproject_position((swing[k][1] as Vector3).lerp(swing[k + 1][1], f)) / size
			var b := cam.unproject_position((swing[k][2] as Vector3).lerp(swing[k + 1][2], f)) / size
			out.append(Vector4(a.x, a.y, b.x, b.y))
		blur_mat.set_shader_parameter("swing", out)


func _sfx(n: String, db := 0.0, pitch := 1.0) -> void:
	var ap: AudioStreamPlayer = snds.get(n)
	if ap != null:
		if zen and n != "chime":
			db -= 9.0
		ap.volume_db = db
		ap.pitch_scale = pitch
		ap.play()


func _setup_sound() -> void:
	# everything goes through a gentle roll-off of the harsh top end and a limiter, so nothing can ever stab
	while AudioServer.get_bus_effect_count(0) > 0:
		AudioServer.remove_bus_effect(0, 0)
	var sh := AudioEffectHighShelfFilter.new()
	sh.cutoff_hz = 3000.0
	sh.gain = 0.5
	AudioServer.add_bus_effect(0, sh)
	var li := AudioEffectHardLimiter.new()
	li.ceiling_db = -2.0
	AudioServer.add_bus_effect(0, li)


func _apply_ball() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(sound_vol * sound_vol, 0.00001)))
	AudioServer.set_bus_mute(0, sound_vol < 0.01)
	phys.apply(ball)
	if cage != null:
		cage.refresh()
	if zen and snds.has("zen"):
		snds["zen"].volume_db = linear_to_db(maxf(zen_music, 0.0001)) - 2.0


func _set_fullscreen(on: bool) -> void:
	fullscreen = on
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	if full_button != null:
		full_button.text = "ON" if on else "OFF"


func _load_options() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://settings.cfg") == OK:
		var pp: Variant = cf.get_value("props", "places", {})
		if pp is Dictionary:
			for k in pp:
				if pp[k] is Array and pp[k].size() == 4:
					prop_places[k] = pp[k]
		sound_vol = clampf(float(cf.get_value("sound", "all", sound_vol)), 0.0, 1.0)
		zen_music = clampf(float(cf.get_value("sound", "zen", zen_music)), 0.0, 1.0)
		party_off = Array(cf.get_value("play", "party_off", []))
		blur_level = clampi(int(cf.get_value("screen", "blur", 2)), 0, 2)
		focus_level = clampi(int(cf.get_value("screen", "focus", 1)), 0, 2)
		ragdoll_on = bool(cf.get_value("play", "ragdoll", true))
		if bool(cf.get_value("screen", "full", false)) != fullscreen:
			_set_fullscreen(not fullscreen)


func _save_options() -> void:
	var cf := ConfigFile.new()
	cf.load("user://settings.cfg")
	cf.set_value("look", "color", color_amt)
	cf.set_value("screen", "full", fullscreen)
	cf.set_value("play", "ragdoll", ragdoll_on)
	cf.set_value("screen", "blur", blur_level)
	cf.set_value("screen", "focus", focus_level)
	cf.set_value("play", "party_off", party_off)
	cf.set_value("sound", "zen", zen_music)
	cf.set_value("sound", "all", sound_vol)
	cf.set_value("players", "hidden", hidden_chars)
	cf.set_value("props", "places", prop_places)
	cf.save("user://settings.cfg")


func _squash_ball(delta: float) -> void:
	# cartoon squash and stretch: flattens as it lands, then springs back
	var mi := ball.get_child(0) as MeshInstance3D
	var steps := clampi(int(ceil(delta / 0.006)), 1, 8)
	for i in steps:
		var dt := delta / steps
		squash_v += (-squash * 900.0 - squash_v * 26.0) * dt
		squash += squash_v * dt
	squash = clampf(squash, -0.32, 0.2)
	var sy := 1.0 + squash
	var sx := 1.0 / sqrt(sy)
	var b := ball.global_transform.basis.orthonormalized()
	mi.basis = b.inverse() * Basis.from_scale(Vector3(sx, sy, sx)) * b
	mi.position = b.inverse() * Vector3(0, minf(squash, 0.0) * BALL_R, 0)


func _ball_touched(body: Node) -> void:
	if state != State.ROLLING and state != State.SETTLING:
		return
	if body.has_meta("net"):
		cage.rattle(ball.global_position, ball.linear_velocity.length())
		return
	if skee.on:
		# tubs, boards and wire: a knock for each good hit
		if ball.global_position.z < skee.START_Z - 0.5 and skee.got < 0 and Time.get_ticks_msec() - last_knock > 80:
			last_knock = Time.get_ticks_msec()
			_sfx("knock", lerpf(-20.0, -5.0, clampf(ball.linear_velocity.length() / 7.0, 0.0, 1.0)), randf_range(0.7, 1.0))
		return
	var v := ball.linear_velocity.length()
	if body in pins:
		if not pins_hit:
			pins_hit = true
			hit_at = roll_time
			_rumble(0.6, 0.9, 0.35)
			shake = clampf(v / 11.0, 0.3, 1.0)
			ball_fx.strike(ball.global_position)
			_sfx("pins", lerpf(-9.0, 1.0, clampf(v / 9.0, 0.0, 1.0)), randf_range(0.93, 1.03))
		else:
			# pins bumping about: only real hits, and never a rattle of them
			if v > 0.6 and Time.get_ticks_msec() - last_knock > 90:
				last_knock = Time.get_ticks_msec()
				_sfx("knock", lerpf(-20.0, -9.0, clampf(v / 8.0, 0.0, 1.0)), randf_range(0.82, 1.1))
	elif body is StaticBody3D and absf(ball.global_position.x) > LANE_W * 0.5 - BALL_R - 0.05:
		_sfx("wall", -4.0, randf_range(0.95, 1.1))


func _build_bowler() -> void:
	# decided here and nowhere else, so the first girl on the page gets her own look too
	realistic = bool(CHAR_INFO.get(CHARS[char_index], CHAR_INFO["alley"])["realistic"])
	if bowler != null:
		bowler.queue_free()
		anims.clear()
		blend_from.clear()
		blend_t = 1.0
		root_off = Vector3.ZERO
		cur_anim = "roll"
	bowler = Node3D.new()
	bowler.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # animated per rendered frame
	bowler.position = _stance()
	add_child(bowler)
	hand = Node3D.new()
	hand.top_level = true
	bowler.add_child(hand)
	model_root = Node3D.new()
	bowler.add_child(model_root)
	built_char = char_index
	var info: Dictionary = CHAR_INFO.get(CHARS[char_index], CHAR_INFO["alley"])
	_dress()
	model = _get_model(CHARS[char_index], "player")
	if model == null:
		model = _get_model("alley", "player")      # a broken pack never stops the game
	model_root.add_child(model)
	# Meshy / Mixamo exports face +Z; the lane runs down -Z
	model_root.rotation.y = PI
	var top := 0.0
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = m.global_transform * m.get_aabb()
		top = maxf(top, a.end.y)
		var tex: Texture2D = null
		var old: Material = m.mesh.surface_get_material(0)
		if old is BaseMaterial3D:
			tex = old.albedo_texture
		# high-detail skinned mesh, if one has been built for this character (same skeleton, same skin)
		var hd_mesh := "res://characters/%s_hd_mesh.res" % CHARS[char_index]
		if ResourceLoader.exists(hd_mesh):
			m.mesh = load(hd_mesh)
			m.material_override = load("res://characters/%s_hd_mat.tres" % CHARS[char_index])
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			m.extra_cull_margin = 3.0
			continue
		var mk := "%s/%s" % [CHARS[char_index], m.name]
		if not smooth_cache.has(mk):
			# the built-in player has a hand-finished copy with cleaned-up hair; other models are smoothed as they load
			var done := "res://characters/%s_smooth.res" % CHARS[char_index]
			var own: bool = model_cache.get(CHARS[char_index] + "_player") != null
			smooth_cache[mk] = load(done) if not own and ResourceLoader.exists(done) else _smooth_mesh(m.mesh)
		m.mesh = smooth_cache[mk]
		var mat := ShaderMaterial.new()
		if realistic:
			mat.shader = load("res://real.gdshader")
			mat.set_shader_parameter("albedo_tex", tex)
			# Meshy exports name the maps <name>_0 colour, _1 normal, _2 roughness, _3 metal
			if tex != null and tex.resource_path.ends_with("_0.png"):
				for pair in [["rough_tex", "_2.png"], ["metal_tex", "_3.png"]]:
					var tp := tex.resource_path.replace("_0.png", pair[1])
					if ResourceLoader.exists(tp):
						mat.set_shader_parameter(pair[0], load(tp))
		else:
			mat.shader = load("res://toon.gdshader")
			mat.set_shader_parameter("albedo_tex", tex)
			var mask := "res://characters/%s_mask.png" % CHARS[char_index]
			if ResourceLoader.exists(mask) and tex != null and tex.resource_path.begins_with("res://"):
				mat.set_shader_parameter("mask_tex", load(mask))
			var ink := ShaderMaterial.new()
			ink.shader = load("res://outline.gdshader")
			ink.set_shader_parameter("albedo_tex", tex)
			mat.next_pass = ink
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		m.extra_cull_margin = 3.0
	led.wear(model, CHARS[char_index], CHARS[char_index] + "_player", func(q: MeshInstance3D) -> Texture2D: return (q.material_override as ShaderMaterial).get_shader_parameter("albedo_tex"))
	if top > 0.01:
		model_root.scale = Vector3.ONE * (CHAR_HEIGHT / top)
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	for n in skel.get_bone_count():
		var bn := skel.get_bone_name(n)
		if bn.ends_with("Hips"):
			bone_prefix = bn.substr(0, bn.length() - 4)
	anims.clear()
	for k in ANIMS:
		_setup_retarget(k, ANIMS[k])
	party = PARTIES.keys()
	party_names.clear()
	for pn in PARTIES:
		party_names[pn] = PARTIES[pn][0]
	for f in _party_files():
		if _party_clip(f) != null:
			var pk := "party%d" % party.size()
			_setup_retarget(pk, f)
			party.append(pk)
			var nice: String = str(f).get_file().get_basename().replace("_", " ").left(22)
			while nice in party_names.values():
				nice += " 2"
			party_names[pk] = nice
	_setup_hair()
	_measure_hips()
	anim_len = anims["roll"]["len"]
	# find where her boot is at the strike so the run-up always lands on the ball
	var home := bowler.global_position
	kick_sets.clear()
	for kk in ["tap", "roll"]:
		cur_anim = kk
		k_in = KICKS[kk][0]
		t_hit = KICKS[kk][1]
		_apply_pose(t_hit)
		kick_off = _bpos("RightFoot").lerp(_bpos("RightToeBase"), 0.6) - home
		kick_off.y = 0.0
		roll_h = []
		for i in range(int(anims[kk]["len"] * 60.0) + 1):
			_apply_pose(i / 60.0)
			roll_h.append(_flat(_char_pos() - home))
		kick_hk = roll_h[int(k_in * 60.0)]
		kick_dir = ((roll_h[int(k_in * 60.0) + 5] as Vector3) - (roll_h[int(k_in * 60.0) - 2] as Vector3)).normalized()
		if kk == "roll":
			# come in on a slight diagonal, so she doesn't stand between the camera and the ball
			kick_dir = Vector3(0.285, 0, -0.9585)
		kick_h0 = kick_hk - kick_dir * RUN_D
		kick_sets[kk] = {"off": kick_off, "h": roll_h, "hk": kick_hk, "dir": kick_dir, "h0": kick_h0, "clip": anims[kk]}
	_use_kick("roll")
	for k in anims:
		cur_anim = k
		_apply_pose(0.0)
		anims[k]["h0"] = _flat(_char_pos() - home)
	_learn_fingers()
	cur_anim = "idle"
	anim_len = anims["idle"]["len"]
	_apply_pose(0.0)
	bowler.position = _stance() + _root_for("idle")


func _ball_look(cols: Array, finish := 0) -> ShaderMaterial:
	# panels, lines, shine and the light panels; nothing given = the player's own ball
	var c: Array = cols.map(func(x: Variant) -> Color: return Color(x))
	if c.is_empty():
		c = CHAR_INFO.get(CHARS[char_index], CHAR_INFO["alley"])["ball"]
	var m := _ball_mat(c[0], c[1], c[2], finish)
	if c.size() > 3:
		m.set_shader_parameter("base", c[3])
	return m


func _paint_pins(m: ShaderMaterial, cols: Array) -> void:
	# body, panels, stripe, crown. A character pack can bring its own; an unlocked set goes on top of that
	var pc: Array = cols.map(func(x: Variant) -> Color: return Color(x))
	if pc.is_empty():
		pc = CHAR_INFO.get(CHARS[char_index], CHAR_INFO["alley"]).get("pins", [])
	m.set_shader_parameter("recolor", 1.0 if pc.size() == 4 else 0.0)
	for q in pc.size():
		m.set_shader_parameter(["body", "panels", "stripe", "crown"][q], pc[q])


func _dress_fx() -> void:
	if ball_fx == null:
		return
	var c: Array = shop.colors_of("ball", skee.ball_id())
	ball_fx.setup(skee.ball_id(), c[0] if not c.is_empty() else CHAR_INFO.get(CHARS[char_index], CHAR_INFO["alley"])["ball"][0])
	trail.material_override = ball_fx.tail if ball_fx.tail != null else ribbon_mat


func _dress() -> void:
	_dress_fx()
	# put the chosen ball and pins on the lane
	if ball != null:
		(ball.get_child(0) as MeshInstance3D).material_override = _ball_look(shop.colors_of("ball", skee.ball_id()), shop.item("ball", skee.ball_id())[4])
		_apply_ball()
	if pin_mat != null:
		_paint_pins(pin_mat, shop.colors("pin"))
	if locker != null:
		locker.dress()
	if kick_panel != null:
		var c: Array = shop.colors_of("ball", skee.ball_id())
		kick_panel.ball_base = c[3] if c.size() > 3 else Color(1, 1, 1)
		kick_panel.ball_col = c[0] if not c.is_empty() else CHAR_INFO.get(CHARS[char_index], CHAR_INFO["alley"])["ball"][0]


func _use_kick(k: String) -> void:
	# soft shots use the gentle tap, everything else the big kick; the rest of the game just sees "roll"
	var d: Dictionary = kick_sets[k]
	k_in = KICKS[k][0]
	t_hit = KICKS[k][1]
	kick_off = d["off"]
	roll_h = d["h"]
	kick_hk = d["hk"]
	kick_dir = d["dir"]
	kick_h0 = d["h0"]
	anims["roll"] = d["clip"]


func _kt() -> float:
	# time in the kick, counted so that the boot meets the ball at 0.72 whichever clip is playing
	return pose_t - t_hit + 0.72


func _party_dir() -> String:
	return "" if _models_dir() == "" else _models_dir().path_join("celebrations")


func _party_files() -> Array:
	var out: Array = []
	if _party_dir() != "" and DirAccess.dir_exists_absolute(_party_dir()):
		for f in DirAccess.get_files_at(_party_dir()):
			if f.get_extension().to_lower() in ["fbx", "glb"]:
				out.append(_party_dir().path_join(f))
	out.sort()
	return out


func _party_clip(path: String) -> Node3D:
	# a celebration file, checked and stripped down to its bones; null if the game can't use it
	if not party_cache.has(path):
		party_cache[path] = null
		var n := _load_external(path)
		if n != null:
			var good := false
			for k in n.find_children("*", "Skeleton3D", true, false):
				for b in k.get_bone_count():
					good = good or k.get_bone_name(b).ends_with("Hips")
			if good and not n.find_children("*", "AnimationPlayer", true, false).is_empty() and _long_clip(n) != "":
				for m in n.find_children("*", "MeshInstance3D", true, false):
					m.get_parent().remove_child(m)
					m.free()
				party_cache[path] = n
			else:
				n.free()
	return party_cache[path]


func _long_clip(n: Node3D) -> String:
	var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	var best := ""
	var long := 0.4
	for an in ap.get_animation_list():
		if an != "RESET" and ap.get_animation(an).length > long:
			best = an
			long = ap.get_animation(an).length
	return best


func _models_dir() -> String:
	# drop-in folder: next to the game on desktop, in the save folder when run from the editor
	if OS.has_feature("web"):
		return ""
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("user://models")
	return OS.get_executable_path().get_base_dir().path_join("models")


func _prepare_models_dir() -> void:
	var dir := _models_dir()
	if dir == "" or DirAccess.dir_exists_absolute(dir):
		return
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		return
	var f := FileAccess.open(dir.path_join("HOW TO SWAP MODELS.txt"), FileAccess.WRITE)
	if f == null:
		return
	var t := "Drop your own 3D models in this folder. No rebuild needed.\r\n\r\n"
	for c in CHARS:
		t += "%s_player.fbx   the girl who plays (rigged, Mixamo bones)\r\n%s_locker.glb   her locker room pose (no rig needed)\r\n\r\n" % [c, c]
	t += ".fbx and .glb both work for either one. Textures must be inside the file.\r\n"
	t += "Then press SETTINGS > RELOAD MODELS in the game, or restart it.\r\n"
	t += "Take a file out of the folder to go back to the built-in model.\r\n"
	f.store_string(t)


func _packs_dir() -> String:
	if OS.has_feature("web"):
		return ""
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("user://packs")
	return OS.get_executable_path().get_base_dir().path_join("packs")


func _disp(c: String) -> String:
	return str((CHAR_INFO.get(c, {}) as Dictionary).get("name", c.capitalize()))


func _scan_packs() -> void:
	# A character pack is one .zip: player.fbx or .glb (rigged), locker.glb or .fbx, gallery/ pictures, pack.json (name, ball colours).
	var dir := _packs_dir()
	if dir == "":
		return
	if not DirAccess.dir_exists_absolute(dir):
		if DirAccess.make_dir_recursive_absolute(dir) != OK:
			return
		var f := FileAccess.open(dir.path_join("HOW TO MAKE A PACK.txt"), FileAccess.WRITE)
		if f != null:
			f.store_string("One character = one .zip file in this folder. Inside the zip:\r\n\r\nplayer.fbx    the girl who plays (Mixamo-style rig, textures inside). Needed.\r\nlocker.glb    her locker room pose. Optional. For more poses add locker2.glb, locker3.glb and so on, up to 8.\r\nprop1.glb     a 3D object that sits beside her in the locker room. Optional, up to prop6.glb. Animations play by themselves.\r\ngallery/      her gallery pictures (png, jpg, webp). Optional.\r\npack.json     her name, ball colours and pin colours. Optional, for example:\r\n\r\n{\"name\": \"Rei\", \"ball\": [\"#0a38b3\", \"#030414\", \"#8cd9ff\"], \"pins\": [\"#ffffff\", \"#0a38b3\", \"#8cd9ff\", \"#e69e12\"]}\r\n\r\nball: panels, lines, shine.  pins: body, panels, stripe, crown.\r\n\r\n.fbx and .glb both work for either model. Restart the game after adding a zip, or use SETTINGS > ADD PACK.\r\n")
			f.close()
	var files := Array(DirAccess.get_files_at(dir)).filter(func(n: String) -> bool: return n.get_extension().to_lower() == "zip")
	files.sort()
	for n in files:
		var had := packs.size()
		var err := _add_pack(dir.path_join(n))
		if packs.size() > had:
			pack_files[packs.keys()[-1]] = dir.path_join(n)
		if err != "":
			pack_note += "%s: %s  " % [n, err]
	# tidy up copies left by packs that were removed or replaced
	var keep := packs.values().map(func(p: String) -> String: return p.get_file())
	for old in DirAccess.get_directories_at("user://pack_cache"):
		if old in keep:
			continue
		for sub in ["/gallery", ""]:
			var at: String = "user://pack_cache/" + old + sub
			for f in DirAccess.get_files_at(at):
				DirAccess.remove_absolute(at + "/" + f)
			DirAccess.remove_absolute(at)


func _add_pack(path: String) -> String:
	# returns "" when the pack was added, otherwise what is wrong with it
	var id := ""
	for ch in path.get_file().get_basename().to_lower():
		if ch in "abcdefghijklmnopqrstuvwxyz0123456789_":
			id += ch
	if id == "":
		return "the file name needs some letters in it."
	if CHARS.has(id) or all_chars.has(id):
		return "there is already a character called %s." % id
	var out := "user://pack_cache/%s_%d_%d" % [id, FileAccess.get_modified_time(path), FileAccess.get_size(path) if FileAccess.file_exists(path) else 0]
	if not FileAccess.file_exists(out + "/ok"):
		var z := ZIPReader.new()
		if z.open(path) != OK:
			return "this isn't a readable zip."
		var got := false
		DirAccess.make_dir_recursive_absolute(out + "/gallery")
		for inner in z.get_files():
			# only known files are taken, by bare name, so a pack can't write anywhere else or run anything
			var base: String = inner.get_file().to_lower()
			var ext := base.get_extension()
			var dst := ""
			if (base.get_basename().begins_with("prop") and base.get_basename().length() == 5 and base.get_basename()[4] in "123456") and ext in ["glb", "fbx"]:
				dst = base
			elif (base.get_basename() in ["player", "locker"] or (base.get_basename().begins_with("locker") and base.get_basename().length() == 7 and base.get_basename()[6] in "2345678")) and ext in ["glb", "fbx"]:
				dst = base
				got = got or base.begins_with("player")
			elif base == "pack.json":
				dst = base
			elif (base.begins_with("face_") or base in ["glow_player.png", "glow_locker.png"]) and ext == "png":
				dst = base.validate_filename()
			elif inner.to_lower().contains("gallery/") and ext in ["png", "jpg", "jpeg", "webp"]:
				dst = "gallery/" + base.validate_filename()
			if dst == "":
				continue
			var w := FileAccess.open(out.path_join(dst), FileAccess.WRITE)
			if w == null:
				z.close()
				return "couldn't be unpacked (disk full?)."
			w.store_buffer(z.read_file(inner))
			w.close()
		z.close()
		if not got:
			return "there is no player.fbx or player.glb inside."
		var okf := FileAccess.open(out + "/ok", FileAccess.WRITE)
		if okf != null:
			okf.store_string("1")
			okf.close()
	var info := {"realistic": false, "ball": [Color(0.55, 0.12, 0.75), Color(0.05, 0.01, 0.1), Color(1.0, 0.75, 0.95)], "locker": Color(0.6, 0.3, 0.7)}
	if FileAccess.file_exists(out + "/pack.json"):
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(out + "/pack.json"))
		if j is Dictionary:
			if j.get("name") is String and str(j["name"]).strip_edges() != "":
				info["name"] = str(j["name"]).strip_edges().left(14)
			if j.get("ball") is Array:
				for i in mini(3, (j["ball"] as Array).size()):
					info["ball"][i] = Color.from_string(str(j["ball"][i]), info["ball"][i])
			info["face"] = str(j.get("face", ""))
			if j.get("look") is Dictionary:
				info["look"] = j["look"]
			if j.get("skin") is String:
				info["skin"] = Color.from_string(j["skin"], Color.BLACK)
			if j.get("glow") is String:
				info["glow"] = Color.from_string(j["glow"], Color.BLACK)
			if j.get("face_fit") is Array:
				info["face_fit"] = (j["face_fit"] as Array).map(func(q: Variant) -> float: return float(q))
			if j.get("face_colors") is Array:
				info["face_colors"] = (j["face_colors"] as Array).slice(0, 3).map(func(q: Variant) -> Color: return Color.from_string(str(q), Color("4fd0ff")))
			if j.get("pins") is Array and (j["pins"] as Array).size() == 4:
				var stock := [Color("eeedf2"), Color("f20861"), Color("0a99ba"), Color("e69e12")]
				info["pins"] = range(4).map(func(q: int) -> Color: return Color.from_string(str(j["pins"][q]), stock[q]))
	CHAR_INFO[id] = info
	CHARS.append(id)
	packs[id] = out
	return ""


func _pack_row(vb: VBoxContainer, c: String) -> void:
	# one line per installed girl. REMOVE asks first, on the same line, so it works with a controller too
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)
	var lab := Label.new()
	lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lab.add_theme_font_size_override("font_size", 24)
	row.add_child(lab)
	var no := _btn("KEEP HER", 20, Color(0.36, 0.12, 0.72))
	var yes := _btn("YES, REMOVE", 20, Color(0.78, 0.08, 0.31))
	var rem := _btn("REMOVE", 20, Color(0.36, 0.12, 0.72))
	for b in [no, yes, rem]:
		row.add_child(b)
	var ask := func(on: bool) -> void:
		lab.text = "Remove %s? Are you sure?" % _disp(c) if on else "      %s" % _disp(c)
		lab.add_theme_color_override("font_color", Pop.YELLOW if on else Color.WHITE)
		rem.visible = not on
		no.visible = on
		yes.visible = on
		if use_pad and settings_open:
			(no if on else rem).grab_focus()
	rem.pressed.connect(func() -> void: ask.call(true))
	no.pressed.connect(func() -> void: ask.call(false))
	yes.pressed.connect(func() -> void:
		if not _remove_pack(c):
			ask.call(false))
	ask.call(false)


func _remove_pack(c: String) -> bool:
	# her .zip goes to the Recycle Bin, never straight to deleted; the unpacked copy is tidied up by the next scan
	var path: String = pack_files.get(c, "")
	if path == "" or path.get_extension().to_lower() != "zip" or path.get_base_dir().simplify_path() != _packs_dir().simplify_path() or not FileAccess.file_exists(path):
		settings_status.text = "Her pack file isn't in the packs folder any more. Restart the game and she'll be gone."
		return false
	if OS.move_to_trash(path) != OK or FileAccess.file_exists(path):
		settings_status.text = "%s couldn't be removed. Close anything that is using %s and try again." % [_disp(c), path.get_file()]
		return false
	hidden_chars.erase(c)
	_save_options()
	get_tree().reload_current_scene()
	return true


func _pack_chosen(src: String) -> void:
	# check it first, then copy it into the packs folder and restart the page with her on it
	var dst := _packs_dir().path_join(src.get_file())
	var err := _add_pack(src)
	if err != "":
		settings_status.text = "%s: %s" % [src.get_file(), err]
		return
	var id: String = CHARS[-1]
	var probe := _get_model(id, "player")
	if probe == null:
		settings_status.text = model_note
		CHARS.erase(id)
		CHAR_INFO.erase(id)
		packs.erase(id)
		model_cache.erase(id + "_player")
		model_note = ""
		return
	probe.free()
	if src.simplify_path() != dst.simplify_path() and DirAccess.copy_absolute(src, dst) != OK:
		settings_status.text = "She loads fine, but the pack couldn't be copied into the packs folder."
		return
	get_tree().reload_current_scene()


func _exit_tree() -> void:
	for k in model_cache:
		if model_cache[k] != null and is_instance_valid(model_cache[k]):
			model_cache[k].free()
	model_cache.clear()
	for k in party_cache:
		if party_cache[k] != null and is_instance_valid(party_cache[k]):
			party_cache[k].free()
	party_cache.clear()


func _load_external(path: String) -> Node3D:
	var doc: GLTFDocument = FBXDocument.new() if path.get_extension().to_lower() == "fbx" else GLTFDocument.new()
	var st: GLTFState = FBXState.new() if doc is FBXDocument else GLTFState.new()
	if doc.append_from_file(path, st) != OK:
		return null
	return doc.generate_scene(st) as Node3D


func _get_model(c: String, kind: String) -> Node3D:
	# kind: "player" (rigged bowler) or "locker" (posed figure). A file in the models folder wins over the built-in one.
	var key := c + "_" + kind
	if not model_cache.has(key):
		model_cache[key] = null
		var found := _find_model(c, kind)
		var tries: Array = [found] if found != "" else []
		for path in tries:
			if not FileAccess.file_exists(path):
				continue
			var label: String = "%s's %s" % [_disp(c), path.get_file()] if path.begins_with("user://pack_cache") else path.get_file()
			var n := _load_external(path)
			if n == null:
				model_note += "%s could not be read. " % label
			elif n.find_children("*", "MeshInstance3D", true, false).is_empty():
				model_note += "%s has no 3D mesh in it. " % label
				n.free()
			elif kind == "player" and not _rig_ok(n):
				model_note += "%s has no Mixamo-style rig, so it can't be used. " % label
				n.free()
			else:
				if not path.begins_with("user://pack_cache"):
					model_note += "Using %s. " % label
				model_cache[key] = n
				break
	if model_cache[key] != null:
		return (model_cache[key] as Node3D).duplicate()
	var res := ("res://characters/%s.fbx" % c) if kind == "player" else ("res://cards/%s_card.glb" % c)
	if ResourceLoader.exists(res):
		return load(res).instantiate()
	return _stand_in(c) if kind == "locker" else null


func _stand_in(c: String) -> Node3D:
	# no locker-room figure yet: the player model takes its place, in a natural stance (see portrait.gd)
	var n := _get_model(c, "player")
	if n != null:
		n.set_meta("stand_in", true)
	return n


func _rig_ok(n: Node3D) -> bool:
	for k in n.find_children("*", "Skeleton3D", true, false):
		var got := 0
		for b in k.get_bone_count():
			for want in ["Hips", "Spine2", "Neck", "RightFoot", "RightToeBase", "LeftUpLeg"]:
				if k.get_bone_name(b).ends_with(want):
					got += 1
					break
		if got >= 6:
			return true
	return false


func _reload_models() -> void:
	for k in model_cache:
		if model_cache[k] != null:
			model_cache[k].free()
	model_cache.clear()
	smooth_cache.clear()
	model_note = ""
	_build_cards()
	_build_bowler()
	bowler.visible = false
	for c in CHARS:
		if c != CHARS[char_index]:
			var t := _get_model(c, "player")      # check every file now so problems show up here
			if t != null:
				t.free()
	_show_card(char_index, false)
	settings_status.text = model_note if model_note != "" else "No files in the models folder - using the built-in models."


func _setup_hair() -> void:
	# loose bone chains under the head (pigtails, long hair) swing on their own springs. They hold their styled shape,
	# sway softly, and rest on the shoulders, back and chest instead of cutting through them
	var sim: SpringBoneSimulator3D = null
	var head := _bone("Head")
	var unit := absf((skel.get_bone_global_rest(head).origin - skel.get_bone_global_rest(_bone("Hips")).origin).length()) / 0.62
	for b in skel.get_bone_count():
		if skel.get_bone_parent(b) != head or not skel.get_bone_name(b).trim_prefix(bone_prefix).begins_with("Bone_"):
			continue
		var tip := b
		while not skel.get_bone_children(tip).is_empty():
			tip = skel.get_bone_children(tip)[0]
		if tip == b:
			continue
		if sim == null:
			sim = SpringBoneSimulator3D.new()
			skel.add_child(sim)
			for c in [["LeftArm", "LeftForeArm", 0.066], ["RightArm", "RightForeArm", 0.066], ["LeftShoulder", "LeftArm", 0.07], ["RightShoulder", "RightArm", 0.07], ["Spine1", "Spine2", 0.13], ["Spine2", "Neck", 0.125], ["Neck", "Head", 0.06]]:
				var from := _bone(c[0])
				var to := _bone(c[1])
				if from < 0 or to < 0:
					continue
				var cap := SpringBoneCollisionCapsule3D.new()
				sim.add_child(cap)
				cap.bone = from
				var rest := skel.get_bone_global_rest(from)
				var away: Vector3 = rest.basis.orthonormalized().inverse() * (skel.get_bone_global_rest(to).origin - rest.origin)
				var r: float = c[2] * unit
				cap.radius = r
				cap.height = away.length() + r * 2.0
				cap.position_offset = away * 0.5
				if away.length() > 0.0001:
					cap.rotation_offset = Quaternion(Vector3.UP, away.normalized())
		var i := sim.get_setting_count()
		sim.set_setting_count(i + 1)
		sim.set_root_bone(i, b)
		sim.set_end_bone(i, tip)
		sim.set_stiffness(i, 5.0)
		sim.set_drag(i, 0.55)
		sim.set_gravity(i, 0.25)
		sim.set_radius(i, 0.028 * unit)
		sim.set_enable_all_child_collisions(i, true)


func _smooth_mesh(src: Mesh) -> ArrayMesh:
	# The export is flat shaded (every triangle has its own normals). Weld normals by position so she shades smooth.
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var lo := v[0]
		var hi := v[0]
		for p in v:
			lo = lo.min(p)
			hi = hi.max(p)
		var q := 200000.0 / maxf((hi - lo).length(), 0.000001)
		var acc := {}
		var keys: Array[Vector3i] = []
		keys.resize(v.size())
		for i in v.size():
			var k := Vector3i(((v[i] - lo) * q).round())
			keys[i] = k
			acc[k] = acc.get(k, Vector3.ZERO) + n[i]
		for i in v.size():
			var sm: Vector3 = acc[keys[i]]
			if sm.length() > 0.0001:
				n[i] = sm.normalized()
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TANGENT] = null
		# rest position per vertex, for the body-bounce regions in the shaders
		var rest := PackedFloat32Array()
		rest.resize(v.size() * 3)
		for i in v.size():
			rest[i * 3] = v[i].x
			rest[i * 3 + 1] = v[i].y
			rest[i * 3 + 2] = v[i].z
		arr[Mesh.ARRAY_CUSTOM0] = rest
		var fmt: int = (src.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return out


func _setup_retarget(key: String, path: String) -> void:
	# Each animation file is a bare Mixamo skeleton. It is sampled every tick and copied onto her
	# skeleton as world-space rotation deltas, so differences in rest pose / bone roll don't matter.
	var src: Node3D = load(path.get_slice("#", 0)).instantiate() if path.begins_with("res://") else _party_clip(path).duplicate()
	bowler.add_child(src)
	var a_skel: Skeleton3D = src.find_children("*", "Skeleton3D", true, false)[0]
	var player: AnimationPlayer = src.find_children("*", "AnimationPlayer", true, false)[0]
	var an: String = path.get_slice("#", 1) if path.begins_with("res://") and path.contains("#") else (player.get_animation_list()[0] if path.begins_with("res://") else _long_clip(src))
	player.speed_scale = 0.0
	player.play(an)
	var skel_rel: Transform3D = model.global_transform.affine_inverse() * skel.global_transform
	var rm := skel_rel.basis.orthonormalized()
	rt_rm_inv = rm.inverse()
	rt_skel_rel_inv = skel_rel.affine_inverse()
	var ta: Transform3D = src.global_transform.affine_inverse() * a_skel.global_transform
	var ra := ta.basis.orthonormalized()
	var a_prefix := "mixamorig_"
	for n in a_skel.get_bone_count():
		var bn := a_skel.get_bone_name(n)
		if bn.ends_with("Hips"):
			a_prefix = bn.substr(0, bn.length() - 4)
	var rt := []
	var kk := 1.0
	for b in skel.get_bone_count():
		var short := skel.get_bone_name(b).trim_prefix(bone_prefix)
		var a := a_skel.find_bone(a_prefix + short)
		if a < 0:
			rt.append(null)
			continue
		var m_rest := rm * skel.get_bone_global_rest(b).basis.orthonormalized()
		var a_rest := ra * a_skel.get_bone_global_rest(a).basis.orthonormalized()
		var fix := Basis()
		if DIR_FIX.has(short):
			var cb := skel.find_bone(bone_prefix + DIR_FIX[short])
			var ca := a_skel.find_bone(a_prefix + DIR_FIX[short])
			if cb >= 0 and ca >= 0:
				var dm := (rm * (skel.get_bone_global_rest(cb).origin - skel.get_bone_global_rest(b).origin)).normalized()
				var da := (ra * (a_skel.get_bone_global_rest(ca).origin - a_skel.get_bone_global_rest(a).origin)).normalized()
				var ax := dm.cross(da)
				if ax.length() > 0.0001:
					fix = Basis(ax.normalized(), dm.angle_to(da))
		rt.append([a, a_rest.inverse(), fix * m_rest])
		if short == "Hips":
			rt_hips = b
			var hm: Vector3 = skel_rel * skel.get_bone_global_rest(b).origin
			var ha: Vector3 = ta * a_skel.get_bone_global_rest(a).origin
			kk = hm.y / ha.y
	anims[key] = {"skel": a_skel, "player": player, "len": player.get_animation(an).length, "rt": rt, "ta": ta, "ra": ra, "k": kk}


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func _root_for(key: String) -> Vector3:
	# offset from _stance() that puts her hips in the right place for this clip
	if key == "roll":
		# turning off the diagonal of the run: pivot around her hips, not her starting spot
		var hh: Vector3 = roll_h[clampi(int(pose_t * 60.0), 0, roll_h.size() - 1)]
		return hh - Basis(Vector3.UP, yaw) * hh
	if state == State.ARCADE:
		return arcade.root()
	if key in party or key == "miss":
		return root_off
	if key in ["run", "walk"]:
		return kick_hk - kick_dir * run_left - Basis(Vector3.UP, yaw) * (anims[key]["h0"] as Vector3)
	return kick_h0 - Basis(Vector3.UP, yaw) * (anims[key]["h0"] as Vector3)


func _learn_fingers() -> void:
	# The kick clip has no finger movement, so borrow hands from the other clips:
	# relaxed fingers from the idle, and the tightest fist found in the celebration.
	fingers.clear()
	var ids: Array = []
	for b in skel.get_bone_count():
		var short := skel.get_bone_name(b).trim_prefix(bone_prefix)
		if short.contains("Hand") and short.right(1).is_valid_int():
			ids.append(b)
	if ids.is_empty():
		return
	cur_anim = "idle"
	_apply_pose(0.0)
	var open: Array = ids.map(func(b: int) -> Quaternion: return skel.get_bone_pose_rotation(b))
	var best := -1.0
	var fist: Array = open
	cur_anim = "rally"
	var t := 0.0
	while t < anims["rally"]["len"]:
		_apply_pose(t)
		var sum := 0.0
		var cur: Array = []
		for i in ids.size():
			var q := skel.get_bone_pose_rotation(ids[i])
			cur.append(q)
			sum += q.angle_to(skel.get_bone_rest(ids[i]).basis.get_rotation_quaternion())
		if sum > best:
			best = sum
			fist = cur
		t += 0.1
	for i in ids.size():
		fingers.append([ids[i], open[i], fist[i]])


func _switch_anim(key: String, t: float, fade := true, secs := 0.35) -> void:
	# change animation without a pop: crossfade the pose and her position together
	var before := _char_pos()
	var old_root := bowler.position - _stance()
	blend_from.clear()
	if fade:
		for b in skel.get_bone_count():
			blend_from.append([skel.get_bone_pose_position(b), skel.get_bone_pose_rotation(b)])
	rag = null
	cur_anim = key
	anim_len = anims[key]["len"]
	pose_t = t
	blend_t = 1.0
	blend_vel = Vector3.ZERO
	if key in party or key == "miss":
		# celebrate wherever the kick left her
		bowler.position = _stance()
		_apply_pose(t)
		root_off = _flat(before - _char_pos())
		party_at = before
	blend_root = old_root
	blend_len = secs
	blend_t = 0.0 if fade else 1.0
	_place_bowler()
	_apply_pose(t)


func _flop(push := Vector3(0, 0.6, 0), trip := Vector3.ZERO) -> void:
	if not ragdoll_on or rag != null or skel == null:
		return
	party_at = _char_pos()
	rag = load("res://ragdoll.gd").new(skel, bone_prefix, push, trip)
	aim_arrow.visible = false


func _rag_step(delta: float) -> void:
	if state <= State.THROW:
		_hold_ball()
	rag.step(delta)
	rag.write()
	if rag.bump > 1.6:
		_sfx("wall", clampf(-14.0 + rag.bump * 3.0, -14.0, -1.0), randf_range(0.55, 0.7))
		shake = maxf(shake, clampf(rag.bump / 9.0, 0.0, 0.5))
	rag.bump = 0.0
	if state == State.CELEBRATE:
		if rag.age > 3.4:
			_after_celebrate()
	elif rag.age > 1.4 and (rag.still > 0.5 or rag.age > 3.6) and state == State.POSITION:
		_get_up()


func _get_up() -> void:
	if rag == null:
		return
	_switch_anim("idle", 0.0, true, 0.7)
	aim_arrow.visible = state == State.POSITION


func _place_bowler() -> void:
	bowler.position = _stance() + blend_root.lerp(_root_for(cur_anim), smoothstep(0.0, 1.0, blend_t))


func _run_phase() -> float:
	# the stride is tied to the ground covered, so her feet don't slide and always arrive on the right foot
	var walk := gait == "walk"
	var long: float = anims[gait]["len"]
	return fposmod((WALK_MATCH if walk else RUN_MATCH) / long - run_left / (WALK_STRIDE if walk else RUN_STRIDE), 1.0) * long


func _idle_step(delta: float) -> void:
	# waiting at the line: a calm stance, with a stretch or a look at her nails now and then; she walks when moved
	var mv := Input.get_axis("wb_move_left", "wb_move_right") if state == State.POSITION and not shop.open else 0.0
	if (mv > 0.0 and bowler_x >= 0.549) or (mv < 0.0 and bowler_x <= -0.549):
		mv = 0.0
	yaw = lerp_angle(yaw, -mv * deg_to_rad(68.0), 1.0 - exp(-delta * 9.0))
	pose_t += delta * (0.72 / SIZE if cur_anim == "walk" else 1.0)
	if mv != 0.0:
		if cur_anim != "walk":
			_switch_anim("walk", 0.0, true, 0.22)
		pose_t = fmod(pose_t, anim_len)
		return
	if cur_anim == "walk":
		_switch_anim("idle", 0.0, true, 0.3)
		idle_wait = randf_range(3.0, 6.0)
	elif cur_anim == "idle":
		pose_t = fmod(pose_t, anim_len)
		idle_wait -= delta
		if idle_wait <= 0.0 and state == State.POSITION:
			_switch_anim("idle_stretch" if randf() < 0.5 else "idle_hand", 0.0, true, 0.5)
	elif pose_t >= anim_len - 0.5:
		_switch_anim("idle", 0.0, true, 0.5)
		idle_wait = randf_range(5.0, 10.0)


func _ball_z() -> float:
	return BALL_Z + (float(skee.back) if skee.on else 0.0)


func _stance() -> Vector3:
	# where they stands so that the strike frame puts their boot against the back of the ball
	return Vector3(bowler_x, 0, _ball_z() + BALL_R + 0.03) - kick_off


func _bone(n: String) -> int:
	return skel.find_bone(bone_prefix + n)


func _bpos(n: String) -> Vector3:
	return skel.global_transform * skel.get_bone_global_pose(_bone(n)).origin


func _lean(bone: String, world_axis: Vector3, deg: float) -> void:
	var b := _bone(bone)
	if b < 0:
		return
	var gp := skel.get_bone_global_pose(b)
	var ax := (skel.global_transform.basis.inverse() * world_axis).normalized()
	gp.basis = Basis(ax, deg_to_rad(deg)) * gp.basis
	skel.set_bone_global_pose(b, gp)


func _measure_hips() -> void:
	# from her own mesh: half width, half depth and middle of the hips and thighs, every 3 cm down from the hip bone.
	# Any girl can be wider or slimmer than the clips were made for, and her hands must clear her either way.
	hip_fit = []
	for i in 18:
		hip_fit.append([0.0, 0.0, 9.0, -9.0])
	var hb := _bone("Hips")
	var own := [hb, _bone("LeftUpLeg"), _bone("RightUpLeg")]
	var home := skel.get_bone_global_rest(hb).origin
	var world := Basis(Vector3.UP, -model_root.global_rotation.y + PI) * skel.global_transform.basis
	for mi: MeshInstance3D in bowler.find_children("*", "MeshInstance3D", true, false):
		if mi.get_node_or_null(mi.skeleton) != skel or mi.skin == null or mi.mesh == null:
			continue
		var bind := {}
		for q in mi.skin.get_bind_count():
			var b := mi.skin.get_bind_bone(q)
			if b < 0:
				b = skel.find_bone(mi.skin.get_bind_name(q))
			if b in own:
				bind[q] = skel.get_bone_global_rest(b) * mi.skin.get_bind_pose(q)
		for sf in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(sf)
			if arr[Mesh.ARRAY_BONES] == null:
				continue
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bs: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per := bs.size() / maxi(vs.size(), 1)
			for i in range(0, vs.size(), 1 + vs.size() / 16000):
				for k in per:
					if ws[i * per + k] > 0.5 and bind.has(bs[i * per + k]):
						var p: Vector3 = world * ((bind[bs[i * per + k]] as Transform3D) * vs[i] - home)
						var row := int((0.12 - p.y) / 0.03)
						if row >= 0 and row < 18:
							var f: Array = hip_fit[row]
							f[0] = maxf(f[0], absf(p.x))
							f[2] = minf(f[2], p.z)
							f[3] = maxf(f[3], p.z)
	for f in hip_fit:
		f[1] = maxf((f[3] - f[2]) * 0.5, 0.01)
		f[2] = (f[3] + f[2]) * 0.5
	arm_out = {"Left": 0.0, "Right": 0.0}


func _clear_hands(delta: float) -> void:
	# hanging arms swing out from the shoulder just enough for the hands to pass outside her hips
	if hip_fit.is_empty():
		return
	var face := Basis(Vector3.UP, yaw)
	var hips := _bpos("Hips")
	var calm: bool = cur_anim.begins_with("idle") or cur_anim == "walk"
	for s in ["Left", "Right"]:
		var want := 0.0
		var out := -1.0 if s == "Left" else 1.0
		if calm:
			var top := face.inverse() * (_bpos(s + "Arm") - hips)
			var leg := face.inverse() * (_bpos(s + "UpLeg") - hips)
			var knee := face.inverse() * (_bpos(s + "Leg") - hips)
			var rest_leg := absf(leg.x)
			for q in [["Hand", 0.03], ["HandMiddle1", 0.035], ["HandMiddle3", 0.03], ["HandThumb2", 0.02], ["HandPinky2", 0.02]]:
				if _bone(s + q[0]) < 0:
					continue
				var p := face.inverse() * (_bpos(s + q[0]) - hips)
				var row := (0.12 - p.y) / 0.03 - 0.5
				if row < 0.0 or row > 16.0:
					continue
				var a: Array = hip_fit[int(row)]
				var b: Array = hip_fit[int(row) + 1]
				var t := row - int(row)
				# the thigh moves with the leg
				var down := clampf((leg.y - p.y) / maxf(leg.y - knee.y, 0.01), 0.0, 1.0)
				var line := leg.lerp(knee, down)
				var wide := lerpf(a[0], b[0], t) + (absf(line.x) - rest_leg) * (1.0 if signf(line.x) == out else 0.0)
				var dz := (p.z - lerpf(a[2], b[2], t) - (line.z - leg.z)) / (lerpf(a[1], b[1], t) + 0.04)
				if absf(dz) >= 1.0:
					continue
				var need := wide * sqrt(1.0 - dz * dz) + float(q[1]) - p.x * out
				if need > 0.0:
					want = maxf(want, atan2(need, maxf(top.y - p.y, 0.15)))
			want = minf(want, 0.6)
		arm_out[s] = lerpf(arm_out[s], want, 1.0 - exp(-delta * (14.0 if want > arm_out[s] else 6.0)))
		if arm_out[s] > 0.002:
			_lean(s + "Arm", face * Vector3(0, 0, 1), rad_to_deg(arm_out[s]) * out)


func _apply_pose(t: float) -> void:
	# t = seconds into the current animation ("roll": 0 = address, holding the ball)
	var A: Dictionary = anims[cur_anim]
	var a_skel: Skeleton3D = A["skel"]
	var rt: Array = A["rt"]
	var ra: Basis = A["ra"]
	A["player"].seek(clampf(t, 0.0, A["len"] - 0.01), true)
	skel.reset_bone_poses()
	for b in rt.size():
		if rt[b] == null:
			continue
		var e: Array = rt[b]
		var ma: Basis = ra * a_skel.get_bone_global_pose(e[0]).basis.orthonormalized()
		var gp := skel.get_bone_global_pose(b)
		gp.basis = rt_rm_inv * (ma * e[1] * e[2])
		if b == rt_hips:
			var pa: Vector3 = A["ta"] * a_skel.get_bone_global_pose(e[0]).origin
			gp.origin = rt_skel_rel_inv * (pa * A["k"])
		skel.set_bone_global_pose(b, gp)
	if cur_anim == "roll" and not fingers.is_empty():
		# hands close as she drives into the kick and loosen again on the follow-through
		var curl := 0.2 + 0.5 * smoothstep(0.05, 0.45, t - t_hit + 0.72) - 0.35 * smoothstep(0.85, 1.3, t - t_hit + 0.72)
		for f in fingers:
			skel.set_bone_pose_rotation(f[0], (f[1] as Quaternion).slerp(f[2], curl))
	if cur_anim == "roll" and t_hit > 1.0:
		# this kick was made for a ball in the air: bring the boot down to ours for the moment of contact
		var near := (t - t_hit) / 0.055
		_lower_boot(0.12 * exp(-near * near))
	if blend_t < 1.0 and blend_from.size() == skel.get_bone_count():
		var w := smoothstep(0.0, 1.0, blend_t)
		for b in skel.get_bone_count():
			skel.set_bone_pose_position(b, (blend_from[b][0] as Vector3).lerp(skel.get_bone_pose_position(b), w))
			skel.set_bone_pose_rotation(b, (blend_from[b][1] as Quaternion).slerp(skel.get_bone_pose_rotation(b), w))

func _lower_boot(down: float) -> void:
	# bend hip and knee so the right foot ends up lower, keeping the direction the knee points
	if down < 0.004:
		return
	var a := _bpos("RightUpLeg")
	var b := _bpos("RightLeg")
	var c := _bpos("RightFoot")
	var to := c - Vector3(0, down, 0)
	var ab := a.distance_to(b)
	var bc := b.distance_to(c)
	var want := clampf(a.distance_to(to), 0.1, ab + bc - 0.004)
	var have := a.distance_to(c)
	var axis := (c - a).cross(b - a)
	if axis.length() < 0.0001:
		return
	axis = axis.normalized()
	var hip := func(d: float) -> float: return acos(clampf((ab * ab + d * d - bc * bc) / (2.0 * ab * d), -1.0, 1.0))
	var kn := func(d: float) -> float: return acos(clampf((ab * ab + bc * bc - d * d) / (2.0 * ab * bc), -1.0, 1.0))
	_lean("RightUpLeg", axis, rad_to_deg(hip.call(want) - hip.call(have)))
	_lean("RightLeg", axis, rad_to_deg(kn.call(want) - kn.call(have)))
	var now := _bpos("RightFoot") - a
	var turn := now.cross(to - a)
	if turn.length() > 0.00001:
		_lean("RightUpLeg", turn.normalized(), rad_to_deg(now.angle_to(to - a)))


func _char_pos() -> Vector3:
	return _bpos("Hips")


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.fov = 52.0
	cam.near = 0.05
	cam.position = Vector3(0.25, 2.0, 4.5)
	add_child(cam)
	cam.look_at(Vector3(0, 0.75, -6))
	var attr := CameraAttributesPractical.new()
	attr.dof_blur_far_enabled = true
	attr.dof_blur_far_distance = 26.0
	attr.dof_blur_far_transition = 10.0
	attr.dof_blur_amount = 0.06
	cam.attributes = attr
	cam.make_current()
	# the arrows that show where the kick will go (aim_arrow is just the switch for it)
	aim_arrow = MeshInstance3D.new()
	add_child(aim_arrow)
	path_dots = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	# flat arrowheads lying on the turf
	var cv := SurfaceTool.new()
	cv.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sd in [-1.0, 1.0]:
		for v in [Vector3(0, 0, -0.15), Vector3(sd * 0.15, 0, 0.0), Vector3(sd * 0.15, 0, 0.1), Vector3(0, 0, -0.15), Vector3(sd * 0.15, 0, 0.1), Vector3(0, 0, -0.05)]:
			cv.set_normal(Vector3.UP)
			cv.add_vertex(v)
	mm.use_colors = true
	mm.mesh = cv.commit()
	mm.instance_count = 34
	path_dots.multimesh = mm
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	pm.vertex_color_use_as_albedo = true
	path_dots.material_override = pm
	path_dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(path_dots)


func _kick_numbers(pw: float) -> Dictionary:
	return phys.kick(pw, kick_panel.spot)


func _draw_path() -> void:
	path_dots.visible = aim_arrow.visible
	if not path_dots.visible:
		return
	var n := _kick_numbers(power if state == State.POWER else 0.6)
	var mm := path_dots.multimesh
	var lim := LANE_W * 0.5 - BALL_R
	var x := bowler_x
	var vx := sin(aim_angle)
	var y := 0.0
	var vy: float = n["up"]
	var dist := 0.0
	var step := 0.05
	var k := 0
	var tint: Color = kick_panel.heat(power) if state == State.POWER else Color(1, 1, 1)
	path_pts.clear()
	# follow the same rules as the real ball in small steps, dropping a dot every 38 cm
	while k < mm.instance_count:
		dist += step
		var dt: float = step / float(n["speed"])
		vx += float(n["curl"]) * phys.BEND * step
		x += vx * step
		if skee.on:
			lim = LANE_W * 0.5 - BALL_R + skee.FLARE * clampf((dist - skee.back) / 5.66, 0.0, 1.0)
		if absf(x) > lim:
			x = signf(x) * lim
			vx = -vx * 0.45
		vy -= phys.gravity() * dt
		y += vy * dt
		if y < 0.0:
			y = 0.0
			vy = -vy * float(ball.physics_material_override.bounce) if vy < -0.6 else 0.0
		if dist >= 0.35 + k * 0.38:
			# fades out well before the pins: it helps you aim, it doesn't promise the strike
			var f := 1.0 - (smoothstep(3.6, 5.6, dist - skee.back) if skee.on else smoothstep(6.5, 12.6, dist))
			path_pts.append(Vector3(x, y + BALL_R, _ball_z() - dist))
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, -vx).scaled(Vector3.ONE * maxf(f, 0.001)), Vector3(x, TURF_H + 0.02 + y, _ball_z() - dist)))
			mm.set_instance_color(k, Color(tint, 0.35 + 0.6 * f))
			k += 1


# ---------------------------------------------------------------- HUD

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	var th := Theme.new()
	th.default_font = font_ui
	root.theme = th
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var sbw := Control.new()
	sbw.set_script(load("res://score_board.gd"))
	root.add_child(sbw)
	sbw.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	sbw.offset_left = -672
	sbw.offset_right = 672
	sbw.offset_top = 15
	sbw.offset_bottom = 165
	score_ui = sbw
	coin_chip = Pop.Chip.new()
	coin_chip.n = shop.tokens
	root.add_child(coin_chip)
	coin_chip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	coin_chip.offset_left = -676
	coin_chip.offset_right = -476
	coin_chip.offset_top = 142
	coin_chip.offset_bottom = 202
	prompt = Pop.Hints.new()
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	prompt.offset_top = -62
	prompt.offset_bottom = -8
	arcade.info = arcade.Info.new()
	arcade.info.arc = arcade
	arcade.info.visible = false
	arcade.info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(arcade.info)
	arcade.info.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	arcade.info.offset_top = -208
	arcade.info.offset_bottom = -70
	banner = Label.new()
	banner.set_anchors_preset(Control.PRESET_CENTER)
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_neon_label(banner, 190, GOLD)
	banner.modulate.a = 0.0
	root.add_child(banner)
	power_bar = ProgressBar.new()
	power_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	power_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	power_bar.custom_minimum_size = Vector2(420, 30)
	power_bar.position = Vector2(-210, -120)
	power_bar.max_value = 1.0
	power_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(1.0, 0.3, 0.7)
	fill.set_corner_radius_all(8)
	power_bar.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.03, 0.16, 0.85)
	bg.border_color = Color(0.3, 0.95, 1.0)
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(8)
	power_bar.add_theme_stylebox_override("background", bg)
	power_bar.visible = false
	root.add_child(power_bar)
	kick_panel = load("res://kick_panel.gd").new()
	kick_panel.a = ST["a"]
	kick_panel.visible = false
	root.add_child(kick_panel)
	kick_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	kick_panel.offset_left = -kick_panel.SIZE.x
	kick_panel.offset_right = 0
	kick_panel.offset_top = -180
	kick_panel.offset_bottom = kick_panel.SIZE.y - 180
	card_ui = Control.new()
	card_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_ui.visible = false
	root.add_child(card_ui)
	card_plate = (load("res://locker.gd") as GDScript).get_script_constant_map()["Plate"].new()
	card_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_ui.add_child(card_plate)
	card_plate.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	card_plate.offset_left = -470
	card_plate.offset_right = -470
	card_plate.offset_top = 34
	card_plate.offset_bottom = 180
	_build_gallery_ui(root)
	skee.build_ui(root)
	shop.build(root)
	own.build(root)
	_build_settings_ui(root)
	_build_controls_ui(root)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	_update_scorecard()


# ---------------------------------------------------------------- galleries and picture frames

func _load_pictures(dir_name: String, builtin := true) -> Array:
	# bundled pictures (res://) plus, on desktop, a folder next to the exe so pictures can be added without a rebuild
	var out := []
	var bases := ["res://" + dir_name, "user://" + dir_name]      # user:// holds pictures added from Settings
	if not builtin:
		bases.remove_at(0)
	if not OS.has_feature("web") and not OS.has_feature("editor"):
		bases.append(OS.get_executable_path().get_base_dir().path_join(dir_name))
	if dir_name.begins_with("gallery/") and packs.has(dir_name.trim_prefix("gallery/")):
		bases.append(str(packs[dir_name.trim_prefix("gallery/")]) + "/gallery")
	for base in bases:
		var d := DirAccess.open(base)
		if d == null:
			continue
		var files := []
		for f in d.get_files():
			var ff: String = f.trim_suffix(".import").trim_suffix(".remap")
			if ff.get_extension().to_lower() in ["png", "jpg", "jpeg", "webp"] and not files.has(ff):
				files.append(ff)
		files.sort()
		for f in files:
			var path: String = base.path_join(f)
			if base.begins_with("res://"):
				if ResourceLoader.exists(path):
					out.append(load(path))
			else:
				var img := Image.load_from_file(path)
				if img != null:
					img.generate_mipmaps()
					out.append(ImageTexture.create_from_image(img))
	return out


func _poster_set() -> Array:
	# the player's own wall pictures if there are any, otherwise the built-in posters
	var own := _load_pictures("posters", false)
	return own if not own.is_empty() else _load_pictures("posters_vip" if ST.has("vip") else "posters")


func _load_galleries() -> void:
	# soft gradient card shown until real pictures are added
	var img := Image.create(256, 340, false, Image.FORMAT_RGB8)
	for y in range(340):
		for x in range(256):
			var t := y / 339.0
			var c := Color(0.95, 0.45, 0.7).lerp(Color(0.3, 0.2, 0.6), t)
			var d := Vector2(x - 128, y - 150).length()
			c = c.lerp(Color(1.0, 0.9, 0.8), clampf(1.0 - d / 70.0, 0.0, 1.0) * 0.8)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	placeholder_tex = ImageTexture.create_from_image(img)
	for c in CHARS:
		galleries[c] = _load_pictures("gallery/" + c)
	galleries["_posters"] = _poster_set()


func _all_pictures() -> Array:
	# pictures for the lane walls: the "lane walls" set if it has any, otherwise everyone's gallery pictures
	if galleries.has("_posters") and not (galleries["_posters"] as Array).is_empty():
		return galleries["_posters"]
	var out := []
	for k in galleries:
		out.append_array(galleries[k])
	return out


func _reload_pictures() -> void:
	# after pictures are added or cleared in Settings: reload and refresh every frame
	for c in CHARS:
		galleries[c] = _load_pictures("gallery/" + c)
	galleries["_posters"] = _poster_set()
	var wall := _all_pictures()
	for f in frames:
		if f != locker_frame:
			_set_frame_pictures(f, wall)
	if state == State.CARD:
		_show_card(char_index, false)
	_refresh_settings()


func _make_frame(size: Vector2, texs: Array, period: float, phase: float, trim: Color) -> Node3D:
	# framed picture facing +Z; cycles through texs with a crossfade
	var n := Node3D.new()
	var pic := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	pic.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://frame.gdshader")
	m.set_shader_parameter("frame_aspect", size.x / size.y)
	m.set_shader_parameter("energy", 0.8)
	pic.material_override = m
	pic.position.z = 0.012
	n.add_child(pic)
	var wood := _tex_mat("plastic", 1.0, Color(0.05, 0.045, 0.07), 0.3)
	var t := 0.055
	for e in [[Vector3(0, size.y * 0.5 + t * 0.5, 0), Vector3(size.x + t * 2, t, 0.05)], [Vector3(0, -size.y * 0.5 - t * 0.5, 0), Vector3(size.x + t * 2, t, 0.05)],
			[Vector3(-size.x * 0.5 - t * 0.5, 0, 0), Vector3(t, size.y, 0.05)], [Vector3(size.x * 0.5 + t * 0.5, 0, 0), Vector3(t, size.y, 0.05)]]:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = e[1]
		bar.mesh = bm
		bar.material_override = wood
		bar.position = e[0]
		n.add_child(bar)
	# thin glowing inner line
	var soft := trim.lerp(Color(1, 1, 1), 0.25)
	var glow := _mat(soft, 0.3, 0.0, soft, 1.2)
	for e in [[Vector3(0, size.y * 0.5 - 0.006, 0.014), Vector3(size.x, 0.012, 0.004)], [Vector3(0, -size.y * 0.5 + 0.006, 0.014), Vector3(size.x, 0.012, 0.004)],
			[Vector3(-size.x * 0.5 + 0.006, 0, 0.014), Vector3(0.012, size.y, 0.004)], [Vector3(size.x * 0.5 - 0.006, 0, 0.014), Vector3(0.012, size.y, 0.004)]]:
		var ln := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = e[1]
		ln.mesh = lm
		ln.material_override = glow
		ln.position = e[0]
		n.add_child(ln)
	var f := {"mat": m, "texs": [], "seed": frames.size() if period > 5.0 else 0, "idx": 0, "t": phase, "period": period, "fade": 1.0}
	frames.append(f)
	n.set_meta("frame", f)
	_set_frame_pictures(f, texs)
	return n


func _set_frame_pictures(f: Dictionary, texs: Array) -> void:
	f["texs"] = texs if texs.size() > 0 else [placeholder_tex]
	f["idx"] = int(f.get("seed", 0)) % (f["texs"] as Array).size()
	f["fade"] = 1.0
	var tx: Texture2D = f["texs"][f["idx"]]
	for k in ["a", "b"]:
		f["mat"].set_shader_parameter("tex_" + k, tx)
		f["mat"].set_shader_parameter("aspect_" + k, float(tx.get_width()) / maxf(tx.get_height(), 1.0))
	f["mat"].set_shader_parameter("mix_t", 0.0)


func _frame_step(f: Dictionary, dir: int) -> void:
	# start a crossfade to the next / previous picture
	var texs: Array = f["texs"]
	if texs.size() < 2:
		return
	var cur: Texture2D = texs[f["idx"]]
	f["idx"] = posmod(f["idx"] + dir, texs.size())
	var nxt: Texture2D = texs[f["idx"]]
	var m: ShaderMaterial = f["mat"]
	m.set_shader_parameter("tex_a", cur)
	m.set_shader_parameter("aspect_a", float(cur.get_width()) / maxf(cur.get_height(), 1.0))
	m.set_shader_parameter("tex_b", nxt)
	m.set_shader_parameter("aspect_b", float(nxt.get_width()) / maxf(nxt.get_height(), 1.0))
	m.set_shader_parameter("mix_t", 0.0)
	f["fade"] = 0.0
	f["t"] = 0.0


func _update_frames(delta: float) -> void:
	for f in frames:
		if f["fade"] < 1.0:
			f["fade"] = minf(f["fade"] + delta / 0.9, 1.0)
			f["mat"].set_shader_parameter("mix_t", f["fade"])
		f["t"] += delta
		if f["t"] >= f["period"] and (f == locker_frame or fade.color.a > 0.98):
			_frame_step(f, 1)
			if f != locker_frame:
				f["fade"] = 1.0
				f["mat"].set_shader_parameter("mix_t", 1.0)


# ---------------------------------------------------------------- locker-room player card page

func _build_locker_room() -> void:
	# Player page: the room (locker.gd) and the realistic waist-up figure in front, cropped by the bottom of the
	# screen like a portrait.
	var o := LOCKER_POS
	var room := Node3D.new()
	room.name = "LockerRoom"
	room.position = o
	add_child(room)
	card_root = room
	locker = load("res://locker.gd").new()
	locker.g = self
	locker.build(room)
	# her gallery picture hangs in the stall
	gallery_node = _make_frame(Vector2(1.0, 1.36), [], 4.5, 0.0, Color(1.0, 0.45, 0.7))
	gallery_node.position = locker.at(675, 448, 0.06)
	gallery_node.scale = Vector3.ONE * 0.72
	gallery_node.rotation.z = -0.02
	room.add_child(gallery_node)
	for bar in gallery_node.get_children().slice(1, 5):
		bar.material_override = _mat(Color(0.75, 0.42, 0.2), 0.5, 0.0, Color(0.75, 0.42, 0.2), 0.25)
	locker_frame = gallery_node.get_meta("frame")
	gallery_hint = locker._label("GALLERY", 90, 0.16, locker.at(675, 541), Pop.YELLOW, 0.34)
	# studio lighting on the figure
	var fp := CARD_POS - o
	studio = load("res://portrait.gd").new()
	studio.g = self
	studio.build(room, fp)
	_build_cards()


func _build_cards() -> void:
	for k in pose_holders:
		pose_holders[k].queue_free()
	pose_holders.clear()
	card_models.clear()
	if fx_pose == null:
		_build_pose_fx()


func _pose_kinds(c: String) -> Array:
	# "locker", then "locker2", "locker3"... for as many as she has
	var out := ["locker"]
	for i in range(2, 9):
		if _find_model(c, "locker%d" % i) != "":
			out.append("locker%d" % i)
	return out


func _find_model(c: String, kind: String) -> String:
	if kind.begins_with("locker") and CHAR_INFO.get(c, {}).get("face", "") == "blank":
		return ""                        # made faces go on the player model, so that one is used everywhere
	# a file in the models folder wins over the one in her pack
	if _models_dir() != "":
		for ext in ["glb", "fbx", "gltf"]:
			var at := _models_dir().path_join("%s_%s.%s" % [c, kind, ext])
			if FileAccess.file_exists(at):
				return at
	if packs.has(c):
		for ext in ["glb", "fbx"]:
			var at := str(packs[c]).path_join("%s.%s" % [kind, ext])
			if FileAccess.file_exists(at):
				return at
	return ""


func _build_pose_fx() -> void:
	# the neon ring and sparkles for a pose change
	pose_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.47
	tm.outer_radius = 0.5
	tm.rings = 64
	tm.ring_segments = 10
	pose_ring.mesh = tm
	pose_ring.material_override = _glow(HOT, 2.6)
	pose_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pose_ring.visible = false
	add_child(pose_ring)
	var star := QuadMesh.new()
	star.size = Vector2(0.022, 0.022)
	fx_pose = _burst(170, 1.3, star, Vector2(0.4, 1.7), 180.0, -0.5, [Color(1, 1, 1), HOT, GOLD, Color(0.6, 0.85, 1.0)], Vector3(0.22, 0.45, 0.22), 1.2)


func _next_pose(dir: int) -> void:
	var c: String = CHARS[char_index]
	var kinds := _pose_kinds(c)
	pose_wait = 8.0
	if kinds.size() < 2 or pose_busy or not card_models.has(c):
		return
	pose_busy = true
	var next: int = posmod(pose_i + dir, kinds.size())
	var kind: String = kinds[next]
	# big model files are read in the background so the page never freezes
	var key := c + "_" + kind
	if not pose_holders.has(key) and not model_cache.has(key):
		var path := _find_model(c, kind)
		if path != "":
			pose_job = {"path": path}
			var job := pose_job
			var task := WorkerThreadPool.add_task(func() -> void:
				var fbx := path.get_extension().to_lower() == "fbx"
				var doc: GLTFDocument = FBXDocument.new() if fbx else GLTFDocument.new()
				var st: GLTFState = FBXState.new() if fbx else GLTFState.new()
				if doc.append_from_file(path, st) == OK:
					job["doc"] = doc
					job["state"] = st)
			while not WorkerThreadPool.is_task_completed(task):
				await get_tree().process_frame
			WorkerThreadPool.wait_for_task_completion(task)
			if job.has("doc"):
				var n: Node3D = (job["doc"] as GLTFDocument).generate_scene(job["state"]) as Node3D
				if n != null and not n.find_children("*", "MeshInstance3D", true, false).is_empty():
					model_cache[key] = n
				elif n != null:
					n.free()
	if CHARS[char_index] != c or state != State.CARD:
		pose_busy = false
		return
	var to := _build_card(c, kind)
	if to == null:
		pose_busy = false
		return
	var from: Node3D = card_models[c]
	pose_i = next
	_pose_label()
	if to == from:
		pose_busy = false
		return
	# ring sweeps up, she spins, a burst of sparkles, and she lands in the new pose
	var at := from.global_position
	pose_ring.global_position = at
	pose_ring.scale = Vector3(1.25, 1.0, 1.25)
	pose_ring.visible = true
	fx_pose.global_position = at + Vector3(0, 0.55, 0)
	var tw := create_tween()
	tw.tween_property(pose_ring, "global_position:y", at.y + 1.15, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(from, "rotation:y", from.rotation.y + PI * 1.5, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(from, "scale", Vector3(0.82, 1.06, 0.82), 0.45).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		fx_pose.restart()
		_sfx("knock", -14.0, 1.2)
		from.visible = false
		from.scale = Vector3.ONE
		to.visible = CHARS[char_index] == c
		to.position = CARD_POS - LOCKER_POS
		to.rotation.y = -PI * 1.6
		to.scale = Vector3(0.82, 1.06, 0.82)
		card_models[c] = to)
	tw.tween_property(to, "rotation:y", 0.2, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(to, "scale", Vector3.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(pose_ring, "global_position:y", at.y - 0.1, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	pose_ring.visible = false
	pose_wait = 8.0
	card_spin = 0.4
	card_rest = 9.0
	pose_busy = false


func _pose_label() -> void:
	var n := _pose_kinds(CHARS[char_index]).size()
	pose_tag.visible = n > 1
	pose_tag.text = "◀   Pose %d of %d   ▶" % [pose_i + 1, n]


func _build_card(c: String, kind := "locker") -> Node3D:
	# loaded the first time it is shown, so a long list of packs doesn't slow the game down
	var key := c + "_" + kind
	if pose_holders.has(key):
		return pose_holders[key]
	# only one girl's figures stay in memory at a time
	for k in pose_holders.keys():
		if not k.begins_with(c + "_locker"):
			pose_holders[k].queue_free()
			pose_holders.erase(k)
			card_models.erase(k.get_slice("_locker", 0))
			if model_cache.get(k) != null:
				model_cache[k].free()
			model_cache.erase(k)
	var m := _get_model(c, kind)
	if m == null:
		return null
	var holder := Node3D.new()
	holder.position = CARD_POS - LOCKER_POS
	holder.visible = false
	card_root.add_child(holder)
	holder.add_child(m)
	var box := AABB()
	var first := true
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = m.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		box = a if first else box.merge(a)
		first = false
		mi.extra_cull_margin = 2.0
	# waist-up figures at natural size; a full-body model is shown from the hips up too
	var full := box.size.y > box.size.x * 2.0 or not m.find_children("*", "Skeleton3D", true, false).is_empty()
	var sc := CARD_FIG_H * (1.9 if full else 1.0) / maxf(box.size.y, 0.01)
	m.scale = Vector3.ONE * sc
	var base := -box.position.y * sc - (CARD_FIG_H * 0.9 if full else 0.0)
	m.position = Vector3(-box.get_center().x * sc, base, -box.get_center().z * sc)
	var ap := _play_loop(m)
	if ap != null:
		_note_hips(holder, m)
	studio.dress(c, "player" if m.has_meta("stand_in") else kind, m, sc)
	led.wear(m, c, key, studio.skin_of)
	if m.has_meta("stand_in"):
		for sk: Skeleton3D in m.find_children("*", "Skeleton3D", true, false):
			var mis := m.find_children("*", "MeshInstance3D", true, false)
			studio.pose(sk, studio.body_widths(sk, mis[0]))
	pose_holders[key] = holder
	if not card_models.has(c):
		card_models[c] = holder
	return holder


func _play_loop(m: Node3D) -> AnimationPlayer:
	# a model that comes with an animation plays its longest one, round and round
	for ap in m.find_children("*", "AnimationPlayer", true, false):
		var best := ""
		var long := 0.04
		for an in ap.get_animation_list():
			var a: Animation = ap.get_animation(an)
			# a file with several: an idle, dance or pose beats a run or a kick
			var nice := 100.0 if ["idle", "dance", "pose"].any(func(w: String) -> bool: return w in an.to_lower()) else 0.0
			if an != "RESET" and a.get_track_count() > 0 and a.length + nice > long:
				best = an
				long = a.length + nice
		if best != "":
			ap.get_animation(best).loop_mode = Animation.LOOP_LINEAR
			ap.play(best)
			return ap
	return null


func _note_hips(holder: Node3D, m: Node3D) -> void:
	for sk in m.find_children("*", "Skeleton3D", true, false):
		for b in sk.get_bone_count():
			if sk.get_bone_name(b).ends_with("Hips"):
				holder.set_meta("hips", [sk, b, m, null])
				return


func _keep_in_place(holder: Node3D) -> void:
	# a walk or dance that travels is held on her spot, with a little room to sway
	if not holder.has_meta("hips"):
		return
	var h: Array = holder.get_meta("hips")
	var sk: Skeleton3D = h[0]
	var at: Vector3 = holder.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(h[1]).origin)
	at.y = 0.0
	if at.length() > 0.12:
		(h[2] as Node3D).position -= at.normalized() * (at.length() - 0.12)


# ---------------------------------------------------------------- locker-room props

func _my_props() -> Array:
	var out: Array = []
	if _models_dir() != "":
		for i in range(1, 7):
			for e in ["glb", "fbx", "gltf"]:
				var f := _models_dir().path_join("locker_prop%d.%s" % [i, e])
				if FileAccess.file_exists(f):
					out.append(f)
					break
	return out


func _build_props() -> void:
	# your own props show for every girl; props inside a character pack show only with her
	var c: String = CHARS[char_index]
	var files := _my_props()
	if packs.has(c):
		for i in range(1, 7):
			for e in ["glb", "fbx"]:
				var f := str(packs[c]).path_join("prop%d.%s" % [i, e])
				if FileAccess.file_exists(f):
					files.append(f)
					break
	var want: Array = []
	for f in files:
		want.append((c + "_" if str(f).begins_with("user://pack_cache") else "") + str(f).get_file().get_basename())
	for p in prop_nodes.duplicate():
		if not p["key"] in want or p["time"] != FileAccess.get_modified_time(p["file"]):
			p["node"].queue_free()
			prop_nodes.erase(p)
	var spots := [Vector2(-0.3, 0.75), Vector2(1.35, 0.75), Vector2(-0.3, 1.3), Vector2(1.35, 1.3), Vector2(-0.85, 0.75), Vector2(-0.85, 1.3)]
	for i in files.size():
		var key: String = want[i]
		if prop_nodes.any(func(p: Dictionary) -> bool: return p["key"] == key):
			continue
		var m := _load_external(files[i])
		if m == null or m.find_children("*", "MeshInstance3D", true, false).is_empty():
			model_note += "%s could not be used as a prop. " % str(files[i]).get_file()
			if m != null:
				m.free()
			continue
		var holder := Node3D.new()
		card_root.add_child(holder)
		holder.add_child(m)
		var box := AABB()
		var first := true
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = m.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
			box = a if first else box.merge(a)
			first = false
			mi.extra_cull_margin = 2.0
		# every prop starts the same size whatever units it was made in; its middle is the handle
		var sc := 0.32 / maxf(box.size[box.get_longest_axis_index()], 0.0001)
		m.scale = Vector3.ONE * sc
		m.position = -box.get_center() * sc
		var ap := _play_loop(m)
		var d: Array = prop_places.get(key, [spots[i % 6].x, spots[i % 6].y, 1.0, ap == null])
		holder.position = Vector3(d[0], d[1], CARD_POS.z - LOCKER_POS.z - 0.75)
		holder.scale = Vector3.ONE * float(d[2])
		prop_nodes.append({"key": key, "node": holder, "file": files[i], "time": FileAccess.get_modified_time(files[i]), "spin": bool(d[3])})


func _party_changed(note: String) -> void:
	_build_bowler()
	bowler.visible = false
	_refresh_settings()
	settings_status.text = note


func _prop_chosen(src: String) -> void:
	var slot := 0
	for i in range(1, 7):
		if not _my_props().any(func(f: String) -> bool: return f.get_file().get_basename() == "locker_prop%d" % i):
			slot = i
			break
	if slot == 0:
		settings_status.text = "The locker room is full: 6 props is the most it holds."
		return
	var dst := _models_dir().path_join("locker_prop%d.%s" % [slot, src.get_extension().to_lower()])
	DirAccess.make_dir_recursive_absolute(_models_dir())
	if DirAccess.copy_absolute(src, dst) != OK:
		settings_status.text = "Couldn't copy that model into the game's models folder."
		return
	var had := prop_nodes.size()
	model_note = ""
	_build_props()
	if prop_nodes.size() == had:
		DirAccess.remove_absolute(dst)
		settings_status.text = "That file has no 3D model the game can read."
	else:
		settings_status.text = "Added. Close Settings, then drag it into place. Mouse wheel: size. Right-click: spin on or off. Delete: remove."
	_refresh_settings()


func _prop_at(at: Vector2) -> Dictionary:
	var best := {}
	var near := INF
	for p in prop_nodes:
		var n: Node3D = p["node"]
		var c := cam.unproject_position(n.global_position)
		var r := cam.unproject_position(n.global_position + cam.global_basis.x * 0.17 * n.scale.x).distance_to(c)
		var d := c.distance_to(at)
		if d < maxf(r, 26.0) and d < near:
			near = d
			best = p
	return best


func _keep_prop(p: Dictionary) -> void:
	var n: Node3D = p["node"]
	prop_places[p["key"]] = [n.position.x, n.position.y, n.scale.x, p["spin"]]
	_save_options()


func _prop_input(event: InputEvent) -> bool:
	# drag a prop to place it, wheel to resize, right-click to spin or stop, Delete to take it out
	if event is InputEventMouseMotion and not prop_held.is_empty():
		var n: Node3D = prop_held["node"]
		var depth := cam.global_position.z - n.global_position.z
		var to := cam.project_position(event.position, depth)
		n.global_position = Vector3(clampf(to.x, -1.9, 1.9), clampf(to.y, 0.1, 2.3), n.global_position.z)
		return true
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			if prop_held.is_empty():
				return false
			_keep_prop(prop_held)
			prop_held = {}
			return true
		if not event.pressed:
			return false
		var p := _prop_at(event.position)
		if p.is_empty():
			return false
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				prop_held = p
			MOUSE_BUTTON_RIGHT:
				p["spin"] = not p["spin"]
				_keep_prop(p)
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				var f := 1.08 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.08
				p["node"].scale = Vector3.ONE * clampf(p["node"].scale.x * f, 0.25, 4.0)
				_keep_prop(p)
			_:
				return false
		return true
	if event is InputEventKey and event.pressed and event.keycode == KEY_DELETE:
		var p := _prop_at(get_viewport().get_mouse_position())
		if p.is_empty():
			return false
		if str(p["file"]).begins_with("user://pack_cache"):
			return true                  # belongs to a character pack
		DirAccess.remove_absolute(p["file"])
		prop_places.erase(p["key"])
		_save_options()
		_build_props()
		return true
	return false


func _update_card(delta: float) -> void:
	# drag to turn her; let go and she keeps spinning, slows down, then drifts back to the slow turntable
	var c: String = CHARS[char_index]
	var holder: Node3D = card_models.get(c)
	if holder == null:
		return
	_keep_in_place(holder)
	studio.breathe()
	if own.open:
		# held still and looking at you while the face is made
		holder.rotation.y = lerp_angle(holder.rotation.y, -0.3, 1.0 - exp(-delta * 8.0))
		card_rest = 0.0
		card_spin = 0.0
		return
	card_rest += delta
	if not (card_drag or pose_busy or settings_open or gallery_open or controls_open) and card_rest > 4.0:
		pose_wait -= delta
		if pose_wait <= 0.0:
			_next_pose(1)
	if pose_busy:
		return
	if card_drag:
		card_spin = lerpf(card_spin, card_moved / maxf(delta, 0.001), 1.0 - exp(-delta * 22.0))
		card_moved = 0.0
	else:
		var goal := 0.0 if card_rest < 4.0 else 0.4
		card_spin = lerpf(card_spin, goal, 1.0 - exp(-delta * (1.5 if card_rest < 4.0 else 1.0)))
		holder.rotation.y += card_spin * delta


func _show_card(idx: int, animate := true) -> void:
	# put player idx on the page: figure, name, gallery
	char_index = posmod(idx, CHARS.size())
	var c: String = CHARS[char_index]
	var first := _build_card(c)
	if not pose_busy:
		pose_i = 0
		card_models[c] = first
	pose_wait = 8.0
	for k in pose_holders:
		pose_holders[k].visible = pose_holders[k] == card_models.get(c)
		pose_holders[k].rotation.y = 0.35
	_pose_label()
	card_spin = 0.4
	card_rest = 9.0
	var n_pics: int = (galleries[c] as Array).size()
	var pic_txt := ("%d pictures" % n_pics) if n_pics > 0 else "no pictures yet"
	card_plate.who = _disp(c).to_upper()
	card_plate.sub = pic_txt.capitalize() if CHARS.size() == 1 else "Player %d of %d" % [char_index + 1, CHARS.size()]
	card_plate.queue_redraw()
	if own.button != null:
		own.button.visible = CHAR_INFO.get(c, {}).get("face", "") == "blank"
	_dress()
	locker.show_girl(char_index)
	_set_frame_pictures(locker_frame, galleries[c])
	_build_props()
	_hints()
	if animate and card_models.has(c):
		# she slides in from the right
		var h: Node3D = card_models[c]
		var home := CARD_POS - LOCKER_POS
		h.position = home + Vector3(1.4, 0, 0)
		create_tween().tween_property(h, "position", home, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- settings: add / clear pictures

func _pic_dir(target: String) -> String:
	return "user://posters" if target == "_posters" else "user://gallery/" + target


func _build_settings_ui(root: Control) -> void:
	pose_tag = _btn("", 21, Color(0.12, 0.02, 0.08))
	pose_tag.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pose_tag.offset_right = -36
	pose_tag.offset_left = -266
	pose_tag.offset_top = 90
	pose_tag.offset_bottom = 136
	pose_tag.pressed.connect(func() -> void: _next_pose(-1 if pose_tag.get_local_mouse_position().x < pose_tag.size.x * 0.4 and not use_pad else 1))
	card_ui.add_child(pose_tag)
	settings_button = _btn("SETTINGS", 24, Color(0.12, 0.02, 0.08))
	settings_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	settings_button.offset_right = -36
	settings_button.offset_left = -226
	settings_button.offset_top = 22
	settings_button.offset_bottom = 72
	settings_button.pressed.connect(_open_settings)
	card_ui.add_child(settings_button)
	settings_ui = Control.new()
	settings_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings_ui.mouse_filter = Control.MOUSE_FILTER_STOP
	settings_ui.visible = false
	settings_ui.theme = Theme.new()
	settings_ui.theme.default_font = Pop.f()
	root.add_child(settings_ui)
	var dim := ColorRect.new()
	dim.color = Color(0.075, 0.03, 0.15, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_ui.add_child(dim)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.14
	panel.anchor_right = 0.86
	panel.anchor_top = 0.12
	panel.anchor_bottom = 0.88
	var ps := _pop_box(Color(0.17, 0.08, 0.33), Color.WHITE, 6, 34, 32)
	panel.add_theme_stylebox_override("panel", ps)
	settings_ui.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 11)
	panel.add_child(vb)
	var title := Label.new()
	title.text = "SETTINGS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pop_label(title, 60)
	vb.add_child(title)
	var note := Label.new()
	note.text = "Add your own pictures (png, jpg, webp). They are copied into the game's save folder and stay there between sessions."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 20)
	note.add_theme_color_override("font_color", Color(0.8, 0.78, 0.92))
	vb.add_child(note)
	var frame_vb := vb
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	frame_vb.add_child(scroll)
	vb = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 11)
	scroll.add_child(vb)
	for sw in [["Full screen", fullscreen], ["Ragdoll when she misses", ragdoll_on], ["Motion blur", blur_level > 0], ["Background blur", focus_level > 0]]:
		var wrow := HBoxContainer.new()
		vb.add_child(wrow)
		var wlab := Label.new()
		wlab.text = sw[0]
		wlab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wlab.add_theme_font_size_override("font_size", 26)
		wrow.add_child(wlab)
		var wb := _btn("ON" if sw[1] else "OFF", 22, Color(0.78, 0.08, 0.31))
		wb.custom_minimum_size.x = 120
		wrow.add_child(wb)
		if sw[0] == "Full screen":
			full_button = wb
			wb.pressed.connect(func() -> void:
				_set_fullscreen(not fullscreen)
				_save_options())
		elif sw[0] == "Background blur":
			wb.text = ["OFF", "SOFT", "STRONG"][focus_level]
			wb.pressed.connect(func() -> void:
				focus_level = (focus_level + 1) % 3
				wb.text = ["OFF", "SOFT", "STRONG"][focus_level]
				_save_options())
		elif sw[0] == "Motion blur":
			blur_button = wb
			wb.text = ["OFF", "LOW", "HIGH"][blur_level]
			wb.pressed.connect(func() -> void:
				blur_level = (blur_level + 2) % 3
				blur_button.text = ["OFF", "LOW", "HIGH"][blur_level]
				_save_options())
		else:
			rag_button = wb
			wb.pressed.connect(func() -> void:
				ragdoll_on = not ragdoll_on
				rag_button.text = "ON" if ragdoll_on else "OFF"
				_save_options())
	var arow := HFlowContainer.new()
	arow.add_theme_constant_override("h_separation", 12)
	arow.add_theme_constant_override("v_separation", 9)
	vb.add_child(arow)
	var alab := Label.new()
	alab.text = "Arena look"
	alab.custom_minimum_size.x = 150
	alab.add_theme_font_size_override("font_size", 26)
	arow.add_child(alab)
	for i in STYLES.size():
		var ab := _btn(str(STYLES[i]["name"]).to_upper(), 20, Color(0.78, 0.08, 0.31) if STYLES[i]["name"] == ST["name"] else Color(0.1, 0.05, 0.08))
		ab.pressed.connect(func() -> void:
			var cf := ConfigFile.new()
			cf.load("user://settings.cfg")
			cf.set_value("look", "arena", i)
			cf.save("user://settings.cfg")
			get_tree().reload_current_scene())
		arow.add_child(ab)
	for opt in ([["Zen music", "zen_music", "off", "louder"]] if zen else []) + [["Sound", "sound_vol", "off", "loud"], ["Colors", "color_amt", "muted", "vivid"]]:
		var orow := HBoxContainer.new()
		orow.add_theme_constant_override("separation", 14)
		vb.add_child(orow)
		var olab := Label.new()
		olab.text = opt[0]
		olab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		olab.add_theme_font_size_override("font_size", 26)
		orow.add_child(olab)
		var lo := Label.new()
		lo.text = opt[2]
		var hi := Label.new()
		hi.text = opt[3]
		hi.custom_minimum_size.x = 128
		for l in [lo, hi]:
			l.add_theme_font_size_override("font_size", 19)
			l.add_theme_color_override("font_color", Color(0.8, 0.78, 0.92))
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = float(get(opt[1]))
		sl.custom_minimum_size = Vector2(330, 34)
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sl.focus_mode = Control.FOCUS_NONE
		for st in [["slider", Pop.INK], ["grabber_area", Pop.AMBER], ["grabber_area_highlight", Pop.YELLOW]]:
			var ssb := StyleBoxFlat.new()
			ssb.bg_color = st[1]
			ssb.set_corner_radius_all(7)
			ssb.content_margin_top = 7
			ssb.content_margin_bottom = 7
			sl.add_theme_stylebox_override(st[0], ssb)
		var key: String = opt[1]
		sl.value_changed.connect(func(v: float) -> void:
			set(key, v)
			_apply_color()
			_apply_ball())
		sl.drag_ended.connect(func(_c: bool) -> void: _save_options())
		orow.add_child(lo)
		orow.add_child(sl)
		orow.add_child(hi)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 14)
	vb.add_child(brow)
	var blab := Label.new()
	blab.text = "Ball physics"
	blab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	blab.add_theme_font_size_override("font_size", 26)
	brow.add_child(blab)
	var bgo := _btn("CHOOSE OR TUNE YOUR BALL", 20, HOT)
	bgo.pressed.connect(func() -> void:
		_close_settings()
		if state in [State.CARD, State.POSITION]:
			shop.tab = 0
			shop.start())
	brow.add_child(bgo)
	if _packs_dir() != "":
		var prow := HBoxContainer.new()
		prow.add_theme_constant_override("separation", 14)
		vb.add_child(prow)
		var plab := Label.new()
		plab.text = "Character packs:  %d installed" % packs.size()
		plab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		plab.add_theme_font_size_override("font_size", 26)
		prow.add_child(plab)
		var padd := _btn("ADD PACK", 22, Color(0.78, 0.08, 0.31))
		padd.pressed.connect(func() -> void: pack_dialog.popup_centered())
		prow.add_child(padd)
		var popen := _btn("OPEN FOLDER", 22, Color(0.1, 0.05, 0.08))
		popen.pressed.connect(func() -> void: OS.shell_open(_packs_dir()))
		prow.add_child(popen)
		pack_dialog = FileDialog.new()
		pack_dialog.access = FileDialog.ACCESS_FILESYSTEM
		pack_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		pack_dialog.use_native_dialog = true
		pack_dialog.title = "Choose a character pack"
		pack_dialog.filters = PackedStringArray(["*.zip ; Character packs"])
		pack_dialog.size = Vector2i(900, 600)
		pack_dialog.file_selected.connect(_pack_chosen)
		add_child(pack_dialog)
		for c in all_chars:
			if pack_files.has(c):
				_pack_row(vb, c)
	if all_chars.size() > 1:
		var hrow := HFlowContainer.new()
		hrow.add_theme_constant_override("h_separation", 12)
		hrow.add_theme_constant_override("v_separation", 9)
		vb.add_child(hrow)
		var hlab := Label.new()
		hlab.text = "Girls in the game"
		hlab.custom_minimum_size.x = 230
		hlab.add_theme_font_size_override("font_size", 26)
		hrow.add_child(hlab)
		for c in all_chars:
			var hb := _btn("", 20, HOT)
			hide_rows[c] = hb
			hb.pressed.connect(_toggle_girl.bind(c))
			hrow.add_child(hb)
	settings_rows = {}
	var targets := []
	for c in CHARS:
		targets.append([c, "%s's gallery" % _disp(c)])
	targets.append(["_posters", "Lane wall pictures"])
	for t in targets:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		vb.add_child(row)
		var lab := Label.new()
		lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.add_theme_font_size_override("font_size", 26)
		row.add_child(lab)
		var add := _btn("ADD PICTURES", 22, Color(0.78, 0.08, 0.31))
		add.pressed.connect(_pick_pictures.bind(t[0]))
		row.add_child(add)
		var clr := _btn("CLEAR", 22, Color(0.1, 0.05, 0.08))
		clr.pressed.connect(_clear_pictures.bind(t[0]))
		row.add_child(clr)
		settings_rows[t[0]] = [lab, t[1]]
	if _models_dir() != "":
		for c in CHARS:
			var lrow := HBoxContainer.new()
			lrow.add_theme_constant_override("separation", 14)
			vb.add_child(lrow)
			var llab := Label.new()
			llab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			llab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			llab.add_theme_font_size_override("font_size", 26)
			lrow.add_child(llab)
			for w in [["ADD POSE", true], ["CHANGE POSE 1", false]]:
				var lpick := _btn(w[0], 22, Color(0.78, 0.08, 0.31) if w[1] else Color(0.1, 0.05, 0.08))
				lpick.pressed.connect(func() -> void:
					model_target = c
					model_add = w[1]
					model_dialog.popup_centered())
				lrow.add_child(lpick)
			var lres := _btn("RESET", 22, Color(0.1, 0.05, 0.08))
			lres.pressed.connect(_reset_locker_model.bind(c))
			lrow.add_child(lres)
			model_rows[c] = llab
		model_dialog = FileDialog.new()
		model_dialog.access = FileDialog.ACCESS_FILESYSTEM
		model_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		model_dialog.use_native_dialog = true
		model_dialog.title = "Choose a locker room model"
		model_dialog.filters = PackedStringArray(["*.glb, *.fbx ; 3D models"])
		model_dialog.size = Vector2i(900, 600)
		model_dialog.file_selected.connect(_locker_model_chosen)
		add_child(model_dialog)
		var prow2 := HBoxContainer.new()
		prow2.add_theme_constant_override("separation", 14)
		vb.add_child(prow2)
		prop_label = Label.new()
		prop_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		prop_label.add_theme_font_size_override("font_size", 26)
		prow2.add_child(prop_label)
		var padd2 := _btn("ADD PROP", 22, Color(0.78, 0.08, 0.31))
		padd2.pressed.connect(func() -> void:
			model_target = "_prop"
			model_dialog.popup_centered())
		prow2.add_child(padd2)
		var pclr := _btn("REMOVE ALL", 22, Color(0.1, 0.05, 0.08))
		pclr.pressed.connect(func() -> void:
			for f in _my_props():
				DirAccess.remove_absolute(f)
			prop_places.clear()
			_build_props()
			_refresh_settings()
			settings_status.text = "Props removed. The files you picked them from are untouched.")
		prow2.add_child(pclr)
		var crow := HBoxContainer.new()
		crow.add_theme_constant_override("separation", 14)
		vb.add_child(crow)
		party_label = Label.new()
		party_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		party_label.add_theme_font_size_override("font_size", 26)
		crow.add_child(party_label)
		var cadd := _btn("ADD CELEBRATION", 22, Color(0.78, 0.08, 0.31))
		cadd.pressed.connect(func() -> void:
			model_target = "_party"
			model_dialog.popup_centered())
		crow.add_child(cadd)
		var cclr := _btn("REMOVE ALL", 22, Color(0.1, 0.05, 0.08))
		cclr.pressed.connect(func() -> void:
			for f in _party_files():
				DirAccess.remove_absolute(f)
			_party_changed("Your celebrations were removed. The files you picked them from are untouched."))
		crow.add_child(cclr)
		party_flow = HFlowContainer.new()
		party_flow.add_theme_constant_override("h_separation", 12)
		party_flow.add_theme_constant_override("v_separation", 9)
		vb.add_child(party_flow)
		var mrow := HBoxContainer.new()
		mrow.add_theme_constant_override("separation", 14)
		vb.add_child(mrow)
		var mlab := Label.new()
		mlab.text = "All models folder"
		mlab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mlab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mlab.add_theme_font_size_override("font_size", 26)
		mrow.add_child(mlab)
		var mopen := _btn("OPEN FOLDER", 22, Color(0.78, 0.08, 0.31))
		mopen.pressed.connect(func() -> void: OS.shell_open(_models_dir()))
		mrow.add_child(mopen)
		var mre := _btn("RELOAD MODELS", 22, Color(0.1, 0.05, 0.08))
		mre.pressed.connect(_reload_models)
		mrow.add_child(mre)
	if not OS.has_feature("web"):
		_maintenance_rows(vb)
	vb = frame_vb
	settings_status = Label.new()
	settings_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	settings_status.add_theme_font_size_override("font_size", 20)
	settings_status.add_theme_color_override("font_color", Color(0.5, 0.95, 1.0))
	vb.add_child(settings_status)
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 20)
	vb.add_child(bottom)
	var folder := _btn("OPEN PICTURES FOLDER", 22, Color(0.12, 0.02, 0.08))
	folder.pressed.connect(func():
		DirAccess.make_dir_recursive_absolute("user://gallery")
		OS.shell_open(ProjectSettings.globalize_path("user://")))
	bottom.add_child(folder)
	var cbtn := _btn("CONTROLS", 22, Color(0.12, 0.02, 0.08))
	cbtn.pressed.connect(_open_controls)
	bottom.add_child(cbtn)
	var done := _btn("DONE", 26, Color(0.78, 0.08, 0.31))
	done.pressed.connect(_close_settings)
	bottom.add_child(done)
	# file picker (the system's own dialog on desktop)
	file_dialog = FileDialog.new()
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.use_native_dialog = true
	file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Pictures"])
	file_dialog.title = "Choose pictures"
	file_dialog.size = Vector2i(900, 600)
	file_dialog.files_selected.connect(_pictures_chosen)
	root.add_child(file_dialog)
	_refresh_settings()


func _toggle_party(k: String) -> void:
	var n: String = party_names[k]
	if n in party_off:
		party_off.erase(n)
	elif party.filter(func(q: String) -> bool: return not party_names[q] in party_off).size() < 2:
		settings_status.text = "At least one celebration has to stay on."
		return
	else:
		party_off.append(n)
	_refresh_settings.call_deferred()


func _toggle_girl(c: String) -> void:
	# takes effect when Settings closes; her files and pictures stay where they are
	if c in hidden_chars:
		hidden_chars.erase(c)
	elif hidden_chars.size() + 1 >= all_chars.size():
		settings_status.text = "At least one girl has to stay in the game."
		return
	else:
		hidden_chars.append(c)
	hide_changed = true
	_refresh_settings()


func _maintenance_rows(vb: VBoxContainer) -> void:
	var ur := HBoxContainer.new()
	ur.add_theme_constant_override("separation", 14)
	vb.add_child(ur)
	var ul := Label.new()
	ul.text = "Unlocks (for testing)"
	ul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ul.add_theme_font_size_override("font_size", 26)
	ur.add_child(ul)
	for q in [["UNLOCK ALL", true], ["START OVER", false]]:
		var ub := _btn(q[0], 22, Color(0.78, 0.08, 0.31) if q[1] else Color(0.1, 0.05, 0.08))
		ub.pressed.connect(func() -> void:
			shop.give_all(q[1])
			if settings_status != null:
				settings_status.text = "Everything is unlocked." if q[1] else "Back to %d tokens and nothing unlocked." % shop.tokens)
		ur.add_child(ub)
	# back up, restore and patch
	for r in [["Back up everything you added", [["BACK UP", 0], ["RESTORE", 1]]], ["Game version %s" % FileAccess.get_file_as_string("res://version.txt"), [["INSTALL PATCH", 2]]]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		vb.add_child(row)
		var lab := Label.new()
		lab.text = r[0]
		lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lab.add_theme_font_size_override("font_size", 26)
		row.add_child(lab)
		for b in r[1]:
			var fd := FileDialog.new()
			fd.access = FileDialog.ACCESS_FILESYSTEM
			fd.use_native_dialog = true
			fd.size = Vector2i(900, 600)
			fd.file_mode = FileDialog.FILE_MODE_SAVE_FILE if b[1] == 0 else FileDialog.FILE_MODE_OPEN_FILE
			fd.filters = PackedStringArray(["*.pck ; Game patch"] if b[1] == 2 else ["*.zip ; Backup"])
			fd.title = ["Save a backup", "Choose a backup to restore", "Choose a patch"][b[1]]
			fd.file_selected.connect([_backup_to, _restore_from, _install_patch][b[1]])
			add_child(fd)
			var bt := _btn(b[0], 22, Color(0.78, 0.08, 0.31) if b[1] != 1 else Color(0.1, 0.05, 0.08))
			bt.pressed.connect(func() -> void:
				if b[1] == 0:
					fd.current_file = "WaifuStrikers-Backup-%s.zip" % Time.get_date_string_from_system()
				fd.popup_centered())
			row.add_child(bt)


func _backup_roots() -> Dictionary:
	# name inside the backup -> where it lives on this computer
	return {"packs": _packs_dir(), "models": _models_dir(), "gallery": "user://gallery", "posters": "user://posters"}


func _files_under(dir: String, rel := "") -> Array:
	var out: Array = []
	var at := dir.path_join(rel) if rel != "" else dir
	for f in DirAccess.get_files_at(at):
		out.append(rel.path_join(f) if rel != "" else f)
	for d in DirAccess.get_directories_at(at):
		out.append_array(_files_under(dir, rel.path_join(d) if rel != "" else d))
	return out


func _backup_to(path: String) -> void:
	if path.get_extension().to_lower() != "zip":
		path += ".zip"
	settings_status.text = "Backing up..."
	await get_tree().process_frame
	await get_tree().process_frame
	_save_options()
	var z := ZIPPacker.new()
	if z.open(path) != OK:
		settings_status.text = "Couldn't write there. Try another folder."
		return
	var n := 0
	var ok := true
	var roots := _backup_roots()
	var jobs: Array = [["settings.cfg", "user://settings.cfg"]]
	for r in roots:
		if str(roots[r]) != "":
			for f in _files_under(roots[r]):
				if f.get_extension().to_lower() != "txt":
					jobs.append(["%s/%s" % [r, f], str(roots[r]).path_join(f)])
	for j in jobs:
		if not FileAccess.file_exists(j[1]) or j[1] == path:
			continue
		var data := FileAccess.get_file_as_bytes(j[1])
		ok = ok and z.start_file(j[0]) == OK and z.write_file(data) == OK and z.close_file() == OK
		n += 1
	ok = z.close() == OK and ok
	settings_status.text = ("Backed up %d files to %s." % [n, path.get_file()]) if ok else "The backup didn't finish (disk full?). Don't rely on that file."


func _restore_from(path: String) -> void:
	# puts everything from a backup back; same-named files are replaced, anything else you have stays
	settings_status.text = "Restoring..."
	await get_tree().process_frame
	await get_tree().process_frame
	var z := ZIPReader.new()
	if z.open(path) != OK:
		settings_status.text = "That isn't a readable backup."
		return
	var roots := _backup_roots()
	var n := 0
	var failed := 0
	for inner in z.get_files():
		var ext := inner.get_extension().to_lower()
		var dst := ""
		if inner == "settings.cfg":
			dst = "user://settings.cfg"
		else:
			var top := inner.get_slice("/", 0)
			var rest := inner.substr(top.length() + 1)
			# only the kinds of files the game itself backs up, and never outside those folders
			if roots.has(top) and str(roots[top]) != "" and rest != "" and not rest.contains("..") and not rest.contains(":") and not rest.contains("\\") and not rest.begins_with("/") and ext in ["zip", "glb", "gltf", "fbx", "png", "jpg", "jpeg", "webp"]:
				dst = str(roots[top]).path_join(rest)
		if dst == "":
			continue
		DirAccess.make_dir_recursive_absolute(dst.get_base_dir())
		var w := FileAccess.open(dst, FileAccess.WRITE)
		if w == null:
			failed += 1
			continue
		w.store_buffer(z.read_file(inner))
		w.close()
		n += 1
	z.close()
	if n == 0:
		settings_status.text = "There is nothing from this game in that zip."
		return
	if failed > 0:
		settings_status.text = "Restored %d files, but %d couldn't be written. Restart the game to see them." % [n, failed]
		return
	get_tree().reload_current_scene()


func _install_patch(path: String) -> void:
	var v: int = load("res://boot.gd").patch_version(path.get_file())
	var mine := int(FileAccess.get_file_as_string("res://version.txt"))
	if v < 0:
		settings_status.text = "That isn't a Waifu Strikers patch. They are named WaifuBowling-Patch-19.pck."
		return
	if v <= mine:
		settings_status.text = "You already have version %d." % mine
		return
	DirAccess.make_dir_recursive_absolute("user://patches")
	if DirAccess.copy_absolute(path, "user://patches/" + path.get_file()) != OK:
		settings_status.text = "The patch couldn't be copied (disk full?)."
		return
	settings_status.text = "Installed. Restarting..."
	OS.set_restart_on_exit(true)
	get_tree().quit()


func _locker_files(c: String, all := true) -> Array:
	# every locker-room pose she has in the models folder
	var out: Array = []
	for i in range(1, 9):
		for e in ["glb", "fbx", "gltf"]:
			var f := _models_dir().path_join("%s_locker%s.%s" % [c, "" if i == 1 else str(i), e])
			if FileAccess.file_exists(f) and (all or i == 1):
				out.append(f)
	return out


func _locker_model_chosen(src: String) -> void:
	# copy the chosen file into the models folder under the right name and show it straight away
	var ext := src.get_extension().to_lower()
	if model_target == "_party":
		DirAccess.make_dir_recursive_absolute(_party_dir())
		var to := _party_dir().path_join(src.get_file().validate_filename())
		if src.simplify_path() != to.simplify_path() and DirAccess.copy_absolute(src, to) != OK:
			settings_status.text = "Couldn't copy that file into the game's models folder."
			return
		if party_cache.get(to) != null:
			party_cache[to].free()
		party_cache.erase(to)
		if _party_clip(to) == null:
			DirAccess.remove_absolute(to)
			settings_status.text = "That file has no Mixamo-style skeleton with a movement in it, so it can't be a celebration."
			return
		_party_changed("Celebration added. She picks one at random after a strike or a spare.")
		return
	if model_target == "_prop":
		_prop_chosen(src)
		return
	var slot := "locker"
	if model_add:
		slot = ""
		for i in range(2, 9):
			if _find_model(model_target, "locker%d" % i) == "":
				slot = "locker%d" % i
				break
		if slot == "":
			settings_status.text = "%s already has 8 poses, which is the most she can have." % _disp(model_target)
			return
	var dst := _models_dir().path_join("%s_%s.%s" % [model_target, slot, ext])
	DirAccess.make_dir_recursive_absolute(_models_dir())
	if src.simplify_path() != dst.simplify_path():
		var err := DirAccess.copy_absolute(src, dst)
		if err != OK:
			settings_status.text = "Couldn't copy that model into the game's models folder (%s)." % error_string(err)
			return
	if not model_add:
		for f in _locker_files(model_target, false):
			if f != dst:
				DirAccess.remove_absolute(f)
	_reload_models()
	_refresh_settings()


func _reset_locker_model(c: String) -> void:
	# removes the game's copy only; the original file you picked is untouched
	for f in _locker_files(c):
		DirAccess.remove_absolute(f)
	_reload_models()
	_refresh_settings()
	settings_status.text = "%s is back to the locker room poses she came with." % _disp(c)


func _refresh_settings() -> void:
	if settings_ui == null:
		return
	for c in hide_rows:
		var on: bool = not c in hidden_chars
		hide_rows[c].text = "%s  %s" % [_disp(c).to_upper(), "ON" if on else "OFF"]
		hide_rows[c].modulate = Color(1, 1, 1, 1.0 if on else 0.5)
	if party_label != null:
		party_label.text = "Celebrations after a strike or spare"
		for c in party_flow.get_children():
			party_flow.remove_child(c)
			c.queue_free()
		for k in party:
			var on: bool = not party_names[k] in party_off
			var pb := _btn("%s  %s" % [str(party_names[k]).to_upper(), "ON" if on else "OFF"], 20, HOT)
			pb.modulate.a = 1.0 if on else 0.5
			pb.pressed.connect(_toggle_party.bind(k))
			party_flow.add_child(pb)
	if prop_label != null:
		var n_mine := _my_props().size()
		prop_label.text = "Locker room props:  %d" % n_mine
	for c in model_rows:
		var np := _pose_kinds(c).size()
		model_rows[c].text = "%s's locker poses:  %d%s" % [_disp(c), np, "" if _locker_files(c).is_empty() else " (yours added)"]
	for k in settings_rows:
		var n: int = (galleries.get(k, []) as Array).size()
		var extra := ""
		if k == "_posters" and n == 0:
			extra = " (walls use the gallery pictures)"
		settings_rows[k][0].text = "%s:  %d picture%s%s" % [settings_rows[k][1], n, "" if n == 1 else "s", extra]


func _open_settings() -> void:
	if state != State.CARD or gallery_open:
		return
	card_drag = false
	settings_open = true
	settings_status.text = "This build can't browse files here: use a desktop build to add pictures." if OS.has_feature("web") else pack_note
	_refresh_settings()
	settings_ui.visible = true
	_hints()
	_menu_focus()


func _close_settings() -> void:
	_save_options()
	if hide_changed:
		get_tree().reload_current_scene()
		return
	settings_open = false
	settings_ui.visible = false
	_hints()
	_menu_focus()


func _pick_pictures(target: String) -> void:
	if OS.has_feature("web"):
		return
	pick_target = target
	file_dialog.popup_centered()


func _pictures_chosen(paths: PackedStringArray) -> void:
	var dir := _pic_dir(pick_target)
	DirAccess.make_dir_recursive_absolute(dir)
	var added := 0
	for src in paths:
		# keep the name, but never overwrite an earlier picture
		var name := src.get_file()
		var dst := dir.path_join(name)
		var n := 2
		while FileAccess.file_exists(dst):
			dst = dir.path_join("%s_%d.%s" % [name.get_basename(), n, name.get_extension()])
			n += 1
		if DirAccess.copy_absolute(src, dst) == OK:
			added += 1
	_reload_pictures()
	settings_status.text = "Added %d picture%s to %s." % [added, "" if added == 1 else "s", settings_rows[pick_target][1]]


func _clear_pictures(target: String) -> void:
	# removes only the pictures that were added from this screen
	var dir := _pic_dir(target)
	var removed := 0
	var d := DirAccess.open(dir)
	if d != null:
		for f in d.get_files():
			if d.remove(f) == OK:
				removed += 1
	_reload_pictures()
	settings_status.text = "Removed %d added picture%s from %s." % [removed, "" if removed == 1 else "s", settings_rows[target][1]]


# ---------------------------------------------------------------- gallery screen (opened by clicking the locker picture)

func _load_fonts() -> void:
	font_neon = load("res://fonts/Neonderthaw-Regular.ttf")
	var fv := FontVariation.new()
	fv.base_font = load("res://fonts/Quicksand.ttf")
	fv.variation_opentype = {"wght": 700}
	font_ui = fv


func _neon_label(l: Label, size: int, col: Color) -> void:
	# neon-sign look: pale core, coloured tube outline, soft glow behind
	l.add_theme_font_override("font", font_neon)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col.lerp(Color(1, 1, 1), 0.72))
	l.add_theme_color_override("font_outline_color", col)
	l.add_theme_constant_override("outline_size", maxi(4, size / 14))
	l.add_theme_color_override("font_shadow_color", Color(col.r, col.g, col.b, 0.42))
	l.add_theme_constant_override("shadow_outline_size", maxi(14, size / 3))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 0)


func _neon_label3d(l: Label3D, col: Color) -> void:
	l.font = font_neon
	l.modulate = col.lerp(Color(1, 1, 1), 0.7)
	l.outline_modulate = col


func _pop_label(l: Label, fs: int) -> void:
	l.add_theme_font_override("font", Pop.f())
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", Color(1, 1, 1))
	l.add_theme_color_override("font_outline_color", Pop.INK)
	l.add_theme_constant_override("outline_size", int(fs * 0.26))


func _pop_box(fill: Color, line: Color, lw := 5, rad := 26, pad := 26) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = line
	sb.set_border_width_all(lw)
	sb.set_corner_radius_all(rad)
	sb.corner_detail = 12
	sb.set_content_margin_all(pad)
	sb.shadow_color = Color(0.03, 0.01, 0.08, 0.55)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(0, 8)
	return sb


func _btn(text: String, size: int, col: Color) -> Button:
	# chunky arcade button: pink for the main choice, purple for the rest, with a hard shadow it sinks into
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Pop.f())
	b.add_theme_font_size_override("font_size", size)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, Color(1, 1, 1))
	b.add_theme_color_override("font_outline_color", Pop.INK)
	b.add_theme_constant_override("outline_size", int(size * 0.24))
	var fill: Color = Pop.PINK if col.r > 0.6 else Pop.PURPLE.darkened(0.12)
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = fill if st == "normal" else (fill.lightened(0.16) if st == "hover" else fill.darkened(0.14))
		sb.border_color = Color.WHITE if st == "hover" else Pop.INK
		sb.set_border_width_all(4)
		sb.set_corner_radius_all(18)
		sb.corner_detail = 10
		sb.content_margin_left = 24
		sb.content_margin_right = 24
		sb.content_margin_top = 9
		sb.content_margin_bottom = 9
		sb.shadow_color = Color("0b0419", 0.8)
		sb.shadow_size = 1
		sb.shadow_offset = Vector2(0, 6 if st != "pressed" else 2)
		b.add_theme_stylebox_override(st, sb)
	var fo := StyleBoxFlat.new()
	fo.draw_center = false
	fo.border_color = Pop.YELLOW
	fo.set_border_width_all(5)
	fo.set_corner_radius_all(21)
	fo.set_expand_margin_all(4)
	b.add_theme_stylebox_override("focus", fo)
	return b


func _menu_focus() -> void:
	# with a controller, menus can be walked with the D-pad or stick; with a mouse, nothing needs a highlight
	var top: Control = controls_ui if controls_open else (settings_ui if settings_open else (shop if shop.open else (own if own.open else null)))
	for ui in [controls_ui, settings_ui, shop, own]:
		if ui == null:
			continue
		for t in ["Button", "HSlider"]:
			for c in ui.find_children("*", t, true, false):
				c.focus_mode = Control.FOCUS_ALL if use_pad and ui == top else Control.FOCUS_NONE
	if use_pad and top != null:
		for c in top.find_children("*", "Button", true, false):
			if c.is_visible_in_tree():
				c.grab_focus()
				break


func _build_controls_ui(root: Control) -> void:
	controls_ui = Control.new()
	controls_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	controls_ui.mouse_filter = Control.MOUSE_FILTER_STOP
	controls_ui.visible = false
	controls_ui.theme = Theme.new()
	controls_ui.theme.default_font = Pop.f()
	root.add_child(controls_ui)
	var dim := ColorRect.new()
	dim.color = Color(0.075, 0.03, 0.15, 0.95)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_ui.add_child(dim)
	var mid := Control.new()
	mid.set_anchors_preset(Control.PRESET_CENTER)
	mid.offset_left = -780
	mid.offset_right = 780
	mid.offset_top = -430
	mid.offset_bottom = 430
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_ui.add_child(mid)
	var title := Label.new()
	title.text = "CONTROLS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(1560, 90)
	_pop_label(title, 72)
	mid.add_child(title)
	var box := _pop_box(Color(0.17, 0.08, 0.33), Color.WHITE, 6, 30, 18)
	var lp := Panel.new()
	lp.add_theme_stylebox_override("panel", box)
	lp.position = Vector2(0, 104)
	lp.size = Vector2(900, 640)
	mid.add_child(lp)
	pad_view = load("res://pad_view.gd").new()
	pad_view.ctl = ctl
	pad_view.f_ui = Pop.f()
	pad_view.position = Vector2(10, 70)
	pad_view.size = Vector2(925, 500)
	pad_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lp.add_child(pad_view)
	var rp := PanelContainer.new()
	rp.add_theme_stylebox_override("panel", box)
	rp.position = Vector2(920, 104)
	rp.size = Vector2(640, 640)
	mid.add_child(rp)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	rp.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	for h in [["Press a button to change it", 0], ["Keyboard", 128], ["Controller", 118]]:
		var hl := Label.new()
		hl.text = h[0]
		hl.add_theme_font_size_override("font_size", 18)
		hl.add_theme_color_override("font_color", GOLD)
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if h[1] > 0 else HORIZONTAL_ALIGNMENT_LEFT
		hl.custom_minimum_size.x = h[1]
		if h[1] == 0:
			hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(hl)
	for a in ctl.LIST:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		vb.add_child(row)
		var l := Label.new()
		l.text = a[1]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_font_size_override("font_size", 19)
		row.add_child(l)
		for pad in [false, true]:
			var b := _btn("", 17, Color(0.17, 0.08, 0.2))
			for st in ["normal", "hover", "pressed"]:
				var sb: StyleBoxFlat = b.get_theme_stylebox(st)
				sb.set_corner_radius_all(9)
				sb.content_margin_left = 6
				sb.content_margin_right = 6
				sb.content_margin_top = 5
				sb.content_margin_bottom = 5
				sb.set_border_width_all(3)
				sb.shadow_size = 0
			b.custom_minimum_size = Vector2(118, 36)
			b.pressed.connect(func() -> void:
				if rebinding.is_empty():
					rebinding = [a[0], pad, b, Time.get_ticks_msec()]
					b.text = "press..." )
			row.add_child(b)
			rebind_rows.append([b, a[0], pad])
	controls_note = Label.new()
	controls_note.position = Vector2(0, 752)
	controls_note.size = Vector2(1560, 30)
	controls_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_note.add_theme_font_size_override("font_size", 19)
	controls_note.add_theme_color_override("font_color", Color(0.82, 0.74, 0.82))
	mid.add_child(controls_note)
	var bot := HBoxContainer.new()
	bot.alignment = BoxContainer.ALIGNMENT_CENTER
	bot.add_theme_constant_override("separation", 20)
	bot.position = Vector2(0, 792)
	bot.size = Vector2(1560, 52)
	mid.add_child(bot)
	var rs := _btn("RESET TO DEFAULT", 22, Color(0.12, 0.02, 0.08))
	rs.pressed.connect(func() -> void:
		ctl.reset()
		ctl.apply()
		ctl.save()
		_controls_refresh())
	bot.add_child(rs)
	var dn := _btn("DONE", 24, Color(0.78, 0.08, 0.31))
	dn.pressed.connect(_close_controls)
	bot.add_child(dn)


func _controls_refresh() -> void:
	for r in rebind_rows:
		r[0].text = ctl.label(r[1], r[2])
	pad_view.queue_redraw()
	controls_note.text = "Mouse: click the ball to pick the kick spot, drag to turn her in the locker room, hold the left button for power.   Keys 1 to 5: quick shots."


func _open_controls() -> void:
	controls_open = true
	controls_ui.visible = true
	_controls_refresh()
	_hints()
	_menu_focus()


func _close_controls() -> void:
	controls_open = false
	rebinding = []
	controls_ui.visible = false
	_hints()
	_menu_focus()


func _rebind(event: InputEvent) -> void:
	# waiting for the new key or button; Esc (or two seconds of the wrong device) leaves it as it was
	get_viewport().set_input_as_handled()
	if Time.get_ticks_msec() - int(rebinding[3]) < 150 or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey and event.physical_keycode == KEY_ESCAPE:
		pass
	elif rebinding[1] and event is InputEventJoypadButton:
		ctl.bind(rebinding[0], event.button_index, true)
	elif not rebinding[1] and event is InputEventKey:
		if event.physical_keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]:
			controls_note.text = "The arrows and 1 to 5 are kept for the kick spot. Pick another key."
			return
		ctl.bind(rebinding[0], event.physical_keycode, false)
	elif not (event is InputEventMouseButton):
		return
	rebinding = []
	_controls_refresh()


func _build_gallery_ui(root: Control) -> void:
	# always-visible button on the locker page
	bowl_button = _btn("PLAY", 58, Color(0.78, 0.08, 0.31))
	shop_button = _btn("UNLOCKS   %d" % shop.tokens, 27, Color(0.36, 0.12, 0.72))
	var gb := _btn("GALLERY", 23, Color(0.36, 0.12, 0.72))
	for q in [[bowl_button, -304, -36, -178, -80], [shop_button, -304, -36, -252, -194], [gb, -304, -36, -320, -266]]:
		var bt: Button = q[0]
		bt.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		bt.offset_left = q[1]
		bt.offset_right = q[2]
		bt.offset_top = q[3]
		bt.offset_bottom = q[4]
		card_ui.add_child(bt)
	for st in ["normal", "hover", "pressed"]:
		var bs: StyleBoxFlat = bowl_button.get_theme_stylebox(st)
		bs.set_corner_radius_all(28)
		bs.set_border_width_all(6)
		bs.border_color = Color.WHITE
	bowl_button.pressed.connect(func(): if state == State.CARD and not gallery_open: _play())
	shop_button.pressed.connect(func(): if state == State.CARD and not gallery_open: shop.start())
	gb.pressed.connect(_open_gallery)
	# the gallery screen
	gallery_ui = Control.new()
	gallery_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	gallery_ui.mouse_filter = Control.MOUSE_FILTER_STOP
	gallery_ui.visible = false
	root.add_child(gallery_ui)
	var dim := ColorRect.new()
	dim.color = Color(0.075, 0.03, 0.15, 0.95)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gallery_ui.add_child(dim)
	gal_title = Label.new()
	gal_title.anchor_left = 0.0
	gal_title.anchor_right = 1.0
	gal_title.anchor_top = 0.015
	gal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pop_label(gal_title, 72)
	gallery_ui.add_child(gal_title)
	# picture frame: thick locker-pink border with a white inner mat, like a framed print
	var frame := PanelContainer.new()
	frame.anchor_left = 0.16
	frame.anchor_right = 0.84
	frame.anchor_top = 0.155
	frame.anchor_bottom = 0.8
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color(0.1, 0.02, 0.06)
	fs.border_color = GOLD
	fs.set_border_width_all(4)
	fs.set_corner_radius_all(18)
	fs.set_content_margin_all(22)
	fs.shadow_color = Color(1.0, 0.3, 0.7, 0.4)
	fs.shadow_size = 30
	frame.add_theme_stylebox_override("panel", fs)
	gallery_ui.add_child(frame)
	var inner := PanelContainer.new()
	var ins := StyleBoxFlat.new()
	ins.bg_color = Color(0.07, 0.05, 0.12)
	ins.set_corner_radius_all(8)
	inner.add_theme_stylebox_override("panel", ins)
	frame.add_child(inner)
	var stack := Control.new()
	stack.clip_contents = true
	inner.add_child(stack)
	gal_imgs = []
	for i in range(2):
		var tr := TextureRect.new()
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(tr)
		gal_imgs.append(tr)
	gal_empty = Label.new()
	gal_empty.set_anchors_preset(Control.PRESET_FULL_RECT)
	gal_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gal_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gal_empty.add_theme_font_size_override("font_size", 30)
	gal_empty.add_theme_color_override("font_color", Color(0.85, 0.8, 0.95))
	stack.add_child(gal_empty)
	# pin + star decorations on the frame corners
	for d in [["★", 0.145, 0.085, Color(1.0, 0.85, 0.3), -0.2], ["♥", 0.835, 0.09, Color(1.0, 0.45, 0.65), 0.25], ["★", 0.84, 0.765, Color(0.35, 0.9, 1.0), 0.3], ["♥", 0.143, 0.77, Color(1.0, 0.6, 0.8), -0.25]]:
		var st := Label.new()
		st.text = d[0]
		st.anchor_left = d[1]
		st.anchor_top = d[2]
		st.rotation = d[4]
		st.add_theme_font_size_override("font_size", 58)
		st.add_theme_color_override("font_color", d[3])
		st.add_theme_color_override("font_outline_color", Color(0.2, 0.05, 0.3))
		st.add_theme_constant_override("outline_size", 10)
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gallery_ui.add_child(st)
	var prev := _btn("◀", 44, Color(0.12, 0.02, 0.08))
	prev.anchor_left = 0.045
	prev.anchor_top = 0.41
	prev.pressed.connect(func(): _gallery_step(-1))
	gallery_ui.add_child(prev)
	var next := _btn("▶", 44, Color(0.12, 0.02, 0.08))
	next.anchor_left = 0.89
	next.anchor_top = 0.41
	next.pressed.connect(func(): _gallery_step(1))
	gallery_ui.add_child(next)
	var close := _btn("✕  LOCKER", 26, Color(0.12, 0.02, 0.08))
	close.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close.offset_right = -28
	close.offset_left = -248
	close.offset_top = 22
	close.offset_bottom = 76
	close.pressed.connect(_close_gallery)
	gallery_ui.add_child(close)
	gal_count = Label.new()
	gal_count.position = Vector2(34, 30)
	gal_count.add_theme_font_size_override("font_size", 30)
	gal_count.add_theme_color_override("font_color", Color(0.5, 0.95, 1.0))
	gallery_ui.add_child(gal_count)
	var sc := ScrollContainer.new()
	sc.anchor_left = 0.1
	sc.anchor_right = 0.9
	sc.anchor_top = 0.825
	sc.anchor_bottom = 0.985
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	gallery_ui.add_child(sc)
	gal_thumbs = HBoxContainer.new()
	gal_thumbs.alignment = BoxContainer.ALIGNMENT_CENTER
	gal_thumbs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gal_thumbs.add_theme_constant_override("separation", 10)
	sc.add_child(gal_thumbs)


func _open_gallery() -> void:
	if state != State.CARD or gallery_open:
		return
	gallery_open = true
	var c: String = CHARS[char_index]
	gal_list = galleries[c]
	gal_title.text = ("%s's gallery" % _disp(c)).to_upper()
	for ch in gal_thumbs.get_children():
		ch.queue_free()
	for i in range(gal_list.size()):
		var tb := TextureButton.new()
		tb.texture_normal = gal_list[i]
		tb.ignore_texture_size = true
		tb.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
		tb.custom_minimum_size = Vector2(128, 96)
		tb.focus_mode = Control.FOCUS_NONE
		tb.pressed.connect(_gallery_show.bind(i))
		gal_thumbs.add_child(tb)
	gal_empty.visible = gal_list.is_empty()
	gal_empty.text = "No pictures yet.\nAdd some to gallery/%s and they show up here." % c
	gal_imgs[0].texture = null
	gal_imgs[1].texture = null
	gal_idx = -1
	if not gal_list.is_empty():
		_gallery_show(clampi(locker_frame.get("idx", 0), 0, gal_list.size() - 1))
	else:
		gal_count.text = ""
	gallery_ui.visible = true
	gallery_ui.modulate.a = 0.0
	create_tween().tween_property(gallery_ui, "modulate:a", 1.0, 0.25)
	prompt.text = "◀ ▶ : pictures      ESC / G : back to the locker"


func _close_gallery() -> void:
	if not gallery_open:
		return
	gallery_open = false
	var tw := create_tween()
	tw.tween_property(gallery_ui, "modulate:a", 0.0, 0.2)
	tw.tween_callback(func(): gallery_ui.visible = false)
	prompt.text = "◀ ▶ : change player      click her picture or G : gallery      SPACE : bowl"


func _gallery_step(dir: int) -> void:
	if gal_list.size() > 1:
		_gallery_show(posmod(gal_idx + dir, gal_list.size()))


func _gallery_show(i: int) -> void:
	# crossfade the big picture, highlight its thumbnail
	if i == gal_idx or gal_list.is_empty():
		return
	gal_idx = i
	gal_auto = 0.0
	var front: TextureRect = gal_imgs[1]
	var back: TextureRect = gal_imgs[0]
	back.texture = front.texture
	back.modulate.a = 1.0
	front.texture = gal_list[i]
	front.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(front, "modulate:a", 1.0, 0.45)
	tw.tween_property(back, "modulate:a", 0.0, 0.45)
	gal_count.text = "%d / %d" % [i + 1, gal_list.size()]
	var n := 0
	for ch in gal_thumbs.get_children():
		if not ch.is_queued_for_deletion():
			ch.modulate = Color(1, 1, 1) if n == i else Color(0.55, 0.5, 0.65)
			n += 1


func _picture_rect() -> Rect2:
	# where the locker picture is on screen, so it can be clicked
	var a := cam.unproject_position(gallery_node.to_global(Vector3(-0.5, 0.68, 0)))
	var b := cam.unproject_position(gallery_node.to_global(Vector3(0.5, -0.68, 0)))
	return Rect2(a, b - a).abs().grow(12.0)


func _enter_card() -> void:
	card_root.visible = true
	card_ui.visible = true
	score_ui.visible = false
	for z in zen_far:
		z.visible = false
	bowler.visible = false
	ball.visible = false
	aim_arrow.visible = false
	kick_panel.visible = false
	state = State.CARD
	cam_snap = true
	_show_card(char_index)


func _play() -> void:
	# the pond maps are for quiet bowling only
	if zen:
		_leave_card()
	elif not skee.pick.open:
		skee.pick.start()


func _leave_card(game := "bowl") -> void:
	state = State.WAIT
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.29)
	await tw.finished
	card_root.visible = false
	card_ui.visible = false
	skee.enter(game)
	score_ui.visible = not zen
	for z in zen_far:
		z.visible = true
	if built_char != char_index:
		_build_bowler()
	bowler.visible = true
	ball.visible = true
	_enter_position()
	create_tween().tween_property(fade, "color:a", 0.0, 0.46)


func _back_to_lockers() -> void:
	state = State.WAIT
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.29)
	await tw.finished
	_enter_card()
	create_tween().tween_property(fade, "color:a", 0.0, 0.46)


func _show_banner(text: String) -> void:
	banner.text = text
	banner.modulate.a = 1.0
	banner.pivot_offset = banner.size * 0.5
	banner.scale = Vector2(0.4, 0.4)
	var tw := create_tween()
	tw.tween_property(banner, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.1)
	tw.tween_property(banner, "modulate:a", 0.0, 0.4)


func _cheer() -> void:
	# one of the celebrations switched on in Settings, never the same one twice in a row if there's a choice
	var on: Array = party.filter(func(k: String) -> bool: return not party_names[k] in party_off)
	if on.is_empty():
		on = party
	if on.size() > 1:
		on = on.filter(func(k: String) -> bool: return k != last_party)
	var pick: String = on.pick_random()
	last_party = pick
	var d: Array = PARTIES.get(pick, ["", 0.0, 8.0])
	party_from = d[1]
	party_to = d[2]
	_switch_anim(pick, party_from)


func _show_perfect() -> void:
	led.play([["wink", 0.9]])
	shop.earn(1)
	# small and up high, so it never covers the ball
	if perfect_tag == null:
		perfect_tag = Label.new()
		perfect_tag.text = "Perfect!"
		perfect_tag.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		perfect_tag.offset_left = -200
		perfect_tag.offset_right = 200
		perfect_tag.offset_top = 132
		perfect_tag.offset_bottom = 232
		perfect_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		perfect_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_neon_label(perfect_tag, 74, GOLD)
		banner.get_parent().add_child(perfect_tag)
	perfect_tag.modulate.a = 1.0
	perfect_tag.pivot_offset = Vector2(200, 50)
	perfect_tag.scale = Vector2(0.4, 0.4)
	var tw := create_tween()
	tw.tween_property(perfect_tag, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.45)
	tw.tween_property(perfect_tag, "modulate:a", 0.0, 0.25)


func _update_scorecard() -> void:
	# symbols per frame
	var idx := 0
	var marks := []
	for f in range(10):
		var s := ""
		if f < 9:
			if idx < rolls.size():
				if rolls[idx] == 10:
					s = "X"
					idx += 1
				else:
					s = _sym(rolls[idx])
					if idx + 1 < rolls.size():
						s += "  " + ("/" if rolls[idx] + rolls[idx + 1] == 10 else _sym(rolls[idx + 1]))
					idx += 2
		else:
			var parts := []
			for j in range(frame10.size()):
				var v: int = frame10[j]
				if v == 10 and (j == 0 or frame10[j - 1] == 10 or (j == 2 and frame10[0] + frame10[1] == 10)):
					parts.append("X")
				elif j > 0 and frame10[j - 1] != 10 and frame10[j - 1] + v == 10 and not (j == 2 and frame10[0] + frame10[1] == 10):
					parts.append("/")
				else:
					parts.append(_sym(v))
			s = "  ".join(parts)
		marks.append(s)
	var totals := _frame_totals()
	var boxes: Array = []
	for f in range(10):
		var parts := Array((marks[f] as String).split("  ", false))
		boxes.append(["", "X"] if f < 9 and marks[f] == "X" else parts)      # a strike goes in the right-hand box, as on a real card
	score_ui.boxes = boxes
	score_ui.totals = totals
	score_ui.now = frame - 1 if state != State.GAME_OVER else -1
	score_ui.who = _disp(CHARS[char_index]).to_upper()
	score_ui.total = str(totals[-1]) if totals.size() > 0 else "0"
	score_ui.queue_redraw()


func _sym(v: int) -> String:
	return "-" if v == 0 else str(v)


func _frame_totals() -> Array:
	var out := []
	var i := 0
	var total := 0
	for f in range(10):
		if i >= rolls.size():
			break
		if rolls[i] == 10:
			if i + 2 >= rolls.size():
				break
			total += 10 + rolls[i + 1] + rolls[i + 2]
			i += 1
		else:
			if i + 1 >= rolls.size():
				break
			if rolls[i] + rolls[i + 1] == 10:
				if i + 2 >= rolls.size():
					break
				total += 10 + rolls[i + 2]
			else:
				total += rolls[i] + rolls[i + 1]
			i += 2
		out.append(total)
	return out


# ---------------------------------------------------------------- game flow

func _enter_position() -> void:
	_update_scorecard()
	_use_kick("roll")
	side_cam = false
	state = State.POSITION
	ball.freeze = true
	ball.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # hand-held: follows her hand every frame
	ball.linear_velocity = Vector3.ZERO
	ball.angular_velocity = Vector3.ZERO
	yaw = 0.0
	idle_wait = randf_range(2.5, 5.0)
	_switch_anim("idle", randf() * 3.0, false)
	root_off = Vector3.ZERO
	blend_t = 1.0
	cam_snap = true
	aim_angle = 0.0
	aim_arrow.visible = true
	power_bar.visible = false
	standing_before = _standing_list().size()
	kick_panel.visible = true
	kick_panel.power = 0.0
	if skee.on:
		skee.new_ball()
	_dress()
	_hints()


func _input(event: InputEvent) -> void:
	# notice when the player picks up the controller, or goes back to keys and mouse
	var was := use_pad
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		use_pad = true
		pad_id = event.device
	elif event is InputEventKey or event is InputEventMouseButton or (event is InputEventMouseMotion and event.relative.length() > 4.0):
		use_pad = false
	if was != use_pad:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if use_pad else Input.MOUSE_MODE_VISIBLE
		_hints()
		_menu_focus()
	if not rebinding.is_empty():
		_rebind(event)
		return
	if event.is_action_pressed("wb_full") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ENTER and event.alt_pressed):
		_set_fullscreen(not fullscreen)
		_save_options()
		get_viewport().set_input_as_handled()
		return
	if controls_open:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("wb_controls"):
			_close_controls()
			get_viewport().set_input_as_handled()
		return
	if settings_open:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("wb_settings"):
			_close_settings()
			get_viewport().set_input_as_handled()
		return
	if own.open:
		own.input(event)
		return
	if shop.open:
		shop.input(event)
		return
	if state == State.ARCADE:
		arcade.input(event)
		return
	if gallery_open:
		# the gallery screen has its own buttons; keys here, clicks go to the buttons
		if event.is_action_pressed("ui_left") or event.is_action_pressed("wb_aim_left"):
			_gallery_step(-1)
		elif event.is_action_pressed("ui_right") or event.is_action_pressed("wb_aim_right"):
			_gallery_step(1)
		elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("wb_kick") or event.is_action_pressed("wb_gallery"):
			_close_gallery()
		return
	if skee.pick.open:
		skee.pick.input(event)
		return
	if state == State.CARD:
		_card_input(event)
		return
	if event.is_action_pressed("wb_flop") and state in [State.POSITION, State.CELEBRATE, State.ROLLING, State.SETTLING]:
		_flop(Vector3(randf_range(-0.6, 0.6), 1.2, randf_range(-1.2, 0.4)))
		return
	if event.is_action_pressed("wb_arcade") and state == State.POSITION and rag == null and not zen and not skee.on:
		arcade.enter()
		return
	if event.is_action_pressed("wb_shop") and state == State.POSITION and rag == null:
		shop.start()
		return
	if event.is_action_pressed("wb_lockers") and state in [State.POSITION, State.GAME_OVER]:
		_back_to_lockers()
		return
	if skee.on and state == State.POSITION and rag == null and skee.grab(event):
		return
	# kick spot with the mouse: click or drag on the ball, or click a quick shot
	if state == State.POSITION and (event is InputEventMouseButton or event is InputEventMouseMotion):
		var at: Vector2 = event.position - kick_panel.get_global_rect().position
		var held: bool = (event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT and at.distance_to(kick_panel.C) < kick_panel.R * 1.25)
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and Rect2(Vector2.ZERO, kick_panel.SIZE).has_point(at):
			kick_panel.pick(at)
			return
		if held:
			kick_panel.set_spot((at - kick_panel.C) / kick_panel.R)
			return
	if state == State.POSITION:
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_5:
			kick_panel.choose(event.physical_keycode - KEY_1)
			return
		if event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
			var step := 1 if event.button_index == JOY_BUTTON_DPAD_RIGHT else -1
			kick_panel.choose(posmod(kick_panel.current() + step, kick_panel.SHOTS.size()) if kick_panel.current() >= 0 else 0)
			return
	var click: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	if rag != null and state == State.POSITION:
		if (event.is_action_pressed("wb_kick") or (click and event.pressed)) and rag.age > 0.6:
			_get_up()
		return
	var down: bool = (event.is_action_pressed("wb_kick") and not event.is_echo()) or (click and event.pressed)
	var up: bool = event.is_action_released("wb_kick") or (click and not event.pressed)
	if up and state == State.POWER:
		if t_osc < 0.12:
			# just a tap: go back to lining up instead of a dead kick
			state = State.POSITION
			power = 0.0
			kick_panel.power = 0.0
			_hints()
			prompt.text = "Hold %s for power, then let go" % ctl.label("kick", use_pad)
		else:
			_start_throw()
		return
	if state == State.CELEBRATE and event.is_action_pressed("wb_pose"):
		_after_celebrate()
		return
	if not down:
		return
	match state:
		State.POSITION:
			state = State.POWER
			t_osc = 0.0
			_hints()
		State.CELEBRATE:
			_after_celebrate()
		State.GAME_OVER:
			_new_game()


func _new_game() -> void:
	if skee.on:
		skee.again()
		ball.visible = true
		return
	rolls.clear()
	frame10.clear()
	frame = 1
	roll_in_frame = 0
	_rack_pins([])
	_update_scorecard()
	_enter_position()


func _card_input(event: InputEvent) -> void:
	if _prop_input(event):
		return
	if event is InputEventMouseMotion and card_drag:
		var turn: float = event.relative.x * 0.0085
		card_moved += turn
		card_rest = 0.0
		if card_models.has(CHARS[char_index]):
			card_models[CHARS[char_index]].rotation.y += turn
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			card_drag = false
		elif _picture_rect().has_point(event.position):
			_open_gallery()      # clicking the locker picture; other clicks belong to the buttons
		elif locker.door_at(event.position) >= 0:
			_show_card(locker.door_at(event.position))      # clicking another girl's locker calls her over
		else:
			card_drag = true
			card_moved = 0.0
			card_rest = 0.0
		return
	if event.is_action_pressed("ui_left") or event.is_action_pressed("wb_aim_left") or (not use_pad and event.is_action_pressed("wb_move_left")):
		_show_card(char_index - 1)
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("wb_aim_right") or (not use_pad and event.is_action_pressed("wb_move_right")):
		_show_card(char_index + 1)
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		_frame_step(locker_frame, 1 if event.is_action_pressed("ui_up") else -1)
	elif event.is_action_pressed("wb_pose"):
		_next_pose(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("wb_gallery"):
		_open_gallery()
	elif event.is_action_pressed("wb_shop"):
		shop.start()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("wb_settings"):
		_open_settings()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("wb_controls"):
		_open_controls()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("wb_kick"):
		_play()
		get_viewport().set_input_as_handled()


func _start_throw() -> void:
	state = State.THROW
	kick_panel.visible = false
	aim_arrow.visible = false
	_hints()
	run_left = RUN_D
	run_v = 0.7
	# soft: a relaxed walk. medium: a jog. hard: a sprint
	_use_kick("tap" if power < SOFT else "roll")
	gait = "walk" if power < SOFT else "run"
	gait_v = 1.6 if power < SOFT else (lerpf(2.9, 3.7, (power - SOFT) / (HARD - SOFT)) if power < HARD else 5.2)
	foot_pts.clear()
	swing.clear()
	_switch_anim(gait, _run_phase(), true, 0.8 if gait == "walk" else 0.35)


func _aim_and_spot(delta: float) -> void:
	var am := Input.get_axis("wb_aim_left", "wb_aim_right")
	var wide := 11.0 if skee.on else 8.0
	aim_angle = clampf(aim_angle + am * deg_to_rad(5.0) * delta, -deg_to_rad(wide), deg_to_rad(wide))
	# right stick or the arrow keys slide the kick spot
	var st := Vector2(Input.get_joy_axis(pad_id, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad_id, JOY_AXIS_RIGHT_Y))
	if st.length() < 0.2:
		st = Vector2.ZERO
	st += Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT)), float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP)))
	if st != Vector2.ZERO:
		kick_panel.set_spot(kick_panel.spot + st * delta * 1.3)


func _rumble(weak: float, strong: float, secs: float) -> void:
	if use_pad:
		Input.start_joy_vibration(pad_id, clampf(weak, 0.0, 1.0), clampf(strong, 0.0, 1.0), secs)


func _hints() -> void:
	# the line at the bottom of the screen, in the words of whatever is in the player's hands
	if ctl == null or prompt == null:
		return
	var k := func(id: String) -> String: return ctl.label(id, use_pad)
	var gap := "      "
	kick_panel.pad = use_pad
	kick_panel.queue_redraw()
	var t := ""
	match state:
		State.POSITION:
			var bits: Array = []
			if use_pad:
				bits = ["L stick : move the ball" if skee.on else "L stick : move", "R stick : kick spot"]
			else:
				bits = ["%s %s : move" % [k.call("move_left"), k.call("move_right")], "MOUSE : kick spot"]
				if skee.on:
					bits[0] = "%s %s %s %s / DRAG : move the ball" % [k.call("move_left"), k.call("move_right"), "W", "S"]
			bits.append("%s %s : aim" % [k.call("aim_left"), k.call("aim_right")])
			bits.append("HOLD %s : power" % k.call("kick"))
			if not zen and not skee.on:
				bits.append("%s : arcade" % k.call("arcade"))
			bits.append("%s : unlocks" % k.call("shop"))
			t = gap.join(bits)
		State.ARCADE:
			if arcade.zoom:
				t = "%s : back" % k.call("kick")
			else:
				var own: bool = shop.has("machine", arcade.spots[arcade.idx]["kind"])
				t = "%s %s : other machines" % (["LB", "RB"] if use_pad else [k.call("move_left"), k.call("move_right")])
				if arcade.there:
					t += gap + "%s : %s" % [k.call("kick"), "look at the screen" if own else "unlock"]
				t += gap + "%s : back to the lane" % k.call("arcade")
		State.POWER:
			t = "Let go to kick"
		State.THROW, State.ROLLING:
			t = "%s : a bit more curl while it rolls" % ("Left stick" if use_pad else "%s %s" % [k.call("move_left"), k.call("move_right")])
		State.CELEBRATE:
			t = "%s : skip" % k.call("kick")
		State.GAME_OVER:
			t = "Game over" + gap + "%s : play again" % k.call("kick") + gap + "%s : lockers" % k.call("lockers")
		State.CARD:
			var bits: Array = []
			if CHARS.size() > 1:
				bits.append("%s : change girl" % ("LB RB" if use_pad else "◀ ▶"))
			if _pose_kinds(CHARS[char_index]).size() > 1:
				bits.append("%s : next pose" % k.call("pose"))
			if not use_pad:
				bits.append("Drag : turn her")
				if not prop_nodes.is_empty():
					bits.append("Drag a prop : move it")
			bits.append("%s : play" % k.call("kick"))
			t = gap.join(bits)
	prompt.room = kick_panel.SIZE.x - 20.0 if kick_panel.visible else 0.0
	prompt.text = t
	prompt.visible = t != "" and not (settings_open or gallery_open or controls_open or shop.open or own.open or skee.pick.open)


func _dead_centre() -> bool:
	# the very middle of the Perfect zone
	return absf(power - (kick_panel.GOOD.x + kick_panel.GOOD.y) * 0.5) <= 0.012


func _release_ball() -> void:
	var kn := _kick_numbers(power)
	var speed: float = kn["speed"]
	kick_curl = kn["curl"]
	# the Perfect zone goes exactly where it is aimed; past it, the harder she hits it, the wilder it can fly
	perfect = power >= kick_panel.GOOD.x and power <= kick_panel.GOOD.y
	var miss: float = phys.stray(power, perfect, kick_panel.WILD)
	speed *= phys.wobble(perfect)
	aim_angle += deg_to_rad(randf_range(-1.0, 1.0) * miss * float(kn["wild"]))
	if not zen and _dead_centre():
		_show_perfect()      # only for a dead-centre hit, so it stays special
		_sfx("perfect", -8.0)
	var dir := Vector3(sin(aim_angle), 0, -cos(aim_angle))
	ball.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	ball.reset_physics_interpolation()
	ball.freeze = false
	ball.linear_velocity = dir * speed + Vector3(0, kn["up"], 0)   # leaves the boot with a small hop, then thuds down
	ball.angular_velocity = Vector3(-speed / BALL_R * 0.6, -kick_curl * 22.0, -kick_curl * 5.0)
	_rumble(0.35 + 0.4 * power, 0.3 + 0.7 * power, 0.18)
	spin = 0.0
	roll_time = 0.0
	pins_hit = false
	last_vy = 0.0
	squash_v = -7.0
	state = State.ROLLING
	phys.fresh = 1.0
	cage.kicked()
	if skee.on:
		skee.kicked()
	_sfx("kick", lerpf(-6.0, 1.0, power), lerpf(0.85, 0.97, power))
	for g in [fx_grass, fx_puff]:
		g.global_position = Vector3(ball.global_position.x, 0.04, ball.global_position.z)
		g.restart()
	# a split-second freeze as the boot connects
	Engine.time_scale = 0.06
	slow_until = Time.get_ticks_msec() + 75
	shake = 0.35 + 0.65 * power
	punch = 0.5 + 0.5 * power
	_sfx("wall", lerpf(-8.0, 0.0, power), 0.75)


func _animate(delta: float) -> void:
	# Runs every rendered frame (not on the physics tick) so her motion is as smooth as the display allows.
	if rag != null:
		_rag_step(delta)
		return
	blend_t = minf(blend_t + delta / blend_len, 1.0)
	if state == State.ARCADE:
		arcade.step(delta)
	elif state <= State.POWER:
		_idle_step(delta)
	else:
		if state == State.THROW and cur_anim in ["run", "walk"]:
			yaw = lerp_angle(yaw, atan2(-kick_dir.x, -kick_dir.z), 1.0 - exp(-delta * 10.0))
			run_v = minf(run_v + (15.0 if power >= HARD else 8.5) * delta, gait_v)
			run_left -= run_v * delta
			pose_t = _run_phase()
			if run_left <= 0.0:
				_switch_anim("roll", k_in, true, 0.3 if gait == "walk" else 0.13)
				if _dead_centre() and not zen:      # the side-on slow motion is saved for a flawless kick
					side_cam = true
					cam_snap = true
				blend_vel = kick_dir * run_v
		else:
			yaw = lerp_angle(yaw, 0.0, 1.0 - exp(-delta * 14.0))
			if blend_t < 1.0:
				blend_root += blend_vel * delta
			# whip through the strike, then a natural follow-through
			var swing_v := 1.0 if power < SOFT else (1.3 if power < HARD else 1.6)
			pose_t = minf(pose_t + delta * (swing_v if state == State.THROW or (cur_anim == "roll" and _kt() < 0.95) else 1.0), anim_len)
	if state == State.CELEBRATE and pose_t >= minf(anim_len, party_to if cur_anim in party else 5.4):
		_after_celebrate()
	model_root.rotation.y = PI + yaw
	_place_bowler()
	_apply_pose(pose_t)
	_clear_hands(delta)
	if state == State.ARCADE:
		arcade.hands()
	if state <= State.THROW:
		_hold_ball()
	if state == State.THROW and cur_anim == "roll" and pose_t >= t_hit:
		_release_ball()


func _physics_process(delta: float) -> void:
	if skee.on:
		skee.step(delta)
	match state:
		State.POSITION when not shop.open:
			var mv := Input.get_axis("wb_move_left", "wb_move_right")
			var side: float = skee.SPOT if skee.on else 0.55
			bowler_x = clampf(bowler_x + mv * 0.7 * delta, -side, side)
			if skee.on:
				skee.slide(delta)
			_aim_and_spot(delta)
		State.POWER:
			t_osc += delta
			power = 0.5 - 0.5 * cos(t_osc * 3.4)
			kick_panel.power = power
			kick_panel.queue_redraw()
			_aim_and_spot(delta * 0.4)
		State.ROLLING:
			roll_time += delta
			var vy := ball.linear_velocity.y
			if vy - last_vy > 0.7 and ball.global_position.y < BALL_R + 0.12:
				# it just landed
				if roll_time > 0.1:
					phys.landed(ball)
				squash_v -= clampf((vy - last_vy) * 2.6, 0.0, 11.0)
				_sfx("wall", clampf(-20.0 + (vy - last_vy) * 4.0, -20.0, -5.0), randf_range(1.15, 1.35))
			last_vy = vy
			var p := ball.global_position
			if not pins_hit and p.z > (skee.START_Z if skee.on else -17.4):
				phys.bend(ball, kick_curl)
			phys.drag(ball)
			cage.step(delta)
			if skee.on:
				skee.roll(delta)
				_draw_path()
				return
			# Hook is real side spin: A/D revs the ball up while it skids on the slick front of the lane,
			# then the back end grips that spin and the ball turns into the pins
			phys.lane_grip(ball)
			if p.z > phys.LANE_ZONES[0] and p.y > 0.0 and absf(p.x) < LANE_W * 0.5:
				var hook := _hook_input()
				if hook != 0.0 and absf(spin + hook * 60.0 * delta) <= phys.SIDE_SPIN:
					spin += hook * 60.0 * delta
					ball.angular_velocity.z -= hook * 60.0 * delta
			if cage.ouch > 1.3 or p.z > 4.5 or p.z < DECK_END - 0.2 or roll_time > 14.0 or (pins_hit and roll_time - hit_at > 3.3) or (roll_time > 2.0 and ball.linear_velocity.length() < 0.15):
				state = State.SETTLING
				settle_time = 0.0
		State.SETTLING:
			settle_time += delta
			cage.step(delta)
			var moving := false
			for pin in pins:
				if pin != null and is_instance_valid(pin) and pin.global_position.y > 0.0 and pin.linear_velocity.length() > 0.06:
					moving = true
			if ((settle_time > 1.6 and not moving) or settle_time > 5.5) and (not cage.coming_back() or settle_time > 11.0):
				_score_roll()
	_draw_path()


func _hook_input() -> float:
	return Input.get_axis("wb_move_left", "wb_move_right")


func _hold_ball() -> void:
	ball.global_position = Vector3(bowler_x, BALL_R + TURF_H * 0.3, _ball_z())


func _zen_roll() -> void:
	# no frames and no numbers: clear the pins and new ones float in, or take a second kick at what is left
	var standing := _standing_list()
	var clear := standing.is_empty()
	var down := []
	for i in range(10):
		if not (i in standing):
			down.append(i)
	roll_in_frame = 0 if clear or roll_in_frame == 1 else 1
	celebrate_next = down if roll_in_frame == 1 else []
	if clear:
		shop.earn(2)
		_sfx("chime", -6.0)
		state = State.CELEBRATE
		cam_snap = true
		ball.visible = false
		_cheer()
		_hints()
		return
	if down.size() > 0:
		_sfx("chime", -14.0, 0.75)
	_after_celebrate()


func _score_roll() -> void:
	banner.text = ""
	if zen:
		_zen_roll()
		return
	var standing := _standing_list()
	var knocked: int = standing_before - standing.size()
	knocked = clampi(knocked, 0, 10)
	rolls.append(knocked)
	var down := []
	for i in range(10):
		if not (i in standing):
			down.append(i)
	var full_rack := false
	var over := false
	if frame < 10:
		if roll_in_frame == 0 and knocked == 10:
			_show_banner("Strike!")
			full_rack = true
			frame += 1
		elif roll_in_frame == 0:
			if knocked == 0:
				_show_banner("Miss")
			roll_in_frame = 1
		else:
			if standing.is_empty():
				_show_banner("Spare!")
			elif knocked == 0:
				_show_banner("Miss")
			full_rack = true
			roll_in_frame = 0
			frame += 1
	else:
		frame10.append(knocked)
		if roll_in_frame == 0:
			if knocked == 10:
				_show_banner("Strike!")
				full_rack = true
			roll_in_frame = 1
		elif roll_in_frame == 1:
			if frame10[0] == 10:
				if knocked == 10:
					_show_banner("Strike!")
					full_rack = true
				roll_in_frame = 2
			elif frame10[0] + frame10[1] == 10:
				_show_banner("Spare!")
				full_rack = true
				roll_in_frame = 2
			else:
				over = true
		else:
			over = true
	_update_scorecard()
	if banner.text == "Strike!":
		shop.earn(3)
		led.play([["stars", 1.5], ["=STRIKE!", 0], ["love", 1.6]])
	elif banner.text == "Spare!":
		shop.earn(2)
		led.play([["happy", 1.2], ["=SPARE!", 0], ["wink", 1.4]])
	elif banner.text == "Miss":
		led.play([["ouch", 0.9], ["sad", 4.0]])
	if over:
		state = State.GAME_OVER
		var totals := _frame_totals()
		var final_score: int = totals[-1] if totals.size() > 0 else 0
		_show_banner("Score %d" % final_score)
		led.play([["stars" if final_score >= 150 else "happy", 1.8], ["=%d" % final_score, 0], ["cat", 2.5]])
		shop.earn(final_score / 20)
		_hints()
		ball.freeze = true
		return
	celebrate_next = [] if full_rack else down
	if banner.text in ["Strike!", "Spare!", "Miss"]:
		state = State.CELEBRATE
		cam_snap = true
		ball.visible = false
		if banner.text == "Strike!":
			fx_confetti.global_position = Vector3(_char_pos().x, 2.9, _char_pos().z)
			fx_confetti.restart()
		if banner.text == "Miss" and ragdoll_on:
			# her feet shoot out from under her
			_flop(Vector3(randf_range(-0.3, 0.3), 1.5, 0.5), Vector3(randf_range(-0.6, 0.6), 2.3, -3.4))
		elif banner.text == "Miss":
			_switch_anim("miss", 1.0)
		else:
			_cheer()
		_hints()
		return
	_after_celebrate()


func _after_celebrate() -> void:
	# quick fade through black between shots instead of sliding her back to the line
	if state == State.WAIT:
		return
	state = State.WAIT
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.25)
	await tw.finished
	ball.visible = true
	_rack_pins(celebrate_next)
	_enter_position()
	create_tween().tween_property(fade, "color:a", 0.0, 0.4)


func _process(delta: float) -> void:
	cage.frame(delta)
	led.frame(delta / maxf(Engine.time_scale, 0.01))
	if skee.on:
		skee.frame(delta / maxf(Engine.time_scale, 0.01))
	if slow_until > 0 and Time.get_ticks_msec() > slow_until:
		slow_until = 0
	if slow_until == 0 and not side_cam:
		# the pins go down a touch slower than life. Time slows, not the physics, so the scores stay the same
		Engine.time_scale = skee.pace() if skee.on else (0.88 if pins_hit and state in [State.ROLLING, State.SETTLING] else 1.0)
	if side_cam and slow_until == 0:
		# the strike itself plays slowed down, so the leg and the streaks can be seen
		Engine.time_scale = 0.38 if _kt() > 0.5 else 1.0
		if state == State.ROLLING and roll_time > 0.18 or not state in [State.THROW, State.ROLLING]:
			side_cam = false
			Engine.time_scale = 1.0
			roll_cam = 1
			cam_snap = true
			_cut_trail()
	_animate(delta)
	_track_kick()
	_update_trail(delta)
	_squash_ball(delta)
	if card_root != null and card_root.visible:
		for p in prop_nodes:
			if p["spin"] and p != prop_held:
				p["node"].rotation.y += delta * 0.8
	for d in spinners:
		d.rotation.y += delta * 0.5
	_update_frames(delta)
	if gallery_open and gal_list.size() > 1:
		gal_auto += delta
		if gal_auto > 5.0:
			_gallery_step(1)
	if state == State.CARD and gallery_hint != null:
		gallery_hint.modulate.a = 1.0
	# high view looking down over her shoulder; on the roll it swoops down and chases the ball into the pins
	var target_pos: Vector3
	var look: Vector3
	var speed := 3.0
	var cp := _char_pos()
	if state in [State.POSITION, State.POWER]:
		cp = _stance() + kick_h0          # where she stands, not her swaying hips: the room must not move while she breathes
	elif state == State.CELEBRATE:
		cp = party_at
	if side_cam:
		# low, from the side, as the boot comes through
		target_pos = Vector3(bowler_x - 2.35, 0.78, _ball_z() - 0.8)
		look = Vector3(bowler_x, 0.62, _ball_z() - 0.1)
		speed = 30.0
	elif state == State.ROLLING or state == State.SETTLING:
		var bp := ball.get_global_transform_interpolated().origin
		if roll_cam != 3 and (cage.ouch > 0.0 or (cage.coming_back() and roll_time > 1.0 and bp.z > -6.5 and bp.z < 1.0)):
			roll_cam = 3
			_cut_trail()
			cam_snap = true                    # it is coming back: cut round to see their face
		if roll_cam == 3:
			pass
		elif skee.on:
			roll_cam = 0
		elif roll_cam == 0 and roll_time > 0.64:
			roll_cam = 1
			_cut_trail()
			cam_snap = true                    # cut to the side tracking shot as the ball leaves her hand
		if roll_cam == 1 and bp.z < -14.6:
			roll_cam = 2
			_cut_trail()
			cam_snap = true                    # cut to the pin camera for the hit
		if roll_cam == 3:
			var rc: Array = cage.camera()
			target_pos = rc[0]
			look = rc[1]
			speed = rc[2]
		elif skee.on:
			var sc: Array = skee.camera(bp)
			target_pos = sc[0]
			look = sc[1]
			speed = sc[2]
		elif roll_cam == 0:
			# stay behind them for the strike itself, dropping towards the ball as it leaves
			target_pos = Vector3(cp.x * 0.5 + 0.35, 0.95, 2.6)
			look = Vector3(bp.x, 0.25, bp.z - 1.5)
			speed = 3.0
		elif roll_cam == 1:
			# travels beside the lane, a little ahead of the ball and above it, so the curve still reads
			target_pos = Vector3(2.5 if zen else 1.95, 0.85, bp.z - 1.4)
			look = Vector3(bp.x, 0.12, bp.z - 0.4)
			speed = 9.0
		else:
			target_pos = Vector3(1.1, 1.0, -15.7)
			look = Vector3(0.0, 0.2, -18.75)
			speed = 3.0
	elif state == State.CARD or (state == State.WAIT and card_root != null and card_root.visible):
		# fixed, level camera; the figure turns slowly in front of the artwork
		var holder: Node3D = card_models.get(CHARS[char_index])
		if holder != null:
			_update_card(delta)
		target_pos = CAM_CARD
		look = CAM_CARD + Vector3(0, 0, -5.0)
		speed = 30.0
		if own.open:
			var fc: Vector3 = led.middle()
			target_pos = fc + Vector3(-0.21, 0.01, 0.62)
			look = target_pos + Vector3(0, 0, -5.0)
			speed = 7.0
		elif cam.global_position.distance_to(CAM_CARD) > 0.01 and cam.global_position.distance_to(CAM_CARD) < 3.0:
			speed = 7.0
	elif state == State.ARCADE:
		var ac: Array = arcade.camera()
		target_pos = ac[0]
		look = ac[1]
		speed = ac[2]
	elif state == State.CELEBRATE:
		# come round in front of her for the celebration
		var orb := 0.5 - (pose_t - (party_from if cur_anim in party else 0.0)) * 0.13
		target_pos = Vector3(cp.x + sin(orb) * 2.5, 1.2 * SIZE, cp.z - cos(orb) * 2.5)
		look = Vector3(cp.x, 0.95 * SIZE, cp.z)
		speed = 2.5
	else:
		# behind her for lining up the shot: over the shoulder, looking down the lane
		roll_cam = 0
		target_pos = Vector3(cp.x + 0.62, 1.3, cp.z + 1.75)
		look = Vector3(bowler_x * 0.7 + 0.05, 0.55, -3.0)
	if speed < 8.0:
		speed *= 0.87          # unhurried glides; the tracking shots keep up with the ball
	var k := 1.0 - exp(-delta * speed)
	if cam_snap:
		k = 1.0
		cam_snap = false
	cam.environment = studio.environment() if studio != null and card_root != null and card_root.visible else null
	cam.position = cam.position.lerp(target_pos, k)
	var want := cam.global_transform.looking_at(look, Vector3.UP).basis.get_rotation_quaternion()
	cam.quaternion = cam.quaternion.slerp(want, k)
	# impact: a short shake and a quick widening of the lens
	shake = maxf(shake - delta * 3.2, 0.0)
	if zen:
		shake = 0.0
		punch *= 0.5
	punch = lerpf(punch, 0.0, 1.0 - exp(-delta * 5.0))
	var st := Time.get_ticks_msec() * 0.001
	cam.h_offset = sin(st * 71.0) * 0.035 * shake * shake
	cam.v_offset = sin(st * 93.0 + 1.3) * 0.045 * shake * shake
	cam.fov = 52.0 + 9.0 * punch * (0.3 if side_cam else 1.0)
	if state in [State.THROW, State.ROLLING, State.SETTLING, State.POSITION]:
		score_ui.visible = not zen and not side_cam
	coin_chip.visible = not zen and state != State.CARD and not side_cam and not (card_root != null and card_root.visible)
	_update_blur()
