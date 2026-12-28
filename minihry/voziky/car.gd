class_name VozikyCar
extends RefCounted
## Auto, které si občas zkrátí cestu prostředkem parkoviště. Jede po ose, takže to mají oba stejně daleko.

const FIRST := 13.0
const EVERY := 13.0
const WARNING := 1.7
const SPEED := 10.0
## Polovina šířky a délky.
const SIZE := Vector2(0.85, 1.75)
const EDGE := 9.5

var wait := FIRST
var y := EDGE
var way := 1.0
var driving := false
var _rng: RandomNumberGenerator


func _init(rng: RandomNumberGenerator) -> void:
	_rng = rng
	way = 1.0 if rng.randf() < 0.5 else -1.0


## Kolik zbývá do příjezdu, 0 když nehrozí nebo už jede.
func warning() -> float:
	return wait if not driving and wait < WARNING else 0.0


func tick(delta: float) -> void:
	if driving:
		y += way * SPEED * delta
		if absf(y) > EDGE and signf(y) == way:
			driving = false
			wait = EVERY
			way = 1.0 if _rng.randf() < 0.5 else -1.0
		return
	wait -= delta
	if wait <= 0.0:
		driving = true
		y = -way * EDGE


func hits(at: Vector2, radius: float) -> bool:
	return driving and absf(at.x) < SIZE.x + radius * 0.8 and absf(at.y - y) < SIZE.y + radius * 0.6
