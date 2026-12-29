class_name Blot
extends MeshInstance3D
## Papír se skvrnou. show_blot() ji nechá rozpít, turn_into() ji promění v to, co v ní kdo vidí.

const SIDE := 3.42
## U těchhle obrázků je hlava vlevo, zrcadlí se proto levá půlka.
const HEAD_LEFT: Array[String] = ["krava", "kachna", "zachod"]

var _paint := ShaderMaterial.new()
var _change: Tween


func _init() -> void:
	var paper := PlaneMesh.new()
	paper.orientation = PlaneMesh.FACE_Z
	paper.size = Vector2.ONE * SIDE
	mesh = paper
	_paint.shader = load("res://minihry/skvrny/skvrna.gdshader")
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func show_blot(blot: Dictionary, animated: bool) -> void:
	for side: String in ["a", "b"]:
		_paint.set_shader_parameter("shape_" + side, TouchControl.picture_of("vec_" + blot[side]))
		_paint.set_shader_parameter("half_" + side, -1.0 if HEAD_LEFT.has(blot[side]) else 1.0)
	_paint.set_shader_parameter("mixing", blot.mix)
	_paint.set_shader_parameter("seed", blot.seed)
	_paint.set_shader_parameter("turn", 0.0)
	_run("spread", 0.0 if animated else 1.0, 1.0, 1.1)


## Levá půlka ukáže volbu prvního hráče, pravá druhého. Kdo nevolil, má svou půlku prázdnou.
func turn_into(choices: Array, animated: bool) -> void:
	var same: bool = choices[0] != [] and choices[0] == choices[1]
	for p in 2:
		var side: String = ["left", "right"][p]
		_paint.set_shader_parameter("has_" + side, 0.0 if choices[p] == [] else 1.0)
		if choices[p] != []:
			_paint.set_shader_parameter(side + "_picture", TouchControl.picture_of("vec_" + choices[p][0]))
		_paint.set_shader_parameter(side + "_tint", Ui.LEAF if same else Ui.PLAYER[p])
	_paint.set_shader_parameter("spread", 1.0)
	_run("turn", 0.0 if animated else 1.0, 1.0, 1.0)


func value(name: String) -> float:
	return _paint.get_shader_parameter(name)


func _run(name: String, from: float, to: float, seconds: float) -> void:
	if _change:
		_change.kill()
	_paint.set_shader_parameter(name, from)
	if from == to:
		return
	_change = create_tween()
	_change.tween_method(func(v: float) -> void: _paint.set_shader_parameter(name, v), from, to, seconds).set_trans(Tween.TRANS_SINE)
