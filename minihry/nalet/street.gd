class_name NaletStreet
## Ulice pod holuby. Hraje se na ploše zhruba 20 × 11, domy jsou až za ní, aby do výhledu nic nepřekáželo.


static func build(world: Node3D) -> void:
	Look.plate(world, "trava", Vector2(70, 50), 0.35, Color(0.80, 0.98, 0.55))
	_road(world)
	for z: float in [-3.55, 3.55]:
		_block(world, "dlazba", Vector3(50, 0.12, 1.9), Vector3(0, 0.05, z), Color(0.86, 0.78, 0.80), 0.55)
		for edge: float in [-1.0, 1.0]:
			_block(world, "beton", Vector3(50, 0.17, 0.14), Vector3(0, 0.06, z + edge * 0.98), Color(0.92, 0.88, 0.90), 0.8)
	_houses(world)
	_greenery(world)


static func _road(world: Node3D) -> void:
	var road := Look.plate(world, "asfalt", Vector2(50, 5.2), 0.4, Color(0.66, 0.62, 0.78))
	road.position.y = 0.02
	for i in 14:
		_paint(world, Vector2(1.1, 0.14), Vector3((i - 6.5) * 2.3, 0.03, 0))
	for z in [-2.35, 2.35]:
		_paint(world, Vector2(50, 0.09), Vector3(0, 0.03, z))
	for i in 7:
		_paint(world, Vector2(1.7, 0.36), Vector3(-7.6, 0.032, -2.0 + i * 0.667))
	Look.add(world, "kanal", Vector3(3.6, 0.03, -1.5), 0.4, 0.8)
	Look.add(world, "kanal", Vector3(-2.4, 0.03, 1.7), 1.9, 0.8)


static func _paint(world: Node3D, size: Vector2, at: Vector3) -> void:
	var line := Look.plate(world, "beton", size, 0.5, Color(1.0, 0.97, 0.88))
	line.position = at


static func _block(world: Node3D, texture: String, size: Vector3, at: Vector3, tint: Color, repeat: float) -> void:
	var b := MeshInstance3D.new()
	b.mesh = Shapes.box(size)
	b.material_override = Look.world_surface(texture, repeat, tint)
	b.position = at
	world.add_child(b)


static func _houses(world: Node3D) -> void:
	for spec: Array in [["vecerka", 10.4, -8.4, 1.2, 0.0], ["trafacka", -10.2, -7.6, 1.0, 0.2], ["kontejner", 6.9, -7.2, 1.0, 0.1],
			["popelnice", 1.4, -6.9, 1.3, 0.0], ["popelnice", 2.1, -7.0, 1.3, 0.2], ["garaz", -6.6, -8.4, 1.2, 0.0]]:
		Look.add(world, spec[0], Vector3(spec[1], 0, spec[2]), spec[4], spec[3])


static func _greenery(world: Node3D) -> void:
	for spec: Array in [["strom", -1.6, -7.9, 1.25, 0.0], ["strom", -12.4, -5.6, 1.5, 1.0], ["strom", 12.4, -5.8, 1.5, 2.0],
			["strom", -11.8, 6.6, 1.2, 2.5], ["strom", 11.8, 6.8, 1.2, 0.6], ["ker", -9.6, 5.4, 1.1, 0.0], ["ker", 9.6, 5.5, 1.1, 2.0],
			["ker", -7.6, -5.4, 1.0, 0.7], ["ker", 7.7, -5.5, 1.1, 2.7], ["ker", -3.4, 5.6, 0.8, 0.4], ["ker", 3.2, 5.8, 0.9, 1.6],
			["zahon", -3.3, 7.0, 0.3, 0.0], ["zahon", 3.3, 7.0, 0.3, 0.0], ["zahon", 0.0, -6.4, 0.42, 0.0],
			["lavicka", -4.0, -7.0, 1.1, 0.0], ["lucerna", -10.4, 2.75, 1.5, 0.0],
			["lucerna", 10.4, -2.75, 1.5, PI]]:
		Look.add(world, spec[0], Vector3(spec[1], 0, spec[2]), spec[4], spec[3])
