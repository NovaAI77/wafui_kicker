extends RefCounted
# EVERY number that decides how the ball behaves, for bowling and for skee-ball. Nothing about the ball is set anywhere else.
# The look of a ball is in unlocks.gd; the kick meter is in kick_panel.gd.

# ---------------------------------------------------------------- the balls
#  weight   kilograms: heavy balls plough through pins, light ones bounce off
#  bounce   how much of its speed it keeps when it lands (0 = thud, 0.95 = super ball)
#  speed    times the normal kick speed
#  curl     times the normal bend
#  lift     times the normal height off the boot
#  gravity  times normal: 0.2 floats, 2 drops like a stone
#  air      how much the air slows it down (0 = none)
#  grip     times the normal hold on the turf
#  drift    how far a kick can stray from where it was aimed (0 = laser)
const BALLS := {
	"own": {"weight": 6.75, "bounce": 0.51, "speed": 1.0, "curl": 1.0, "lift": 1.0, "gravity": 1.0, "air": 0.0, "grip": 1.0, "drift": 1.0},
	"beach": {"weight": 1.35, "bounce": 0.61, "speed": 0.8, "curl": 2.1, "lift": 1.7, "gravity": 0.42, "air": 0.012, "grip": 1.0, "drift": 1.0},
	"cannon": {"weight": 10.1, "bounce": 0.05, "speed": 0.7, "curl": 0.3, "lift": 0.35, "gravity": 1.3, "air": 0.0, "grip": 1.0, "drift": 1.0},
	# regulation size 5. Skee-ball uses this one for everybody except owners of the custom ball
	"real": {"weight": 0.43, "bounce": 0.51, "speed": 1.0, "curl": 1.25, "lift": 1.0, "gravity": 1.0, "air": 0.0, "grip": 1.0, "drift": 1.0},
}
# the custom ball's sliders: key, name, lowest, highest, step, what the two ends feel like, unit
const DIALS := [
	["weight", "Weight", 0.2, 15.0, 0.05, "balloon", "wrecking ball", " kg"],
	["bounce", "Bounce", 0.0, 0.95, 0.01, "dead", "super ball", "%"],
	["speed", "Speed", 0.5, 1.6, 0.01, "lazy", "rocket", "x"],
	["curl", "Curl", 0.0, 3.0, 0.05, "straight", "boomerang", "x"],
	["lift", "Lift", 0.0, 3.0, 0.05, "hugs the turf", "sky high", "x"],
	["gravity", "Gravity", 0.2, 2.0, 0.02, "moon", "lead", "x"],
	["air", "Air drag", 0.0, 0.06, 0.001, "none", "thick air", ""],
	["grip", "Grip", 0.0, 3.0, 0.05, "ice", "sticky", "x"],
	["drift", "Drift", 0.0, 2.0, 0.05, "laser", "wild", "x"],
]

# ---------------------------------------------------------------- the world the ball plays in
const G := 9.8
# bowling: kick speed in metres a second at no power and at full power, and the little hop off the boot
const BOWL_SPEED := Vector2(6.0, 16.0)
const BOWL_HOP := Vector2(0.2, 2.3)      # for a dead ball and for the bounciest
const LIFT := 2.7                        # what a kick right under the ball adds
const BEND := 0.0075                     # sideways bend for every metre at full curl
# hold on the turf: the front of the lane is slick, the back end bites, the pin deck bites hardest
const LANE_GRIP := [0.03, 0.17, 0.4]
const LANE_ZONES := [-12.2, -17.4]
const SIDE_SPIN := 20.0                  # the most A and D can put on it
# how far off line a kick strays, in degrees: in the Perfect zone, soft, hard, and in the red
const STRAY := {"perfect": 0.0, "soft": 0.1, "hard": 0.7, "red": Vector2(1.3, 2.4)}

# every landing takes a little out of the ball, so even a super ball settles in the end
const TIRE := 0.9
const NET := Vector2(0.15, 0.0)          # the wire net: grip and spring of its own

# skee-ball
const SKEE_SPEED := Vector2(4.77, 11.37)
const SKEE_LIFT := 1.1
const SKEE_STRAY := 0.85                 # added to every kick: a soccer ball is never a laser
const SKEE_WOBBLE := Vector2(0.018, 0.035)      # how much the speed varies: perfect kicks, all others
const SKEE_BOUNCE := 0.55                # the board is dead wood: it gives back this much of the ball's bounce
const SKEE_GRIP := Vector2(0.02, 0.35)   # on the ramp, on the board
const SKEE_STEER := 0.9                  # push from A and D while it rolls
const RIM_REACH := Vector2(0.12, 0.17)   # how near a cup starts to help: the 20 to 40, the 50 and 100s
const RIM_PULL := Vector2(9.0, 13.0)

var g
var fresh := 1.0                         # 1 at the kick, a bit less after every landing
var custom: Dictionary = BALLS["own"].duplicate()


