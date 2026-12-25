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


func test_cube_faces_camera() -> void:
	for v in range(1, 7):
		var front := CubeDie.basis_for(v) * CubeDie.NORMALS[v - 1]
		ok(front.dot(Vector3.BACK) > 0.999, "ke kameře je %d" % v)
