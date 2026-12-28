class_name Flamingo
extends Node3D
## Nafukovací plameňák na hladině. Prázdný je placatý a věší krk, plný se tyčí a při napětí se třese.

const PINK := Color(1.0, 0.36, 0.56)
const HOT := Color(1.0, 0.10, 0.16)
const NECK := Vector3(0, 0.42, 0.72)
const SMALLEST := 0.72
const BIGGEST := 2.25
## Výška temene v měřítku 1.
const TOP := 1.88

## 0 až 1, kam se dofukuje.
var goal := 0.0
var strained := false
var burst := false

var _shown := 0.0
var _body: Node3D
var _neck: Node3D
var _time := 0.0
var _hot := false
## Zbytky po prasknutí ještě chvíli plandají.
var _flap := 0.0


func _init(tint: Color) -> void:
	_body = Look.add(self, "plamenak_kruh")
	Look.paint(_body, tint)
	_neck = Look.add(self, "plamenak_krk")


## Bez plynulého dojezdu, třeba po výpadku.
func jump() -> void:
	_shown = goal
	_pose()


## Jak vysoko nad hladinou je temeno.
func top() -> float:
	return TOP * scale.x if not burst else 0.2


func pop_now() -> void:
	burst = true
	_flap = 1.0


func _process(delta: float) -> void:
	_time += delta
	_flap = maxf(0.0, _flap - delta * 1.4)
	_shown = Smooth.num(_shown, goal, 14.0, delta)
	_pose()


func _pose() -> void:
	var full := smoothstep(0.0, 0.22, _shown)
	if burst:
		full = 0.0
	var shiver := Vector3(sin(_time * 61.0), 0, cos(_time * 53.0)) * 0.022 if strained and not burst else Vector3.ZERO
	scale = Vector3.ONE * lerpf(SMALLEST, BIGGEST, _shown)
	var height := lerpf(0.16 if burst else 0.34, 1.0, full)
	if strained and not burst:
		height *= 1.0 + 0.035 * sin(_time * 34.0)
	_body.scale = Vector3(1.0, height, 1.0)
	_body.position = shiver
	_neck.position = Vector3(0, NECK.y * height, NECK.z) + shiver * 2.0
	# Prázdný krk leží před kruhem na vodě.
	var droop := lerpf(1.62, 0.0, smoothstep(0.0, 1.0, full))
	_neck.rotation = Vector3(droop + sin(_time * 2.1) * 0.03 * full, 0, sin(_time * 30.0) * 0.25 * _flap + sin(_time * 1.4) * 0.03)
	_neck.scale = Vector3(1.0, 1.0, lerpf(0.35, 1.0, full))
	position.y = Lido.WATER - 0.1 * scale.x * height + sin(_time * 1.7) * 0.03
	rotation.z = sin(_time * 1.3) * 0.025
	_blush(strained and not burst)


func _blush(on: bool) -> void:
	if on == _hot:
		return
	_hot = on
	for part: Node3D in [_body, _neck]:
		Look.tint(part, "guma_plamenak", HOT if on else PINK, 0.25 if on else 0.0)
