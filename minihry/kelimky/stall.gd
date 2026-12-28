class_name KelimkyStall
extends Node3D
## Pouťová bouda ze sametu a mosazi: závěsy, výhry na etažérkách a teplé žárovky.

const BACK := -4.6

var _bulbs: Array[MeshInstance3D] = []
var _age := 0.0


func _init() -> void:
	Look.add_indoor(self, Color("ffcf9e"), 0.5)
	var floor := Look.plate(self, "drevo", Vector2(30, 18), 0.32, Color(1.0, 0.72, 0.46))
	floor.position.z = 1.0
	Look.plate(self, "latka", Vector2(11.5, 7.0), 0.6, Color(0.10, 0.42, 0.38)).position = Vector3(0, 0.02, 0.6)
	Look.plate(self, "latka", Vector2(12.0, 7.5), 0.6, Color(0.95, 0.68, 0.26)).position = Vector3(0, 0.01, 0.6)
	for i in 8:
		Look.add(self, "kelimky_zaves", Vector3((i - 3.5) * 2.98, 0, BACK), 0.0, 1.0)
	for side: float in [-1.0, 1.0]:
		for i in 2:
			Look.add(self, "kelimky_zaves", Vector3(side * 9.6, 0, BACK + 2.0 + i * 2.98), -side * PI / 2.0, 1.0)
	_prizes()
	_lights()


func _prizes() -> void:
	for spec: Array in [[-3.9, ["trpaslik", "kachna", "kaktus"], ["houba", "mince", "sraz_srdce"]],
			[3.9, ["kachna", "raketa", "trpaslik"], ["sud", "houba", "kaktus"]]]:
		var rack := Look.add(self, "kelimky_vyhry", Vector3(spec[0], 0, BACK + 0.95), 0.0, 1.25)
		for shelf in 2:
			for i in 3:
				var name: String = spec[1 + shelf][i]
				var thing := Look.add(rack, name, Vector3.ZERO)
				_fit(thing, Vector3((i - 1) * 0.72, [0.935, 1.785][shelf], 0), 0.56)


## Zmenší věc na danou výšku a postaví ji na polici.
func _fit(thing: Node3D, at: Vector3, tall: float) -> void:
	var box := AABB()
	for m: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var part := m.transform * m.get_aabb()
		box = part if box.size == Vector3.ZERO else box.merge(part)
	var size := minf(tall / box.size.y, 0.6 / box.size.x)
	thing.scale = Vector3.ONE * size
	thing.position = at - Vector3(box.get_center().x, box.position.y, box.get_center().z) * size


func _lights() -> void:
	for i in 17:
		var x := (i - 8) * 1.05
		var at := Vector3(x, 5.0 - 0.45 * absf(cos(i * PI / 4.0)), BACK + 0.75)
		_bulbs.append(Shapes.add(self, Shapes.ball(0.11), Color("ffd27a"), at, Vector3.ZERO, 2.4))
		Look.shadowless(_bulbs[-1])
	for spec: Array in [[Vector3(-5.5, 4.2, -2.4), 2.2, 7.0], [Vector3(5.5, 4.2, -2.4), 2.2, 7.0], [Vector3(0, 3.6, 4.2), 1.0, 8.0]]:
		var l := OmniLight3D.new()
		l.position = spec[0]
		l.light_color = Color("ffbe78")
		l.light_energy = spec[1]
		l.omni_range = spec[2]
		l.light_specular = 0.3
		add_child(l)


func _process(delta: float) -> void:
	_age += delta
	for i in _bulbs.size():
		_bulbs[i].scale = Vector3.ONE * (1.0 + 0.16 * sin(_age * 3.0 + i * PI / 2.0))
