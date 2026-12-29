class_name SpinPad
extends TouchControl
## Kruh na krouživý tah. Prst drží kladivo, zelený oblouk říká, kde ho pustit. Směr otáčení je na hráči.

## Úhel prstu (y míří nahoru) a rychlost v radiánech za sekundu.
signal spun(angle: float, speed: float)
signal let_go(angle: float, speed: float)

## Z jak dlouhého úseku se počítá rychlost.
const WINDOW_MS := 130
const GREEN := 0.42
## Pomaleji než takhle se kladivo jen drží a puštění neplatí.
const LEAST := 2.0

var power := 0.0:
	set(value):
		if power != value:
			power = value
			queue_redraw()

var _angle := -PI / 2.0
var _speed := 0.0
## [čas, úhel bez přetočení]
var _trail: Array = []
var _total := 0.0


func _init() -> void:
	super()
	custom_minimum_size = Vector2(300, 300)


func radius() -> float:
	return minf(size.x, size.y) * 0.37


func _began(at: Vector2) -> void:
	_trail.clear()
	_total = _angle_at(at)
	_angle = _total
	_speed = 0.0
	_note_down()
	buzz(15)


func _moved(at: Vector2) -> void:
	if at.distance_to(size / 2.0) < 14.0:
		return
	var before := _angle
	var next := _angle_at(at)
	_total += angle_difference(_angle, next)
	_angle = next
	_note_down()
	# Cvaknutí při každém průchodu dolní polohou.
	if _speed != 0.0 and signf(angle_difference(-PI / 2.0, before)) != signf(angle_difference(-PI / 2.0, _angle)) \
			and absf(angle_difference(-PI / 2.0, _angle)) < 1.0:
		buzz(10)
	_offer([_angle, _speed])


func _ended(_at: Vector2, lost: bool) -> void:
	_measure()
	if not lost and absf(_speed) >= LEAST:
		_pending = null
		let_go.emit(_angle, _speed)
	else:
		_speed = 0.0
		_send_now([_angle, 0.0])


func _note_down() -> void:
	_trail.append([Time.get_ticks_msec(), _total])
	_measure()


func _measure() -> void:
	var now := Time.get_ticks_msec()
	while _trail.size() > 2 and now - _trail[0][0] > WINDOW_MS:
		_trail.pop_front()
	_speed = 0.0 if _trail.size() < 2 else (_total - _trail[0][1]) / maxf(0.016, (now - _trail[0][0]) / 1000.0)


func _angle_at(at: Vector2) -> float:
	var way := at - size / 2.0
	return atan2(-way.y, way.x)


func _send(value: Variant) -> void:
	spun.emit(value[0], value[1])


func _process(delta: float) -> void:
	super(delta)
	# Prst, který stojí, neposílá pohyb, ale kladivo už se netočí.
	if is_held() and _speed != 0.0 and Time.get_ticks_msec() - _trail[-1][0] > WINDOW_MS:
		_speed = 0.0
		_offer([_angle, 0.0])


func _draw() -> void:
	var tint := _tint()
	var middle := size / 2.0
	var r := radius()
	draw_circle(middle, r * 1.24, Ui.PLUM, true, -1.0, true)
	draw_arc(middle, r, 0, TAU, 72, Color(Ui.NIGHT, 0.9), 34.0, true)
	if power > 0.0:
		draw_arc(middle, r * 1.2, -PI / 2.0, -PI / 2.0 + TAU * power, 72, tint, 10.0, true)
	var way := signf(_speed) if absf(_speed) > 1.0 else 0.0
	for turn: float in [-1.0, 1.0]:
		if way == 0.0 or way == turn:
			_green(middle, r, turn, 1.0 if way == turn else 0.5)
	if not is_held():
		_text(middle, "TOČ!", 34, Color(tint, 0.9))
	var knob := middle + Vector2(cos(_angle), -sin(_angle)) * r
	draw_line(middle.lerp(knob, 0.32), knob, Color(tint, 0.6), 9.0, true)
	if is_held():
		_glow(knob, 28.0, tint, 1.0)
	_knob(knob, 28.0, tint, _press)


## Oblouk, ve kterém kladivo míří šikmo vzhůru doprava, a šipka, kam odletí.
func _green(middle: Vector2, r: float, turn: float, power_of: float) -> void:
	var best := PI / 4.0 - PI / 2.0 * turn
	var tint := Color(Ui.LEAF if enabled else Ui.MUTED.darkened(0.4), power_of)
	draw_arc(middle, r, -best - GREEN, -best + GREEN, 24, tint, 34.0, true)
	var at := middle + Vector2(cos(best), -sin(best)) * r
	_arrow(at, -PI / 4.0, 15.0, Color(Ui.NIGHT, power_of))
