class_name Tilt
extends TouchControl
## Náklon telefonu doleva a doprava. Rovně je tak, jak hráč telefon drží na začátku.
## Bez senzoru, třeba na PC, se místo něj objeví posuvník.

## −1 je naplno doleva, 1 naplno doprava. Nejvýš 20× za sekundu.
signal tilted(value: float)

const WARM_UP := 0.35
## Kolik radiánů od výchozí polohy znamená naplno.
const FULL := 0.6

var value := 0.0
## Zdroj měření, testy si ho vymění.
var sensor: Callable = Input.get_accelerometer
var slider: SliderBar

var _warm := 0.0
var _sum := Vector3.ZERO
var _smooth := Vector3.ZERO
var _rest_angle := 0.0
var _sent := 0.0


func _init() -> void:
	super()
	custom_minimum_size = Vector2(200, 130)


func uses_slider() -> bool:
	return slider != null


## Znovu najde rovinu podle toho, jak hráč telefon drží právě teď. Trvá to WARM_UP a do té doby je náklon nula.
func recalibrate() -> void:
	if slider:
		return
	_warm = 0.0
	_sum = Vector3.ZERO
	value = 0.0
	_send_now(0.0)
	queue_redraw()


func _rest() -> void:
	_send_now(0.0)


func _accepts(_at: Vector2) -> bool:
	return false


func _process(delta: float) -> void:
	super(delta)
	if slider:
		return
	var g: Vector3 = sensor.call()
	if _warm < WARM_UP:
		_warm += delta
		_sum += g
		if _warm >= WARM_UP:
			if _sum.length() < 1.0:
				_use_slider()
			_smooth = _sum.normalized() * 9.81
			_rest_angle = _angle(_smooth)
		return
	_smooth = _smooth.lerp(g, 1.0 - exp(-delta * 14.0))
	value = clampf((_angle(_smooth) - _rest_angle) / FULL, -1.0, 1.0)
	if absf(value - _sent) > 0.015 or (absf(value) == 1.0 and value != _sent):
		_offer(value)
	queue_redraw()


## Úhel, o který je pravá hrana níž než levá.
static func _angle(g: Vector3) -> float:
	return asin(clampf(g.x / maxf(g.length(), 0.01), -1.0, 1.0))


func _send(v: Variant) -> void:
	_sent = v
	tilted.emit(v)


func _use_slider() -> void:
	slider = SliderBar.new()
	slider.color = color
	slider.home = 0.5
	slider.slid.connect(func(v: float) -> void:
		value = v * 2.0 - 1.0
		tilted.emit(value))
	add_child(Ui.fill(slider))
	queue_redraw()


## Vodováha: oblouk s kuličkou.
func _draw() -> void:
	if slider:
		return
	var r := minf(size.x * 0.46, size.y * 0.8)
	var middle := Vector2(size.x / 2.0, size.y * 0.5 - r * 0.62)
	var tint := _tint()
	draw_arc(middle, r, PI * 0.2, PI * 0.8, 40, Ui.PLUM, 46.0, true)
	draw_arc(middle, r - 23.0, PI * 0.2, PI * 0.8, 40, Color(tint, 0.6), 3.0, true)
	draw_arc(middle, r + 23.0, PI * 0.2, PI * 0.8, 40, Color(tint, 0.6), 3.0, true)
	for k: float in [-1.0, 1.0]:
		var way := Vector2.from_angle(PI / 2.0 + k * 0.17)
		draw_line(middle + way * (r - 20.0), middle + way * (r + 20.0), Color(Ui.CREAM, 0.5), 3.0, true)
	var ball := middle + Vector2.from_angle(PI / 2.0 - value * PI * 0.27) * r
	_glow(ball, 18.0, tint, 1.0 - absf(value) * 0.5)
	_knob(ball, 18.0, tint.lerp(Ui.ROSE, absf(value)), 0.0)
