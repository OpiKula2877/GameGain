class_name RizkyKitchen
extends Node3D
## Kuchyň ze sedmdesátých let v neděli v poledne: oranžové skříňky, hořčicové kachle a smažák na plný plyn.

const COUNTER := 1.05
const COUNTER_Z := 1.0

var _steam: Array[GPUParticles3D] = []


func _init() -> void:
	Look.add_indoor(self, Color("ffd9ae"), 0.55)
	Look.plate(self, "dlazba", Vector2(30, 14), 0.6, Color(0.80, 0.52, 0.32))
	Look.add(self, "rizky_linka", Vector3(0, 0, -3.0))
	for side: float in [-1.0, 1.0]:
		# Boční zdi, ať za linkou není prázdno.
		var wall := MeshInstance3D.new()
		wall.mesh = Shapes.box(Vector3(6.0, 10.0, 0.2))
		wall.material_override = Look.world_surface("omitka", 0.6, Color(0.62, 0.41, 0.24))
		wall.position = Vector3(side * 9.45, 5.0, -3.05)
		add_child(wall)
		_light(Vector3(side * 3.4, 5.6, 1.4), Color("ffdca4"), 1.5, 8.0)
	var top := MeshInstance3D.new()
	top.mesh = Shapes.box(Vector3(13.0, 3.6, 0.2))
	top.material_override = Look.world_surface("omitka", 0.6, Color(0.62, 0.41, 0.24))
	top.position = Vector3(0, 8.2, -3.05)
	add_child(top)
	Look.add(self, "kocour_lednice", Vector3(-7.4, 0, -2.2), 0.15, 1.75)
	Look.add(self, "kaktus", Vector3(5.6, 1.1, -2.5), 0.4, 0.7)
	Look.add(self, "rizky_pult", Vector3(0, 0, COUNTER_Z))
	var sun := SpotLight3D.new()
	sun.light_color = Color("fff0d0")
	sun.light_energy = 4.6
	sun.spot_range = 24.0
	sun.spot_angle = 42.0
	sun.spot_attenuation = 0.5
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.look_at_from_position(Vector3(-4.5, 8.5, 10.0), Vector3(0.5, 1.4, -0.6))
	add_child(sun)
	for x: float in [-0.5, 0.5]:
		var cloud := Look.smoke(0.42, 12, 2.4, Color(1.0, 0.95, 0.88, 0.22))
		cloud.position = Vector3(x, 1.7, -3.4)
		add_child(cloud)
		_steam.append(cloud)


func _light(at: Vector3, color: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.light_specular = 0.3
	add_child(l)
