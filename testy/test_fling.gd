extends TestCase


func test_fling() -> void:
	ok(FlingArea.is_fling(Vector2(10, -200), 0.2), "nahoru")
	ok(not FlingArea.is_fling(Vector2(0, 200), 0.2), "dolů ne")
	ok(not FlingArea.is_fling(Vector2(0, -200), 0.9), "pomalu ne")
	ok(not FlingArea.is_fling(Vector2(0, -80), 0.2), "krátký ne")
	ok(not FlingArea.is_fling(Vector2(-300, -130), 0.2), "do strany ne")


func _mouse(at: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = at
	e.global_position = at
	tree.root.push_input(e, true)


func _drag(from: Vector2, to: Vector2) -> void:
	_mouse(from, true)
	for i in range(1, 6):
		var e := InputEventMouseMotion.new()
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		e.position = from.lerp(to, i / 5.0)
		e.global_position = e.position
		tree.root.push_input(e, true)
	_mouse(to, false)


func _area() -> FlingArea:
	var a := FlingArea.new()
	a.custom_minimum_size.x = 365
	tree.root.add_child(a)
	await tree.process_frame
	a.size = Vector2(365, 600)
	await tree.process_frame
	return a


func test_fling_from_button() -> void:
	var a := await _area()
	var fired := []
	a.flung.connect(func(s): fired.append(s))
	var b: Button = a.find_children("*", "Button", true, false)[0]
	var at := b.get_global_rect().get_center()
	_drag(at, at - Vector2(0, 220))
	eq(fired.size(), 1, "švih začatý na tlačítku")
	_mouse(at, true)
	_mouse(at, false)
	eq(fired.size(), 2, "obyčejné klepnutí")
	_drag(Vector2(900, 500), Vector2(900, 200))
	eq(fired.size(), 2, "švih mimo plochu")
	a.queue_free()


func test_huliva_can_be_thrown_again_after_lost_throw() -> void:
	var s: PhoneScreen = preload("res://ovladac/screens/huliva.gd").new()
	tree.root.add_child(s)
	var sent := []
	s.action.connect(func(a): sent.append(a))
	var view := {screen = "huliva", rolled = false, step = 4}
	s.show_view(view)
	var b: Button = s.find_children("*", "Button", true, false)[0]
	b.pressed.emit()
	b.pressed.emit()
	eq(sent.size(), 1, "dvojité klepnutí hodí jednou")
	s.show_view(view)
	b = s.find_children("*", "Button", true, false)[0]
	b.pressed.emit()
	eq(sent.size(), 2, "po návratu ze ztraceného spojení jde hodit znovu")
	s.queue_free()
