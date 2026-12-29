extends ValhallaActivity
## Figurka točí medovinu ze sudu do obřího rohu, vedle čeká čím dál netrpělivější Viking.

const LOW := 0.62
const HIGH := 3.12
const TAP := Vector3(-0.16, 3.72, 0)
const VIKING := Vector3(3.2, 0, 0.2)

var _mead: ShaderMaterial
var _line: Node3D
var _stream: MeshInstance3D
var _viking: Node3D
var _told := false
var _spilling := false
var _drip := 0.0


func _build() -> void:
	look(Vector3(0.3, 3.1, 9.8), Vector3(0.3, 2.55, 0))
	var yard := ValhallaYard.new(Rect2(-8, -3.6, 16, 8), [Vector3(-4.6, 0, -1.2), Vector3(1.75, 0, -2.2)] as Array[Vector3])
	world.add_child(yard)
	yard.flag(Vector3(5.4, 0, -1.8), Color("b3242e"), -0.15)
	yard.cloud(Vector3(-7.0, 2.0, -7.0), 1.5)
	yard.cloud(Vector3(6.5, 1.2, -8.0), 1.5)
	Look.add(world, "medovina_sud")
	Look.add(world, "medovina_roh")
	_fill()
	_mark()
	_stream = Shapes.add(world, Shapes.cone(0.055, 0.075, 1.0), Color("ffab2e"), TAP, Vector3.ZERO, 0.5)
	_stream.visible = false
	_viking = Look.add(world, "medovina_viking", VIKING, -0.45, 1.25)
	spot(Vector3(-2, 7, 9), Vector3(0.4, 2, 0), Color("ffe6bd"), 3.0, 30.0)
	actor(_who(), Vector3(-1.45, 2.9, 0.85), 0.35, 0.95)
	crowd([Vector3(-4.0, 0, 1.0), Vector3(5.0, 0, 0.9), Vector3(-5.4, 0, 0.6)] as Array[Vector3], 0.0, 1.1)


func _fill() -> void:
	_mead = ShaderMaterial.new()
	_mead.shader = load("res://minihry/medovina/hladina.gdshader")
	_mead.set_shader_parameter("level", 0.0)
	var node := Look.shadowless(Look.add(world, "medovina_med"))
	for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		m.set_surface_override_material(0, _mead)


## Ryska je svítící obruč kolem rohu a dvě šipky.
func _mark() -> void:
	_line = Node3D.new()
	world.add_child(_line)
	var ring := TorusMesh.new()
	ring.inner_radius = 1.0
	ring.outer_radius = 1.07
	Shapes.add(_line, ring, Ui.LEAF, Vector3.ZERO, Vector3.ZERO, 1.6)
	for k: float in [-1.0, 1.0]:
		Shapes.add(_line, Shapes.cone(0.17, 0.0, 0.36), Ui.LEAF, Vector3(1.35 * k, 0, 0.3), Vector3(0, 0, PI / 2.0 * k), 1.6)


func _update(view: Dictionary) -> void:
	_show_activity(view, 13.0, "Pustit kousek pod ryskou, pěna ještě doroste.")
	var y := lerpf(LOW, HIGH, view.level)
	_line.position.y = lerpf(LOW, HIGH, view.target)
	_mead.set_shader_parameter("level", y if view.level > 0.0 else 0.0)
	_mead.set_shader_parameter("foam", 0.05 + 0.16 * (1.0 - view.foam / 0.07))
	_mead.set_shader_parameter("stir", 1.0 if view.pouring else 0.0)
	_stream.visible = view.pouring
	if view.pouring:
		var long := TAP.y - maxf(y, LOW)
		_stream.scale = Vector3(1, long, 1)
		_stream.position.y = TAP.y - long / 2.0
	pawns[0].reach("vpred" if view.pouring else "klid")
	if news("spilled", view.spilled) and view.spilled:
		pop(Vector3(0.0, 3.0, 1.4), "ŽBLUŇK!", Ui.ROSE, 0.7)
		shake(0.5)
	_spilling = view.spilled
	if view.phase == "vysledek" and not _told:
		_told = true
		travel(Vector3(0.6, 3.6, 11.4), Vector3(0.6, 3.5, 0), 0.7)
		if view.points > 0:
			pop(VIKING + Vector3(0, 3.0, 1.0), ["", "NO…", "UJDE!", "SKÅL!"][view.points], Ui.LEAF, 0.6)
		else:
			pop(VIKING + Vector3(0, 3.0, 1.0), "CO TO JE?!", Ui.ROSE, 0.5)


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	_fidget()
	_drip -= delta
	if _spilling and _drip <= 0.0:
		_drip = 0.12
		for x: float in [-0.95, 0.95]:
			Look.burst(world, Vector3(x, 3.2, 0.3), [Color("ffb03a"), Color("fff0c8")] as Array[Color], 10, 1.6, 0.13, false, 0.9)


## Podupává a s ubývajícím časem se víc naklání nad roh.
func _fidget() -> void:
	var over: bool = _view.phase in ["vysledek", "konec"]
	var hurry := 1.0 - clampf(_view.left / 13.0, 0.0, 1.0) if _view.phase == "hra" else 0.0
	if over and _view.points > 0:
		_viking.position.y = absf(sin(_age * 7.0)) * 0.3
		_viking.rotation = Vector3(0, -0.45, 0.08 * sin(_age * 7.0))
		return
	var speed := 5.0 + 9.0 * hurry
	_viking.position.y = absf(sin(_age * speed)) * (0.03 + 0.07 * hurry)
	_viking.rotation = Vector3(0.0, -0.45 + (0.25 * sin(_age * 16.0) if over else 0.0), 0.04 * sin(_age * speed) + 0.16 * hurry)
