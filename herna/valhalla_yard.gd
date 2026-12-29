class_name ValhallaYard
extends Node3D
## Kamenné nádvoří nad fjordem s pochodněmi a vlajkami. Stojí na něm aktivity a některé minihry Valhaly.

var _flames: Array[Node3D] = []
var _clouds: Array[Node3D] = []
var _time := 0.0


## area je půdorys nádvoří (x, z), torches místa pochodní.
func _init(area: Rect2, torches: Array[Vector3] = []) -> void:
	add_child(ValhallaSky.new())
	_block(area)
	for at in torches:
		torch(at)


func _block(area: Rect2) -> void:
	var middle := area.get_center()
	var floor := Look.plate(self, "dlazba", area.size, 0.36, Color("a3b3cc"))
	floor.position = Vector3(middle.x, 0, middle.y)
	var height := -ValhallaSky.WATER + 0.6
	var box := MeshInstance3D.new()
	box.mesh = Shapes.box(Vector3(area.size.x, height, area.size.y))
	box.material_override = Look.world_surface("cihly", 0.27, Color("7387a6"))
	box.position = Vector3(middle.x, -height / 2.0 - 0.02, middle.y)
	add_child(box)


func torch(at: Vector3, size := 1.0) -> void:
	var node := Look.shadowless(Look.add(self, "valhala_pochoden", at, 0.0, size))
	for part in ["plamen", "jadro"]:
		_flames.append(node.find_child(part, true, false))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ff9440")
	lamp.light_energy = 2.4
	lamp.light_specular = 0.2
	lamp.omni_range = 5.5
	lamp.position = at + Vector3(0, 2.0 * size, 0.3)
	add_child(lamp)


func flag(at: Vector3, color: Color, turn := 0.0, size := 1.0) -> void:
	Look.paint(Look.add(self, "valhala_vlajka", at, turn, size), color, 0.05)


func cloud(at: Vector3, size := 1.0) -> Node3D:
	var node := Look.shadowless(Look.add(self, "valhala_mrak", at, at.x, size))
	node.set_meta("home", at)
	_clouds.append(node)
	return node


func _process(delta: float) -> void:
	_time += delta
	for i in _flames.size():
		ValhallaLife.sway_flame(_flames[i], _time * 9.0 + i * 1.7)
	for i in _clouds.size():
		_clouds[i].position = _clouds[i].get_meta("home") + Vector3(0.4 * sin(_time * 0.2 + i * 1.9), 0.1 * sin(_time * 0.4 + i), 0)
