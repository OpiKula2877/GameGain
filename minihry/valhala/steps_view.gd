class_name StepsView
extends Control
## Schody před hráčem na telefonu: kde stojí a kterou nohou jsou další. Vzdálené se zmenšují.

const PER_FLOOR := 8
const TOP := 80
const ROW := 46.0

var color := Ui.GOLD

## Známé schody: pořadí -> "L" nebo "P".
var _steps := {}
var _at := 0
var _rival := 0
var _down := false
## Plynule dotahovaná poloha, podle ní se schody posouvají.
var _shown := 0.0
var _placed := false


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size.y = 170
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_steps(steps: Dictionary, at: int, rival: int, down: bool) -> void:
	_steps = steps
	_at = at
	_rival = rival
	_down = down
	if not _placed:
		_placed = true
		_shown = at
	queue_redraw()


func _process(delta: float) -> void:
	if not is_equal_approx(_shown, _at):
		_shown = lerpf(_shown, _at, 1.0 - exp(-16.0 * delta))
		if absf(_shown - _at) < 0.01:
			_shown = _at
		queue_redraw()


## Místo, kde hráč stojí po zdolání daného počtu schodů: x, y a měřítko.
func _spot(climbed: float) -> Vector3:
	var ahead := climbed - _shown
	var k := pow(0.9, ahead)
	var y := size.y - 40.0 - ROW * (1.0 - k) / 0.105 if ahead >= 0.0 else size.y - 40.0 - ROW * ahead
	return Vector3(_road() / 2.0, y, k)


## Vpravo zůstane pruh na výšku celého schodiště.
func _road() -> float:
	return size.x - 34.0


func _side(climbed: int) -> float:
	if climbed <= 0 or climbed >= TOP:
		return 0.0
	return {"L": -1.0, "P": 1.0}.get(_steps.get(climbed - 1, ""), 0.0)


func _draw() -> void:
	for climbed in range(_at + 6, _at - 3, -1):
		if climbed < 0 or climbed > TOP or (climbed > 0 and climbed != _at and not _steps.has(climbed - 1)):
			continue
		_draw_step(climbed)
	_draw_me()
	_draw_tower()


func _draw_step(climbed: int) -> void:
	var s := _spot(climbed)
	var flat := climbed % PER_FLOOR == 0
	var wide := _road() * (0.62 if flat else 0.4) * s.z
	var shift := _side(climbed) * _road() * (0.16 if flat else 0.24) * s.z
	var high := 30.0 * s.z
	var next := climbed == _at + 1
	var tint := color if next else Color("8fa3c4").darkened(0.06 * maxf(0.0, climbed - _shown - 1.0))
	if climbed <= _at:
		tint = Color("5b6787")
	var rect := Rect2(s.x + shift - wide / 2.0, s.y - high / 2.0, wide, high)
	_slab(Rect2(rect.position + Vector2(0, high * 0.42), rect.size), tint.darkened(0.5))
	_slab(rect, tint)
	if climbed == TOP:
		_slab(rect, Ui.GOLD)


func _slab(rect: Rect2, tint: Color) -> void:
	var s := Ui.box(tint, 9, 0)
	s.anti_aliasing_size = 0.8
	draw_style_box(s, rect)


func _draw_me() -> void:
	var s := _spot(_at)
	var at := Vector2(s.x + _side(_at) * _road() * (0.16 if _at % PER_FLOOR == 0 else 0.24), s.y - 14.0)
	draw_circle(at + Vector2(0, 6), 21.0, Color(0, 0, 0, 0.4), true, -1.0, true)
	draw_circle(at, 21.0, Ui.CREAM, true, -1.0, true)
	draw_circle(at, 16.0, Ui.ROSE if _down else color, true, -1.0, true)
	for side: float in [-1.0, 1.0]:
		var eye := at + Vector2(6.0 * side, -2.0)
		if _down:
			draw_line(eye - Vector2(3, 3), eye + Vector2(3, 3), Ui.NIGHT, 2.5, true)
			draw_line(eye - Vector2(3, -3), eye + Vector2(3, -3), Ui.NIGHT, 2.5, true)
		else:
			draw_circle(eye, 2.8, Ui.NIGHT, true, -1.0, true)


## Celé schodiště v malém: kdo je jak vysoko.
func _draw_tower() -> void:
	var x := size.x - 14.0
	var low := size.y - 20.0
	var high := 20.0
	draw_line(Vector2(x, low), Vector2(x, high), Ui.PLUM, 10.0, true)
	draw_circle(Vector2(x, high), 9.0, Ui.GOLD, true, -1.0, true)
	var rival := Ui.PLAYER[0] if color == Ui.PLAYER[1] else Ui.PLAYER[1]
	draw_circle(Vector2(x, lerpf(low, high, _rival / float(TOP))), 8.0, rival, true, -1.0, true)
	var mine := Vector2(x, lerpf(low, high, _shown / TOP))
	draw_circle(mine, 13.0, Ui.CREAM, true, -1.0, true)
	draw_circle(mine, 10.0, color, true, -1.0, true)
