class_name BagArea
extends SwipeArea
## Pytel na zábradlí. Letí tam, kam ho prst švihne, a po chvíli je připravený další.

signal thrown(flick: Vector2)

## Slabší švih by pytel přes zábradlí nedostal, stejnou mez má i logika.
const WEAKEST := 0.4
const FLY_SECONDS := 0.45

## Číslo hráče, pytel má jeho barvu.
var player := 0
var _pictures: Array[Texture2D] = [TouchControl.picture_of("vec_pytel_0"), TouchControl.picture_of("vec_pytel_1")]
var _reload := 0.0
var _flight := 1.0
var _last_flick := Vector2.ZERO


func _init() -> void:
	super()
	ways = ["nahoru"]
	flung.connect(_on_flung)


## Kolik sekund zbývá do dalšího pytle.
func show_reload(seconds: float) -> void:
	_reload = seconds
	queue_redraw()


func _on_flung(flick: Vector2) -> void:
	if -flick.y < WEAKEST or _reload > 0.0 or _flight < 1.0:
		return
	_last_flick = flick
	_flight = 0.0
	thrown.emit(flick)


func _process(delta: float) -> void:
	super(delta)
	if _flight < 1.0:
		_flight = minf(1.0, _flight + delta / FLY_SECONDS)
		queue_redraw()


func _draw() -> void:
	var tint := _tint()
	_plate(Rect2(Vector2.ZERO, size), Ui.PLUM, Color(tint, 0.35 + 0.65 * _press))
	_draw_yard(tint)
	var side := minf(size.x * 0.46, size.y * 0.42)
	var home := Vector2(size.x / 2.0, size.y * 0.72)
	if _flight < 1.0:
		var at := home + _last_flick.normalized() * size.y * 0.75 * _flight
		_draw_bag(at, side * (1.0 - 0.65 * _flight), 1.0 - _flight * _flight, _flight * 5.0)
	else:
		var ready := 1.0 - clampf(_reload / 0.3, 0.0, 1.0)
		var pull := (_last - _start).limit_length(70.0) if is_held() else Vector2.ZERO
		_draw_bag(home + pull + Vector2(0, 40.0 * (1.0 - ready)), side * (0.6 + 0.4 * ready), ready, 0.0)
	for i in range(1, _trail.size()):
		var t := i / float(_trail.size())
		draw_line(_trail[i - 1][0], _trail[i][0], Color(tint.lightened(0.4), t), 4.0 + 16.0 * t, true)


## Šipky vzhůru: čím dál, tím rychlejší švih. Zábradlí je pod pytlem.
func _draw_yard(tint: Color) -> void:
	for i in 3:
		var at := Vector2(size.x / 2.0, size.y * (0.40 - 0.13 * i))
		_arrow(at, -PI / 2.0, 30.0 - 6.0 * i, Color(tint, 0.55 - 0.13 * i + 0.4 * _flash))
	var rail := Rect2(18, size.y * 0.90, size.x - 36, 16)
	draw_style_box(Ui.box(tint.darkened(0.25), 8, 0), rail)
	for i in 6:
		var x := lerpf(rail.position.x + 14, rail.end.x - 22, i / 5.0)
		draw_rect(Rect2(x, rail.end.y, 8, size.y - rail.end.y - 6), tint.darkened(0.5))


func _draw_bag(at: Vector2, side: float, alpha: float, turn: float) -> void:
	draw_set_transform(at, turn)
	if _pictures[player]:
		draw_texture_rect(_pictures[player], Rect2(-side / 2.0, -side / 2.0, side, side), false, Color(1, 1, 1, alpha))
	else:
		draw_circle(Vector2.ZERO, side * 0.4, Color(_tint(), alpha))
	draw_set_transform(Vector2.ZERO)
