class_name FillPad
extends Control
## Papírek zboku: kam se sype, kolik už tam je a čárkovaně kolik tam má být.

const Logic := preload("res://minihry/motani/logic.gd")
const HERB := Color("6aa836")
const PAPER := Color("fdf3dc")

var color := Ui.GOLD
## Náklon prstu nebo telefonu, pytel se podle něj hýbe hned a PC ho jen srovnává.
var tilt := 0.0

var _bag := 0.5
var _fill: Array = []
var _pouring := false
var _left := 0.0
var _time := 0.0
var _fresh := true


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(240, 270)
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func show_state(bag: float, fill: Array, pouring: bool, left: float) -> void:
	_bag = bag if _fresh else lerpf(_bag, bag, 0.3)
	_fresh = false
	_fill = fill
	_pouring = pouring
	_left = left


func _process(delta: float) -> void:
	_time += delta
	_bag = move_toward(_bag, 0.5 + 0.5 * tilt, Logic.BAG_SPEED * delta)
	queue_redraw()


func _draw() -> void:
	if _fill.is_empty():
		return
	var side := 22.0
	var wide := size.x - side * 2.0
	var floor_y := size.y - 34.0
	var unit := (size.y - 150.0) / 2.1
	# Papír se zvednutými okraji.
	draw_style_box(Ui.box(PAPER, 16, 0), Rect2(side - 14.0, floor_y - 4.0, wide + 28.0, 24.0))
	var herb := PackedVector2Array([Vector2(side, floor_y)])
	var goal := PackedVector2Array()
	for i in Logic.COLUMNS:
		var x := side + wide * (i + 0.5) / Logic.COLUMNS
		herb.append(Vector2(x, floor_y - unit * _fill[i] - 1.0))
		goal.append(Vector2(x, floor_y - unit * Logic.target(i)))
	herb.append(Vector2(side + wide, floor_y))
	goal.insert(0, Vector2(side, goal[0].y + 5.0))
	goal.append(Vector2(side + wide, goal[-1].y - 5.0))
	draw_colored_polygon(herb, HERB)
	for i in Logic.COLUMNS:
		var top := herb[i + 1]
		if _fill[i] > 0.06:
			draw_circle(top + Vector2(0, 5), minf(15.0, unit * _fill[i] * 0.5), HERB.lightened(0.12 if i % 2 else 0.0), true, -1.0, true)
	for i in goal.size() - 1:
		draw_dashed_line(goal[i], goal[i + 1], Ui.GOLD, 5.0, 13.0, true, true)
	var at := Vector2(side + wide * _bag, 62.0)
	var under := floor_y - unit * _height(_bag)
	if _pouring:
		for i in 9:
			var t := fmod(_time * 2.1 + i / 9.0, 1.0)
			var drop := Vector2(at.x + 15.0 * sin(i * 2.6), lerpf(at.y + 30.0, under, t * t))
			draw_circle(drop, 5.5, HERB.lightened(0.25), true, -1.0, true)
	_draw_bag(at)


func _height(x: float) -> float:
	var at := clampf(x * Logic.COLUMNS - 0.5, 0.0, Logic.COLUMNS - 1.001)
	return lerpf(_fill[int(at)], _fill[int(at) + 1], at - int(at))


## Pytel dnem vzhůru, ubývá z něj.
func _draw_bag(at: Vector2) -> void:
	draw_set_transform(at, 0.09 * sin(_time * 21.0) if _pouring else 0.0)
	var body := PackedVector2Array([Vector2(-13, 26), Vector2(-17, 8), Vector2(-40, -20), Vector2(-36, -48), Vector2(0, -56), Vector2(36, -48), Vector2(40, -20), Vector2(17, 8), Vector2(13, 26)])
	draw_colored_polygon(body, Color("d9b06a"))
	draw_polyline(body, Color("8a5f2c"), 3.0, true)
	draw_line(Vector2(-17, 9), Vector2(17, 9), Color("e8483a"), 7.0, true)
	var part := clampf(_left / Logic.POUR_SECONDS, 0.0, 1.0)
	draw_arc(Vector2(0, -22), 17.0, 0, TAU, 32, Color("8a5f2c"), 6.0, true)
	if part > 0.0:
		draw_arc(Vector2(0, -22), 17.0, -PI / 2.0, -PI / 2.0 + TAU * part, 32, color, 6.0, true)
	draw_set_transform(Vector2.ZERO)
