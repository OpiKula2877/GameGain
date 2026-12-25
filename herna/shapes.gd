class_name Shapes
## Pomůcky pro skládání jednoduchých 3D věcí.


static func material(color: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.75
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


static func add(parent: Node3D, mesh: Mesh, color: Color, pos := Vector3.ZERO,
		rot := Vector3.ZERO, glow := 0.0) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = material(color, glow)
	i.position = pos
	i.rotation = rot
	parent.add_child(i)
	return i


static func ball(r: float, squash := 1.0) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0 * squash
	m.radial_segments = 24
	m.rings = 12
	return m


static func cone(bottom: float, top: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = height
	m.radial_segments = 24
	return m


static func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m
