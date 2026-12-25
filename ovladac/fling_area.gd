class_name FlingArea
extends PanelContainer
## Plocha, ze které se hází švihnutím nahoru, zatřesením nebo klepnutím na tlačítko.

signal flung(strength: float)

const MIN_LENGTH := 120.0
const MAX_SECONDS := 0.5
const SHAKE := 25.0

var enabled := true

var _tracking := false
var _start := Vector2.ZERO
var _start_ms := 0
var _shake_pause := 0.0


static func is_fling(delta: Vector2, seconds: float) -> bool:
	return delta.y <= -MIN_LENGTH and absf(delta.x) < absf(delta.y) and seconds <= MAX_SECONDS


func _init(text := "HOĎ", hint := "Švihni nahoru, zatřes telefonem, nebo klepni") -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("panel", Ui.box(Ui.PLUM, 28, 20))
	var col := Ui.column()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	col.add_child(Ui.spacer())
	col.add_child(Ui.label("↑", 90, Ui.GOLD))
	col.add_child(Ui.label(hint, 20, Ui.MUTED))
	col.add_child(Ui.spacer())
	var b := Ui.button(text, Ui.EMBER, 110)
	b.add_theme_font_size_override("font_size", 38)
	b.pressed.connect(_fire.bind(1.0))
	col.add_child(b)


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
	_shake_pause = maxf(0.0, _shake_pause - delta)
	if _shake_pause == 0.0 and Input.get_accelerometer().length() > SHAKE:
		_shake_pause = 1.0
		_fire(1.5)


func _fire(strength: float) -> void:
	if enabled and is_visible_in_tree():
		flung.emit(strength)
