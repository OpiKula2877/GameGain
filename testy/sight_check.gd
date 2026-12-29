class_name SightCheck
## Přesná kontrola výhledu ve scéně: úsečka proti trojúhelníkům modelů a proti trubkám.

var _solid: Array[Dictionary] = []
var _tubes: Array[Dictionary] = []


func _init(scene: Node3D) -> void:
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("glow") or _belongs(m, Pawn):
			continue
		var to_world := _place(m, scene)
		_solid.append({box = (to_world * m.get_aabb()).grow(0.001), inverse = to_world.affine_inverse(),
				mesh = m.mesh, node = m, name = _name(m, scene)})
	for t: Tubes in scene.find_children("*", "Tubes", true, false):
		var at := _place(t, scene)
		for p in t.places():
			var q := at * p
			_tubes.append({a = q * Vector3(0, -0.5, 0), b = q * Vector3(0, 0.5, 0), r = q.basis.x.length()})


func count() -> int:
	return _solid.size() + _tubes.size()


## Co stojí mezi oběma body. Prázdný text znamená volný výhled.
func between(from: Vector3, to: Vector3, with_tubes := true) -> String:
	for s in _solid:
		if not (s.box as AABB).intersects_segment(from, to) or not _shown(s.node):
			continue
		var inverse: Transform3D = s.inverse
		if not _triangles(s.mesh).intersect_segment(inverse * from, inverse * to).is_empty():
			return s.name
	if with_tubes:
		for t in _tubes:
			var pair := Geometry3D.get_closest_points_between_segments(from, to, t.a, t.b)
			if pair[0].distance_to(pair[1]) < t.r:
				return "trubka %s" % t.a
	return ""


## Věc blíž než reach od bodu, zkouší se do 14 směrů.
func near(point: Vector3, reach: float) -> String:
	for d: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK,
			Vector3(1, 1, 1), Vector3(-1, 1, 1), Vector3(1, -1, 1), Vector3(1, 1, -1), Vector3(-1, -1, 1),
			Vector3(-1, 1, -1), Vector3(1, -1, -1), Vector3(-1, -1, -1)]:
		var hit := between(point, point + d.normalized() * reach)
		if hit != "":
			return hit
	return ""


## Obal pevných částí věci v souřadnicích scény.
static func bounds(thing: Node3D, scene: Node3D) -> AABB:
	var box := AABB(_place(thing, scene).origin, Vector3.ZERO)
	for m: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		if not m.has_meta("glow"):
			box = box.merge(_place(m, scene) * m.get_aabb())
	return box


static var _cache := {}


static func _triangles(mesh: Mesh) -> TriangleMesh:
	if not _cache.has(mesh):
		_cache[mesh] = mesh.generate_triangle_mesh()
	return _cache[mesh]


static func _place(node: Node3D, scene: Node3D) -> Transform3D:
	var t := node.transform
	var up := node.get_parent()
	while up != scene:
		if up is Node3D:
			t = (up as Node3D).transform * t
		up = up.get_parent()
	return t


## Schovaný může být i celý model, ne jen jeho díl.
static func _shown(node: Node) -> bool:
	while node is Node3D:
		if not (node as Node3D).visible:
			return false
		node = node.get_parent()
	return true


static func _belongs(node: Node, kind: Variant) -> bool:
	while node:
		if is_instance_of(node, kind):
			return true
		node = node.get_parent()
	return false


static func _name(node: Node, scene: Node) -> String:
	while node != scene:
		if node.has_meta("decor"):
			return node.get_meta("decor")
		node = node.get_parent()
	return "stavba"
