class_name PaserakHall
extends Node3D
## Celnice: šedý beton, zelenomodré kachle a uprostřed rentgen velký jako garáž.

## Podstavec, na kterém stojí hráči za stolem.
const DAIS := 0.95

var _screen: Sprite3D
var _face := ""


func _init() -> void:
	Look.add_indoor(self, Color("c3e2de"), 0.62)
	Look.plate(self, "dlazba", Vector2(40, 24), 0.42, Color(0.56, 0.64, 0.64))
	Look.add(self, "paserak_hala", Vector3(0, 0, -5.0))
	Look.add(self, "paserak_stroj", Vector3(0, 0, -2.9), 0.0, 1.15)
	_monitor(Vector3(0, 3.62, -2.8))
	for side: float in [-1.0, 1.0]:
		_block(Vector3(side * 3.35, DAIS / 2.0, -0.95), Vector3(4.6, DAIS, 1.5), "beton", Color(0.46, 0.54, 0.54))
		_block(Vector3(side * 3.35, 0.012, 2.0), Vector3(4.6, 0.02, 0.14), "omitka", Color(1.0, 0.74, 0.10))
		_light(Vector3(side * 6.4, 3.6, -3.6), Color("5effa0") if side < 0.0 else Color("ff6a5a"), 0.9, 4.5)
	_sign("NIC K PROCLENÍ", Vector3(-6.4, 4.05, -5.0 + 0.32))
	_sign("NĚCO K PROCLENÍ", Vector3(6.4, 4.05, -5.0 + 0.32))
	_light(Vector3(0, 1.7, -0.9), Color("3ff0dc"), 1.8, 4.5)
	for x: float in [-3.4, 3.4]:
		_lamp(x)


func _block(at: Vector3, size: Vector3, texture: String, tint: Color) -> void:
	var node := MeshInstance3D.new()
	node.mesh = Shapes.box(size)
	node.material_override = Look.world_surface(texture, 0.8, tint)
	node.position = at
	add_child(node)


func _sign(text: String, at: Vector3) -> void:
	var l := Label3D.new()
	l.font = load("res://ui/pisma/Bungee-Regular.ttf")
	l.text = text
	l.font_size = 96
	l.pixel_size = 0.0021
	l.outline_size = 0
	l.modulate = Color("fbfff6")
	l.position = at
	add_child(l)


func _light(at: Vector3, color: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.light_specular = 0.3
	add_child(l)


## Zářivka nad stolem.
func _lamp(x: float) -> void:
	var from := Vector3(x * 0.8, 7.6, 6.0)
	var l := SpotLight3D.new()
	l.light_color = Color("f2fff8")
	l.light_energy = 5.0
	l.spot_range = 17.0
	l.spot_angle = 30.0
	l.spot_attenuation = 0.6
	l.shadow_enabled = true
	l.shadow_blur = 1.5
	l.look_at_from_position(from, Vector3(x, 1.2, 0))
	add_child(l)


func _monitor(at: Vector3) -> void:
	Shapes.add(self, Shapes.box(Vector3(2.5, 1.5, 0.3)), Color("dfe6e3"), at)
	Shapes.add(self, Shapes.box(Vector3(2.2, 1.22, 0.04)), Color("053230"), at + Vector3(0, 0, 0.15), Vector3.ZERO, 0.6)
	_screen = Sprite3D.new()
	_screen.pixel_size = 1.1 / 192.0
	_screen.position = at + Vector3(0, 0, 0.19)
	add_child(_screen)


## Obrázek na monitoru velkého rentgenu.
func show_picture(name: String) -> void:
	if name != _face:
		_face = name
		_screen.texture = load("res://ui/obrazky/%s.webp" % name)