func load_custom() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://settings.cfg") != OK:
		return
	# first time: start from where the two old sliders in Settings were left
	if cf.has_section_key("ball", "bounce"):
		custom["bounce"] = lerpf(0.02, 0.84, clampf(float(cf.get_value("ball", "bounce", 0.6)), 0.0, 1.0))
	if cf.has_section_key("ball", "weight"):
		custom["weight"] = lerpf(2.5, 11.0, clampf(float(cf.get_value("ball", "weight", 0.5)), 0.0, 1.0))
	var c: Variant = cf.get_value("ball", "custom", {})
	if c is Dictionary:
		for d in DIALS:
			if c.has(d[0]) and (c[d[0]] is float or c[d[0]] is int):
				custom[d[0]] = clampf(float(c[d[0]]), d[2], d[3])


func save_custom() -> void:
	var cf := ConfigFile.new()
	cf.load("user://settings.cfg")
	cf.set_value("ball", "custom", custom)
	cf.save("user://settings.cfg")


func ball() -> Dictionary:
	# the one in play
	var id: String = g.shop.worn.get("type", "own")
	if id == "custom":
		return custom
	return BALLS["real"] if g.skee.on else BALLS.get(id, BALLS["own"])


func val(key: String) -> float:
	return ball()[key]


func gravity() -> float:
	return G * val("gravity")


func apply(b: RigidBody3D) -> void:
	var d := ball()
	b.mass = d["weight"]
	b.gravity_scale = d["gravity"]
	fresh = 1.0
	b.physics_material_override.bounce = clampf(d["bounce"], 0.0, 0.95)


func landed(b: RigidBody3D) -> void:
	fresh *= TIRE
	b.physics_material_override.bounce = clampf(val("bounce") * fresh, 0.0, 0.95)


func surface(grip: float, spring: float) -> PhysicsMaterial:
	var m := PhysicsMaterial.new()
	m.friction = grip
	m.bounce = spring
	return m


func wants_net() -> bool:
	# could this ball get up to the wire? Very lively ones, and any whose best chip flies high enough
	var up: float = kick(1.0, Vector2(0, 0.95))["up"]
	return val("bounce") > 0.7 or up * up / (2.0 * gravity()) > 2.0


func kick(power: float, spot: Vector2) -> Dictionary:
	# what the chosen spot and power do to the ball
	var d := ball()
	var up := maxf(spot.y, 0.0)
	var low := maxf(-spot.y, 0.0)
	if g.skee.on:
		return {"speed": lerpf(SKEE_SPEED.x, SKEE_SPEED.y, power) * (1.0 + 0.05 * low - 0.05 * up) * float(d["speed"]), "up": up * SKEE_LIFT * float(d["lift"]),
			"curl": -spot.x * float(d["curl"]), "wild": float(d["drift"])}
	return {"speed": lerpf(BOWL_SPEED.x, BOWL_SPEED.y, power) * (1.0 + 0.16 * low - 0.12 * up) * float(d["speed"]),
		"up": ((lerpf(BOWL_HOP.x, BOWL_HOP.y, clampf(float(d["bounce"]) / 0.84, 0.0, 1.0)) + power * 0.5) * (1.0 - low * 0.9) + up * LIFT) * float(d["lift"]),
		"curl": -spot.x * float(d["curl"]), "wild": (1.0 + low * 0.5 + absf(spot.x) * 0.25) * float(d["drift"])}


func stray(power: float, perfect: bool, red: float) -> float:
	# degrees a kick may miss by, before the ball's own drift
	var m: float = STRAY["perfect"] if perfect else lerpf(STRAY["soft"], STRAY["hard"], power * power)
	if power > red:
		m = lerpf(STRAY["red"].x, STRAY["red"].y, (power - red) / (1.0 - red))
	return m + (SKEE_STRAY if g.skee.on else 0.0)


func wobble(perfect: bool) -> float:
	if not g.skee.on:
		return 1.0
	var w: float = (SKEE_WOBBLE.x if perfect else SKEE_WOBBLE.y) * minf(val("drift"), 1.5)
	return randf_range(1.0 - w, 1.0 + w)


func bend(b: RigidBody3D, curl: float) -> void:
	# a steady bend that depends on distance, not speed, so the dotted line stays true
	if curl != 0.0:
		b.apply_central_force(Vector3(curl * BEND * b.linear_velocity.z * b.linear_velocity.z * b.mass, 0, 0))


func drag(b: RigidBody3D) -> void:
	var a := val("air")
	if a > 0.0:
		b.apply_central_force(-b.linear_velocity * b.linear_velocity.length() * a * b.mass)


func lane_grip(b: RigidBody3D) -> void:
	# Godot uses the lower friction of two bodies, so the ball carries the lane's grip
	var z := b.global_position.z
	var f: float = (LANE_GRIP[0] if z > LANE_ZONES[0] else (LANE_GRIP[1] if z > LANE_ZONES[1] else LANE_GRIP[2])) * val("grip")
	if b.physics_material_override.friction != f:
		b.physics_material_override.friction = f


func skee_surface(b: RigidBody3D, flying: bool) -> void:
	# dead smooth up the ramp so the same kick always flies the same; lively again once it is in the air
	b.physics_material_override.friction = SKEE_GRIP.y * val("grip") if flying else SKEE_GRIP.x
	b.physics_material_override.bounce = clampf(val("bounce") * SKEE_BOUNCE * fresh, 0.0, 0.9) if flying else 0.0
