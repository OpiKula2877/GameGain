class_name FlingArea
extends PanelContainer
## Plocha, ze které se hází švihnutím nahoru, zatřesením nebo klepnutím na tlačítko.

signal flung(strength: float)

const MIN_LENGTH := 120.0
const MAX_SECONDS := 0.5
const SHAKE := 25.0

var enabled := true:
	set(v):
		enabled = v
		if _button:
			_button.disabled = not v

var _tracking := false
var _start := Vector2.ZERO
var _start_ms := 0
var _shake_pause := 0.0
var _age := 0.0
var _arrows: Control
var _die: TextureRect
var _button: Button


static func is_fling(delta: Vector2, seconds: float) -> bool:
	return delta.y <= -MIN_LENGTH and absf(delta.x) < absf(delta.y) and seconds <= MAX_SECONDS


func _init(text := "HOĎ", hint := "Švihni nahoru, zatřes telefonem, nebo klepni", picture := "kostka") -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var col := Ui.column(12)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	_arrows = Control.new()
	_arrows.custom_minimum_size.y = 84
	_arrows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrows.draw.connect(_draw_arrows)
	col.add_child(_arrows)
	_die = Ui.picture(picture, 150.0)
	_die.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_die)
	col.add_child(Ui.label(hint, 20, Ui.CREAM))
	_button = Ui.button(text, Ui.EMBER, 120)
	_button.pressed.connect(_fire.bind(1.0))
	col.add_child(_button)


## Tři šipky, po kterých běží světlo nahoru.
func _draw_arrows() -> void:
	var x := _arrows.size.x / 2.0
	for i in 3:
		var y := _arrows.size.y - 8.0 - i * 25.0
		var light := maxf(0.0, 1.0 - fposmod(_age * 1.7 - i * 0.45, 1.8)) if enabled else 0.0
		var line := PackedVector2Array([Vector2(x - 40, y), Vector2(x, y - 24), Vector2(x + 40, y)])
		_arrows.draw_polyline(line, Ui.INK, 19.0, true)
		_arrows.draw_polyline(line, Ui.GOLD.lerp(Ui.PLUM.lightened(0.12), 1.0 - light), 11.0, true)


## Čte vstup dřív než tlačítko, protože palec na něm obvykle švih začíná.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_tracking = get_global_rect().has_point(event.position)
			_start = event.position
			_start_ms = Time.get_ticks_msec()
		elif _tracking:
			_tracking = false
			var seconds := (Time.get_ticks_msec() - _start_ms) / 1000.0
			if is_fling(event.position - _start, seconds):
				_fire(1.0 + (_start.y - event.position.y) / 300.0)


func _process(delta: float) -> void:
	_age += delta
	_arrows.queue_redraw()
	_die.pivot_offset = _die.size / 2.0
	_die.rotation = sin(_age * 2.4) * 0.09 if enabled else 0.0
	_shake_pause = maxf(0.0, _shake_pause - delta)
	if _shake_pause == 0.0 and Input.get_accelerometer().length() > SHAKE:
		_shake_pause = 1.0
		_fire(1.5)


func _fire(strength: float) -> void:
	if enabled and is_visible_in_tree():
		flung.emit(strength)
