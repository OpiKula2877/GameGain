class_name ZachodPlan
extends Control
## Půdorys bytu na telefonu navigátora: pokoje, zdi, nábytek, chodec se svým světlem a kocour.

const ROOMS := {"pokojik": Color("3b4f8f"), "zachod": Color("2f8f86"), "kuchyn": Color("8a6a3a"), "obyvak": Color("7a4a36"),
		"koupelna": Color("3a6ea0"), "satna": Color("8a4560"), "jidelna": Color("80602e"), "pradelna": Color("5d5a86"), "loznice": Color("63478a")}
const PICTURES := {"zachod": "vec_zachod", "kaktus": "vec_kaktus", "pracka": "vec_pracka", "gauc": "vec_gauc"}
const WOOD := Color("c98a52")

var _view := {}
var _color := Ui.GOLD
var _age := 0.0
## Obrázky si plán musí držet, jinak by z paměti zmizely dřív, než se vykreslí.
var _stickers := {}


func _init() -> void:
	for kind: String in PICTURES:
		_stickers[kind] = TouchControl.picture_of(PICTURES[kind])
	custom_minimum_size = Vector2(400, 220)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_plan(view: Dictionary, walker_color: Color) -> void:
	_view = view
	_color = walker_color
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	if visible:
		queue_redraw()


## Kolik bodů displeje má metr.
func unit() -> float:
	return minf(size.x / (ZachodFlat.HALF.x * 2.0 + 0.3), size.y / (ZachodFlat.HALF.y * 2.0 + 0.3))


func on_screen(at: Vector2) -> Vector2:
	return size / 2.0 + at * unit()


func _rect(r: Rect2) -> Rect2:
	return Rect2(on_screen(r.position), r.size * unit())


func _draw() -> void:
	if _view.is_empty():
		return
	for room: Dictionary in _view.plan.rooms:
		draw_rect(_rect(room.rect), ROOMS[room.kind])
	for i: Dictionary in _view.plan.items:
		_draw_item(i)
	for w: Rect2 in _view.plan.walls:
		draw_rect(_rect(w), Ui.CREAM)
	_draw_goal()
	if _view.cat != null:
		_draw_cat(on_screen(_view.cat.pos))
	_draw_walker(on_screen(_view.pos))


func _draw_item(i: Dictionary) -> void:
	var r := _rect(i.rect)
	if i.kind == "zachod":
		return
	if PICTURES.has(i.kind):
		var side := maxf(r.size.x, r.size.y) * 1.05
		draw_texture_rect(_stickers[i.kind], Rect2(r.get_center() - Vector2.ONE * side / 2.0, Vector2.ONE * side), false)
		return
	var fill: Color = {"postel": Color("7fb2ff"), "vana": Color("eaf6ff"), "susak": Color("d9d2e6")}.get(i.kind, WOOD)
	_box(r, fill)
	match i.kind:
		"postel":
			var pillow := Vector2.UP.rotated(-i.turn)
			var middle := r.get_center() + pillow * maxf(r.size.x, r.size.y) * 0.32
			draw_circle(middle, unit() * 0.33, Color.WHITE, true, -1.0, true)
		"vana":
			_box(r.grow(-unit() * 0.13), Color("7fd0f5"))
		"susak":
			for k in 4:
				var t := (k + 0.5) / 4.0
				if r.size.x > r.size.y:
					draw_line(r.position + Vector2(r.size.x * t, 2), r.position + Vector2(r.size.x * t, r.size.y - 2), Ui.PLUM, 2.0)
				else:
					draw_line(r.position + Vector2(2, r.size.y * t), r.position + Vector2(r.size.x - 2, r.size.y * t), Ui.PLUM, 2.0)
		"stul", "stolek":
			_box(r.grow(-unit() * 0.14), WOOD.lightened(0.25))


func _box(r: Rect2, fill: Color) -> void:
	var s := Ui.box(fill, 4, 0)
	s.set_border_width_all(2)
	s.border_color = fill.darkened(0.45)
	draw_style_box(s, r)


## Cíl pulzuje, aby ho oko našlo hned.
func _draw_goal() -> void:
	var seat: Rect2 = _view.plan.items[0].rect
	var at := on_screen(seat.get_center())
	var beat := 0.5 + 0.5 * sin(_age * 4.0)
	draw_circle(at, unit() * (0.85 + 0.12 * beat), Color(Ui.LEAF, 0.35 + 0.25 * beat), true, -1.0, true)
	draw_arc(at, unit() * (0.85 + 0.12 * beat), 0.0, TAU, 36, Ui.LEAF, 3.0, true)
	var side := unit() * 1.5
	draw_texture_rect(_stickers.zachod, Rect2(at - Vector2.ONE * side / 2.0, Vector2.ONE * side), false)


func _draw_cat(at: Vector2) -> void:
	var r := unit() * 0.3
	for k: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([at + Vector2(k * r * 0.95, -r * 1.45), at + Vector2(k * r * 1.0, -r * 0.1), at + Vector2(k * r * 0.1, -r * 0.8)]), Ui.NIGHT)
	draw_circle(at, r, Ui.NIGHT, true, -1.0, true)
	draw_arc(at, r, 0.0, TAU, 24, Ui.GOLD, 2.0, true)
	for k: float in [-1.0, 1.0]:
		draw_circle(at + Vector2(k * r * 0.4, -r * 0.1), r * 0.22, Ui.LEAF, true, -1.0, true)


func _draw_walker(at: Vector2) -> void:
	draw_circle(at, unit() * 1.5, Color(1.0, 0.85, 0.5, 0.16), true, -1.0, true)
	var r := unit() * 0.36
	var way: Vector2 = _view.heading
	var side := way.orthogonal()
	draw_colored_polygon(PackedVector2Array([at + way * r * 2.0, at + side * r * 0.9, at - side * r * 0.9]), _color)
	draw_circle(at, r + 2.5, Color.WHITE, true, -1.0, true)
	draw_circle(at, r, _color, true, -1.0, true)
