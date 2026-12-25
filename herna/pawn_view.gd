class_name PawnView
extends SubViewportContainer
## Malý 3D náhled figurky do karty.


func _init(id: String, height := 150) -> void:
	stretch = true
	custom_minimum_size.y = height
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	add_child(view)
	var pawn := Pawn.new(id, 0)
	pawn.rotation.y = 0.35
	view.add_child(pawn)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.85, 3.0)
	cam.rotation.x = -0.07
	cam.fov = 32.0
	view.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.6, 0.5, 0)
	view.add_child(sun)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a58fd6")
	env.ambient_light_energy = 0.7
	cam.environment = env
