class_name Pizzeria
extends Node3D
## Noční pizzerie: zděná pec s ohněm, police, pult s kachlemi a lampy.

const COUNTER := 1.1
## Kolik světýlek je na pultu, svítí jich tolik, kolik je společných přísad.
const LAMPS := 5

var _lamps: Array[MeshInstance3D] = []
var _fire: OmniLight3D
var _flames: Array[MeshInstance3D] = []
var _time := 0.0


func _init() -> void:
	Look.add_indoor(self, Color("e8b49a"), 0.42)
	Look.plate(self, "dlazba", Vector2(26, 18), 0.55, Color(0.56, 0.70, 0.66))
	_wall(Vector3(0, 4.0, -5.0), Vector3(24, 8.0, 0.4), "cihly", 0.55, Color(0.92, 0.66, 0.54))
	_wall(Vector3(0, 0.65, -4.76), Vector3(24, 1.3, 0.1), "drevo", 0.5, Color(0.42, 0.62, 0.40))
	Look.add(self, "pizza_pec", Vector3(0, 0, -3.3), 0.0, 1.12)
	Look.add(self, "pizza_police", Vector3(-5.0, 2.35, -4.72), 0.0, 1.15)
	var right := Look.add(self, "pizza_police", Vector3(5.0, 2.35, -4.72), 0.0, 1.15)
	right.scale.x *= -1.0
	Look.add(self, "pizza_pult", Vector3(0, 0, 1.9))
	for x: float in [-2.3, 2.3]:
		Look.shadowless(Look.add(self, "pizza_lampa", Vector3(x, 6.75, -0.6), 0.0, 1.0))
		_light(Vector3(x, 4.5, -0.4), Color("ffd29a"), 1.5, 6.0)
	_glow()
	_row_of_lamps()


func _wall(at: Vector3, size: Vector3, texture: String, repeat: float, tint: Color) -> void:
	var node := MeshInstance3D.new()
	node.mesh = Shapes.box(size)
	node.material_override = Look.world_surface(texture, repeat, tint)
	node.position = at
	add_child(node)


func _light(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.light_specular = 0.3
	add_child(l)
	return l


func _glow() -> void:
	_fire = _light(Vector3(0, 2.0, -3.4), Color("ff7a2a"), 4.0, 6.0)
	for i in 7:
		var flame := Shapes.add(self, Shapes.cone(0.17, 0.0, 0.7), Color("ffb03a") if i % 2 else Color("ff6a1c"),
				Vector3((i - 3) * 0.24, 1.75, -3.35 + 0.1 * (i % 2)), Vector3.ZERO, 3.0)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.append(flame)


func _row_of_lamps() -> void:
	var board := Shapes.add(self, Shapes.box(Vector3(2.7, 0.46, 0.16)), Color("5a2c1c"), Vector3(0, COUNTER + 0.32, 0.3))
	board.material_override = Look.surface("drevo", board.material_override)
	for i in LAMPS:
		_lamps.append(Shapes.add(self, Shapes.ball(0.17), Color("4a3a36"), Vector3((i - (LAMPS - 1) / 2.0) * 0.5, COUNTER + 0.34, 0.4)))


func light_lamps(count: int) -> void:
	for i in LAMPS:
		_lamps[i].material_override = Shapes.material(Ui.LEAF if i < count else Color("4a3a36"), 2.4 if i < count else 0.0)


func _process(delta: float) -> void:
	_time += delta
	_fire.light_energy = 4.0 + sin(_time * 13.0) * 0.5 + sin(_time * 7.3) * 0.5
	for i in _flames.size():
		var tall := 1.0 + 0.35 * sin(_time * (9.0 + i) + i * 1.7)
		_flames[i].scale = Vector3(1.0, tall, 1.0)
		_flames[i].position.y = 1.5 + 0.35 * tall
		_flames[i].rotation.z = 0.16 * sin(_time * 6.0 + i)
