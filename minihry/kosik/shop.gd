class_name KosikShop
extends Node3D
## Samoobsluha v poledne: světlá podlaha, plné regály, zářivky a pokladna s displejem pro zákazníky.

var _screen: Sprite3D
var _glass: MeshInstance3D
var _face := "?"
var _lit: StandardMaterial3D
var _dark: StandardMaterial3D


func _init() -> void:
	Look.add_indoor(self, Color("fff0da"), 0.5)
	Look.plate(self, "dlazba", Vector2(36, 22), 0.36, Color(0.96, 0.90, 0.78))
	_wall(Vector3(0, 4.5, -5.6), Vector3(30, 9, 0.3), Color(0.98, 0.86, 0.62))
	_wall(Vector3(0, 4.62, -5.4), Vector3(30, 0.95, 0.3), Color(0.30, 0.66, 0.28))
	for x: float in [-9.0, -5.4, -1.8, 1.8, 5.4, 9.0]:
		Look.add(self, "kosik_regal", Vector3(x, 0, -4.9), 0.0, 1.06)
	var sign := Label3D.new()
	sign.font = load("res://ui/pisma/Bungee-Regular.ttf")
	sign.text = "U  RYCHLÝCH  PRSTŮ"
	sign.font_size = 128
	sign.pixel_size = 0.0052
	sign.outline_size = 0
	sign.modulate = Color("fff8e4")
	sign.position = Vector3(0, 4.62, -5.22)
	add_child(sign)
	Look.add(self, "kosik_pokladna")
	Look.add(self, "kosik_tunel", Vector3(-3.95, 0, 0))
	Look.add(self, "kosik_tunel", Vector3(3.95, 0, 0), PI)
	_wall(Vector3(0, 0.55, -1.7), Vector3(1.5, 1.1, 0.9), Color(0.98, 0.95, 0.88))
	Look.add(self, "kosik_kasa", Vector3(0, 1.1, -1.7), 0.0, 1.1)
	_display(Vector3(0, 2.85, -1.75))
	Look.add(self, "kosik_ovoce", Vector3(-5.6, 0, 3.0), 0.5, 0.95)
	Look.add(self, "kosik_ovoce", Vector3(5.6, 0, 3.0), -0.5, 0.95)
	_lights()


func _wall(at: Vector3, size: Vector3, tint: Color) -> void:
	var node := MeshInstance3D.new()
	node.mesh = Shapes.box(size)
	node.material_override = Look.world_surface("omitka", 0.6, tint)
	node.position = at
	add_child(node)


func _display(at: Vector3) -> void:
	Shapes.add(self, Shapes.cone(0.07, 0.07, 1.0), Color("9aa3a0"), at + Vector3(0, -0.95, -0.05))
	Shapes.add(self, Shapes.box(Vector3(1.62, 1.36, 0.22)), Color("e2392f"), at)
	_dark = Shapes.material(Color("20342a"), 0.25)
	_lit = Shapes.material(Color("9fd6a4"), 0.12)
	_glass = Shapes.add(self, Shapes.box(Vector3(1.4, 1.14, 0.04)), Color.BLACK, at + Vector3(0, 0, 0.11))
	_screen = Sprite3D.new()
	_screen.pixel_size = 1.06 / 192.0
	_screen.modulate = Color(0.82, 0.82, 0.82)
	_screen.position = at + Vector3(0, 0, 0.15)
	add_child(_screen)
	show_item("")


func _lights() -> void:
	for x: float in [-4.5, 0.0, 4.5]:
		Shapes.add(self, Shapes.box(Vector3(2.6, 0.12, 0.3)), Color("fffdf2"), Vector3(x, 7.0, -3.2), Vector3.ZERO, 1.4)
	var sun := SpotLight3D.new()
	sun.light_color = Color("fff6e2")
	sun.light_energy = 3.0
	sun.spot_range = 26.0
	sun.spot_angle = 44.0
	sun.spot_attenuation = 0.4
	sun.shadow_enabled = true
	sun.shadow_blur = 1.8
	sun.look_at_from_position(Vector3(-3.0, 9.5, 9.5), Vector3(0.3, 1.0, -0.8))
	add_child(sun)


## Věc na displeji pokladny, prázdný název ho zhasne.
func show_item(kind: String) -> void:
	if kind == _face:
		return
	_face = kind
	_glass.material_override = _dark if kind == "" else _lit
	_screen.texture = null if kind == "" else load("res://ui/obrazky/vec_ko_%s.webp" % kind)
