class_name KocourMap
extends Control
## Plánek bytu na telefonu myši: kde jsem já, kde je kocour, kam vidí, kde leží sýr a kam se schovat.

const Logic := preload("res://minihry/kocour/logic.gd")
const FLOOR := Color("2a2150")
const WALL := Color("b9a6e8")
const FURNITURE := Color("534683")
const SHELTER := Color("2f8f6b")
const LIGHT := Color("ffd86a")

var color := Ui.GOLD

var _map := {}
var _me := Vector2.ZERO
var _cat := Vector2.ZERO
var _cat_facing := Vector2.UP
var _pulse := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_width(330.0)


func set_width(wide: float) -> void:
	custom_minimum_size = Vector2(wide, wide * (KocourFlat.HALF.y + 0.2) / (KocourFlat.HALF.x + 0.2))


func show_map(map: Dictionary) -> void:
	if _map.is_empty() or map.me.distance_to(_me) > 1.5:
		_me = map.me
	if _map.is_empty() or map.cat.distance_to(_cat) > 2.0:
		_cat = map.cat
		_cat_facing = map.cat_facing
	_map = map


func _process(delta: float) -> void:
	if _map.is_empty() or not is_visible_in_tree():
		return
	_pulse += delta
	_me = _me.lerp(_map.me, 1.0 - exp(-delta * 18.0))
	_cat = _cat.lerp(_map.cat, 1.0 - exp(-delta * 18.0))
	_cat_facing = Vector2.from_angle(lerp_angle(_cat_facing.angle(), _map.cat_facing.angle(), 1.0 - exp(-delta * 18.0)))
	queue_redraw()


func _draw() -> void:
	if _map.is_empty():
		return
	var step := minf(size.x / (KocourFlat.HALF.x * 2.0 + 0.4), size.y / (KocourFlat.HALF.y * 2.0 + 0.4))
	draw_set_transform(size / 2.0, 0.0, Vector2.ONE * step)
	var whole := Rect2(-KocourFlat.HALF, KocourFlat.HALF * 2.0)
	var alarm: bool = _map.seen and not _map.down
	draw_rect(whole.grow(0.2), Ui.ROSE if alarm and fmod(_pulse, 0.3) < 0.18 else WALL)
	draw_rect(whole, FLOOR)
	for l in KocourFlat.LAMPS:
		draw_circle(Vector2(l.x, l.y), l.z, Color(LIGHT, 0.38))
	var beam := KocourFlat.fan(_cat, _cat_facing, Logic.SIGHT_HALF_ANGLE, Logic.SIGHT, 24)
	beam.append(_cat)
	if Geometry2D.triangulate_polygon(beam).size() > 0:
		draw_colored_polygon(beam, Color(LIGHT, 0.62))
	draw_circle(_cat, Logic.WHISKERS, Color(LIGHT, 0.4))
	for r in KocourFlat.SOLID:
		draw_rect(r, FURNITURE)
	for r in KocourFlat.LOW + KocourFlat.PLUGS:
		draw_rect(r, SHELTER)
	for r in KocourFlat.WALLS:
		draw_rect(r, WALL)
	for c: Vector2 in _map.cheeses:
		_cheese(c)
	_draw_cat()
	if not _map.down:
		_draw_me()
	draw_set_transform(Vector2.ZERO)


func _cheese(at: Vector2) -> void:
	draw_circle(at, 0.62, Color(Ui.NIGHT, 0.7))
	draw_colored_polygon(PackedVector2Array([at + Vector2(-0.5, 0.36), at + Vector2(0.52, 0.36), at + Vector2(0.52, -0.04), at + Vector2(-0.5, 0.12)]), Color("ffb21e"))
	draw_colored_polygon(PackedVector2Array([at + Vector2(-0.5, 0.12), at + Vector2(0.52, -0.04), at + Vector2(0.26, -0.42)]), Color("ffe27a"))


func _draw_cat() -> void:
	var tint: Color = Ui.PLAYER[1 - Ui.PLAYER.find(color)] if color in Ui.PLAYER else Ui.ROSE
	for k: float in [-1.0, 1.0]:
		var ear := PackedVector2Array([_cat + Vector2(k * 0.66, -0.15), _cat + Vector2(k * 0.68, -1.08), _cat + Vector2(k * 0.02, -0.55)])
		draw_colored_polygon(ear, tint)
	draw_circle(_cat, 0.74, Ui.NIGHT)
	draw_circle(_cat, 0.66, tint)
	for k: float in [-1.0, 1.0]:
		draw_circle(_cat + Vector2(k * 0.27, -0.06), 0.17, Ui.NIGHT)


func _draw_me() -> void:
	draw_circle(_me, 0.95 + 0.16 * sin(_pulse * 6.0), Color(color, 0.4))
	var way: Vector2 = _map.facing
	var side := way.orthogonal() * 0.34
	draw_colored_polygon(PackedVector2Array([_me + way * 1.3, _me + way * 0.7 + side, _me + way * 0.7 - side]), Color.WHITE)
	for k: float in [-1.0, 1.0]:
		draw_circle(_me + Vector2(k * 0.45, -0.42), 0.36, Color.WHITE)
		draw_circle(_me + Vector2(k * 0.45, -0.42), 0.27, color)
	draw_circle(_me, 0.58, Color.WHITE)
	draw_circle(_me, 0.48, color)
	for k: float in [-1.0, 1.0]:
		draw_circle(_me + Vector2(k * 0.17, -0.06), 0.09, Ui.NIGHT)
