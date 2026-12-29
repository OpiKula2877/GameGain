class_name BabkaOknoGranny
extends Node3D
## Babka na parapetu. Když je klid, kouká dozadu na televizi. Hlava se jí otáčí jako sově,
## tělo se přitom vysune z okna, takže je z dálky jasné, co se děje.

const SIZE := 1.32
## Natočení hlavy a vysunutí z okna: [úhel, posun].
const POSES := {"klid": [2.75, -0.85], "varovani": [1.15, -0.4], "kouka": [0.0, 0.32], "konec": [0.0, 0.32]}
const REACH := 6.4

var _body: Node3D
var _neck: Node3D
var _mark: Label3D
var _beam: Node3D
var _beam_paint: ShaderMaterial
var _torch: SpotLight3D
var _telly: OmniLight3D
var _pose := "klid"
var _age := 0.0
var _angry := 0.0


func _init() -> void:
	_body = Node3D.new()
	_body.scale = Vector3.ONE * SIZE
	add_child(_body)
	Look.add(_body, "babka_okno_telo")
	_neck = Node3D.new()
	_neck.position = Vector3(0, 0.6, -0.02)
	_body.add_child(_neck)
	Look.add(_neck, "babka_okno_hlava")
	_mark = Label3D.new()
	_mark.font = load("res://ui/pisma/Bungee-Regular.ttf")
	_mark.font_size = 160
	_mark.pixel_size = 0.0062
	_mark.outline_size = 44
	_mark.outline_modulate = Ui.NIGHT
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.position = Vector3(1.55, 1.75, 1.0)
	add_child(_mark)
	_lights()


func _lights() -> void:
	_telly = OmniLight3D.new()
	_telly.position = Vector3(-0.5, 1.1, -1.0)
	_telly.light_color = Color("8fd8ff")
	_telly.omni_range = 2.6
	add_child(_telly)
	_beam = Node3D.new()
	_beam.position = Vector3(0, 0.85, 0.9)
	add_child(_beam)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.12
	cone.bottom_radius = 1.9
	cone.height = REACH
	cone.radial_segments = 32
	cone.cap_top = false
	cone.cap_bottom = false
	var shell := MeshInstance3D.new()
	shell.mesh = cone
	# Válec míří dolů, paprsek dopředu.
	shell.rotation.x = -PI / 2.0
	shell.position.z = REACH / 2.0
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam_paint = ShaderMaterial.new()
	_beam_paint.shader = load("res://herna/shadery/kuzel.gdshader")
	_beam_paint.set_shader_parameter("color", Color("fff0a0"))
	shell.material_override = _beam_paint
	_beam.add_child(shell)
	_torch = SpotLight3D.new()
	_torch.rotation.y = PI
	_torch.light_color = Color("ffee9a")
	_torch.spot_range = REACH * 1.9
	_torch.spot_angle = 19.0
	_torch.spot_attenuation = 0.4
	_beam.add_child(_torch)


## Natočení hlavy, nula kouká na dvůr.
func turned() -> float:
	return _neck.rotation.y


## at_once ji tam rovnou postaví, jinak se dotočí sama.
func pose(pose_name: String, at_once := false) -> void:
	_pose = pose_name
	if at_once:
		_settle(1.0)


## Zahrozí, až jí natáčky nadskočí.
func scold() -> void:
	_angry = 1.0


func _settle(part: float) -> void:
	var goal: Array = POSES[_pose]
	_neck.rotation.y = lerpf(_neck.rotation.y, goal[0], part)
	_body.position.z = lerpf(_body.position.z, goal[1], part)
	var on := 1.0 if _pose == "kouka" else 0.0
	_torch.light_energy = lerpf(_torch.light_energy, 9.0 * on, part)
	_beam_paint.set_shader_parameter("power", 0.34 * _torch.light_energy / 9.0)
	_beam.visible = _torch.light_energy > 0.1
	_mark.visible = _pose in ["varovani", "kouka"]
	_mark.text = "!" if _pose == "kouka" else "?"
	_mark.modulate = Ui.ROSE if _pose == "kouka" else Ui.GOLD


func _process(delta: float) -> void:
	_age += delta
	_angry = maxf(0.0, _angry - delta * 0.8)
	# Pohled musí přijít rychle, zpátky k televizi se babka vrací s rozmyslem.
	_settle(1.0 - exp(-delta * (20.0 if _pose == "kouka" else 9.0)))
	_neck.rotation.x = 0.1 * float(_pose == "kouka") + 0.2 * _angry * absf(sin(_age * 17.0))
	_neck.rotation.z = 0.05 * sin(_age * 1.3) + 0.12 * _angry * sin(_age * 21.0)
	_mark.scale = Vector3.ONE * (1.0 + 0.12 * sin(_age * 12.0))
	_telly.light_energy = 1.6 + 0.7 * sin(_age * 9.0) * sin(_age * 3.7)
	# Kužel přejíždí dvůr sem a tam. Osa z paprsku míří tam, kam babka svítí.
	var aim := Vector3(5.6 * sin(_age * 2.3), -BabkaOknoYard.SILL.y - 0.4, 3.6)
	_beam.basis = Basis.looking_at(aim, Vector3.UP, true)
