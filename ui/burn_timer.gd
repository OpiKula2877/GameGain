class_name BurnTimer
extends Control
## Zbývající čas jako dohořívající brko s číslem.

const HURRY := 5.0

var left := 0.0
var total := 1.0

var _number: Label
var _shown := 0.0
var _age := 0.0


static func create(height := 40.0) -> BurnTimer:
	var t := BurnTimer.new()
	t.custom_minimum_size = Vector2(height * 5.5, height)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t._number = Ui.number("", int(height * 0.85))
	t._number.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	t._number.offset_right = height * 1.75
	t.add_child(t._number)
	return t


func show_time(now: float, whole: float) -> void:
	# Nové kolo nebo první pohled skočí hned, jinak žhavý konec plyne.
	if absf(now - _shown) > 1.0 or whole != total:
		_shown = now
	left = now
	total = maxf(whole, 0.01)
	var text := str(ceili(now))
	if text != _number.text:
		_number.text = text
		var hurry := now <= HURRY
		_number.add_theme_color_override("font_color", Ui.ROSE if hurry else Ui.CREAM)
		if hurry and is_inside_tree():
			Ui.pop(_number)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_age += delta
	_shown = lerpf(_shown, left, 1.0 - exp(-delta * 12.0))
	queue_redraw()


func _draw() -> void:
	var h := size.y
	var from := h * 1.95
	var filter := h * 0.75
	var full := size.x - from - filter - h * 0.3
	var paper := full * clampf(_shown / total, 0.0, 1.0)
	var y := h * 0.5
	var thick := h * 0.36
	draw_line(Vector2(from - 3, y), Vector2(from + filter + full + 3, y), Color(Ui.INK, 0.55), thick * 0.5)
	draw_rect(Rect2(from - 3, y - thick / 2 - 3, filter + paper + 6, thick + 6), Ui.INK)
	draw_rect(Rect2(from, y - thick / 2, filter, thick), Color("d98a3c"))
	draw_rect(Rect2(from + filter - 5, y - thick / 2, 5, thick), Ui.GOLD)
	draw_rect(Rect2(from + filter, y - thick / 2, paper, thick), Color("fbf3df"))
	draw_rect(Rect2(from + filter, y + thick * 0.2, paper, thick * 0.3), Color("d9cbb4"))
	var tip := Vector2(from + filter + paper, y)
	for i in 3:
		var t := fmod(_age * 0.7 + i / 3.0, 1.0)
		draw_circle(tip + Vector2(sin(t * 5.0 + i) * h * 0.1 + t * h * 0.2, -t * h * 0.62), h * (0.07 + 0.12 * t), Color(0.85, 0.8, 1.0, 0.4 * (1.0 - t)))
	var pulse := 1.0 + 0.12 * sin(_age * (14.0 if left <= HURRY else 5.0))
	draw_circle(tip, h * 0.42 * pulse, Color(1.0, 0.4, 0.1, 0.22))
	draw_circle(tip, h * 0.25 * pulse, Color("ff5a1f"))
	draw_circle(tip, h * 0.13 * pulse, Color("ffd873"))
