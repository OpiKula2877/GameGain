class_name TapPad
extends TouchControl
## Půlka displeje na jeden palec. Klepnutí platí při dopadu a každá půlka má vlastní prst,
## takže palce smí klepat přes sebe.

signal tapped

## "L" nebo "P".
var side := "L"

var _wave := 1.0


func _init(which := "L") -> void:
	super()
	side = which
	custom_minimum_size = Vector2(120, 210)


func _began(_at: Vector2) -> void:
	_wave = 0.0
	tapped.emit()


func _process(delta: float) -> void:
	super(delta)
	if _wave < 1.0:
		_wave = minf(1.0, _wave + delta * 4.0)
		queue_redraw()


func _draw() -> void:
	var tint := _tint()
	var lip := 14.0
	var face := Rect2(4, 4 + lip * _press, size.x - 8, size.y - 8 - lip)
	_plate(Rect2(4, 4 + lip, size.x - 8, size.y - 8 - lip), tint.darkened(0.55), tint.darkened(0.55), 34, 0)
	_plate(face, tint.darkened(0.12 * _press), tint.lightened(0.35), 34, 4)
	var middle := face.get_center()
	if _wave < 1.0:
		draw_arc(middle, 40.0 + 60.0 * _wave, 0, TAU, 48, Color(1, 1, 1, 0.7 * (1.0 - _wave)), 8.0 * (1.0 - _wave) + 1.0, true)
	var ink := Ui.NIGHT if enabled else Ui.MUTED.darkened(0.2)
	_arrow(middle, PI if side == "L" else 0.0, minf(size.x, size.y) * 0.24, ink)
