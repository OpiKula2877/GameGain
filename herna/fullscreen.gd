class_name Fullscreen
extends CanvasLayer
## Celá obrazovka na PC: F11, Alt+Enter, nebo tlačítko vpravo dole. Esc vrací okno.

const IDLE_SECONDS := 3.0

var on := false
var button: Button

var _path := ""
var _window_mode := Window.MODE_WINDOWED
var _idle := 0.0


## Do souboru path se ukládá poslední volba. Prázdná cesta si nic nepamatuje.
func _init(path := "user://obraz.cfg") -> void:
	_path = path
	layer = 20


func _ready() -> void:
	button = Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.flat = true
	button.custom_minimum_size = Vector2(52, 52)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	button.tooltip_text = "Celá obrazovka (F11)"
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(toggle)
	button.draw.connect(_draw_icon)
	for state in ["mouse_entered", "mouse_exited", "button_down", "button_up"]:
		button.connect(state, button.queue_redraw)
	add_child(button)
	get_window().size_changed.connect(_follow_window)
	var config := ConfigFile.new()
	if _path != "" and config.load(_path) == OK and config.get_value("obraz", "cela", false):
		_set_on(true)


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_idle = 0.0
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_F11 or (key.keycode == KEY_ENTER and key.alt_pressed):
		toggle()
	elif key.keycode == KEY_ESCAPE and on:
		toggle()
	else:
		return
	get_viewport().set_input_as_handled()


## Na celé obrazovce se tlačítko i kurzor schovají, když se myš chvíli nehýbe.
func _process(delta: float) -> void:
	_idle += delta
	var hidden := on and _idle > IDLE_SECONDS
	button.modulate.a = move_toward(button.modulate.a, 0.0 if hidden else 1.0, delta * 4.0)
	var mouse := Input.MOUSE_MODE_HIDDEN if hidden else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != mouse:
		Input.mouse_mode = mouse


func toggle() -> void:
	_set_on(not on)
	if _path != "":
		var config := ConfigFile.new()
		config.set_value("obraz", "cela", on)
		config.save(_path)


func _set_on(value: bool) -> void:
	var window := get_window()
	if value and not on:
		# Maximalizované okno se má vrátit maximalizované.
		_window_mode = window.mode if window.mode == Window.MODE_MAXIMIZED else Window.MODE_WINDOWED
	on = value
	_idle = 0.0
	window.mode = Window.MODE_FULLSCREEN if on else _window_mode
	button.queue_redraw()


## Celou obrazovku umí zrušit i Windows, třeba zkratkou Win+šipka.
func _follow_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	on = get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	button.queue_redraw()


## Čtyři rohy: v okně míří ven, na celé obrazovce dovnitř.
func _draw_icon() -> void:
	var center := button.size * 0.5
	var hot := button.is_hovered()
	button.draw_circle(center, 24.0, Color(Ui.NIGHT, 0.85 if hot else 0.6))
	var color := Ui.GOLD if hot else Ui.CREAM
	var far := 11.0
	var arm := 7.0
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var corner := center + Vector2(x, y) * (far - arm if on else far)
			var way := arm if on else -arm
			button.draw_polyline([corner + Vector2(x * way, 0), corner, corner + Vector2(0, y * way)], color, 3.0, true)
