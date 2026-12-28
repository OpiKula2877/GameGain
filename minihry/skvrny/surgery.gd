class_name Surgery
extends Node3D
## Ordinace psychiatra v noci: knihovny, diplomy, křeslo doktora a okno do deště.

func _init() -> void:
	Look.add_indoor(self, Color("b8ccd0"), 0.75)
	Look.plate(self, "drevo", Vector2(28, 18), 0.32, Color(0.50, 0.31, 0.22))
	_box(Vector3(0, 0.02, 0.9), Vector3(14.6, 0.05, 5.0), "vlna", 1.2, Color(0.46, 0.13, 0.16))
	_box(Vector3(0, 0.025, 0.9), Vector3(13.8, 0.06, 4.3), "vlna", 1.2, Color(0.84, 0.62, 0.32))
	_box(Vector3(0, 0.03, 0.9), Vector3(13.5, 0.07, 4.0), "vlna", 1.2, Color(0.14, 0.32, 0.36))
	_box(Vector3(0, 5.5, -4.6), Vector3(26, 11, 0.4), "latka", 0.8, Color(0.18, 0.46, 0.44))
	_box(Vector3(0, 0.9, -4.36), Vector3(26, 1.8, 0.1), "drevo", 0.5, Color(0.46, 0.26, 0.17))
	_box(Vector3(0, 1.84, -4.32), Vector3(26, 0.12, 0.2), "drevo", 0.5, Color(0.62, 0.36, 0.22))
	Look.add(self, "skvrny_knihovna", Vector3(-5.0, 0, -3.95), 0.0, 1.12)
	Look.add(self, "skvrny_kreslo", Vector3(4.2, 0, -2.5), -0.35, 1.2)
	for spec: Array in [[4.15, 5.0, 0.03], [5.45, 4.6, -0.05], [4.25, 3.85, -0.02]]:
		var frame := Look.add(self, "skvrny_diplom", Vector3(spec[0], spec[1], -4.3), 0.0, 1.05)
		frame.rotation.z = spec[2]
	_window(Vector3(7.7, 4.0, -4.36))
	Look.add(self, "deka_kvetinac", Vector3(-8.7, 0, -3.7), 0.4, 1.8)
	_lamp_by_the_chair()


func _box(at: Vector3, size: Vector3, texture: String, repeat: float, tint: Color) -> void:
	var node := MeshInstance3D.new()
	node.mesh = Shapes.box(size)
	node.material_override = Look.world_surface(texture, repeat, tint)
	node.position = at
	add_child(node)


func _window(at: Vector3) -> void:
	var glass := Shapes.add(self, Shapes.box(Vector3(2.0, 2.7, 0.08)), Color("22406e"), at, Vector3.ZERO, 0.7)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Shapes.add(self, Shapes.ball(0.34, 0.3), Color("ffe9b8"), at + Vector3(0.35, 0.65, 0.04), Vector3(PI / 2.0, 0, 0), 1.6)
	for bar: Array in [[Vector3(0, 0, 0.08), Vector3(0.09, 2.7, 0.1)], [Vector3(0, 0.1, 0.08), Vector3(2.0, 0.09, 0.1)],
			[Vector3(-1.04, 0, 0.06), Vector3(0.16, 2.9, 0.2)], [Vector3(1.04, 0, 0.06), Vector3(0.16, 2.9, 0.2)],
			[Vector3(0, 1.4, 0.06), Vector3(2.24, 0.16, 0.2)], [Vector3(0, -1.42, 0.12), Vector3(2.5, 0.14, 0.42)]]:
		_box(at + bar[0], bar[1], "drevo", 0.8, Color(0.92, 0.84, 0.72))


func _lamp_by_the_chair() -> void:
	var at := Vector3(5.9, 0, -3.1)
	Shapes.add(self, Shapes.cone(0.32, 0.26, 0.1), Color("d9a441"), at + Vector3(0, 0.05, 0))
	Shapes.add(self, Shapes.cone(0.04, 0.04, 2.9), Color("d9a441"), at + Vector3(0, 1.45, 0))
	Shapes.add(self, Shapes.cone(0.62, 0.36, 0.66), Color("ffb765"), at + Vector3(0, 2.95, 0), Vector3.ZERO, 0.9)
	var light := OmniLight3D.new()
	light.position = at + Vector3(-0.2, 2.7, 0.7)
	light.light_color = Color("ffb765")
	light.light_energy = 2.2
	light.omni_range = 6.0
	add_child(light)
