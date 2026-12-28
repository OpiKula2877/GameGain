class_name TankField
extends Node3D
## Pískoviště s cihlovým bludištěm. Políčko logiky má na scéně stranu STEP.

const STEP := 2.0
const WALL := 0.62
const RIM := 1.3


static func place(at: Vector2, height := 0.0) -> Vector3:
	var p := (at - Vector2(TankMaze.SIZE) * 0.5) * STEP
	return Vector3(p.x, height, p.y)


func _init() -> void:
	var size := Vector2(TankMaze.SIZE) * STEP
	var sand := Look.plate(self, "omitka", size + Vector2.ONE * 1.2, 0.3, Color("5d5878"))
	sand.name = "Pisek"
	# Tráva je výš než písek, proto je ze čtyř pruhů kolem.
	for side in [Vector4(0, -1, 90, 24), Vector4(0, 1, 90, 24), Vector4(-1, 0, 30, 60), Vector4(1, 0, 30, 60)]:
		var strip := Look.plate(self, "trava", Vector2(side.z, side.w), 0.35, Color("c4c79a"))
		strip.position = Vector3(side.x * (size.x * 0.5 + RIM + 15.0), 0.3, side.y * (size.y * 0.5 + RIM + 12.0))
	_rim(size)
	_props(size)


func _rim(size: Vector2) -> void:
	var wood := Look.world_surface("drevo", 0.35, Color(0.72, 0.60, 0.50))
	var half := size * 0.5
	for k: float in [-1.0, 1.0]:
		_box(Vector3(size.x + RIM * 2.0, 0.95, RIM), Vector3(0, 0.3, k * (half.y + RIM * 0.5)), wood)
		_box(Vector3(RIM, 0.95, size.y), Vector3(k * (half.x + RIM * 0.5), 0.3, 0), wood)
		for j: float in [-1.0, 1.0]:
			var bolt := Shapes.add(self, Shapes.cone(0.22, 0.17, 0.12), Color("8d8a92"),
					Vector3(k * (half.x + RIM * 0.5), 0.82, j * (half.y + RIM * 0.5)))
			(bolt.material_override as StandardMaterial3D).metallic = 0.8


func _box(size: Vector3, pos: Vector3, surface: Material) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = Shapes.box(size)
	mesh.material_override = surface
	mesh.position = pos
	add_child(mesh)


func _props(size: Vector2) -> void:
	var x := size.x * 0.5
	var z := size.y * 0.5
	Look.add(self, "tank_kyblik", Vector3(-x - 4.6, 0.3, -z + 3.0), 0.5, 2.0)
	Look.add(self, "tank_lopatka", Vector3(x + 4.4, 0.45, 2.4), 0.35, 1.9)
	for at: Vector3 in [Vector3(x + 3.6, 0.3, -5.6), Vector3(x + 6.2, 0.3, -4.0), Vector3(-x - 3.6, 0.3, 4.6)]:
		Look.add(self, "tank_babovka", at, at.x, 1.6)
	Look.add(self, "kocka", Vector3(-x - 5.0, 0.3, z - 1.0), 0.9, 3.4)
	Look.add(self, "brko", Vector3(4.0, 1.0, z + 2.4), 0.4, 2.6)


## Postaví bludiště. Zdi v jedné řadě spojí do jednoho kusu.
func build(walls: Dictionary) -> void:
	var bricks := Look.world_surface("cihly", 0.75, Color(1.0, 0.72, 0.62))
	var top := Look.world_surface("beton", 0.5, Color(1.0, 0.96, 0.88))
	var thick := TankMaze.THICK * 2.0 * STEP
	for run: Rect2 in runs(walls):
		var middle := place(run.get_center())
		var size := Vector3(run.size.x * STEP, WALL, run.size.y * STEP)
		_box(size, middle + Vector3(0, WALL * 0.5, 0), bricks)
		_box(Vector3(size.x + thick * 0.22, 0.1, size.z + thick * 0.22), middle + Vector3(0, WALL + 0.05, 0), top)


static func runs(walls: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for w: Vector3i in walls:
		var along := Vector3i(0, 1, 0) if w.z == 0 else Vector3i(1, 0, 0)
		if walls.has(w - along):
			continue
		var box := TankMaze.rect_of(w)
		var next := w + along
		while walls.has(next):
			box = box.merge(TankMaze.rect_of(next))
			next += along
		out.append(box)
	return out
