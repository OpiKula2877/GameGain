class_name DiceStage
extends SubViewportContainer
## Hod kostkou přes celou obrazovku, nad kopcem.

var _view: SubViewport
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
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.0, 5.2)
	cam.rotation.x = -0.15
	cam.fov = 45.0
	cam.environment = Look.studio()
	_view.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.5, 0)
	sun.light_energy = 1.3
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
	die.roll_to(value)
	await die.landed
	_label.text = caption
	await get_tree().create_timer(hold).timeout
	visible = false
	die.queue_free()
