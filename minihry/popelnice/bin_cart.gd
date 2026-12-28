class_name PopelniceCart
extends Node3D
## Kontejner na kolečkách, za ním popelář. Trefené pytle v něm zůstávají ležet.

const SLOTS: Array[Vector3] = [Vector3(-0.8, 0.62, 0.3), Vector3(0.8, 0.62, -0.3), Vector3(0, 0.62, 0.3),
		Vector3(-0.8, 0.66, -0.35), Vector3(0.8, 0.66, 0.35), Vector3(0, 0.66, -0.35),
		Vector3(-0.45, 1.05, 0.0), Vector3(0.45, 1.05, 0.05), Vector3(0, 1.1, 0.3)]

var _bin: Node3D
var _pusher: Pawn
var _pile: Array[Node3D] = []
var _next := 0
var _way := Vector2(0, 1)
var _beacon: OmniLight3D
var _time := 0.0
## Rychlejší maják v době dvojnásobných zásahů.
var alarm := false


func _init(pusher: String) -> void:
	_bin = Look.add(self, "popelnice_kontejner")
	_pusher = Pawn.new(pusher, 0)
	_pusher.ring.visible = false
	_pusher.position = Vector3(0, 0, -1.95)
	_pusher.scale = Vector3.ONE * 1.35
	add_child(_pusher)
	_pusher.wear("popelnice_cepice")
	_beacon = OmniLight3D.new()
	_beacon.light_color = Color("ff9a30")
	_beacon.omni_range = 5.0
	_beacon.position = Vector3(1.33, 1.9, -0.95)
	add_child(_beacon)


func _ready() -> void:
	_pusher.reach("vpred", 0.01)


## Popojede na místo a natočí se po směru jízdy.
func drive(to: Vector3, delta: float) -> void:
	var step := Vector2(to.x - position.x, to.z - position.z)
	position = to
	_time += delta
	_beacon.light_energy = 0.6 + (4.5 if alarm else 2.2) * maxf(0.0, sin(_time * (15.0 if alarm else 6.0)))
	if delta <= 0.0:
		return
	var speed := step.length() / delta
	if speed < 12.0:
		_way = _way.lerp(step / delta, 1.0 - exp(-delta * 4.0))
		_pusher.stride(speed, delta)
	if _way.length() > 0.3:
		rotation.y = lerp_angle(rotation.y, atan2(_way.x, _way.y), 1.0 - exp(-delta * 3.5))


## Další pytel na hromadu. Plný kontejner vymění ten nejstarší.
func swallow(owner_color: Color, at_once := false) -> void:
	var slot := _next % SLOTS.size()
	_next += 1
	var bag := Look.add(_bin, "popelnice_pytel", SLOTS[slot], slot * 2.1, 1.15)
	Look.paint(bag, owner_color, 0.1)
	if slot < _pile.size():
		_pile[slot].queue_free()
		_pile[slot] = bag
	else:
		_pile.append(bag)
	if at_once:
		return
	bag.position.y += 0.7
	var t := create_tween()
	t.tween_property(bag, "position:y", SLOTS[slot].y, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var s := create_tween()
	s.tween_property(_bin, "scale", Vector3(1.12, 0.82, 1.12), 0.06)
	s.tween_property(_bin, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func pile_size() -> int:
	return _pile.size()
