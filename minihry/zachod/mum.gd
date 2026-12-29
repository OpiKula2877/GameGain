class_name ZachodMum
extends PanelContainer
## Výřez v rohu: máminy dveře. S každou ranou se probouzí: chrápe, rozsvítí, vykoukne a vyběhne s válečkem.

const DOOR := [0.0, 0.0, 0.95, 1.95]
const SAYS := ["Zzz…", "Hmm?", "Kdo je tam?!", "TAK DOST!"]

var stage := 0

var _door: Node3D
var _mum: Node3D
var _glow: OmniLight3D
var _under: MeshInstance3D
var _bubble: Label3D
var _clock := 0.0
var _open := 0.0
var _lit := 0.0
var _step_out := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := Ui.box(Ui.NIGHT, 14, 6)
	frame.set_border_width_all(4)
	frame.border_color = Ui.GOLD.darkened(0.25)
	add_theme_stylebox_override("panel", frame)
	var box := SubViewportContainer.new()
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.custom_minimum_size = Vector2(276, 262)
	add_child(box)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	box.add_child(view)
	var world := Node3D.new()
	view.add_child(world)
	_build(world)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = 18
	offset_top = -18
	offset_bottom = -18


func _build(world: Node3D) -> void:
	Look.add_indoor(world, Color("8d90e0"), 0.5)
	Look.plate(world, "drevo", Vector2(6, 4), 0.5, Color(0.62, 0.44, 0.40)).position.z = 1.0
	var beyond := Shapes.add(world, Shapes.box(Vector3(3.4, 2.6, 0.05)), Color("ffcf7a"), Vector3(0, 1.3, -1.7))
	beyond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Look.add(world, "zachod_futra")
	_door = Look.add(world, "zachod_dvere", Vector3(-0.5, 0.01, 0.0))
	var plate := Label3D.new()
	plate.text = "MÁMA"
	plate.font = load("res://ui/pisma/Bungee-Regular.ttf")
	plate.font_size = 96
	plate.pixel_size = 0.0014
	plate.outline_size = 0
	plate.modulate = Color("8a1f3c")
	plate.position = Vector3(0.5, 1.62, 0.1)
	_door.add_child(plate)
	_mum = Look.add(world, "zachod_mama", Vector3(0.06, 0, -0.75), 0.0, 1.3)
	# Rozsvíceno za dveřmi: pruh světla pod nimi a lampa v pokoji.
	_under = Shapes.add(world, Shapes.box(Vector3(0.98, 0.035, 0.12)), Color("ffc85c"), Vector3(0, 0.02, 0.04), Vector3.ZERO, 3.0)
	_glow = OmniLight3D.new()
	_glow.position = Vector3(0.1, 1.7, -0.5)
	_glow.light_color = Color("ffc472")
	_glow.omni_range = 4.0
	world.add_child(_glow)
	var night := OmniLight3D.new()
	night.position = Vector3(-0.6, 2.0, 2.4)
	night.light_color = Color("a9b4ff")
	night.light_energy = 1.7
	night.omni_range = 5.0
	world.add_child(night)
	_bubble = Label3D.new()
	_bubble.font = load("res://ui/pisma/Bungee-Regular.ttf")
	_bubble.font_size = 110
	_bubble.pixel_size = 0.0026
	_bubble.outline_size = 40
	_bubble.outline_modulate = Ui.NIGHT
	_bubble.no_depth_test = true
	_bubble.position = Vector3(0, 2.36, 0.4)
	world.add_child(_bubble)
	var camera := Camera3D.new()
	camera.fov = 31.5
	world.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 1.4, 4.75), Vector3(0, 1.27, 0))


## at_once pro scénu postavenou uprostřed hry.
func wake(bumps: int, at_once := false) -> void:
	stage = clampi(bumps, 0, 3)
	_bubble.text = SAYS[stage]
	_bubble.modulate = [Color("b9c4ff"), Ui.CREAM, Ui.GOLD, Ui.ROSE][stage]
	(get_theme_stylebox("panel") as StyleBoxFlat).border_color = [Ui.PLUM.lightened(0.2), Ui.GOLD.darkened(0.25), Ui.GOLD, Ui.ROSE][stage]
	if at_once:
		_open = DOOR[stage]
		_lit = float(stage > 0)
		_step_out = float(stage > 2)
		_pose()


func door_angle() -> float:
	return absf(_door.rotation.y)


func _process(delta: float) -> void:
	_clock += delta
	_open = Smooth.num(_open, DOOR[stage], 9.0 if stage > 2 else 4.0, delta)
	_lit = Smooth.num(_lit, float(stage > 0), 14.0, delta)
	_step_out = Smooth.num(_step_out, float(stage > 2), 6.0, delta)
	_pose()


func _pose() -> void:
	_door.rotation.y = _open
	_glow.light_energy = 3.2 * _lit
	_under.visible = _lit > 0.2
	_mum.visible = stage > 1 or _open > 0.05
	_mum.position = Vector3(0.3, 0, -0.45).lerp(Vector3(0.05, 0, 0.75), _step_out)
	_mum.rotation.z = sin(_clock * 17.0) * 0.07 * _step_out
	_mum.position.y = absf(sin(_clock * 8.5)) * 0.07 * _step_out
	# Chrápání dýchá, křik se třese.
	var beat := 1.0 + (0.12 * sin(_clock * 1.9) if stage == 0 else 0.05 * sin(_clock * 21.0) * float(stage > 2))
	_bubble.scale = Vector3.ONE * beat
	_bubble.rotation.z = 0.08 * sin(_clock * 0.95) if stage == 0 else 0.0
