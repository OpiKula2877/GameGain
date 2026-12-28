class_name ScoreStrip
extends Control
## Stav zápasu na telefonu: vlevo vždycky já, vpravo soupeř. Kolečka při hře na vítězná kola, jinak čísla.

var _me := 0
var _scores: Array = [0, 0]
var _need := 0
var _bounce := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(200, 92)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_score(me: int, scores: Array, need: int) -> void:
	if me == _me and scores == _scores and need == _need:
		return
	_bounce = 1.0
	_me = me
	_scores = scores.duplicate()
	_need = need
	queue_redraw()


func _process(delta: float) -> void:
	if _bounce > 0.0:
		_bounce = maxf(0.0, _bounce - delta * 2.5)
		queue_redraw()


func _draw() -> void:
	draw_style_box(Ui.box(Ui.PLUM, 24, 0), Rect2(Vector2.ZERO, size))
	var middle := size / 2.0
	draw_line(middle - Vector2(0, size.y * 0.3), middle + Vector2(0, size.y * 0.3), Color(Ui.MUTED, 0.4), 3.0, true)
	for side in 2:
		var p := _me if side == 0 else 1 - _me
		var tint: Color = Ui.PLAYER[p]
		var at := Vector2(size.x * (0.25 if side == 0 else 0.75), middle.y)
		if _need == 0:
			var font: Font = load("res://ui/pisma/Bungee-Regular.ttf")
			var tall := int(54 + 14 * _bounce)
			var wide := font.get_string_size(str(_scores[p]), HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
			draw_string(font, at + Vector2(-wide / 2.0, tall * 0.36), str(_scores[p]), HORIZONTAL_ALIGNMENT_LEFT, -1, tall, tint)
			continue
		var step := minf(46.0, size.x * 0.4 / _need)
		for i in _need:
			var c := at + Vector2((i - (_need - 1) / 2.0) * step, 0)
			var r := step * 0.36
			if i < _scores[p]:
				draw_circle(c, r * (1.0 + 0.4 * _bounce), tint, true, -1.0, true)
				draw_circle(c - Vector2(r, r) * 0.3, r * 0.25, Color(1, 1, 1, 0.6), true, -1.0, true)
			else:
				draw_circle(c, r, Ui.NIGHT, true, -1.0, true)
				draw_arc(c, r, 0, TAU, 32, Color(tint, 0.6), 3.0, true)
