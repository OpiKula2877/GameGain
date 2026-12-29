class_name ZabradliPicture
extends Control
## Figurka s vyvažovací tyčí na trubce. Oblouk za ní ukazuje, kam až se smí naklonit.

const LEAN := 0.95

var _angle := 0.0
var _down := false
var _wind := 0.0
var _color := Ui.GOLD


func _init() -> void:
	custom_minimum_size = Vector2(200, 170)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_state(angle: float, down: bool, wind: float, color: Color) -> void:
	_angle = angle
	_down = down
	_wind = wind
	_color = color
	queue_redraw()


func _draw() -> void:
	var tall := minf(size.y * 0.78, size.x * 0.62)
	var foot := Vector2(size.x / 2.0, size.y * 0.5 + tall * 0.5)
	for k: float in [-1.0, 1.0]:
		var edge := -PI / 2.0 + k * LEAN
		draw_arc(foot, tall * 0.98, minf(edge, edge - k * 0.3), maxf(edge, edge - k * 0.3), 16, Ui.ROSE, 9.0, true)
	draw_arc(foot, tall * 0.98, -PI / 2.0 - LEAN + 0.34, -PI / 2.0 + LEAN - 0.34, 32, Color(Ui.CREAM, 0.16), 5.0, true)
	draw_line(foot + Vector2(-size.x * 0.46, 7), foot + Vector2(size.x * 0.46, 7), Ui.GOLD.darkened(0.35), 17.0, true)
	draw_line(foot + Vector2(-size.x * 0.46, 4), foot + Vector2(size.x * 0.46, 4), Ui.GOLD, 10.0, true)
	_draw_wind(foot, tall)
	_draw_figure(foot, tall)
	draw_set_transform(Vector2.ZERO)


## Pruhy větru po straně, odkud fouká.
func _draw_wind(foot: Vector2, tall: float) -> void:
	if absf(_wind) < 0.12 or _down:
		return
	var way := signf(_wind)
	for i in 3:
		var at := foot + Vector2(-way * size.x * 0.44, -tall * (0.32 + 0.24 * i))
		var long := size.x * (0.1 + 0.12 * absf(_wind)) * (1.0 if i != 1 else 1.35)
		draw_line(at, at + Vector2(way * long, 0), Color(Ui.CREAM, 0.2 + 0.5 * absf(_wind)), 5.0, true)


func _draw_figure(foot: Vector2, tall: float) -> void:
	var tint := _color.darkened(0.45) if _down else _color
	var lean := signf(_angle) * PI / 2.0 if _down else _angle * LEAN
	draw_set_transform(foot + (Vector2(-signf(_angle) * tall * 0.35, -tall * 0.13) if _down else Vector2.ZERO), lean)
	var thick := tall * 0.085
	for k: float in [-1.0, 1.0]:
		draw_line(Vector2(k * tall * 0.05, 0), Vector2(k * tall * 0.05, -tall * 0.3), tint.darkened(0.25), thick, true)
	draw_circle(Vector2(0, -tall * 0.4), tall * 0.17, tint, true, -1.0, true)
	draw_circle(Vector2(0, -tall * 0.7), tall * 0.14, tint.lightened(0.25), true, -1.0, true)
	for k: float in [-1.0, 1.0]:
		draw_circle(Vector2(k * tall * 0.05, -tall * 0.71), tall * 0.022, Ui.NIGHT, true, -1.0, true)
	draw_arc(Vector2(0, -tall * (0.62 if absf(_angle) > 0.6 else 0.67)), tall * 0.045, PI + 0.3 if absf(_angle) > 0.6 else 0.3,
			TAU - 0.3 if absf(_angle) > 0.6 else PI - 0.3, 10, Ui.NIGHT, tall * 0.018, true)
	if _down:
		return
	var pole := Vector2.from_angle(-lean * 0.6) * tall * 0.48
	var hands := Vector2(0, -tall * 0.44)
	draw_line(hands - pole, hands + pole, Ui.CREAM.darkened(0.15), tall * 0.03, true)
	for k: float in [-1.0, 1.0]:
		draw_circle(hands + pole * k, tall * 0.045, tint, true, -1.0, true)
