extends TestCase


func test_top_vertex() -> void:
	for v in [1, 2, 3, 4]:
		var top := (TetraDie.basis_for(v) * TetraDie.VERTICES[v - 1]).normalized()
		ok(top.dot(Vector3.UP) > 0.999, "nahoře je %d" % v)


func test_regular() -> void:
	for i in 4:
		for j in range(i + 1, 4):
			ok(absf(TetraDie.VERTICES[i].distance_to(TetraDie.VERTICES[j])
					- TetraDie.VERTICES[0].distance_to(TetraDie.VERTICES[1])) < 0.001)


func test_cube_has_the_number_on_top() -> void:
	for v in range(1, 7):
		var top := CubeDie.basis_for(v) * CubeDie.NORMALS[v - 1]
		ok(top.dot(Vector3.UP) > 0.999, "nahoře je %d" % v)


## Kamera musí po dopadu ukazovat hlavně horní stranu a kostka má být velká.
func test_camera_shows_the_top() -> void:
	var stages: Array[DiceStage] = []
	var dice: Array[CubeDie] = []
	for v in range(1, 7):
		var stage := DiceStage.new()
		tree.root.add_child(stage)
		var die := CubeDie.new()
		stage.throw(die, v, str(v), 5.0)
		stages.append(stage)
		dice.append(die)
	await tree.create_timer(2.4).timeout
	for i in 6:
		var cam := stages[i].camera
		var to_camera := (cam.global_position - dice[i].global_position).normalized()
		var seen: Array[float] = []
		for n in CubeDie.NORMALS:
			seen.append((dice[i].global_basis * n).normalized().dot(to_camera))
		var top := seen[i]
		seen.sort()
		ok(top == seen[-1] and top > 2.0 * seen[-2], "číslo %d je hlavní: %s" % [i + 1, seen])
		var size := 1.3 / (2.0 * to_camera.length() * cam.global_position.distance_to(dice[i].global_position) * tan(deg_to_rad(cam.fov * 0.5)))
		ok(size > 0.3, "kostka zabírá aspoň 30 %% výšky, má %.2f" % size)
		stages[i].queue_free()


func test_dice_never_sink_into_the_tray() -> void:
	for die: Node3D in [CubeDie.new(), TetraDie.new()]:
		tree.root.add_child(die)
		for k in 200:
			die._tumble(k / 199.0, Quaternion.IDENTITY)
			var low := INF
			for corner: Vector3 in die.corners():
				low = minf(low, (die.transform * corner).y)
			ok(low > die.floor_y() - 0.01, "%s v %d: %f" % [die.get_script().get_global_name(), k, low])
		die.queue_free()


func test_tetra_highlights_the_top_number() -> void:
	var die := TetraDie.new()
	tree.root.add_child(die)
	die.highlight(3)
	for l: Label3D in die.find_children("*", "Label3D", true, false):
		eq(l.modulate.a > 0.9, l.text == "3", "zvýrazněná je jen trojka")
	die.queue_free()
