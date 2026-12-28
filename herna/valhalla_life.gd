class_name ValhallaLife
extends Node3D
## Co se ve Valhale hýbe samo: plameny, mraky, loď na vlnách a sníh.

## Výška koše v modelu pochodně.
const BASKET := 1.56

var _decor: ValhallaDecor
var _homes := PackedVector3Array()
var _ship: Transform3D
var _time := 0.0


func _init(decor: ValhallaDecor) -> void:
	_decor = decor
	for c in decor.clouds:
		_homes.append(c.position)
	_ship = decor.ship.transform
	var snow := Look.fireflies(240, Vector3(20, 9, 13))
	var fall := snow.process_material as ParticleProcessMaterial
	fall.gravity = Vector3(0.05, -0.12, 0)
	(fall.color_ramp as GradientTexture1D).gradient.colors = PackedColorArray([Color(0.8, 0.95, 1, 0), Color(0.8, 0.95, 1, 0.8), Color(0.8, 0.95, 1, 0.8),
			Color(0.8, 0.95, 1, 0.8), Color(0.8, 0.95, 1, 0)])
	snow.position = Vector3(0, 9, -2)
	add_child(snow)


## Plamen se natahuje od koše, model má počátek dole na zemi.
static func sway_flame(flame: Node3D, t: float) -> void:
	var tall := 1.0 + 0.16 * sin(t) + 0.08 * sin(t * 2.3)
	flame.scale = Vector3(1.0 + 0.09 * sin(t * 1.3), tall, 1.0 + 0.09 * cos(t * 1.1))
	flame.position.y = BASKET * (1.0 - tall)


func _process(delta: float) -> void:
	_time += delta
	for i in _decor.flames.size():
		var t := _time * 9.0 + i * 1.7
		sway_flame(_decor.flames[i], t)
	for i in _decor.lights.size():
		_decor.lights[i].light_energy = 2.0 + 0.3 * sin(_time * 11.0 + i * 2.1) + 0.2 * sin(_time * 23.0 + i)
	for i in _homes.size():
		_decor.clouds[i].position = _homes[i] + Vector3(0.7 * sin(_time * 0.13 + i * 1.9), 0.18 * sin(_time * 0.31 + i), 0)
	_decor.ship.transform = _ship * Transform3D(Basis.from_euler(Vector3(0.05 * sin(_time * 0.9), 0, 0.035 * sin(_time * 0.7 + 1.0))),
			Vector3(0, 0.07 * sin(_time * 0.8), 0))
