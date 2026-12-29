class_name Garage
extends Node3D
## Jedna garáž z řady: vrata s obrázkem, žárovka nad nimi a nesmysl uvnitř.

const COLORS := [Color("3f7d5a"), Color("b5552f"), Color("3b6a9c"), Color("a88a2c"), Color("7a4a86"), Color("5d6b74"), Color("9c3b4c"), Color("2f7f86")]
const HINGE := Vector3(0, 1.97, 0.05)
const OPEN_ANGLE := -1.62

var nonsense: GarageNonsense
var is_open := false
var is_boarded := false

var _door: Node3D
var _bulb: MeshInstance3D
var _boards: Node3D
var _inside: OmniLight3D
var _move: Tween


func _init(picture: String, number: int, kind: String, guests: Array[String]) -> void:
	Look.add(self, "garaze_box")
	_door = Node3D.new()
	_door.position = HINGE
	add_child(_door)
	Look.paint(Look.add(_door, "garaze_vrata"), COLORS[number % COLORS.size()])
	_door.add_child(_sticker(picture))
	_boards = Node3D.new()
	_boards.position = Vector3(0, -0.95, 0.16)
	_boards.visible = false
	_door.add_child(_boards)
	for k: float in [-1.0, 1.0]:
		var plank := Shapes.add(_boards, Shapes.box(Vector3(2.4, 0.28, 0.07)), Color("8a5a34"), Vector3(0, 0, k * 0.03), Vector3(0, 0, k * 0.62))
		plank.material_override = Look.surface("drevo", plank.material_override)
	_bulb = Shapes.add(self, Shapes.ball(0.15), Color("5a5348"), Vector3(0, 2.26, 0.14))
	_inside = OmniLight3D.new()
	_inside.position = Vector3(0, 1.7, -0.5)
	_inside.light_color = Color("ffdca0")
	_inside.light_energy = 0.0
	_inside.omni_range = 4.5
	add_child(_inside)
	nonsense = GarageNonsense.create(kind, guests)
	add_child(nonsense)


static func _sticker(picture: String) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://ui/obrazky/vec_%s.webp" % picture)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.6
	m.emission_enabled = true
	m.emission_texture = m.albedo_texture
	m.emission_energy_multiplier = 0.18
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.4
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = m
	node.position = Vector3(0, -0.93, 0.125)
	return node


func light_bulb(color: Color, on := true) -> void:
	_bulb.material_override = Shapes.material(color if on else Color("5a5348"), 3.0 if on else 0.0)


func open() -> void:
	if is_open:
		return
	is_open = true
	nonsense.awake = true
	_swing(OPEN_ANGLE, 0.55, Tween.TRANS_BACK, 2.0)


func close() -> void:
	if not is_open:
		return
	is_open = false
	_swing(0.0, 0.4, Tween.TRANS_BOUNCE, 0.0)
	_move.tween_callback(func() -> void: nonsense.awake = false)


func _swing(angle: float, seconds: float, style: Tween.TransitionType, light: float) -> void:
	if _move:
		_move.kill()
	_move = create_tween()
	_move.tween_property(_door, "rotation:x", angle, seconds).set_trans(style).set_ease(Tween.EASE_OUT)
	_move.parallel().tween_property(_inside, "light_energy", light, seconds)


## Zatlučená garáž už se do konce hry neotevře.
func board_up(animated: bool) -> void:
	if is_boarded:
		return
	is_boarded = true
	_boards.visible = true
	light_bulb(Color.BLACK, false)
	if animated:
		_boards.scale = Vector3.ONE * 1.8
		create_tween().tween_property(_boards, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.35)
