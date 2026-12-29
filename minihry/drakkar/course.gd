extends Node3D
## Řeka, která teče pod lodí: voda, břehy, kry, had a molo. Bod trati s leží v ose z na místě −s.

const Logic := preload("res://minihry/drakkar/logic.gd")
const WAVE := 11.0

var dock: Node3D
var _sea: StandardMaterial3D
var _floes: Array[Node3D] = []
var _broken: Array[float] = []
var _snakes: Array[Node3D] = []
var _flames: Array[Node3D] = []
var _time := 0.0


## Voda stojí na místě a posouvá se jen její vzor, proto patří do scény mimo řeku.
func water() -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * WAVE * 28.0
	_sea = StandardMaterial3D.new()
	_sea.albedo_color = Color("155068")
	_sea.roughness = 0.14
	_sea.metallic_specular = 0.7
	_sea.uv1_scale = Vector3.ONE * 28.0
	_sea.normal_enabled = true
	_sea.normal_texture = Look.texture("omitka", "normal")
	_sea.normal_scale = 0.7
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = _sea
	return node


func build(view: Dictionary) -> void:
	for floe: Dictionary in view.floes:
		var node := Look.add(self, "drakkar_kra", Vector3(floe.x, 0, -floe.s), floe.s * 2.7, floe.r)
		_floes.append(node)
		_broken.append(3.0 if floe.hit else -1.0)
		node.visible = not floe.hit
	for k: Dictionary in view.snakes:
		_snakes.append(_snake(k))
	_shores()
	_dock()


func _snake(k: Dictionary) -> Node3D:
	var node := Node3D.new()
	node.position = Vector3(k.shift, 0, -k.s)
	add_child(node)
	for i in range(-1, 2):
		Look.add(node, "drakkar_oblouk", Vector3(i * Logic.ARCH, 0, 0), 0.0, 1.2)
	Look.add(node, "drakkar_had", Vector3(-1.5 * Logic.ARCH - 1.4, 0, 0.5), 0.5, 1.15)
	return node


## Kry a skály po stranách, ať je vidět, kde řeka končí a jak loď jede.
func _shores() -> void:
	for i in 26:
		for side in [-1.0, 1.0]:
			var at := -6.0 + i * 4.6
			var wild := fposmod(sin(i * 12.9 + side) * 43.7, 1.0)
			Look.add(self, "drakkar_kra", Vector3(side * (Logic.HALF + 1.7 + wild), 0, -at), wild * 6.0, 1.3 + wild * 0.6)
			if i % 3 == 0:
				var peak := Look.shadowless(Look.add(self, "valhala_hora", Vector3(side * (17.0 + wild * 5.0), -1.0, -at), wild * 6.0))
				peak.scale = Vector3(9.0, 5.5 + wild * 4.0, 9.0)


func _dock() -> void:
	dock = Node3D.new()
	dock.position = Vector3(0, 0, -Logic.LENGTH - 6.2)
	add_child(dock)
	var floor := Look.plate(dock, "dlazba", Vector2(13, 5), 0.36, Color("a3b3cc"))
	floor.position = Vector3(0, 0.7, 0)
	var box := MeshInstance3D.new()
	box.mesh = Shapes.box(Vector3(13, 2.0, 5))
	box.material_override = Look.world_surface("cihly", 0.27, Color("7387a6"))
	box.position.y = -0.32
	dock.add_child(box)
	for side in [-1.0, 1.0]:
		var torch := Look.shadowless(Look.add(dock, "valhala_pochoden", Vector3(side * 5.4, 0.7, 1.6), 0.0, 1.2))
		for part in ["plamen", "jadro"]:
			_flames.append(torch.find_child(part, true, false))
		var light := OmniLight3D.new()
		light.light_color = Color("ff9440")
		light.light_energy = 3.0
		light.omni_range = 8.0
		light.position = Vector3(side * 5.4, 3.2, 2.2)
		dock.add_child(light)
		Look.paint(Look.add(dock, "valhala_vlajka", Vector3(side * 3.4, 0.7, -1.4), 0.0, 1.2), Ui.PLAYER[int(side > 0)], 0.05)


## Vrátí místa ker, do kterých loď zrovna vrazila.
func follow(view: Dictionary) -> void:
	for i in _floes.size():
		if view.floes[i].hit and _broken[i] < 0.0:
			_broken[i] = 0.0
	for i in _snakes.size():
		_snakes[i].set_meta("shift", view.snakes[i].shift)


func slide(s: float, delta: float) -> void:
	_time += delta
	position.z = s
	_sea.uv1_offset.y = fposmod(-s / WAVE, 1.0)
	for i in _floes.size():
		if _broken[i] < 0.0:
			_floes[i].position.y = 0.05 * sin(_time * 1.3 + i * 2.1)
		elif _broken[i] < 1.2:
			_broken[i] += delta
			_floes[i].rotation.x = _broken[i] * 1.5
			_floes[i].position.y = -1.6 * _broken[i] * _broken[i]
			_floes[i].visible = _broken[i] < 1.2
	for i in _snakes.size():
		var node := _snakes[i]
		node.position.x = Smooth.num(node.position.x, node.get_meta("shift", node.position.x), 14.0, delta)
		for k in node.get_child_count():
			(node.get_child(k) as Node3D).position.y = 0.16 * sin(_time * 1.6 + k * 1.4)
		# Za zádí se had potopí, jinak by zakryl loď.
		node.position.y = Smooth.num(node.position.y, -4.5 if s + node.position.z > 2.0 else 0.0, 5.0, delta)
	for i in _flames.size():
		ValhallaLife.sway_flame(_flames[i], _time * 9.0 + i * 1.7)
