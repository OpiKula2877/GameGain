class_name RozvozRide
extends Node3D
## Skútr se sajdkárou, posádkou a pizzou na nosiči. Předek míří k +Z.

## Místo řidiče na skútru a spolujezdce v sajdkáře.
const SEATS: Array[Vector3] = [Vector3(-0.46, 0.56, -0.12), Vector3(0.5, 0.24, -0.04)]
const TRAY := Vector3(0.02, 0.74, -1.2)
const TILT := 0.5
const TRAY_SIZE := 0.8
const SLICES := 8
const PIZZA := 1.02
const HOP := 0.8

var tray := Node3D.new()
var _body := Node3D.new()
var _pizza := Node3D.new()
var _slices: Array[Node3D] = []
var _riders: Array[Pawn] = []
## Kolik z přesedání už každý odskákal, 1 sedí.
var _hop: Array[float] = [1.0, 1.0]
var _seat: Array[int] = [0, 1]
var _brakes: OmniLight3D
var _age := 0.0
var _roll := 0.0
var _pitch := 0.0
var _jolt := 0.0


func _init() -> void:
	add_child(_body)
	Look.add(_body, "rozvoz_skutr")
	tray.position = TRAY
	tray.rotation.x = -TILT
	tray.scale = Vector3.ONE * TRAY_SIZE
	_body.add_child(tray)
	Look.add(tray, "rozvoz_tac", Vector3.ZERO, 0.0, 1.02)
	tray.add_child(_pizza)
	_pizza.position.y = 0.06
	for i in SLICES:
		var slice := Look.add(_pizza, "rozvoz_dilek", Vector3.ZERO, (i + 0.5) * TAU / SLICES, PIZZA)
		_slices.append(slice)
	var beam := SpotLight3D.new()
	beam.position = Vector3(-0.3, 1.0, 1.1)
	beam.rotation = Vector3(-0.2, PI, 0)
	beam.light_color = Color("fff0c4")
	beam.light_energy = 9.0
	beam.spot_range = 20.0
	beam.spot_angle = 34.0
	beam.spot_attenuation = 0.7
	beam.shadow_enabled = true
	_body.add_child(beam)
	# Světlo na pizzu a posádku, aby byly z gauče poznat.
	var crew := OmniLight3D.new()
	crew.position = Vector3(0, 2.9, -2.6)
	crew.light_color = Color("ffe6c0")
	crew.light_energy = 1.7
	crew.omni_range = 5.0
	crew.light_specular = 0.1
	add_child(crew)
	_brakes = OmniLight3D.new()
	_brakes.position = Vector3(-0.3, 0.45, -1.35)
	_brakes.light_color = Color("ff2a20")
	_brakes.omni_range = 3.2
	add_child(_brakes)


## Posadí hráče. driver je číslo toho, kdo řídí.
func board(riders: Array[Pawn], driver: int) -> void:
	_riders = riders
	for p in 2:
		_seat[p] = 0 if p == driver else 1
		_riders[p].position = SEATS[_seat[p]]
		_add_flag(_riders[p], p)


## Praporek v barvě hráče na prutu za zády. Zezadu není vidět do tváře a s přesedáním se nese s sebou.
func _add_flag(rider: Pawn, p: int) -> void:
	var flag := Node3D.new()
	flag.name = "Praporek"
	flag.position = Vector3(0.3 if _seat[p] == 1 else -0.3, 0, -0.26)
	rider.add_child(flag)
	Shapes.add(flag, Shapes.cone(0.018, 0.012, 1.5), Ui.CREAM, Vector3(0, 0.95, 0))
	var cloth := PrismMesh.new()
	cloth.size = Vector3(0.42, 0.62, 0.03)
	cloth.left_to_right = 0.5
	var side := signf(flag.position.x)
	Shapes.add(flag, cloth, Ui.PLAYER[p], Vector3(0.31 * side, 1.5, 0), Vector3(0, 0, -PI / 2.0 * side), 0.25)


func swap(driver: int) -> void:
	for p in 2:
		_seat[p] = 0 if p == driver else 1
		_hop[p] = 0.0


