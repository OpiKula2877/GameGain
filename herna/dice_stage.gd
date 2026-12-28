class_name DiceStage
extends SubViewportContainer
## Hod kostkou přes celou obrazovku, nad mapou. Kamera letí s kostkou a po dopadu se na ni
## podívá shora zblízka, protože platí to, co je nahoře.

## Výška pohledu nad podložkou ve stupních a vzdálenost, za letu a po dopadu.
const FLYING := Vector2(46.0, 6.4)
const LANDED := Vector2(66.0, 4.3)
## Čtyřstěn je menší, kamera jde blíž.
const LANDED_TETRA := Vector2(58.0, 3.3)

var camera: Camera3D

var _view: SubViewport
var _tray: Node3D
var _die: Node3D
## 0 = za letu, 1 = po dopadu.
var _close := 0.0
var _eye := Vector3.ZERO
var _label: Label


func _init() -> void:
	Ui.fill(self)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	add_child(_view)
	camera = Camera3D.new()
	camera.fov = 45.0
	camera.environment = Look.studio()
	_view.add_child(camera)
	_build_tray()
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.5, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 14.0
	_view.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(-0.2, -0.9, 0)
	fill.light_energy = 0.5
	_view.add_child(fill)
	_label = Ui.label("", 64, Ui.CREAM)
	_label.add_theme_constant_override("outline_size", 18)
	_label.add_theme_color_override("font_outline_color", Ui.NIGHT)
	_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_label.offset_top = -210
	_label.offset_bottom = -110
	add_child(_label)


## die je CubeDie nebo TetraDie. caption se ukáže až po dopadu.
func throw(die: Node3D, value: int, caption: String, hold := 0.9) -> void:
	_label.text = ""
	visible = true
	_view.add_child(die)
	_die = die
	_close = 0.0
	_tray.position.y = die.floor_y()
	die.roll_to(value)
	_aim(1.0)
	await die.landed
	die.highlight(value)
	_label.text = caption
	create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(self, "_close", 1.0, 0.45)
	await get_tree().create_timer(hold).timeout
	visible = false
	_die = null
	die.queue_free()


func _process(delta: float) -> void:
	if _die:
		_aim(1.0 - exp(-delta * 9.0))


## Kamera míří na kostku, při letu ji plynule dohání.
func _aim(speed: float) -> void:
	var view := FLYING.lerp(LANDED_TETRA if _die is TetraDie else LANDED, _close)
	_eye = _eye.lerp(_die.position * Vector3(0.75, 0.5, 1)
			+ Vector3(0, 0, 0.3), speed)
	var up := deg_to_rad(view.x)
	camera.position = _eye + Vector3(0, sin(up), cos(up)) * view.y
	camera.look_at(_eye)


## Dřevěný tácek s plstí.
func _build_tray() -> void:
	_tray = Node3D.new()
	_view.add_child(_tray)
	var felt := Look.plate(_tray, "latka", Vector2.ONE, 0.5, Color("3f7a4a"))
	var disc := CylinderMesh.new()
	disc.top_radius = 3.8
	disc.bottom_radius = 3.8
	disc.height = 0.2
	felt.mesh = disc
	felt.position.y = -0.1
	var rim := Look.plate(_tray, "drevo", Vector2.ONE, 0.4, Color(0.8, 0.5, 0.36))
	var ring := TorusMesh.new()
	ring.inner_radius = 3.7
	ring.outer_radius = 4.1
	rim.mesh = ring
