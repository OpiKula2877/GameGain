class_name Pips
extends Control
## Body jako okna: kolik jich je potřeba, tolik jich je v řadě, a získané svítí.

var points := 0
var need := 3
var color := Ui.GOLD
var _side := 26.0


static func create(tint: Color, side := 26.0) -> Pips:
	var p := Pips.new()
	p.color = tint
	p._side = side
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.show_score(0, 3)
	return p


func show_score(now: int, wanted: int) -> void:
	points = now
	need = wanted
	custom_minimum_size = Vector2(need * _side * 1.28 - _side * 0.28, _side)
	queue_redraw()


func _draw() -> void:
	var y := (size.y - _side) / 2.0
	var x := (size.x - custom_minimum_size.x) / 2.0
	for i in need:
		var r := Rect2(x + i * _side * 1.28, y, _side, _side)
		var on := i < points
		if on:
			draw_rect(r.grow(_side * 0.22), Color(color, 0.22))
		draw_rect(r.grow(2.0), Ui.INK)
		draw_rect(r, color if on else Color("4a3a72"))
		var glass := r.grow(-_side * 0.13)
		draw_rect(glass, color.lerp(Color("fff6d0"), 0.72) if on else Color("1d1536"))
		var bar := maxf(2.0, _side * 0.09)
		draw_rect(Rect2(r.get_center().x - bar / 2.0, r.position.y, bar, _side), color if on else Color("4a3a72"))
