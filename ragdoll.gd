extends RefCounted
# A light ragdoll for any Mixamo-style rig: joints are weighted points joined by fixed-length links, dropped on the floor,
# and her bones are turned to follow them. Nothing has to be set up in the model, so packs get it for free.

const J := ["Hips", "Spine2", "Neck", "Head", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand",
	"LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]
const FAT := {"Hips": 0.12, "Spine2": 0.13, "Neck": 0.09, "Head": 0.12, "LeftArm": 0.07, "RightArm": 0.07, "LeftForeArm": 0.045, "RightForeArm": 0.045, "LeftHand": 0.04, "RightHand": 0.04,
	"LeftUpLeg": 0.1, "RightUpLeg": 0.1, "LeftLeg": 0.06, "RightLeg": 0.06, "LeftFoot": 0.05, "RightFoot": 0.05, "LeftToeBase": 0.03, "RightToeBase": 0.03}
# links that keep the trunk in one piece, then the limbs
const LINKS := [["Hips", "LeftUpLeg"], ["Hips", "RightUpLeg"], ["LeftUpLeg", "RightUpLeg"], ["Hips", "Spine2"], ["Spine2", "LeftUpLeg"], ["Spine2", "RightUpLeg"], ["Spine2", "Neck"], ["Spine2", "LeftArm"], ["Spine2", "RightArm"],
	["LeftArm", "RightArm"], ["Neck", "LeftArm"], ["Neck", "RightArm"], ["Hips", "LeftArm"], ["Hips", "RightArm"], ["Neck", "Head"], ["LeftArm", "LeftForeArm"], ["LeftForeArm", "LeftHand"], ["RightArm", "RightForeArm"], ["RightForeArm", "RightHand"],
	["LeftUpLeg", "LeftLeg"], ["LeftLeg", "LeftFoot"], ["LeftFoot", "LeftToeBase"], ["RightUpLeg", "RightLeg"], ["RightLeg", "RightFoot"], ["RightFoot", "RightToeBase"]]
# pairs that may not fold closer than this share of their stretched length (stops knees, elbows and neck folding flat)
const APART := [["LeftUpLeg", "LeftFoot", 0.5], ["RightUpLeg", "RightFoot", 0.5], ["LeftArm", "LeftHand", 0.4], ["RightArm", "RightHand", 0.4], ["Head", "Spine2", 0.85], ["Head", "LeftArm", 0.75], ["Head", "RightArm", 0.75],
	["LeftLeg", "RightLeg", 0.0], ["LeftFoot", "RightFoot", 0.0], ["LeftLeg", "Spine2", 0.45], ["RightLeg", "Spine2", 0.45], ["LeftLeg", "LeftToeBase", 0.9], ["RightLeg", "RightToeBase", 0.9]]

var age := 0.0
var still := 0.0
var bump := 0.0                 # how hard something just hit the floor (read and cleared by the game)
var skel: Skeleton3D
var id := {}
var p := {}
var old := {}
var p0 := {}
var len0: Array = []
var min0: Array = []
var pose0: Array = []
var w0: Transform3D
var left := 0.0


func _init(sk: Skeleton3D, prefix: String, push: Vector3, trip: Vector3) -> void:
	# push moves her whole body, trip is added to her feet
	skel = sk
	w0 = sk.global_transform
	for b in sk.get_bone_count():
		pose0.append(sk.get_bone_global_pose(b))
	for n in J:
		id[n] = sk.find_bone(prefix + n)
		p[n] = w0 * (pose0[id[n]] as Transform3D).origin
	p["Head"] += (p["Head"] - p["Neck"]).normalized() * 0.09      # the bone sits at the chin; the point belongs mid-skull
	p0 = p.duplicate()
	for n in J:
		var v := push + Vector3(randf_range(-0.3, 0.3), randf_range(-0.1, 0.3), randf_range(-0.3, 0.3))
		if n.contains("Foot") or n.contains("Toe"):
			v += trip
		elif n.contains("Leg") and not n.contains("Up"):
			v += trip * 0.5
		elif n in ["Head", "Neck", "Spine2", "LeftHand", "RightHand"]:
			v -= Vector3(trip.x, 0, trip.z) * 0.45
		old[n] = p[n] - v / 120.0
	for l in LINKS:
		len0.append((p[l[0]] as Vector3).distance_to(p[l[1]]))
	for a in APART:
		var full: float = (p[a[0]] as Vector3).distance_to(p[a[1]])
		if a[0].contains("UpLeg"):
			full = _seg(a[0], a[0].replace("UpLeg", "Leg")) + _seg(a[0].replace("UpLeg", "Leg"), a[1])
		elif a[1].contains("Hand"):
			full = _seg(a[0], a[0].replace("Arm", "ForeArm")) + _seg(a[0].replace("Arm", "ForeArm"), a[1])
		min0.append(maxf(full * a[2], 0.12))


func _seg(a: String, b: String) -> float:
	return (p[a] as Vector3).distance_to(p[b])


func step(delta: float) -> void:
	age += delta
	left = minf(left + delta, 0.05)
	while left >= 1.0 / 120.0:
		left -= 1.0 / 120.0
		_tick()


func _tick() -> void:
	var dt := 1.0 / 120.0
	var move := 0.0
	for n in J:
		var cur: Vector3 = p[n]
		var v: Vector3 = (cur - (old[n] as Vector3)) * 0.997
		var r: float = FAT[n]
		if cur.y <= r + 0.004:
			v.x *= 0.86          # turf grips her
			v.z *= 0.86
		old[n] = cur
		p[n] = cur + v + Vector3(0, -9.8 * dt * dt, 0)
		move = maxf(move, v.length() / dt)
	for it in 10:
		for i in LINKS.size():
			var a: String = LINKS[i][0]
			var b: String = LINKS[i][1]
			var d: Vector3 = p[b] - p[a]
			var l := maxf(d.length(), 0.0001)
			var fix := d * (0.5 * (l - float(len0[i])) / l)
			p[a] += fix
			p[b] -= fix
		for i in APART.size():
			var a: String = APART[i][0]
			var b: String = APART[i][1]
			var d: Vector3 = p[b] - p[a]
			var l := maxf(d.length(), 0.0001)
			if l < float(min0[i]):
				var fix := d * (0.35 * (l - float(min0[i])) / l)
				p[a] += fix
				p[b] -= fix
		for n in J:
			var r: float = FAT[n]
			if p[n].y < r:
				if it == 0:
					bump = maxf(bump, (old[n].y - p[n].y) / dt)
				p[n].y = r
	still = still + dt if move < 0.12 else 0.0


func _frame(q: Dictionary, a: String, b: String, up: String, from: String) -> Basis:
	var x: Vector3 = (q[a] - q[b]).normalized()
	var y: Vector3 = q[up] - q[from]
	y = (y - x * x.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


func write() -> void:
	# turn each bone by however much its points have turned since she let go
	var wb := w0.basis
	var wi := wb.inverse()
	var turn := {}
	turn["Hips"] = _frame(p, "LeftUpLeg", "RightUpLeg", "Spine2", "Hips") * _frame(p0, "LeftUpLeg", "RightUpLeg", "Spine2", "Hips").inverse()
	turn["Spine2"] = _frame(p, "LeftArm", "RightArm", "Neck", "Hips") * _frame(p0, "LeftArm", "RightArm", "Neck", "Hips").inverse()
	for l in [["Neck", "Head", "Spine2"], ["LeftArm", "LeftForeArm", "Spine2"], ["LeftForeArm", "LeftHand", "LeftArm"], ["RightArm", "RightForeArm", "Spine2"], ["RightForeArm", "RightHand", "RightArm"],
			["LeftUpLeg", "LeftLeg", "Hips"], ["LeftLeg", "LeftFoot", "LeftUpLeg"], ["LeftFoot", "LeftToeBase", "LeftLeg"], ["RightUpLeg", "RightLeg", "Hips"], ["RightLeg", "RightFoot", "RightUpLeg"], ["RightFoot", "RightToeBase", "RightLeg"]]:
		var base: Basis = turn[l[2]]
		var was: Vector3 = (base * (p0[l[1]] - p0[l[0]])).normalized()
		var now: Vector3 = (p[l[1]] - p[l[0]]).normalized()
		var ax := was.cross(now)
		turn[l[0]] = (Basis(ax.normalized(), was.angle_to(now)) if ax.length() > 0.0001 else Basis()) * base
	for n in ["Hips", "Spine2", "Neck", "LeftArm", "LeftForeArm", "RightArm", "RightForeArm", "LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]:
		var b: int = id[n]
		var g := skel.get_bone_global_pose(b)
		g.basis = wi * (turn[n] as Basis) * wb * (pose0[b] as Transform3D).basis
		if n == "Hips":
			g.origin = w0.affine_inverse() * (p["Hips"] as Vector3)
		skel.set_bone_global_pose(b, g)
