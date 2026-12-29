class_name HokejbalRunner
extends Node3D
## Hráč s hokejkou. Při nápřahu hokejku odtáhne a na zemi před ním roste šipka střely.

const SIZE := 1.3
## Kde hokejku drží při hře a kde nad hlavou při oslavě.
const GRIP := Vector3(0.05, 0.5, 0.16)
const TROPHY := Vector3(0.42, 0.98, 0.08)

var pawn: Pawn
## Oslava: hokejka letí nad hlavu.
var proud := false

var _stick: Node3D
var _arrow: Node3D
var _shaft: MeshInstance3D
var _tip: MeshInstance3D
var _swing := 0.0
var _charge := 0.0
var _lift := 0.0


func _init(player: int, figure: Pawn) -> void:
	pawn = figure
	add_child(pawn)
	_stick = Node3D.new()
	_stick.position = GRIP
	var model := Look.add(_stick, "hokejbal_hokejka")
	Look.paint(model, Ui.PLAYER[player])
	pawn.add_child(_stick)
	_arrow = Node3D.new()
	_arrow.position.y = 0.06
	_arrow.visible = false
	add_child(_arrow)
	_shaft = Shapes.add(_arrow, Shapes.box(Vector3(0.24, 0.03, 1.0)), Ui.PLAYER[player], Vector3.ZERO, Vector3.ZERO, 0.55)
	var prism := PrismMesh.new()
	prism.size = Vector3(0.62, 0.5, 0.03)
	_tip = Shapes.add(_arrow, prism, Ui.PLAYER[player], Vector3.ZERO, Vector3(PI / 2.0, 0, 0), 0.55)
	for m in [_shaft, _tip]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _ready() -> void:
	pawn.hold(_stick)
	pawn.reach("vpred", 0.01)


func shoot() -> void:
	_swing = 1.0


func move(at: Vector2, speed: Vector2, facing: Vector2, charge: float, delta: float) -> void:
	pawn.position = Vector3(at.x, 0, at.y)
	pawn.face(facing, delta, 24.0)
	pawn.stride(speed.length() * 0.75, delta)
	_charge = Smooth.num(_charge, charge, 18.0, delta)
	_swing = maxf(0.0, _swing - delta * 3.2)
	# Nápřah jde stranou dozadu, po střele hokejka prošvihne na druhou stranu.
	_stick.rotation = Vector3(-0.45 * _charge - 0.3 * _swing, -1.5 * _charge + 1.3 * sin(_swing * PI) * float(_swing > 0.0), 0)
	_lift = Smooth.num(_lift, float(proud), 9.0, delta)
	_stick.position = GRIP.lerp(TROPHY, _lift)
	_stick.rotation = _stick.rotation.lerp(Vector3(-PI / 2.0, 0, 0), _lift)
	_arrow.visible = charge > 0.0
	_arrow.position = Vector3(at.x, 0.06, at.y)
	_arrow.rotation.y = atan2(facing.x, facing.y)
	var length := 0.5 + 1.9 * charge
	_shaft.scale.z = length
	_shaft.position.z = 1.2 + length / 2.0
	_tip.position.z = 1.2 + length + 0.24
