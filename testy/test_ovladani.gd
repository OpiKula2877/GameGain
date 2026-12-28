extends TestCase
## Společné ovládací prvky telefonu: víc prstů, puštění mimo prvek, pauza a tempo zpráv.

const A := Vector2(100, 400)
const B := Vector2(300, 400)

var log: Array = []


func _touch(index: int, at: Vector2, pressed: bool, canceled := false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = at
	e.pressed = pressed
	e.canceled = canceled
	tree.root.push_input(e, true)


func _drag(index: int, at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = at
	tree.root.push_input(e, true)


func _mouse(at: Vector2, pressed: bool, device := 0) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.device = device
	e.pressed = pressed
	e.position = at
	tree.root.push_input(e, true)


## Postaví prvek 200 × 200 tak, aby jeho střed ležel v daném bodě.
func _put(c: Control, center: Vector2, size := Vector2(200, 200)) -> Control:
	c.position = center - size / 2.0
	c.size = size
	tree.root.add_child(c)
	c.size = size
	return c


func _joystick(center := A) -> Joystick:
	var j := Joystick.new()
	j.moved.connect(func(d: Vector2) -> void: log.append(d))
	_put(j, center)
	return j


func _hold(center := B) -> HoldButton:
	var h := HoldButton.new("DRŽ")
	h.pressed_down.connect(func() -> void: log.append("dolu"))
	h.released.connect(func(s: float) -> void: log.append(["nahoru", s]))
	_put(h, center)
	return h


func _ups() -> int:
	return log.filter(func(e: Variant) -> bool: return e is Array).size()


func test_new_controls_report_rest() -> void:
	# Po pauze se obrazovka staví znovu. Co se drželo, už se nedrží.
	var j := _joystick()
	eq(log, [Vector2.ZERO])
	log.clear()
	var h := _hold()
	eq(log, [["nahoru", 0.0]])
	j.free()
	h.free()


func test_joystick_direction_and_release() -> void:
	var j := _joystick()
	log.clear()
	_touch(0, A, true)
	_drag(0, A + Vector2(500, 0))
	j._process(1.0)
	eq(log.back(), Vector2.RIGHT, "daleko od středu je plná výchylka")
	_drag(0, A + Vector2(0, -20))
	j._process(1.0)
	var last: Vector2 = log.back()
	ok(last.y < 0.0 and last.length() > 0.0 and last.length() < 1.0, "malá výchylka je slabší: %s" % last)
	_touch(0, Vector2(390, 20), false)
	eq(log.back(), Vector2.ZERO, "puštění mimo prvek zastaví hned")
	j.free()


func test_two_fingers_do_not_disturb_each_other() -> void:
	var j := _joystick()
	var h := _hold()
	log.clear()
	_touch(0, A, true)
	_drag(0, A + Vector2(90, 0))
	_touch(1, B, true)
	ok(log.has("dolu"), "druhý prst zmáčkl tlačítko")
	ok(j.is_held() and h.is_held())
	_drag(0, A + Vector2(0, 90))
	j._process(1.0)
	eq(log.back(), Vector2.DOWN, "joystick jede dál")
	_touch(1, B, false)
	eq(_ups(), 1)
	ok(j.is_held(), "puštění tlačítka nepustí joystick")
	_touch(1, B, true)
	_touch(0, A, false)
	ok(h.is_held(), "puštění joysticku nepustí tlačítko")
	eq(_ups(), 1)
	_touch(2, B, true)
	_touch(2, B, false)
	ok(h.is_held(), "třetí prst na stejném tlačítku nic nemění")
	j.free()
	h.free()


func test_hold_measures_and_ends_anywhere() -> void:
	var h := _hold()
	log.clear()
	_touch(3, B, true)
	OS.delay_msec(200)
	_touch(3, Vector2(5, 5), false)
	eq(log[0], "dolu")
	ok(log[1][1] > 0.15 and log[1][1] < 0.6, "drženo %s" % [log[1]])
	h.free()


func test_hold_ends_when_control_goes_away() -> void:
	for how: Callable in [
			func(h: Control) -> void: h.hide(),
			func(h: Control) -> void: h.notification(Node.NOTIFICATION_APPLICATION_PAUSED),
			func(h: Control) -> void: h.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT),
			func(h: Control) -> void: h.enabled = false,
			func(h: Control) -> void: h.get_parent().remove_child(h),
			func(_h: Control) -> void: _touch(0, B, false, true)]:
		var h := _hold()
		log.clear()
		_touch(0, B, true)
		how.call(h)
		eq(_ups(), 1, str(log))
		ok(not h.is_held())
		h.free()
	var j := _joystick()
	_touch(0, A, true)
	_drag(0, A + Vector2(90, 0))
	j.hide()
	eq(log.back(), Vector2.ZERO)
	j.free()


func test_hidden_control_takes_no_finger() -> void:
	var h := _hold()
	h.hide()
	log.clear()
	_touch(0, B, true)
	eq(log, [])
	h.free()


func test_mouse_works_but_touch_echo_does_not() -> void:
	var h := _hold()
	log.clear()
	_mouse(B, true)
	_mouse(B, false)
	eq(log.size(), 2, "myš na PC")
	# Android k prvnímu prstu posílá ještě napodobenou myš.
	_mouse(B, true, InputEvent.DEVICE_ID_EMULATION)
	eq(log.size(), 2, "ozvěna dotyku se nepočítá")
	h.free()


func test_continuous_controls_send_at_most_20_per_second() -> void:
	var j := _joystick()
	var s := SliderBar.new()
	var slid: Array = []
	s.slid.connect(func(v: float) -> void: slid.append(v))
	_put(s, B)
	_touch(0, A, true)
	_touch(1, B, true)
	log.clear()
	slid.clear()
	for i in 200:
		_drag(0, A + Vector2.from_angle(i * 0.3) * 80.0)
		_drag(1, B + Vector2(80.0 * sin(i * 0.2), 0))
		j._process(0.005)
		s._process(0.005)
	ok(log.size() <= 20 and log.size() >= 15, "joystick %d" % log.size())
	ok(slid.size() <= 20 and slid.size() >= 15, "posuvník %d" % slid.size())
	_drag(1, B + Vector2(500, 0))
	_touch(1, B + Vector2(500, 0), false)
	eq(slid.back(), 1.0, "poslední poloha se neztratí")
	j.free()
	s.free()


func test_still_finger_sends_nothing() -> void:
	var j := _joystick()
	_touch(0, A, true)
	_drag(0, A + Vector2(90, 0))
	j._process(1.0)
	log.clear()
	for i in 50:
		_drag(0, A + Vector2(90, 0))
		j._process(0.1)
	eq(log, [])
	j.free()


func test_swipe() -> void:
	var s := SwipeArea.new()
	s.swiped.connect(func(d: String, _speed: float) -> void: log.append(d))
	s.flung.connect(func(v: Vector2) -> void: log.append(v))
	_put(s, A)
	for pair: Array in [[Vector2(0, -90), "nahoru"], [Vector2(0, 90), "dolu"], [Vector2(-90, 10), "vlevo"], [Vector2(90, 10), "vpravo"]]:
		log.clear()
		_touch(0, A, true)
		_drag(0, A + pair[0] * 0.5)
		_drag(0, A + pair[0])
		eq(log, [pair[1]], "směr je znát ještě před puštěním")
		_drag(0, A + pair[0] * 2.0)
		_touch(0, A + pair[0] * 2.0, false)
		eq(log.size(), 2, "jeden tah, jeden švih a jeden hod")
		ok((log[1] as Vector2).normalized().dot((pair[0] as Vector2).normalized()) > 0.9)
	log.clear()
	_touch(0, A, true)
	_touch(0, A + Vector2(5, 0), false)
	eq(log, [], "klepnutí není švih")
	s.free()


func test_draw_area() -> void:
	var d := DrawArea.new()
	d.stroke.connect(func(points: PackedVector2Array, start: bool) -> void: log.append([points, start]))
	_put(d, A)
	_touch(0, A, true)
	for i in 100:
		_drag(0, A + Vector2(i * 2.0, 0))
		d._process(0.01)
	_touch(0, A + Vector2(200, 0), false)
	ok(log.size() <= 22, "zpráv %d" % log.size())
	eq(log[0][1], true)
	ok(log.slice(1).all(func(e: Array) -> bool: return not e[1]), "začátek je jen jeden")
	var all: Array = []
	for e: Array in log:
		all.append_array(e[0])
	eq(all[0], Vector2(0.5, 0.5))
	eq(all.back(), Vector2(1.0, 0.5), "mimo plochu se ořízne")
	ok(all.size() > 20, "tah je hladký, bodů %d" % all.size())
	log.clear()
	_touch(0, A, true)
	_touch(0, A, false)
	eq(log.size(), 1, "i pouhá tečka se pošle")
	d.free()


func test_picture_grid() -> void:
	var g := PictureGrid.new()
	g.chosen.connect(func(ids: Array[String]) -> void: log.append(ids))
	_put(g, Vector2(200, 300), Vector2(300, 400))
	g.set_items([{id = "a", picture = ""}, {id = "b", picture = ""}, {id = "c", picture = ""}, {id = "d", picture = ""}], 2)
	var tap := func(id: String) -> void:
		_touch(0, g.position + g.cell_of(id).get_center(), true)
		_touch(0, g.position + g.cell_of(id).get_center(), false)
	tap.call("a")
	tap.call("a")
	tap.call("c")
	eq(log, [], "vybráno je jen jedno, první klepnutí se vzalo zpět")
	tap.call("b")
	eq(log.size(), 1)
	eq(log[0], ["c", "b"] as Array[String])
	tap.call("d")
	eq(log.size(), 1, "po volbě je zamčeno")
	g.set_items([{id = "a", picture = ""}, {id = "b", picture = ""}], 1)
	_touch(0, g.position + g.cell_of("a").get_center(), true)
	_touch(0, Vector2(395, 5), false)
	eq(log.size(), 1, "sjetí prstu volbu zruší")
	tap.call("a")
	eq(log.back(), ["a"] as Array[String])
	g.free()


func test_picture_grid_unlocks_when_choice_was_lost() -> void:
	# Pohled z PC má poslední slovo: volba, která nedorazila, se smí zopakovat.
	var g := PictureGrid.new()
	_put(g, Vector2(200, 300), Vector2(300, 400))
	g.set_items([{id = "a", picture = ""}, {id = "b", picture = ""}], 1)
	g.show_choice(["b"])
	ok(g.is_locked())
	eq(g.selected(), ["b"] as Array[String])
	g.show_choice([])
	ok(not g.is_locked())
	g.free()


func test_dial() -> void:
	var d := Dial.new(10, 90, 40)
	d.changed.connect(func(v: int) -> void: log.append(v))
	_put(d, A)
	_touch(0, A + Vector2(80, 0), true)
	for i in 25:
		_drag(0, A + Vector2.from_angle(i / 24.0 * PI) * 80.0)
	d._process(1.0)
	ok(d.value > 45, "po směru hodin přidává: %d" % d.value)
	eq(log.back(), d.value)
	for turn in 200:
		_drag(0, A + Vector2.from_angle(-turn * 0.4) * 80.0)
	eq(d.value, 10, "pod dolní mez nejde")
	_touch(0, A, false)
	eq(log.back(), 10)
	d.free()


func test_tilt_without_sensor_becomes_slider() -> void:
	var t := Tilt.new()
	t.tilted.connect(func(v: float) -> void: log.append(v))
	t.sensor = func() -> Vector3: return Vector3.ZERO
	_put(t, A, Vector2(300, 200))
	for i in 20:
		t._process(0.1)
	ok(t.uses_slider())
	_touch(0, A, true)
	_drag(0, A + Vector2(500, 0))
	t.slider._process(1.0)
	eq(log.back(), 1.0)
	t.free()


func test_tilt_takes_rest_position_at_start() -> void:
	var hand := {at = Vector3(2.0, -7.0, -6.0)}
	var t := Tilt.new()
	t.tilted.connect(func(v: float) -> void: log.append(v))
	t.sensor = func() -> Vector3: return hand.at
	_put(t, A, Vector2(300, 200))
	for i in 20:
		t._process(0.05)
	ok(not t.uses_slider())
	ok(log.is_empty() or absf(log.back()) < 0.02, "jak se telefon drží na začátku, to je rovně")
	hand.at = Vector3(8.0, -4.0, -4.0)
	for i in 40:
		t._process(0.05)
	ok(log.back() > 0.6, "doprava je plus: %s" % [log.back()])
	hand.at = Vector3(-8.0, -4.0, -4.0)
	for i in 40:
		t._process(0.05)
	eq(log.back(), -1.0)
	t.free()


func test_controls_leave_no_orphans() -> void:
	# Prvek s obrázkem se staví znovu po každé pauze, uzly navíc by v telefonu zůstávaly navždy.
	var before := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var grid := PictureGrid.new()
	grid.set_items([{id = "a", picture = "vec_kaktus"}, {id = "b", picture = "vec_houba"}], 1)
	var button := HoldButton.new("")
	button.picture = "vec_kaktus"
	var slider := SliderBar.new()
	slider.picture = "vec_kaktus"
	for c: Node in [grid, button, slider]:
		c.free()
	eq(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), before)
