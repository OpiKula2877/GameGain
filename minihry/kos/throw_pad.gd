class_name ThrowPad
extends TouchControl
## Hřiště pod prstem: dole míč, nahoře koš tak daleko, jak je na PC, a šipka větru dlouhá přesně tak,
## o kolik míč odnese. Švihá se od míče, hod odletí puštěním, nejpozději po SLOW vteřinách.

signal thrown(power: float, side: float)

const SLOW := 0.6
const SHORTEST := 30.0

var need := 0.6:
	set(value):
		if need != value:
			need = value
			queue_redraw()
var wind := 0.0:
	set(value):
		if wind != value:
			wind = value
			queue_redraw()

var _start := Vector2.ZERO
var _held := 0.0
var _trail := PackedVector2Array()
var _flown := 1.0


func _init() -> void:
	super()
	custom_minimum_size = Vector2(300, 380)


## Kolik bodů displeje je plná síla a plné vychýlení.
func _reach() -> Vector2:
	return Vector2(size.x * 0.62, size.y * 0.92)


func _home() -> Vector2:
	return Vector2(size.x / 2.0, size.y - 52.0)


func _began(at: Vector2) -> void:
	_start = at
	_held = 0.0
	_flown = 0.0
	_trail = [at]


func _moved(at: Vector2) -> void:
	_trail.append(at)


func _ended(at: Vector2, lost: bool) -> void:
	if not lost and _start.y - at.y > SHORTEST:
		_throw(at)


func _throw(at: Vector2) -> void:
	var way := (at - _start) / _reach()
	buzz(40)
	thrown.emit(clampf(-way.y, 0.0, 1.0), clampf(way.x, -1.0, 1.0))


func _process(delta: float) -> void:
	super(delta)
	if is_held():
		_held += delta
		if _held > SLOW:
			# Pomalé míření se nepočítá, míč letí, kde prst zrovna je.
			_finger = -1
			_ended(_last, false)
	elif _flown < 1.0:
		_flown = minf(1.0, _flown + delta * 2.0)
		queue_redraw()


func _draw() -> void:
	var tint := _tint()
	_plate(Rect2(Vector2.ZERO, size), Ui.PLUM, Color(tint, 0.35 + 0.65 * _press))
	var home := _home()
	if enabled:
		var hoop := home - Vector2(0, need * _reach().y)
		draw_dashed_line(home, hoop, Color(Ui.CREAM, 0.25), 4.0, 14.0)
		draw_rect(Rect2(hoop + Vector2(-46, -40), Vector2(92, 34)), Color(Ui.CREAM, 0.85), true)
		draw_rect(Rect2(hoop + Vector2(-46, -40), Vector2(92, 34)), Ui.ROSE, false, 5.0)
		draw_arc(hoop, 27.0, 0, TAU, 40, Ui.EMBER, 8.0, true)
		var blown := wind * _reach().x
		if absf(blown) > 8.0:
			var from := hoop + Vector2(0, 52)
			draw_line(from, from + Vector2(blown, 0), Ui.PLAYER[1], 8.0, true)
			_arrow(from + Vector2(blown, 0), 0.0 if blown > 0.0 else PI, 17.0, Ui.PLAYER[1])
			draw_circle(from, 6.0, Ui.PLAYER[1], true, -1.0, true)
	for i in range(1, _trail.size()):
		draw_line(_trail[i - 1], _trail[i], Color(tint.lightened(0.4), 1.0 - _flown), 14.0, true)
	var ball: Vector2 = _last - _start + home if is_held() else home
	if not is_held() and not enabled:
		return
	draw_circle(ball, 30.0, Color("f07a1c"), true, -1.0, true)
	draw_arc(ball, 30.0, 0, TAU, 40, Ui.NIGHT, 4.0, true)
	draw_line(ball - Vector2(30, 0), ball + Vector2(30, 0), Ui.NIGHT, 4.0, true)
	draw_line(ball - Vector2(0, 30), ball + Vector2(0, 30), Ui.NIGHT, 4.0, true)
