extends TestCase

const PATH := "user://test_obraz.cfg"


func _make(remember := true) -> Fullscreen:
	var f := Fullscreen.new(PATH if remember else "")
	tree.root.add_child(f)
	return f


func _press(key: Key, alt := false, echo := false) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.pressed = true
	e.alt_pressed = alt
	e.echo = echo
	tree.root.push_input(e, true)


func _clean() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_f11_there_and_back() -> void:
	_clean()
	var f := _make()
	ok(not f.on, "poprvé se hra otevře v okně")
	_press(KEY_F11)
	ok(f.on)
	_press(KEY_F11, false, true)
	ok(f.on, "držená klávesa nebliká")
	_press(KEY_F11)
	ok(not f.on)
	_press(KEY_ENTER, true)
	ok(f.on, "Alt+Enter umí totéž")
	f.free()
	_clean()


func test_escape_only_leaves() -> void:
	_clean()
	var f := _make()
	_press(KEY_ESCAPE)
	ok(not f.on)
	_press(KEY_F11)
	_press(KEY_ESCAPE)
	ok(not f.on)
	f.free()
	_clean()


func test_button_click() -> void:
	_clean()
	var f := _make()
	await tree.process_frame
	var at := f.button.get_global_rect().get_center()
	ok(Rect2(Vector2.ZERO, tree.root.get_visible_rect().size).encloses(f.button.get_global_rect()), "tlačítko je vidět celé")
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		tree.root.push_input(e, true)
	ok(f.on)
	eq(f.button.focus_mode, Control.FOCUS_NONE, "mezerník ho nesmí zmáčknout")
	f.free()
	_clean()


func test_choice_is_remembered() -> void:
	_clean()
	var f := _make()
	f.toggle()
	f.free()
	f = _make()
	ok(f.on, "příště se otevře rovnou na celou obrazovku")
	f.free()
	f = _make(false)
	ok(not f.on, "bez souboru se nic nepamatuje")
	f.free()
	_clean()