## Posádka slezla, dál se o ni stará scéna.
## Krabici postaví před skútr, aby bylo vidět, co v ní zbylo.
func leave() -> void:
	_riders = []
	var t := create_tween().set_parallel()
	t.tween_property(tray, "position", Vector3(0.02, 0.62, 2.0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(tray, "rotation", Vector3(0.95, 0, 0), 0.35)
	t.tween_property(tray, "scale", Vector3.ONE, 0.35)


func shake_up(power := 1.0) -> void:
	_jolt = power


func show_slices(left: int) -> void:
	for i in SLICES:
		_slices[i].visible = i < left


## Dílek odletí obloukem z krabice do světa a zmizí.
func throw_slice(left: int, world: Node3D, way: float) -> void:
	if left < 0 or left >= SLICES:
		return
	var from := _slices[left].global_transform
	_slices[left].visible = false
	var bit := Look.add(world, "rozvoz_dilek")
	bit.global_transform = from
	var side := global_basis.x * way
	var end := from.origin + side * 2.3 + global_basis.z * 0.6
	end.y = 0.2
	var top := (from.origin + end) / 2.0 + Vector3(0, 2.0, 0)
	var t := bit.create_tween()
	t.tween_method(func(k: float) -> void:
		bit.position = from.origin.lerp(top, k).lerp(top.lerp(end, k), k)
		bit.rotate_object_local(Vector3(1, 0, 0.4).normalized(), 0.16), 0.0, 1.0, 0.85)
	t.tween_interval(0.8)
	t.tween_property(bit, "scale", Vector3.ONE * 0.01, 0.2)
	t.tween_callback(bit.queue_free)


func drive(view: Dictionary, delta: float) -> void:
	_age += delta
	var fast: float = clampf(view.speed / RozvozScooter.FASTEST, 0.0, 1.0)
	_jolt = maxf(0.0, _jolt - delta * 2.2)
	_roll = Smooth.num(_roll, view.steer * fast * 0.2, 9.0, delta)
	_pitch = Smooth.num(_pitch, (0.05 if view.brake else 0.0) * fast - (0.04 if view.gas and fast < 0.9 else 0.0), 8.0, delta)
	_body.rotation = Vector3(_pitch + _jolt * 0.1 * sin(_age * 34.0), 0, _roll + _jolt * 0.12 * sin(_age * 27.0))
	_body.position.y = 0.02 * fast * absf(sin(_age * 19.0)) + 0.25 * _jolt * absf(sin(_age * 13.0))
	# Pizza ujíždí po krabici na vnější stranu zatáčky. Ve scéně je pravá strana skútru −X.
	var slide: float = view.slip * view.slide_way
	_pizza.position.x = Smooth.num(_pizza.position.x, -slide * 0.55, 14.0, delta)
	if not _riders.is_empty():
		tray.rotation.z = Smooth.num(tray.rotation.z, slide * 0.16 + (0.05 * sin(_age * 30.0) if view.slip > 0.45 else 0.0), 14.0, delta)
	_brakes.light_energy = 2.6 if view.brake else 0.5
	for p in _riders.size():
		_sit(p, fast, delta)


func _sit(p: int, fast: float, delta: float) -> void:
	var to := SEATS[_seat[p]]
	if _hop[p] < 1.0:
		_hop[p] = minf(1.0, _hop[p] + delta / HOP)
		var from := SEATS[1 - _seat[p]]
		var k := smoothstep(0.0, 1.0, _hop[p])
		_riders[p].position = from.lerp(to, k) + Vector3(0, (1.5 if _seat[p] == 0 else 0.8) * sin(k * PI), 0)
		_riders[p].rotation.y = k * TAU
		return
	_riders[p].position = to + Vector3(0, 0.03 * fast * sin(_age * 17.0 + p), 0)
	_riders[p].rotation.y = 0.0
	_riders[p].reach("vpred" if _seat[p] == 0 else ("nahoru" if _jolt > 0.2 else "klid"), 0.15)
