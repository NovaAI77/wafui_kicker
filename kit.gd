extends RefCounted
# Building blocks for the skee-ball rig and the lane net, in the arcade's own style.


static func panel(g: Node3D, col: Color, size := 0.6, pattern := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://panel.gdshader")
	m.set_shader_parameter("base", col)
	m.set_shader_parameter("panel", size)
	m.set_shader_parameter("pattern", 1.0 if pattern else 0.0)
	m.set_shader_parameter("pop_a", g.ST["a"])
	m.set_shader_parameter("pop_b", g.ST["b"])
	return m


static func _part(g: Node3D, mesh: Mesh, mat: Material, at: Vector3, rot := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	m.rotation = rot
	(parent if parent != null else g).add_child(m)
	return m


static func _cyl(top: float, bottom: float, h: float, sides := 24) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return c


static func _ball(r: float, h := -1.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0 if h < 0.0 else h
	s.radial_segments = 24
	s.rings = 12
	return s


static func _beam(g: Node3D, a: Vector3, b: Vector3, w: float, d: float, mat: Material, parent: Node3D = null) -> void:
	# a board from a to b, flat side facing z
	var m: MeshInstance3D = g._round((a + b) * 0.5, Vector3(a.distance_to(b), w, d), minf(w, d) * 0.2, mat, parent)
	var x := (b - a).normalized()
	var z := Vector3(0, 0, 1) if absf(x.z) < 0.7 else Vector3(1, 0, 0)
	var y := z.cross(x).normalized()
	m.basis = Basis(x, y, x.cross(y))
