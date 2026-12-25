extends TestCase

const CONFIG := "user://ovladac_telefon.cfg"


func test_back_gesture_does_not_close_the_app() -> void:
	eq(ProjectSettings.get_setting("application/config/quit_on_go_back"), false)


func test_return_to_search_from_lost_connection() -> void:
	var had := FileAccess.file_exists(CONFIG)
	var net := Net.new()
	tree.root.add_child(net)
	var o := Ovladac.new()
	o.net = net
	tree.root.add_child(o)
	net.join("127.0.0.1", "t", 47995)
	o._on_view({screen = "cekej", step = 3, title = "x", text = ""})
	net.disconnected.emit()
	ok(o._offline.visible, "pruh se ztraceným spojením")
	var back: Array = o._offline.find_children("*", "Button", true, false)
	eq(back.size(), 1, "tlačítko zpět na hledání")
	if back.size() == 1:
		back[0].pressed.emit()
		eq(o._screen_name, "pripojeni")
		ok(not net.is_joining())
		ok(not o._offline.visible)
	net.close()
	o._discovery.stop()
	o.queue_free()
	net.queue_free()
	if not had:
		DirAccess.remove_absolute(CONFIG)


func test_content_stays_above_keyboard() -> void:
	eq(Ovladac.bottom_margin(60, 0, 0.375), 22, "bez klávesnice jen bezpečný okraj")
	eq(Ovladac.bottom_margin(60, 800, 0.375), 300, "klávesnice odsune obsah")
